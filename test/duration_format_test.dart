import 'package:flutter_test/flutter_test.dart';
import 'package:u2flutter_player/controller_widget.dart';

void main() {
  test('不足一小时时长使用 mm:ss', () {
    expect(durationStr(0), '00:00');
    expect(durationStr(65000), '01:05');
    expect(durationStr(3599000), '59:59');
  });

  test('超过一小时自动使用 h:mm:ss', () {
    expect(durationStr(3600000), '1:00:00');
    expect(durationStr(7200000), '2:00:00');
  });

  test('hours 强制小时位,用于和总时长对齐', () {
    expect(durationStr(0, hours: true), '0:00:00');
    expect(durationStr(65000, hours: true), '0:01:05');
    expect(durationStr(3600000, hours: true), '1:00:00');
  });

  test('总时长超过一小时时,任意位置的文本长度保持不变', () {
    const total = 7200000;
    final lengths = <int>{};
    for (var ms = 0; ms <= total; ms += 37000) {
      final text =
          '${durationStr(ms, hours: true)}/${durationStr(total, hours: true)}';
      lengths.add(text.length);
    }
    expect(lengths, {15});
  });

  test('总时长不足一小时时,任意位置的文本长度保持不变', () {
    const total = 1800000;
    final lengths = <int>{};
    for (var ms = 0; ms <= total; ms += 7000) {
      final text =
          '${durationStr(ms, hours: true)}/${durationStr(total, hours: true)}';
      lengths.add(text.length);
    }
    expect(lengths, {15});
  });

  test('不强制小时位时跨过一小时会改变长度(需要调用方规避)', () {
    expect(durationStr(3599000).length, 5);
    expect(durationStr(3600000).length, 7);
  });
}
