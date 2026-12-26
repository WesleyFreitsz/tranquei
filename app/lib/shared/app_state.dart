import 'dart:io';

import 'package:flutter/foundation.dart';

import '../checklist/checklist.dart';
import '../departure/departure.dart';
import '../departure/departure_reminder.dart';
import '../departure/photo_store.dart';
import '../departure/reminder_service.dart';
import '../settings/settings.dart';
import 'store.dart';

class AppState extends ChangeNotifier {
  AppState(this._store, this._photos, this._reminders);

  final Store _store;
  final PhotoStore _photos;
  final ReminderService _reminders;

  List<Checklist> checklists = const [];
  Departure? lastDeparture;
  DateTime? lastExit;
  Settings settings = const Settings();
  Set<String> photos = const {};
  String? problem;

  Future<void> load() async {
    checklists = await _store.checklists();
    settings = await _store.settings();
    await refresh();
  }

  Future<void> refresh() async {
    final read = await _guard('Não deu para ler os registros.', () async {
      await _sweepPhotos();
      lastDeparture = await _store.lastDeparture();
      lastExit = await _store.lastExit();
    });
    if (read) await _refreshReminders();
  }

  File photoFile(String name) => _photos.file(name);

  Future<bool> saveDeparture(Departure departure) async {
    final saved = await _guard(
      'Não deu para gravar. Confira este item de novo.',
      () => _store.saveDeparture(departure),
    );
    if (!saved) return false;
    lastDeparture = departure;
    if (departure.finishedAt != null) await _refreshReminders();
    return true;
  }

  Future<String?> keepPhoto(File shot) async {
    String? name;
    await _guard('Não deu para guardar a foto.', () async {
      name = await _photos.keep(shot, DateTime.now());
      photos = await _photos.names();
    });
    return name;
  }

  Future<bool> saveChecklist(Checklist checklist) =>
      _changeChecklists(() => _store.saveChecklist(checklist));

  Future<bool> deleteChecklist(int id) =>
      _changeChecklists(() => _store.deleteChecklist(id));

  Future<bool> keepPhotosFor(int days) =>
      _guard('Não deu para mudar o prazo das fotos.', () async {
        await _saveSettings(
          Settings(
            photoDays: days,
            reminder: settings.reminder,
            home: settings.home,
          ),
        );
        await _sweepPhotos();
      });

  Future<bool> remindBy(ReminderMode mode) =>
      _guard('Não deu para mudar o lembrete.', () async {
        if (mode != ReminderMode.off) await _reminders.askToNotify();
        final home = mode == ReminderMode.place
            ? await _reminders.askWhereHomeIs()
            : null;
        if (home == null) {
          await _reminders.stopWatchingHome();
        } else {
          await _reminders.watchHome(home);
        }
        await _saveSettings(
          Settings(
            photoDays: settings.photoDays,
            reminder: mode,
            home: home,
          ),
        );
        await _scheduleByTime();
      });

  void report(String? message) {
    problem = message;
    notifyListeners();
  }

  Future<bool> _changeChecklists(Future<void> Function() change) async {
    final changed = await _guard('Não deu para gravar a lista.', () async {
      await change();
      checklists = await _store.checklists();
    });
    if (changed) await _refreshReminders();
    return changed;
  }

  Future<void> _refreshReminders() =>
      _guard('Não deu para atualizar o lembrete de saída.', () async {
        await _scheduleByTime();
        final home = settings.home;
        if (home != null) {
          await _reminders.watchHome(home, onlyIfMissing: true);
        }
      });

  Future<void> _scheduleByTime() => _reminders.schedule(
    settings.reminder == ReminderMode.time
        ? upcomingReminders(
            now: DateTime.now(),
            checklists: checklists,
            last: lastDeparture,
          )
        : const [],
  );

  Future<void> _sweepPhotos() async {
    await _photos.sweep(now: DateTime.now(), keepDays: settings.photoDays);
    photos = await _photos.names();
  }

  Future<void> _saveSettings(Settings next) async {
    await _store.saveSettings(next);
    settings = next;
  }

  Future<bool> _guard(String message, Future<void> Function() action) async {
    try {
      await action();
      problem = null;
      return true;
    } on ReminderProblem catch (error) {
      problem = error.message;
      return false;
    } on Exception catch (error, stack) {
      debugPrintStack(label: '$error', stackTrace: stack);
      problem = message;
      return false;
    } finally {
      notifyListeners();
    }
  }
}
