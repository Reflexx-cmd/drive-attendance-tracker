/// Google sign-in settings. See README, "Google Cloud setup".
///
/// Paste the Client ID of the **Web application** OAuth client here.
/// Android needs it even though this is an Android app.
const googleServerClientId = '885585973254-jveap8i2kdr8rgl0j6hgp995ku3fgu0i.apps.googleusercontent.com';

/// Only for iOS: Client ID of the iOS OAuth client. Leave empty on Android.
const googleIosClientId = '';

bool get googleConfigured => !googleServerClientId.startsWith('PASTE');
