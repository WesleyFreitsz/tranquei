import 'dart:io';

import 'package:tranquei/checklist/checklist.dart';
import 'package:tranquei/departure/departure.dart';
import 'package:tranquei/departure/departure_reminder.dart';
import 'package:tranquei/departure/photo_store.dart';
import 'package:tranquei/departure/reminder_service.dart';
import 'package:tranquei/settings/settings.dart';
import 'package:tranquei/shared/app_state.dart';
import 'package:tranquei/shared/store.dart';

class FakeStore implements Store {
  FakeStore(this.lists, {this.departure});

  final List<Checklist> lists;
  Departure? departure;
  Settings saved = const Settings();
  bool broken = false;

  @override
  Future<List<Checklist>> checklists() async => [...lists];

  @override
  Future<void> saveChecklist(Checklist checklist) async => lists
    ..removeWhere((other) => other.id == checklist.id)
    ..add(checklist);

  @override
  Future<void> deleteChecklist(int id) async =>
      lists.removeWhere((checklist) => checklist.id == id);

  @override
  Future<Departure?> lastDeparture() async => departure;

  @override
  Future<void> saveDeparture(Departure departure) async {
    if (broken) throw const FileSystemException('disco cheio');
    this.departure = departure;
  }

  @override
  Future<Settings> settings() async => saved;

  @override
  Future<void> saveSettings(Settings settings) async => saved = settings;

  @override
  Future<DateTime?> lastExit() async => null;

  @override
  Future<void> saveLastExit(DateTime at) async {}

  @override
  Future<void> close() async {}
}

class FakeReminders implements ReminderService {
  List<TimedReminder> scheduled = const [];
  HomePlace? watched;
  bool allowed = true;

  @override
  Future<void> start() async {}

  @override
  Future<void> askToNotify() async {
    if (!allowed) throw const ReminderProblem('Sem permissão.');
  }

  @override
  Future<HomePlace> askWhereHomeIs() async =>
      (latitude: -23.31, longitude: -51.16);

  @override
  Future<void> watchHome(HomePlace home, {bool onlyIfMissing = false}) async =>
      watched = home;

  @override
  Future<void> stopWatchingHome() async => watched = null;

  @override
  Future<void> schedule(List<TimedReminder> reminders) async =>
      scheduled = reminders;

  @override
  Future<void> warnAboutExit(List<String> missing) async {}
}

Future<AppState> fakeState(
  FakeStore store, {
  FakeReminders? reminders,
  Directory? photos,
}) async {
  final folder = photos ?? await Directory.systemTemp.createTemp('fotos');
  final state = AppState(
    store,
    PhotoStore(folder),
    reminders ?? FakeReminders(),
  );
  await state.load();
  return state;
}
