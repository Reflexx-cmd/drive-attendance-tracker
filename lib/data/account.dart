import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class Account {
  const Account(this.id, this.email);
  final String id, email;
}

/// Google sign-in. The signed-in account is remembered on the phone, so the
/// app opens straight into its saved data even when offline.
class AuthController extends ChangeNotifier {
  AuthController(this._prefs);
  final SharedPreferences _prefs;

  static const driveScope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _scopes = [driveScope];
  static const _idKey = 'account.id', _emailKey = 'account.email';

  Account? account;
  bool ready = false, busy = false;
  String? error, startupError;
  GoogleSignInAccount? _user;

  /// True when Drive access was restored without a sign-in (no Google panel).
  /// Tokens then come from the app-level authorization client.
  bool _viaClient = false;

  /// True when Google Drive can be used right now.
  bool get connected => _user != null || _viaClient;

  bool _silentPending = false;

  /// True while the saved sign-in is still being restored in the background.
  /// Drive sync must wait: there is no access token yet.
  bool get silentPending => _silentPending;

  Future<void> start() async {
    final id = _prefs.getString(_idKey), email = _prefs.getString(_emailKey);
    if (id != null && email != null) account = Account(id, email);
    var initialized = false;
    try {
      await GoogleSignIn.instance.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS &&
                googleIosClientId.isNotEmpty
            ? googleIosClientId
            : null,
        serverClientId: googleServerClientId,
      );
      initialized = true;
    } catch (e) {
      startupError = '$e';
    }
    if (initialized) {
      _silentPending = true;
      if (account == null) {
        // Nothing saved on this phone: wait a little, so a returning user
        // does not see the sign-in screen first.
        await _finishSilent(
          _lightweight(),
        ).timeout(const Duration(seconds: 5), onTimeout: () {});
      } else {
        unawaited(_restoreReturning());
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<GoogleSignInAccount?> _lightweight() async =>
      await GoogleSignIn.instance.attemptLightweightAuthentication();

  /// A returning user must not see the "Signing you in" panel on every app
  /// start. First try to get a Drive token without any Google UI. Only when
  /// that fails, fall back to the lightweight sign-in (which may show it).
  Future<void> _restoreReturning() async {
    if (await _restoreWithoutUi()) {
      _viaClient = true;
      _silentPending = false;
      notifyListeners();
      return;
    }
    await _finishSilent(_lightweight());
  }

  /// True when a token for the saved account came back without UI.
  Future<bool> _restoreWithoutUi() async {
    try {
      final auth = await GoogleSignIn.instance.authorizationClient
          .authorizationForScopes(_scopes)
          .timeout(const Duration(seconds: 8));
      final token = auth?.accessToken;
      if (token == null) return false;
      // The app-level client may answer for another Google account on the
      // phone. Check the token belongs to the saved account.
      final saved = account?.email.toLowerCase();
      try {
        final r = await http
            .get(
              Uri.https('www.googleapis.com', '/drive/v3/about', {
                'fields': 'user(emailAddress)',
              }),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(seconds: 8));
        if (r.statusCode != 200) return false;
        final user = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['user'];
        final email = user is Map ? user['emailAddress'] : null;
        return email is String && email.toLowerCase() == saved;
      } catch (_) {
        // No network: the account cannot be checked now. Trust the token,
        // the next sync fails by itself while offline.
        return true;
      }
    } catch (_) {
      return false;
    }
  }

  /// Waits for the background sign-in, then tells the listeners it is over,
  /// whether it worked or not.
  Future<void> _finishSilent(Future<GoogleSignInAccount?> silent) async {
    GoogleSignInAccount? user;
    try {
      // A hung sign-in must not block Drive sync forever.
      user = await silent.timeout(const Duration(seconds: 20));
    } catch (_) {}
    _silentPending = false;
    if (user != null) {
      _user = user;
      _remember(user);
    }
    notifyListeners();
  }

  void _remember(GoogleSignInAccount user) {
    account = Account(user.id, user.email);
    unawaited(_prefs.setString(_idKey, user.id));
    unawaited(_prefs.setString(_emailKey, user.email));
  }

  Future<void> signIn() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final google = GoogleSignIn.instance;
      if (!google.supportsAuthenticate()) {
        error = 'Google sign-in is not available on this platform. '
            'Use the Android app.';
      } else {
        final user = await google.authenticate(scopeHint: _scopes);
        // Ask for Drive access now, while the person is looking.
        await user.authorizationClient.authorizeScopes(_scopes);
        _user = user;
        _remember(user);
      }
    } on GoogleSignInException catch (e) {
      error = e.code == GoogleSignInExceptionCode.canceled
          ? 'Sign-in was cancelled or blocked. If this keeps happening, '
                'check the Web client ID and the SHA-1 in the setup steps.'
          : (e.description ?? e.code.name);
    } catch (e) {
      error = '$e';
    }
    busy = false;
    notifyListeners();
  }

  /// A fresh access token for Drive, or null when not connected.
  Future<String?> accessToken() async {
    final user = _user;
    if (user == null && !_viaClient) return null;
    try {
      // Silent only: a background sync must never open a consent screen.
      final client =
          user?.authorizationClient ?? GoogleSignIn.instance.authorizationClient;
      final auth = await client.authorizationForScopes(_scopes);
      if (auth == null && user == null) {
        // Access was withdrawn. Show the Reconnect option in Settings.
        _viaClient = false;
        notifyListeners();
      }
      return auth?.accessToken;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    _user = null;
    _viaClient = false;
    account = null;
    await _prefs.remove(_idKey);
    await _prefs.remove(_emailKey);
    notifyListeners();
  }
}
