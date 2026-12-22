import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_companion.dart';

void main() {
  test('pick never repeats the excluded item when others exist', () {
    final rnd = Random(1);
    var last = DhikrCompanion.pick(random: rnd);
    for (var i = 0; i < 200; i++) {
      final n = DhikrCompanion.pick(random: rnd, exclude: last);
      expect(n.sameAs(last), isFalse);
      last = n;
    }
  });

  test('pick respects onlyKeys', () {
    final rnd = Random(2);
    for (var i = 0; i < 50; i++) {
      expect(
        DhikrCompanion.pick(random: rnd, onlyKeys: {'rizq'}).type.key,
        'rizq',
      );
    }
  });

  test('single-item pool still returns it', () {
    final type = SpokenType(
      key: 'x',
      title: 'x',
      subtitle: '',
      slots: const [0],
      variants: const [SpokenVariant('a')],
    );
    final it = DhikrCompanion.pick(
      random: Random(3),
      types: [type],
      exclude: DhikrItem(type, type.variants.first),
    );
    expect(it.text, 'a');
  });

  test('empty pool throws', () {
    expect(
      () => DhikrCompanion.pick(random: Random(), onlyKeys: {'nope'}),
      throwsStateError,
    );
  });

  test('assetFor only when the sound is available', () {
    final type = kSpokenTypes.first;
    final item = DhikrItem(type, type.variants.first);
    expect(DhikrCompanion.assetFor(item), isNull);
    expect(
      DhikrCompanion.assetFor(item, available: {item.variant.sound!}),
      'assets/sound/${item.variant.sound}.mp3',
    );
  });
}
