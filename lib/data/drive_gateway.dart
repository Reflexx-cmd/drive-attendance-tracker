import 'dart:convert';

import 'package:http/http.dart' as http;

/// Reads and writes the one backup file. Kept small so tests can replace it.
abstract class DriveGateway {
  /// The file text, or null when no backup exists yet.
  Future<String?> download();

  /// Throws [DriveConflict] when the file changed since [download].
  Future<void> upload(String json);
}

/// Thrown when the backup file changed on another phone after it was
/// downloaded (HTTP 412). Download, merge and upload again.
class DriveConflict implements Exception {
  @override
  String toString() => 'The backup changed on another device.';
}

/// Thrown when Google Drive cannot be used right now.
class DriveUnavailable implements Exception {
  DriveUnavailable(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Talks to the Drive REST API. The file lives in the hidden `appDataFolder`.
/// Only this app can see it. Needs the `drive.appdata` scope.
class GoogleDriveGateway implements DriveGateway {
  GoogleDriveGateway(this.token, {http.Client? client})
    : _http = client ?? http.Client();

  /// Returns a fresh access token, or null when Drive is not connected.
  final Future<String?> Function() token;
  final http.Client _http;
  String? _fileId;

  /// ETag of the file as last downloaded. Sent as `If-Match` on upload.
  String? _etag;

  /// Closes the HTTP client. Call once, when the gateway is no longer used.
  void close() => _http.close();

  static const _name = 'attendance.json';
  static const _host = 'www.googleapis.com';

  Future<Map<String, String>> _headers() async {
    final value = await token();
    if (value == null) {
      throw DriveUnavailable('Google Drive is not connected.');
    }
    return {'Authorization': 'Bearer $value'};
  }

  http.Response _check(http.Response r) {
    if (r.statusCode == 412) throw DriveConflict();
    if (r.statusCode == 401 || r.statusCode == 403) {
      throw DriveUnavailable(
        'Google Drive access ended. Reconnect in Settings.',
      );
    }
    if (r.statusCode >= 400) {
      throw DriveUnavailable('Google Drive error (${r.statusCode}).');
    }
    return r;
  }

  Future<String?> _find(Map<String, String> headers) async {
    final r = _check(
      await _http.get(
        Uri.https(_host, '/drive/v3/files', {
          'spaces': 'appDataFolder',
          'q': "name = '$_name'",
          'orderBy': 'createdTime',
          'pageSize': '1',
          'fields': 'files(id)',
        }),
        headers: headers,
      ),
    );
    final files = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['files'];
    if (files is List && files.isNotEmpty) {
      return (files.first as Map)['id'] as String;
    }
    return null;
  }

  @override
  Future<String?> download() async {
    final headers = await _headers();
    final id = _fileId ??= await _find(headers);
    if (id == null) return null;
    final r = await _http.get(
      Uri.https(_host, '/drive/v3/files/$id', {'alt': 'media'}),
      headers: headers,
    );
    if (r.statusCode == 404) {
      _fileId = null;
      _etag = null;
      return null;
    }
    final text = utf8.decode(_check(r).bodyBytes);
    _etag = r.headers['etag'];
    return text;
  }

  /// Writes the file. A 404 means the cached file id is stale: look the
  /// file up again and retry once, never more ([allowRetry]).
  @override
  Future<void> upload(String json, {bool allowRetry = true}) async {
    final headers = await _headers();
    final id = _fileId ??= await _find(headers);
    if (id != null) {
      final r = await _http.patch(
        Uri.https(_host, '/upload/drive/v3/files/$id', {
          'uploadType': 'media',
        }),
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=UTF-8',
          if (_etag != null) 'If-Match': _etag!,
        },
        body: utf8.encode(json),
      );
      if (r.statusCode == 404 && allowRetry) {
        _fileId = null;
        _etag = null;
        return upload(json, allowRetry: false);
      }
      if (r.statusCode == 412) _etag = null;
      _check(r);
      // The next sync downloads first and gets a fresh ETag.
      _etag = null;
      return;
    }
    const boundary = 'attendance_backup_boundary';
    final meta = jsonEncode({
      'name': _name,
      'parents': ['appDataFolder'],
    });
    final body =
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$meta\r\n'
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$json\r\n'
        '--$boundary--';
    final r = _check(
      await _http.post(
        Uri.https(_host, '/upload/drive/v3/files', {
          'uploadType': 'multipart',
          'fields': 'id',
        }),
        headers: {
          ...headers,
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: utf8.encode(body),
      ),
    );
    _fileId = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['id'] as String?;
  }
}
