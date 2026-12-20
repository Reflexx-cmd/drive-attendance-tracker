# Drive Attendance

Flutter attendance tracker for any college. No built-in subjects or holidays. Built for Android.

Data is saved on the phone first, then backed up to the user's own Google Drive (a hidden app folder only this app can open). There is no server and no database to run.

## Google Cloud setup (website only, no command line)

You do this once, as the app owner. Menu names in the console change now and then. Look for the closest match.

### 1. Create a project

1. Open **console.cloud.google.com** and sign in.
2. Click the project picker at the top, then **New project**. Name it, then **Create**. Select it.

### 2. Turn on the Drive API

1. Open the menu, **APIs & Services, Library**.
2. Search **Google Drive API**, open it, click **Enable**.

### 3. Set up the consent screen

1. Open **APIs & Services, OAuth consent screen** (also called **Google Auth Platform**). Click **Get started** if it asks.
2. **App information**: app name, your support email. **Audience**: choose **External**. Add your email as the contact. Finish.
3. Open **Data Access** (or **Scopes**), click **Add or remove scopes**.
4. Search `drive.appdata`. Tick **See, create, and delete its own configuration data in your Google Drive** (`https://www.googleapis.com/auth/drive.appdata`). Click **Update**, then **Save**.
5. Open **Audience**. While the status is **Testing**, only people on the **Test users** list can sign in (limit 100). Click **Add users** and add your own Google account and your friends' accounts.
6. To let anyone sign in, click **Publish app** on the same page. This scope is not a sensitive one, so Google should not ask for a review. The console shows what applies to your project.

### 4. Create the Web client (needed, even for Android)

1. Open **Clients** (or **Credentials, Create credentials, OAuth client ID**).
2. **Application type: Web application**. Name it `web`. No redirect URIs are needed. Click **Create**.
3. Copy the **Client ID**. It ends with `.apps.googleusercontent.com`.
4. Open `lib/config.dart` and paste it as `googleServerClientId`.

### 5. Create the Android client

1. Create another client. **Application type: Android**.
2. **Package name**: `com.example.drive_attendance_tracker`. It must match `applicationId` in `android/app/build.gradle.kts`. If you change one, change the other.
3. **SHA-1 certificate fingerprint**. Get it without the command line:
   1. Open the `android` folder of this project in **Android Studio**.
   2. Open the **Gradle** panel (right side), **app, Tasks, android, signingReport**. Double-click it.
   3. In the **Run** panel find `Variant: debug` and copy the `SHA1` line.
4. Paste it, click **Create**. You do not paste this client's ID anywhere.
5. When you make a release build, add a second Android client with the release key's SHA-1. If you publish on Google Play with Play App Signing, use the SHA-1 shown in Play Console under **Setup, App signing**.

Changes can take a few minutes to start working.

### 6. Run

1. Use a phone or emulator with **Google Play services**.
2. `flutter pub get`, then `flutter run`.
3. Tap **Continue with Google**. Allow the Drive access screen. You land in the app.

Without `googleServerClientId` the app shows a setup screen instead.

### Troubleshooting

- **Sign-in is cancelled at once**: the SHA-1, the package name or the Web client ID is wrong. Check steps 4 and 5. Wait a few minutes after any change.
- **Access blocked, app not verified**: your account is not in **Test users**. Add it, or publish the app.
- **Sync icon shows a cloud with a slash**: no internet, or the Drive permission ended. Open Settings, **Reconnect Google Drive**.
- **Drive API error 403**: the Google Drive API is not enabled in this project (step 2).

### iOS (optional)

1. Create a client with **Application type: iOS** and your bundle ID. Copy its Client ID into `googleIosClientId` in `lib/config.dart`.
2. In `ios/Runner/Info.plist` add `GIDClientID` (the iOS Client ID) and a URL scheme set to the **reversed** client ID.

## How the backup works

```
mark class  ->  saved on the phone at once  ->  screen updates
                         |
                  5 seconds later
                         v
        Google Drive hidden folder (attendance.json)
```

- Every record has a change time. When two phones differ, the newer change wins, record by record. Settings merge field by field.
- Deleted records stay as small markers for 180 days, so a delete reaches every phone.
- The app syncs when it opens, 5 seconds after a change, when it goes to the background, every 3 minutes while open, and when you tap the cloud icon.
- With no internet nothing is lost. Changes wait on the phone and upload later.
- The file is about 50 to 120 KB per year of use.
- Signing out removes the data from the phone. It comes back from Drive when you sign in again. The app will not sign out while changes are not backed up.

## How the app works

Five tabs. Everything is yours to set up: subjects, sessions, targets and holidays.

- **Today**: overall percent, then each class of the chosen day. Tap Present, Absent or Cancelled. It saves at once. Tap again to clear. Whole-day actions offer Undo. The day menu marks all unmarked classes present, cancels the day, or adds an extra class.
- **Pending**: classes never marked, including today's. Pending is not counted as absent.
- **Subjects**: percent, target mark and one line of advice for each subject, at-risk first. Tap one for history, extra classes, edit and delete.
- **Timetable**: Day view for one day, Week view for the whole grid. Session types have their own colors. The short name to full name table is here, and full names appear nowhere else. Archived subjects sit at the bottom.
- **Settings**: counting start date, default target, holidays and excluded days, Saturday and Sunday (each on or off by itself, with optional special dates that follow another weekday), backup status, guide, about, sign out.
- **Top right**: backup status (tap to sync) and the light/dark button.

Changing the counting start date keeps older records. It only changes which days appear in Pending.

## Math

For attended classes A, total classes T, target percent P:

- Percentage: `100*A/T`. No percentage until something is marked.
- Can miss: `max(0, floor(100*A/P) - T)`.
- Attend in a row: `max(0, ceil((P*T - 100*A)/(100 - P)))`.
- A 100% target cannot be recovered after an absence.

Cancelled classes are ignored.

## Code layout

```
lib/
  main.dart, app.dart, config.dart   start-up, theme, sign-in gate, Google client ID
  core/                              theme, date and message helpers
  data/                              models, repository (phone storage + sync),
                                     sync_doc (merge), drive_gateway, account
  features/                          auth, shell, today, pending, subjects, timetable, settings
  widgets/                           small shared widgets
test/                                schedule, merge and sync tests
```
