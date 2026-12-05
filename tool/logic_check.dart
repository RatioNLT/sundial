// ignore_for_file: avoid_print, avoid_relative_lib_imports
// 纯 Dart 逻辑自检（不依赖 Flutter，可在任何装了 dart 的机器上跑）
//   dart run tool/logic_check.dart
import '../lib/model.dart';

int _pass = 0;
int _fail = 0;

void expectEq(Object? actual, Object? expected, String label) {
  final a = actual.toString();
  final e = expected.toString();
  if (a == e) {
    _pass++;
  } else {
    _fail++;
    print('✗ $label\n   期望: $e\n   实际: $a');
  }
}

void expectTrue(bool v, String label) => expectEq(v, true, label);

void main() {
  // ---- 固定事件跨天
  final sleep = FixedEvent(
    id: 's',
    title: '睡眠',
    start: 23 * 60 + 30,
    end: 7 * 60,
    weekdays: {1, 2, 3, 4, 5, 6, 7},
  );
  // 2026-12-05 是周六；每天的睡眠既占当天深夜，也占当天凌晨（前一夜）
  expectEq(sleep.segmentsOn(DateTime(2026, 12, 5)), [[1410, 1440], [0, 420]], '睡眠 周六两段');
  expectEq(sleep.segmentsOn(DateTime(2026, 12, 6)).length, 2, '睡眠 周日两段');
  expectTrue(sleep.overnight, '睡眠 判定为跨天');

  final mon = FixedEvent(id: 'm', title: '课', start: 540, end: 600, weekdays: {1});
  expectEq(mon.segmentsOn(DateTime(2026, 12, 6)).length, 0, '周一事件不出现在周六');
  expectEq(mon.segmentsOn(DateTime(2026, 12, 7)).first, [540, 600], '周一事件正常出现');

  // ---- 空闲分钟
  final sched = Schedule(events: [
    FixedEvent(id: 'a', title: '睡', start: 0, end: 420, weekdays: {7}),
    FixedEvent(id: 'b', title: '吃', start: 720, end: 780, weekdays: {7}),
  ]);
  final sunday = DateTime(2026, 12, 6); // 周日
  expectEq(sched.freeMinutes(sunday), 1440 - 420 - 60, '周日全天可支配');
  final now = DateTime(2026, 12, 6, 8, 0);
  // 08:00→24:00 共 960 分钟，扣掉午饭 60
  expectEq(sched.freeLeftToday(now), 900, '周日 08:00 起剩余可支配');

  // 已排任务计入占用
  final s2 = Schedule(
    events: [FixedEvent(id: 'c', title: '课', start: 600, end: 660, weekdays: {7})],
    tasks: [Task(id: 't', title: '作业', estimate: 60)],
  );
  s2.placements.add(Placement(
      id: 'p', taskId: 't', day: sunday, start: 13 * 60, duration: 60));
  expectEq(s2.freeMinutes(sunday), 1440 - 60 - 60, '已排任务也占时间');
  expectEq(s2.blocksOn(sunday).length, 2, '块数量 = 固定 1 + 任务 1');

  // ---- 重叠分栏
  final laid = Schedule.layout([
    const TimelineBlock(id: '1', title: 'a', start: 0, end: 60, color: 0, kind: 'fixed'),
    const TimelineBlock(id: '2', title: 'b', start: 30, end: 90, color: 1, kind: 'task'),
    const TimelineBlock(id: '3', title: 'c', start: 120, end: 180, color: 2, kind: 'task'),
  ]);
  final byId = {for (final l in laid) l.block.id: l};
  expectEq(byId['1']!.lanes, 2, '重叠块 a 分 2 栏');
  expectEq(byId['2']!.lane, 1, '重叠块 b 在第二栏');
  expectEq(byId['3']!.lanes, 1, '不重叠块 c 独占整栏');

  // ---- 单位排版
  final texts = <String>{};
  for (final u in TimeUnit.values) {
    texts.add(u.formatSeconds(3 * 3600 + 30 * 60));
  }
  expectEq(texts.length, TimeUnit.values.length, '六种单位排版互不相同');
  expectEq(TimeUnit.rawSeconds.formatSeconds(65), '65 秒', '纯秒');
  expectEq(TimeUnit.decimalHours.formatSeconds(5400), '1.50 小时', '小数小时');
  expectEq(TimeUnit.minutes.formatSeconds(210 * 60), '210 分钟', '分钟');
  expectEq(TimeUnit.hours.formatSeconds(3600), '1 小时', '整小时不带分');

  // ---- 吸附与坐标换算
  expectEq(snapTo(37, 15), 30, '37 吸附到 30');
  expectEq(snapTo(38, 15), 45, '38 吸附到 45');
  expectEq(hhmm(0), '00:00', '00:00');
  expectEq(hhmm(1440), '00:00', '1440 归一为 00:00');

  // ---- 日期键
  expectEq(dateKey(DateTime(2027, 1, 5)), '2027-01-05', 'dateKey');
  expectEq(parseDateKey('2027-01-05'), DateTime(2027, 1, 5), 'parseDateKey');

  // ---- 设置：列数可变
  final st = AppSettings(
      rangeStart: DateTime(2027, 2, 1), columnCount: 7);
  expectEq(st.days.length, 7, '假期 7 列');
  expectEq(st.days.last, DateTime(2027, 2, 7), '最后一列日期');

  // ---- JSON 往返
  final json = Schedule.fromJson(s2.toJson());
  expectEq(json.tasks.length, 1, '任务序列化往返');
  expectEq(json.placements.first.start, 13 * 60, '排期序列化往返');
  expectEq(json.events.first.end, 660, '固定事件序列化往返');

  print('\n$_pass 通过, $_fail 失败');
  if (_fail > 0) {
    throw StateError('逻辑自检未通过');
  }
}
