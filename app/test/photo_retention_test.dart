import 'package:flutter_test/flutter_test.dart';
import 'package:tranquei/departure/photo_retention.dart';

import 'fixtures.dart';

void main() {
  final now = monday(8);

  test('apaga a foto que completou o prazo e mantém a mais nova', () {
    final old = photoName(now.subtract(const Duration(days: 3)));
    final recent = photoName(
      now.subtract(const Duration(days: 2, hours: 23, minutes: 59)),
    );
    expect(expiredPhotos([old, recent], now: now, keepDays: 3), [old]);
  });

  test('mudar o prazo muda o que sai', () {
    final photo = photoName(now.subtract(const Duration(days: 2)));
    expect(expiredPhotos([photo], now: now, keepDays: 1), [photo]);
    expect(expiredPhotos([photo], now: now, keepDays: 7), isEmpty);
  });

  test('arquivo sem data reconhecível não fica para sempre', () {
    expect(expiredPhotos(['rascunho.jpg'], now: now, keepDays: 7), [
      'rascunho.jpg',
    ]);
  });
}
