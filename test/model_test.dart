import 'package:flutter_test/flutter_test.dart';
import 'package:sundial/model.dart';

void main() {
  group('固定事件跨天分段', () {
    final sleep = FixedEvent(
      id: 's',
      title: '睡眠',
      start: 23 * 60 + 30,
      end: 7 * 60,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );

    test('每天都有深夜段与凌晨段', () {
      final segs = sleep.segmentsOn(DateTime(2026, 12, 5)); // 周六
      expect(segs, [
        [1410, 1440],
        [0, 420]
      ]);
    });

    test('次日凌晨段 00:00-07:00', () {
      final segs = sleep.segmentsOn(DateTime(2026, 12, 6));
      expect(segs, [
        [1410, 1440],
        [0, 420]
      ]);
    });

    test('不重复的日期没有段', () {
      final mon = FixedEvent(
          id: 'm', title: '课', start: 9 * 60, end: 10 * 60, weekdays: {1});
      expect(mon.segmentsOn(DateTime(2026, 12, 6)), isEmpty);
    });
  });

  group('可支配时间', () {
    test('整天减去占用', () {
      final s = Schedule(events: [
        FixedEvent(
            id: 'a', title: '睡', start: 0, end: 420, weekdays: {7}),
        FixedEvent(
            id: 'b', title: '吃', start: 720, end: 780, weekdays: {7}),
      ]);
      final day = DateTime(2026, 12, 6); // 周日
      expect(s.freeMinutes(day), 1440 - 420 - 60);
    });

    test('从某个时刻起的剩余', () {
      final s = Schedule(events: [
        FixedEvent(
            id: 'a', title: '课', start: 600, end: 720, weekdays: {7}),
      ]);
      final now = DateTime(2026, 12, 6, 8, 0); // 周日 08:00
      // 08:00-24:00 = 960 分钟，10:00-12:00 被占用 120
      expect(s.freeLeftToday(now), 960 - 120);
    });
  });

  group('分栏布局', () {
    test('重叠块各占一栏', () {
      final blocks = [
        const TimelineBlock(
            id: '1', title: 'a', start: 0, end: 60, color: 0, kind: 'fixed'),
        const TimelineBlock(
            id: '2', title: 'b', start: 30, end: 90, color: 1, kind: 'task'),
        const TimelineBlock(
            id: '3', title: 'c', start: 120, end: 180, color: 2, kind: 'task'),
      ];
      final laid = Schedule.layout(blocks);
      final byId = {for (final l in laid) l.block.id: l};
      expect(byId['1']!.lanes, 2);
      expect(byId['2']!.lanes, 2);
      expect(byId['1']!.lane, 0);
      expect(byId['2']!.lane, 1);
      expect(byId['3']!.lanes, 1);
    });
  });

  group('时长单位', () {
    test('六种单位排版互不相同', () {
      final texts =
          TimeUnit.values.map((u) => u.formatSeconds(3 * 3600 + 30 * 60)).toSet();
      expect(texts.length, TimeUnit.values.length);
    });
    test('纯秒精确', () {
      expect(TimeUnit.rawSeconds.formatSeconds(65), '65 秒');
    });
    test('小数小时', () {
      expect(TimeUnit.decimalHours.formatSeconds(5400), '1.50 小时');
    });
  });

  test('日期键往返', () {
    final d = DateTime(2027, 1, 5);
    expect(parseDateKey(dateKey(d)), d);
  });
}
