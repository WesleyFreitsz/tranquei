import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'departure/photo_store.dart';
import 'departure/reminder_service.dart';
import 'shared/app_state.dart';
import 'shared/store.dart';

const _photoSweep = 'apagar-fotos-vencidas';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const TranqueiApp(boot: _boot));
}

Future<AppState> _boot() async {
  final state = AppState(
    await Store.open(),
    await PhotoStore.open(),
    ReminderService(),
  );
  await state.load();
  if (Platform.isAndroid) unawaited(_sweepPhotosTwiceADay());
  return state;
}

Future<void> _sweepPhotosTwiceADay() async {
  await Workmanager().initialize(sweepPhotosInBackground);
  await Workmanager().registerPeriodicTask(
    _photoSweep,
    _photoSweep,
    frequency: const Duration(hours: 12),
  );
}

@pragma('vm:entry-point')
void sweepPhotosInBackground() {
  Workmanager().executeTask((_, _) async {
    DartPluginRegistrant.ensureInitialized();
    final settings = await (await Store.open()).settings();
    final photos = await PhotoStore.open();
    await photos.sweep(now: DateTime.now(), keepDays: settings.photoDays);
    return true;
  });
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final (font, file) in [
    ('Sansita', 'Sansita-OFL'),
    ('Atkinson Hyperlegible', 'AtkinsonHyperlegible-OFL'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      font,
    ], await rootBundle.loadString('assets/fonts/$file.txt'));
  }
}
