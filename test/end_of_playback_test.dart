import 'package:flutter_test/flutter_test.dart';

bool shouldPauseAtEnd({
  required bool isPlaying,
  required int positionMs,
  required int durationMs,
}) {
  return isPlaying && durationMs > 0 && positionMs >= durationMs;
}

bool shouldRestartOnPlay({
  required int positionMs,
  required int durationMs,
}) {
  return durationMs > 0 && positionMs >= durationMs;
}

void main() {
  test('播放到片尾时暂停,不自动回到开头', () {
    expect(
      shouldPauseAtEnd(isPlaying: true, positionMs: 600000, durationMs: 600000),
      isTrue,
    );
  });

  test('未到片尾不应暂停', () {
    expect(
      shouldPauseAtEnd(isPlaying: true, positionMs: 1000, durationMs: 600000),
      isFalse,
    );
  });

  test('片尾点播放应从头开始', () {
    expect(
      shouldRestartOnPlay(positionMs: 600000, durationMs: 600000),
      isTrue,
    );
  });

  test('中途暂停点播放不应重置进度', () {
    expect(
      shouldRestartOnPlay(positionMs: 300000, durationMs: 600000),
      isFalse,
    );
  });

  test('时长为 0 时不做片尾判断', () {
    expect(shouldPauseAtEnd(isPlaying: true, positionMs: 0, durationMs: 0),
        isFalse);
    expect(shouldRestartOnPlay(positionMs: 0, durationMs: 0), isFalse);
  });
}
