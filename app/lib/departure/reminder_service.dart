import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:timezone/timezone.dart' as tz;

import '../settings/settings.dart';
import '../shared/store.dart';
import '../shared/wording.dart';
import 'departure_reminder.dart';

const _homeFence = 'casa';
const _homeRadius = 120.0;
const _exitNotification = 1;
const _firstTimedNotification = 100;

const _details = NotificationDetails(
  android: AndroidNotificationDetails(
    'saida',
    'Lembrete de saída',
    channelDescription: 'Avisa quando você sai sem conferir a casa.',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
  ),
  iOS: DarwinNotificationDetails(),
);

class ReminderProblem implements Exception {
  const ReminderProblem(this.message);

  final String message;

  @override
  String toString() => message;
}

class ReminderService {
  final _notifications = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _start();

  Future<void> _start() async {
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
    );
  }

  Future<void> askToNotify() async {
    await _ready;
    final allowed = Platform.isAndroid
        ? await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission()
        : await _notifications
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true);
    if (allowed != true) {
      throw const ReminderProblem(
        'O celular não deixou o Tranquei avisar. Libere as notificações nos ajustes do aparelho.',
      );
    }
  }

  Future<HomePlace> askWhereHomeIs() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ReminderProblem(
        'A localização do aparelho está desligada. Ligue e tente de novo.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.always) {
      throw const ReminderProblem(
        'Para avisar com o app fechado, a localização precisa ficar em "Permitir o tempo todo", nos ajustes do aparelho.',
      );
    }
    final here = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 30),
      ),
    );
    return (latitude: here.latitude, longitude: here.longitude);
  }

  Future<void> watchHome(HomePlace home, {bool onlyIfMissing = false}) async {
    final fences = NativeGeofenceManager.instance;
    await fences.initialize();
    if (onlyIfMissing) {
      final watching = await fences.getRegisteredGeofenceIds();
      if (watching.contains(_homeFence)) return;
    }
    await fences.createGeofence(
      Geofence(
        id: _homeFence,
        location: Location(latitude: home.latitude, longitude: home.longitude),
        radiusMeters: _homeRadius,
        triggers: const {GeofenceEvent.exit},
        iosSettings: const IosGeofenceSettings(),
        androidSettings: const AndroidGeofenceSettings(initialTriggers: {}),
      ),
      onHomeExit,
    );
  }

  Future<void> stopWatchingHome() async {
    await NativeGeofenceManager.instance.initialize();
    await NativeGeofenceManager.instance.removeAllGeofences();
  }

  Future<void> schedule(List<TimedReminder> reminders) async {
    await _ready;
    await _notifications.cancelAllPendingNotifications();
    for (final (index, reminder) in reminders.indexed) {
      await _notifications.zonedSchedule(
        id: _firstTimedNotification + index,
        title: 'Já vai sair?',
        body:
            'Confere a lista ${reminder.checklist.name} antes. Leva uns 20 segundos.',
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> warnAboutExit(List<String> missing) async {
    await _ready;
    await _notifications.show(
      id: _exitNotification,
      title: 'Você saiu sem conferir',
      body: 'Faltou: ${joinNames(missing)}.',
      notificationDetails: _details,
    );
  }
}

@pragma('vm:entry-point')
Future<void> onHomeExit(GeofenceCallbackParams params) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final exitAt = params.triggeredAt?.toLocal() ?? DateTime.now();
  final store = await Store.open();
  final missing = missingOnExit(
    exitAt: exitAt,
    previousExit: await store.lastExit(),
    checklists: await store.checklists(),
    last: await store.lastDeparture(),
  );
  await store.saveLastExit(exitAt);
  if (missing.isEmpty) return;
  await ReminderService().warnAboutExit(missing);
}
