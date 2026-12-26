import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../checklist/checklist.dart';
import '../checklist/default_checklists.dart';
import '../departure/departure.dart';
import '../settings/settings.dart';

class Store {
  Store._(this._db);

  final Database _db;

  static Future<Store> open({
    DatabaseFactory? factory,
    String path = 'tranquei.db',
  }) async => Store._(
    await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: _create),
    ),
  );

  static Future<void> _create(Database db, int version) async {
    await db.execute(
      'CREATE TABLE checklist (id INTEGER PRIMARY KEY, body TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE departure (id INTEGER PRIMARY KEY CHECK (id = 1), body TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE setting (name TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    for (final checklist in defaultChecklists) {
      await db.insert('checklist', {
        'id': checklist.id,
        'body': jsonEncode(checklist),
      });
    }
  }

  Future<List<Checklist>> checklists() async => [
    for (final row in await _db.query('checklist', orderBy: 'id'))
      Checklist.fromJson(_decode(row['body'])),
  ];

  Future<void> saveChecklist(Checklist checklist) => _put('checklist', {
    'id': checklist.id,
    'body': jsonEncode(checklist),
  });

  Future<void> deleteChecklist(int id) =>
      _db.delete('checklist', where: 'id = ?', whereArgs: [id]);

  Future<Departure?> lastDeparture() async {
    final rows = await _db.query('departure');
    return rows.isEmpty
        ? null
        : Departure.fromJson(_decode(rows.single['body']));
  }

  Future<void> saveDeparture(Departure departure) =>
      _put('departure', {'id': 1, 'body': jsonEncode(departure)});

  Future<Settings> settings() async {
    final values = {
      for (final row in await _db.query('setting'))
        row['name']! as String: jsonDecode(row['value']! as String) as Object?,
    };
    final home = values['home'] as List<Object?>?;
    return Settings(
      photoDays: values['photoDays'] as int? ?? const Settings().photoDays,
      reminder: ReminderMode.values.byName(
        values['reminder'] as String? ?? const Settings().reminder.name,
      ),
      home: home == null
          ? null
          : (latitude: home[0]! as double, longitude: home[1]! as double),
    );
  }

  Future<void> saveSettings(Settings settings) async {
    final home = settings.home;
    await _set('photoDays', settings.photoDays);
    await _set('reminder', settings.reminder.name);
    await _set(
      'home',
      home == null ? null : [home.latitude, home.longitude],
    );
  }

  Future<DateTime?> lastExit() async {
    final rows = await _db.query(
      'setting',
      where: 'name = ?',
      whereArgs: ['lastExit'],
    );
    return rows.isEmpty
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            jsonDecode(rows.single['value']! as String) as int,
          );
  }

  Future<void> saveLastExit(DateTime at) =>
      _set('lastExit', at.millisecondsSinceEpoch);

  Future<void> close() => _db.close();

  Future<void> _set(String name, Object? value) =>
      _put('setting', {'name': name, 'value': jsonEncode(value)});

  Future<void> _put(String table, Map<String, Object?> row) =>
      _db.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);

  static Map<String, Object?> _decode(Object? body) =>
      jsonDecode(body! as String) as Map<String, Object?>;
}
