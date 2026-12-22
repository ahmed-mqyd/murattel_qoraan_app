import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/playback_queue.dart';

List<int?> run(PlaybackQueue q, int n) =>
    List.generate(n, (_) => q.onCompleted());

void main() {
  test('none plays each once then stops', () {
    final q = PlaybackQueue(length: 3, scope: RepeatScope.none);
    expect(run(q, 3), [1, 2, null]);
  });

  test('all wraps around', () {
    final q = PlaybackQueue(length: 3, scope: RepeatScope.all);
    expect(run(q, 4), [1, 2, 0, 1]);
  });

  test('each surah three times then the next', () {
    final q = PlaybackQueue(length: 2, scope: RepeatScope.none, timesEach: 3);
    expect(run(q, 6), [0, 0, 1, 1, 1, null]);
  });

  test('current repeats N times then stops', () {
    final q = PlaybackQueue(
      length: 3,
      start: 1,
      scope: RepeatScope.current,
      timesEach: 3,
    );
    expect(run(q, 3), [1, 1, null]);
  });

  test('current infinite never stops', () {
    final q = PlaybackQueue(
      length: 2,
      scope: RepeatScope.current,
      timesEach: PlaybackQueue.infinite,
    );
    expect(run(q, 50).every((i) => i == 0), isTrue);
  });

  test('next and previous wrap and reset the counter', () {
    final q = PlaybackQueue(length: 3, timesEach: 3);
    q.onCompleted();
    expect(q.playCount, 2);
    expect(q.next(), 1);
    expect(q.playCount, 1);
    expect(q.previous(), 0);
    expect(q.previous(), 2);
  });

  test('shuffle starts at chosen item and visits all once', () {
    final q = PlaybackQueue(
      length: 10,
      start: 4,
      scope: RepeatScope.none,
      shuffle: true,
      random: Random(1),
    );
    final seen = <int>[q.current];
    int? n;
    while ((n = q.onCompleted()) != null) {
      seen.add(n!);
    }
    expect(seen.first, 4);
    expect(seen.toSet().length, 10);
    expect(seen.length, 10);
  });

  test('toggling shuffle keeps the current item', () {
    final q = PlaybackQueue(length: 8, start: 5, random: Random(2));
    q.shuffle = true;
    expect(q.current, 5);
    q.shuffle = false;
    expect(q.current, 5);
  });

  test('empty list stops', () {
    expect(PlaybackQueue(length: 0).onCompleted(), isNull);
  });
}
