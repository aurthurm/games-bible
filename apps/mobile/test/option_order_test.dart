import 'dart:io';

import 'package:bible_games/features/gameplay/domain/option_order.dart';
import 'package:bible_games/features/gameplay/domain/who_said_it.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the same seed gives the same order and keeps every option', () {
    const options = ['David', 'Moses', 'Paul', 'Peter'];
    final first = shuffledOptions(options, 7);
    expect(shuffledOptions(options, 7), first);
    expect([...first]..sort(), [...options]..sort());
    expect(options, ['David', 'Moses', 'Paul', 'Peter']);
  });

  test('stored answer-first options are not shown answer-first every time', () {
    final pack = WhoSaidPack.fromJsonString(File('assets/packs/who_said_it_v1.json').readAsStringSync());
    final items = pack.items.where((item) => !item.withdrawn).toList();
    final first = [
      for (var index = 0; index < items.length; index++)
        shuffledOptions(items[index].options, 100 + index).first == items[index].answer,
    ];
    expect(first.where((value) => value).length, lessThan(items.length));
  });
}
