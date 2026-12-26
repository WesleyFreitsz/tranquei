import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'photo_retention.dart';

class PhotoStore {
  const PhotoStore(this._folder);

  final Directory _folder;

  static Future<PhotoStore> open() async {
    final support = await getApplicationSupportDirectory();
    return PhotoStore(
      await Directory(p.join(support.path, 'fotos')).create(recursive: true),
    );
  }

  File file(String name) => File(p.join(_folder.path, name));

  Future<String> keep(File shot, DateTime takenAt) async {
    final name = photoName(takenAt);
    await shot.copy(file(name).path);
    await shot.delete();
    return name;
  }

  Future<Set<String>> names() async => {
    await for (final entry in _folder.list()) p.basename(entry.path),
  };

  Future<void> sweep({required DateTime now, required int keepDays}) async {
    final expired = expiredPhotos(await names(), now: now, keepDays: keepDays);
    for (final name in expired) {
      try {
        await file(name).delete();
      } on PathNotFoundException {
        continue;
      }
    }
  }
}
