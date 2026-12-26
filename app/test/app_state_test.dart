import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tranquei/checklist/default_checklists.dart';
import 'package:tranquei/departure/departure.dart';
import 'package:tranquei/departure/photo_retention.dart';
import 'package:tranquei/settings/settings.dart';
import 'package:tranquei/shared/store.dart';

import 'fakes.dart';
import 'fixtures.dart';

void main() {
  test('o banco guarda listas, ajustes e só a última saída', () async {
    sqfliteFfiInit();
    final store = await Store.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(store.close);
    expect(
      (await store.checklists()).map((list) => list.name),
      defaultChecklists.map((list) => list.name),
    );
    await store.saveChecklist(work);
    await store.deleteChecklist(3);
    expect((await store.checklists()).first.toJson(), work.toJson());
    expect(await store.checklists(), hasLength(2));

    expect((await store.settings()).photoDays, 3);
    await store.saveSettings(
      const Settings(
        photoDays: 7,
        reminder: ReminderMode.place,
        home: (latitude: -23.0, longitude: -51.5),
      ),
    );
    final settings = await store.settings();
    expect(settings.photoDays, 7);
    expect(settings.reminder, ReminderMode.place);
    expect(settings.home, (latitude: -23.0, longitude: -51.5));

    expect(await store.lastDeparture(), isNull);
    await store.saveDeparture(Departure.start(work, monday(8)));
    final last = Departure.start(market, monday(9)).skip(0, monday(9, 1));
    await store.saveDeparture(last);
    expect((await store.lastDeparture())!.toJson(), last.toJson());

    await store.saveLastExit(monday(9, 5));
    expect(await store.lastExit(), monday(9, 5));
  });

  test('foto vencida some do aparelho ao abrir o app', () async {
    final folder = await Directory.systemTemp.createTemp('fotos');
    addTearDown(() => folder.delete(recursive: true));
    final now = DateTime.now();
    final old = photoName(now.subtract(const Duration(days: 4)));
    final recent = photoName(now.subtract(const Duration(hours: 2)));
    for (final name in [old, recent]) {
      await File('${folder.path}/$name').writeAsString('foto');
    }
    final state = await fakeState(FakeStore([work]), photos: folder);
    expect(state.photos, {recent});
    await state.keepPhotosFor(1);
    expect(state.photos, {recent});
    expect(File('${folder.path}/$old').existsSync(), isFalse);
  });

  test('gravação que falha não vira registro', () async {
    final store = FakeStore([market])..broken = true;
    final state = await fakeState(store);
    final saved = await state.saveDeparture(
      Departure.start(market, monday(8)).confirm(1, 0, monday(8, 1)),
    );
    expect(saved, isFalse);
    expect(state.lastDeparture, isNull);
    expect(state.problem, isNotNull);
  });

  test('sem permissão o lembrete continua desligado', () async {
    final reminders = FakeReminders()..allowed = false;
    final state = await fakeState(FakeStore([work]), reminders: reminders);
    expect(await state.remindBy(ReminderMode.place), isFalse);
    expect(state.settings.reminder, ReminderMode.off);
    expect(reminders.watched, isNull);
  });

  test('trocar para horário para de vigiar a casa', () async {
    final reminders = FakeReminders();
    final state = await fakeState(FakeStore([work]), reminders: reminders);
    await state.remindBy(ReminderMode.place);
    expect(reminders.watched, isNotNull);
    expect(reminders.scheduled, isEmpty);
    await state.remindBy(ReminderMode.time);
    expect(reminders.watched, isNull);
    expect(state.settings.home, isNull);
    expect(reminders.scheduled, isNotEmpty);
  });
}
