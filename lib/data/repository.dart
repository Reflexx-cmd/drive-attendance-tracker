import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import 'drive_gateway.dart';
import 'models.dart';
import 'sync_doc.dart';
import 'workspace_data.dart';

/// Local-first storage with a Google Drive backup.
///
/// Every change is saved on the phone at once. The screen reads from the
/// phone only, so it never waits for the network. A short time after the
/// last change (and when the app opens or goes to the background) the data
/// is merged with the backup file in Google Drive.
class AttendanceRepository {
  AttendanceRepository({
    required this.accountId,
    required this._prefs,
    this.gateway,
    this.canSync,
    this.debounce = const Duration(seconds: 5),
    this.poll = const Duration(minutes: 3),
    this._clock = DateTime.now,
  }) {
    _doc = _load();
    _dirty = _prefs.getBool(_dirtyKey) ?? false;
    final last = _prefs.getInt(_lastKey);
    if (last != null) _lastSynced = DateTime.fromMillisecondsSinceEpoch(last);
    _fallbackStart =
        _prefs.getString(_startKey) ?? _remember(_startKey, dateKey(_clock()));
    _publish();
  }

  final String accountId;
  final DriveGateway? gateway;
  final Duration debounce, poll;

  /// Returns false while Google sign-in is still starting. A sync then
  /// waits instead of failing and showing OFFLINE.
  final bool Function()? canSync;
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  /// What the screens show. Never null after construction.
  final data = ValueNotifier<WorkspaceData?>(null);
  final errors = StreamController<String>.broadcast();

  late SyncDoc _doc;
  late String _fallbackStart;
  bool _dirty = false, _syncing = false, _again = false, _failed = false;
  bool _disposed = false;
  DateTime? _lastSynced;
  Timer? _debounceTimer, _pollTimer;

  String get _docKey => 'doc.$accountId';
  String get _dirtyKey => 'dirty.$accountId';
  String get _lastKey => 'last.$accountId';
  String get _startKey => 'start.$accountId';

  static final _random = Random();

  String newId() =>
      '${_clock().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(4294967296).toRadixString(36)}';

  /// True when some changes are not in Google Drive yet.
  bool get hasUnsynced => _dirty;

  String _remember(String key, String value) {
    unawaited(_prefs.setString(key, value));
    return value;
  }

  SyncDoc _load() {
    try {
      return SyncDoc.fromJson(_prefs.getString(_docKey));
    } catch (_) {
      return SyncDoc();
    }
  }

  int get _now => _clock().millisecondsSinceEpoch;

  // ---- reading ----

  SyncState get _state {
    if (gateway == null) return SyncState.off;
    if (_syncing) return SyncState.syncing;
    if (_failed) return SyncState.offline;
    return _dirty ? SyncState.pending : SyncState.synced;
  }

  void _publish() {
    if (_disposed) return;
    final profile = Map<String, dynamic>.of(_doc.profile)
      ..putIfAbsent('start', () => _fallbackStart);
    final subjects = <Subject>[];
    for (final e in _doc.live(_doc.subjects)) {
      try {
        subjects.add(Subject.fromMap(e.key, e.value));
      } catch (_) {} // skip a damaged record instead of failing everything
    }
    final entries = <Entry>[];
    for (final e in _doc.live(_doc.entries)) {
      try {
        entries.add(Entry.fromMap(e.key, e.value));
      } catch (_) {}
    }
    subjects.sort((a, b) => a.name.compareTo(b.name));
    data.value = WorkspaceData(
      profile: Profile.fromMap(profile),
      subjects: subjects,
      entries: entries,
      sync: _state,
      lastSynced: _lastSynced,
    );
  }

  // ---- writing ----

  int _rev = 0;

  void _commit() {
    _rev++;
    _dirty = true;
    unawaited(_prefs.setString(_docKey, _doc.toJson()));
    unawaited(_prefs.setBool(_dirtyKey, true));
    _publish();
    if (gateway != null) {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(debounce, syncNow);
    }
  }

  /// Replaces each given field as a whole.
  void saveProfile(Map<String, dynamic> fields) {
    _doc.setProfile(fields, _now);
    _commit();
  }

  void saveStart(DateTime date) => saveProfile({'start': dateKey(date)});

  /// Saves a subject. Records of that subject keep a copy of its name, so a
  /// rename is copied to them in the same change.
  void saveSubject(Subject s) {
    final now = _now;
    _doc.putRecord(_doc.subjects, s.id, s.toMap(), now);
    final stale = [
      for (final e in _doc.live(_doc.entries))
        if (e.value['subjectId'] == s.id && e.value['subjectName'] != s.name)
          e.key,
    ];
    for (final id in stale) {
      _doc.patchRecord(_doc.entries, id, {'subjectName': s.name}, now);
    }
    _commit();
  }

  void setArchived(Subject s, bool value) {
    _doc.patchRecord(_doc.subjects, s.id, {'archived': value}, _now);
    _commit();
  }

  /// Deletes a subject and all its records.
  void deleteSubject(Subject s, Iterable<String> entryIds) {
    final now = _now;
    for (final id in entryIds) {
      _doc.deleteRecord(_doc.entries, id, now);
    }
    _doc.deleteRecord(_doc.subjects, s.id, now);
    _commit();
  }

  /// Builds the screen data again from the saved data. Used when the day
  /// changes, because Pending depends on the date and the clock.
  void refresh() => _publish();

  /// Saves or deletes many entries at once.
  /// A null value deletes that id. Used for marking, undo and day actions.
  void applyEntries(Map<String, Entry?> changes) {
    if (changes.isEmpty) return;
    final now = _now;
    changes.forEach((id, entry) {
      if (entry == null) {
        _doc.deleteRecord(_doc.entries, id, now);
      } else {
        _doc.putRecord(_doc.entries, id, entry.toMap(), now);
      }
    });
    _commit();
  }

  // ---- Google Drive backup ----

  /// Starts the first backup and the timer that checks for changes made on
  /// other phones.
  void start() {
    if (gateway == null) return;
    unawaited(syncNow());
    _pollTimer = Timer.periodic(poll, (_) => unawaited(syncNow()));
  }

  /// Merges the phone data with the backup. Safe to call at any time.
  /// With [manual] set, a failure is reported to the person.
  Future<void> syncNow({bool manual = false}) async {
    final g = gateway;
    if (g == null || _disposed) return;
    if (canSync != null && !canSync!()) return;
    if (_syncing) {
      _again = true;
      return;
    }
    _debounceTimer?.cancel();
    _syncing = true;
    _publish();
    try {
      var revBefore = _rev;
      // Another phone may write between our download and upload. The upload
      // then fails with DriveConflict: download and merge once more.
      for (var attempt = 0; ; attempt++) {
        final remoteText = await g.download();
        final remote = remoteText == null ? null : SyncDoc.fromJson(remoteText);
        // Merge into the data as it is now, not as it was before the
        // download: the person may have edited while the network was busy.
        final merged = remote == null
            ? _doc
            : _doc.merged(remote, nowMs: _now);
        _doc = merged;
        if (!_doc.profile.containsKey('start')) {
          // First launch: the backup was checked and has no start date, so
          // save this phone's date with the first upload.
          _doc.setProfile({'start': _fallbackStart}, _now);
        }
        final upload = remote == null || !merged.sameAs(remote);
        revBefore = _rev;
        if (!upload) break;
        try {
          await g.upload(merged.toJson());
          break;
        } on DriveConflict {
          if (attempt >= 2) rethrow;
        }
      }
      if (_rev == revBefore) {
        _dirty = false;
        unawaited(_prefs.setBool(_dirtyKey, false));
      } else {
        _again = true; // edited during the upload: send once more
      }
      _failed = false;
      _lastSynced = _clock();
      unawaited(_prefs.setInt(_lastKey, _lastSynced!.millisecondsSinceEpoch));
      unawaited(_prefs.setString(_docKey, _doc.toJson()));
    } catch (e) {
      _failed = true;
      if (manual && !errors.isClosed) {
        errors.add(
          e is DriveUnavailable
              ? e.message
              : 'Could not reach Google Drive. Changes stay on this phone.',
        );
      }
    } finally {
      _syncing = false;
      if (!_disposed) {
        _publish();
        if (_again) {
          _again = false;
          _debounceTimer?.cancel();
          _debounceTimer = Timer(const Duration(seconds: 1), syncNow);
        }
      }
    }
  }

  /// Removes the data stored on this phone. The backup stays in Drive.
  Future<void> wipeLocal() async {
    _debounceTimer?.cancel();
    _pollTimer?.cancel();
    for (final key in [_docKey, _dirtyKey, _lastKey, _startKey]) {
      await _prefs.remove(key);
    }
  }

  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    _pollTimer?.cancel();
    errors.close();
    data.dispose();
    final g = gateway;
    if (g is GoogleDriveGateway) g.close();
  }
}
