import 'package:flutter_test/flutter_test.dart';

int seekTargetMs({
  required int positionMs,
  required double movePan,
  required double width,
  required int totalMs,
}) {
  if (totalMs <= 0 || width <= 0) return 0;
  return (positionMs + (movePan / width) * totalMs)
      .clamp(0, totalMs.toDouble())
      .toInt();
}

void main() {
  const total = 600000;

  test('横向滑动按屏宽比例换算,不再一划到底', () {
    final ms = seekTargetMs(
      positionMs: 60000,
      movePan: 100,
      width: 400,
      totalMs: total,
    );
    expect(ms, 60000 + 150000);
  });

  test('宽度为 1.0 的旧行为会导致跳到片尾', () {
    final ms = seekTargetMs(
      positionMs: 60000,
      movePan: 10,
      width: 1,
      totalMs: total,
    );
    expect(ms, total);
  });

  test('向左滑动回退且钳制到 0', () {
    final ms = seekTargetMs(
      positionMs: 10000,
      movePan: -400,
      width: 400,
      totalMs: total,
    );
    expect(ms, 0);
  });

  test('向右滑动钳制到片尾', () {
    final ms = seekTargetMs(
      positionMs: 500000,
      movePan: 400,
      width: 400,
      totalMs: total,
    );
    expect(ms, total);
  });

  test('宽度为 0 时不产生除零结果', () {
    expect(
      seekTargetMs(positionMs: 1000, movePan: 50, width: 0, totalMs: total),
      0,
    );
  });
}
