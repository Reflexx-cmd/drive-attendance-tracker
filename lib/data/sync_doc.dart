import 'dart:convert';

const _stamp = '_u'; // last change time in ms
const _gone = '_d'; // true when the record was deleted

/// Deleted records stay as small markers so other phones learn about the
/// delete. Markers older than this are dropped.
const _keepDeletedMs = 180 * 24 * 60 * 60 * 1000;

typedef Records = Map<String, Map<String, dynamic>>;

/// The whole backup: one JSON file in the user's Google Drive.
///
/// Every record carries a change time. When two copies differ, the newer
/// change wins, record by record. Profile settings merge field by field.
class SyncDoc {
  SyncDoc({
    Map<String, dynamic>? profile,
    Map<String, int>? profileStamps,
    Records? subjects,
    Records? entries,
  }) : profile = profile ?? {},
       profileStamps = profileStamps ?? {},
       subjects = subjects ?? {},
       entries = entries ?? {};

  final Map<String, dynamic> profile;
  final Map<String, int> profileStamps;
  final Records subjects, entries;

  factory SyncDoc.fromJson(String? text) {
    if (text == null || text.trim().isEmpty) return SyncDoc();
    final raw = jsonDecode(text);
    if (raw is! Map) return SyncDoc();
    Records records(Object? value) => {
      if (value is Map)
        for (final e in value.entries)
          if (e.value is Map)
            e.key as String: Map<String, dynamic>.from(e.value as Map),
    };
    final profile = raw['profile'];
    final stamps = raw['profileStamps'];
    return SyncDoc(
      profile: profile is Map ? Map<String, dynamic>.from(profile) : null,
      profileStamps: {
        if (stamps is Map)
          for (final e in stamps.entries)
            e.key as String: (e.value as num).toInt(),
      },
      subjects: records(raw['subjects']),
      entries: records(raw['entries']),
    );
  }

  String toJson() => jsonEncode({
    'v': 1,
    'profile': profile,
    'profileStamps': profileStamps,
    'subjects': subjects,
    'entries': entries,
  });

  /// True when both documents hold the same data.
  bool sameAs(SyncDoc other) => _canon(_asMap()) == _canon(other._asMap());

  Map<String, dynamic> _asMap() => {
    'profile': profile,
    'profileStamps': profileStamps,
    'subjects': subjects,
    'entries': entries,
  };

  static String _canon(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => '$k').toList()..sort();
      return '{${keys.map((k) => '${jsonEncode(k)}:${_canon(value[k])}').join(',')}}';
    }
    if (value is List) return '[${value.map(_canon).join(',')}]';
    return jsonEncode(value);
  }

  static int stampOf(Map<String, dynamic>? record) =>
      ((record?[_stamp]) as num?)?.toInt() ?? 0;
  static bool isGone(Map<String, dynamic>? record) => record?[_gone] == true;

  /// Next change time for a record. Always later than its previous one.
  static int nextStamp(Map<String, dynamic>? old, int nowMs) {
    final before = stampOf(old);
    return nowMs > before ? nowMs : before + 1;
  }

  // ---- local changes ----

  void setProfile(Map<String, dynamic> fields, int nowMs) {
    fields.forEach((key, value) {
      profile[key] = _plain(value);
      final before = profileStamps[key] ?? 0;
      profileStamps[key] = nowMs > before ? nowMs : before + 1;
    });
  }

  void putRecord(Records table, String id, Map<String, dynamic> data, int nowMs) {
    table[id] = {
      ...(_plain(data) as Map<String, dynamic>),
      _stamp: nextStamp(table[id], nowMs),
    };
  }

  void patchRecord(Records table, String id, Map<String, dynamic> fields, int nowMs) {
    final old = table[id];
    if (old == null || isGone(old)) return;
    table[id] = {
      ...old,
      ...(_plain(fields) as Map<String, dynamic>),
      _stamp: nextStamp(old, nowMs),
    };
  }

  void deleteRecord(Records table, String id, int nowMs) {
    table[id] = {_gone: true, _stamp: nextStamp(table[id], nowMs)};
  }

  /// Records that are not deleted.
  Iterable<MapEntry<String, Map<String, dynamic>>> live(Records table) =>
      table.entries.where((e) => !isGone(e.value));

  /// Copies JSON-like data so later edits cannot change stored records.
  static Object? _plain(Object? value) => jsonDecode(jsonEncode(value));

  // ---- merge ----

  /// Combines this copy with [other]. The newer change wins per record.
  /// On a tie this copy wins.
  SyncDoc merged(SyncDoc other, {required int nowMs}) {
    Records mergeRecords(Records a, Records b) {
      final out = <String, Map<String, dynamic>>{};
      for (final id in {...a.keys, ...b.keys}) {
        final x = a[id], y = b[id];
        final pick = x == null
            ? y!
            : y == null
            ? x
            : (stampOf(y) > stampOf(x) ? y : x);
        if (isGone(pick) && nowMs - stampOf(pick) > _keepDeletedMs) continue;
        out[id] = pick;
      }
      return out;
    }

    final fields = <String, dynamic>{};
    final stamps = <String, int>{};
    for (final key in {...profile.keys, ...other.profile.keys}) {
      final mine = profileStamps[key] ?? 0;
      final theirs = other.profileStamps[key] ?? 0;
      final useOther = other.profile.containsKey(key) &&
          (!profile.containsKey(key) || theirs > mine);
      fields[key] = useOther ? other.profile[key] : profile[key];
      stamps[key] = useOther ? theirs : mine;
    }
    return SyncDoc(
      profile: fields,
      profileStamps: stamps,
      subjects: mergeRecords(subjects, other.subjects),
      entries: mergeRecords(entries, other.entries),
    );
  }
}
