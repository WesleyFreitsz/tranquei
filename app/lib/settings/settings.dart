enum ReminderMode { off, time, place }

typedef HomePlace = ({double latitude, double longitude});

class Settings {
  const Settings({
    this.photoDays = 3,
    this.reminder = ReminderMode.off,
    this.home,
  });

  final int photoDays;
  final ReminderMode reminder;
  final HomePlace? home;
}
