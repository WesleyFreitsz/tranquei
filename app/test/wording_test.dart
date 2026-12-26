import 'package:flutter_test/flutter_test.dart';
import 'package:tranquei/shared/wording.dart';

void main() {
  test('dias da semana em texto', () {
    expect(describeWeekdays({}), 'qualquer dia');
    expect(describeWeekdays({5, 1, 2, 3, 4}), 'segunda a sexta');
    expect(describeWeekdays({6, 7}), 'sábado e domingo');
    expect(describeWeekdays({1, 3, 5}), 'segunda, quarta e sexta');
  });
}
