class GuideTopic {
  const GuideTopic(this.title, this.summary, this.steps);
  final String title, summary;
  final List<String> steps;
}

/// Offline help. Written for any college and any timetable.
const guideTopics = <GuideTopic>[
  GuideTopic('Backup', 'Your data is saved on the phone and in your Google Drive.', [
    'Every change is saved on the phone at once. The app works without internet.',
    'A few seconds later the app copies your data to a hidden folder in your own Google Drive. Only this app can open it.',
    'The pill at the top shows the state: LOCAL, SYNCING, OFFLINE, or the time of the last backup. Tap it to back up right now.',
    'Sign in with the same Google account on another phone to see the same data.',
    'Do not sign out while the icon shows a pending backup. Unsaved changes would be lost.',
  ]),
  GuideTopic('Start here', 'Set up once, then mark each day.', [
    'Open Subjects and tap Add subject.',
    'Give it a name, a target percent and one session for every class it has in a week.',
    'A session is a day, a start and end time and a type. A lab can count as 2 classes.',
    'Open Settings to choose the date counting starts from and your default target.',
  ]),
  GuideTopic('Mark attendance', 'Present, Absent or Cancelled.', [
    'Open Today. Each class of the day is listed with its time in AM or PM.',
    'Tap Present, Absent or Cancelled. It saves at once and counts at once.',
    'Tap the chosen button again to clear the mark.',
    'Whole-day actions, like cancelling a day, offer Undo for a few seconds.',
    'The menu next to the date cancels the whole day. Mark all present is the button below the date.',
    'Use the arrows or tap the date to open an older day. Tap Back to today to come back.',
  ]),
  GuideTopic('Pending classes', 'Catch up on days you forgot.', [
    'Pending lists classes that already ended and were never marked, newest day first. A class of today appears here only after its end time.',
    'A pending class is not counted as absent. It is left out until you mark it.',
    'Tap Present, Absent or Cancelled on each class. Nothing is saved yet and the class stays on the list.',
    'All present and Mark whole day cancelled fill in the whole day the same way. You can still change any class.',
    'When the day looks right, tap Confirm under it. A list shows every class with its mark.',
    'Tap Confirm in the list to save the whole day at once. Undo is offered for a few seconds. Tap Cancel to go back and change something.',
  ]),
  GuideTopic('Saturday and Sunday', 'Weekend classes and when they start counting.', [
    'Open Settings, then Saturday or Sunday, and switch Classes on.',
    'Switching a day on sets Count from to today. Older weekends do not fill your Pending list.',
    'Change Count from to an earlier date if those weekends really had classes. They then appear in Pending.',
    'Switching a day off hides its classes. Marks you already saved stay and still count.',
    'Special dates let one Saturday or Sunday run as another weekday.',
  ]),
  GuideTopic('How the numbers work', 'What each percent means.', [
    'Percent is present classes divided by present plus absent classes.',
    'A session that counts as 2 adds 2 to both totals.',
    'Cancelled and pending classes are left out.',
    'Can miss shows how many more classes you can skip and stay at your target.',
    'Attend next shows how many classes in a row you need to get back to target.',
    'The line on each bar is your target.',
  ]),
  GuideTopic('Extra classes and old totals', 'Things outside the timetable.', [
    'On Today, open the day menu and choose Add extra class.',
    'On a subject, tap Add classes to add a count for any date. Use this for totals from before you started.',
    'Both appear in the subject history. Delete a record there if you made a mistake.',
  ]),
  GuideTopic('Holidays and excluded days', 'Hide days that should not count.', [
    'Open Settings, then Holidays and excluded days.',
    'Add a date range and a reason. Classes on those days are hidden from Today and Pending.',
    'Marks you already saved on those days stay and still count.',
  ]),
  GuideTopic('Timetable tips', 'Names, clashes and the grid.', [
    'When two subjects share a time, the subject form shows a warning. You can still save.',
    'Renaming a subject also renames it in its old records.',
    'In the Timetable grid, tap any cell to edit that subject.',
  ]),
  GuideTopic('Appearance', 'Light, dark or follow the phone.', [
    'Tap the sun or moon at the top to switch at once.',
    'Open Settings, then Appearance, to choose System, Light or Dark.',
    'The choice is saved on this phone only.',
  ]),
  GuideTopic('Archive or delete', 'End of semester clean up.', [
    'Archive a subject to hide it but keep its history. Restore it from the bottom of Timetable.',
    'Delete a subject to remove it and all its records for good.',
  ]),
];
