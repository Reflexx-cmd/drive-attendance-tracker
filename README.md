# Drive Attendance

An Android app that tracks your college attendance. You enter your own subjects and timetable, mark every class, and the app shows how many classes you can still miss and stay above your target. It works for any college and any schedule. No subjects or holidays are built in.

Your data is saved on the phone first, then backed up to your own Google Drive, in a hidden app folder that only this app can open. There is no server and no database to run.

## Features

- **Today**: overall percent, and each class of the chosen day. Mark Present, Absent or Cancelled. Older days are one tap away, with a Back to today button.
- **Pending**: classes that already ended and were never marked. Choose a mark for each class, then tap Confirm under the day. A list shows what will be saved, and nothing is saved until you confirm.
- **Subjects**: percent, target, and one line of advice for each subject, at-risk first. Open one for its history.
- **Timetable**: a day list and a week grid, with colors per session type.
- **Saturday and Sunday**: each can be on or off, with a Count from date and special dates that follow another weekday.
- **Backup and sync**: works offline. Changes upload to Google Drive later, and several phones can share one account.
- **Light and dark theme**, with a smooth fade when you switch.
- Times show in AM and PM.

## Installing the app

1. Download the latest `app-release.apk` from the **Releases** page of this repository.
2. Open the file on your Android phone. If Android asks, allow installing apps from this source.
3. Open the app and tap **Continue with Google**.

Sign-in only works if the owner of the app has added your Google account as a test user, or has published the app. If you see "Access blocked", ask the owner to add your account. The app asks for one permission only: its own hidden folder in your Google Drive.

## How the backup works

```
mark class  ->  saved on the phone at once  ->  screen updates
                         |
                  5 seconds later
                         v
        Google Drive hidden folder (attendance.json)
```

- Every record has a change time. When two phones differ, the newer change wins, record by record. Settings merge field by field.
- If another phone writes to the backup while this phone uploads, the upload is refused and the app downloads, merges and uploads again.
- Deleted records stay as small markers for 180 days, so a delete reaches every phone.
- The app syncs when it opens, 5 seconds after a change, when it returns to the foreground, when it goes to the background with unsaved changes, every 3 minutes while open, and when you tap the pill at the top.
- With no internet nothing is lost. Changes wait on the phone and upload later.
- The file is about 50 to 120 KB per year of use.
- Signing out removes the data from the phone. It comes back from Drive when you sign in again. The app will not sign out while changes are not backed up.

## How the app works

Five tabs. Everything is yours to set up: subjects, sessions, targets and holidays.

- **Today**: overall percent, then each class of the chosen day. Tap Present, Absent or Cancelled. It saves at once. Tap again to clear. Whole-day actions offer Undo. The day menu cancels the day. Mark all present and Extra class are buttons under the date.
- **Pending**: classes that ended and were never marked. A class of today appears only after its end time. Pending is not counted as absent. Marks are staged first, then saved for one day at a time with Confirm.
- **Subjects**: percent, target mark and one line of advice for each subject, at-risk first. Tap one for history, extra classes, edit and delete.
- **Timetable**: Day view for one day, Week view for the whole grid. The short name to full name table is here, and full names appear nowhere else. Archived subjects sit at the bottom. The subject form warns when two subjects share a time.
- **Settings**: counting start date, default target, holidays and excluded days, Saturday and Sunday, backup status, appearance, guide, about, sign out.
- **Top right**: backup status (tap to sync) and the light and dark button.

Changing the counting start date keeps older records. It only changes which days appear in Pending. Switching Saturday or Sunday on sets its Count from date to today, so old weekends do not fill the Pending list.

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

## License

MIT. See the `LICENSE` file.

## Author

[Reflexx-cmd](https://github.com/Reflexx-cmd/)
