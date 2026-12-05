// Sundial — 核心数据模型与时间计算（无 UI 依赖）
// 时间一律用「当天第几分钟」(0..1440) 表示，跨天的固定事件通过分段处理。
import 'dart:math' as math;

const int kDayMinutes = 1440;

// ---------------------------------------------------------------- 日期小工具

String two(int v) => v.toString().padLeft(2, '0');

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dateKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

DateTime parseDateKey(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String weekdayLabel(int weekday) =>
    const ['一', '二', '三', '四', '五', '六', '日'][weekday - 1];

String dayLabel(DateTime d) => '周${weekdayLabel(d.weekday)}';

String shortDate(DateTime d) => '${d.month}/${d.day}';

String hhmm(int minutes) {
  final m = ((minutes % kDayMinutes) + kDayMinutes) % kDayMinutes;
  return '${two(m ~/ 60)}:${two(m % 60)}';
}

int snapTo(int minutes, int step) =>
    (minutes / step).round() * step;

// ---------------------------------------------------------------- 时长单位

enum TimeUnit { hours, minutes, seconds, rawSeconds, decimalHours, decimalMinutes }

extension TimeUnitLabel on TimeUnit {
  String get label => switch (this) {
        TimeUnit.hours => '小时',
        TimeUnit.minutes => '分钟',
        TimeUnit.seconds => '时分秒',
        TimeUnit.rawSeconds => '纯秒',
        TimeUnit.decimalHours => '小数小时',
        TimeUnit.decimalMinutes => '小数分钟',
      };

  String get hint => switch (this) {
        TimeUnit.hours => '3 小时 30 分',
        TimeUnit.minutes => '210 分钟',
        TimeUnit.seconds => '3 时 30 分 0 秒',
        TimeUnit.rawSeconds => '12600 秒',
        TimeUnit.decimalHours => '3.50 小时',
        TimeUnit.decimalMinutes => '210.0 分钟',
      };

  /// 把一个以秒为单位的时长按当前单位排版。
  String formatSeconds(int totalSeconds) {
    final s = math.max(0, totalSeconds);
    switch (this) {
      case TimeUnit.hours:
        final h = s ~/ 3600;
        final m = (s % 3600) ~/ 60;
        return m == 0 ? '$h 小时' : '$h 小时 $m 分';
      case TimeUnit.minutes:
        return '${(s / 60).round()} 分钟';
      case TimeUnit.seconds:
        final h = s ~/ 3600;
        final m = (s % 3600) ~/ 60;
        final sec = s % 60;
        return h > 0 ? '$h 时 $m 分 $sec 秒' : '$m 分 $sec 秒';
      case TimeUnit.rawSeconds:
        return '$s 秒';
      case TimeUnit.decimalHours:
        return '${(s / 3600).toStringAsFixed(2)} 小时';
      case TimeUnit.decimalMinutes:
        return '${(s / 60).toStringAsFixed(1)} 分钟';
    }
  }

  String formatMinutes(int minutes) => formatSeconds(minutes * 60);
}

// ---------------------------------------------------------------- 固定事件

/// 低频修改、按周循环、在时间轴上固定占用的事件（睡眠、吃饭、上课……）。
class FixedEvent {
  final String id;
  String title;
  int start; // 当天第几分钟
  int end; // <= start 表示跨到第二天
  Set<int> weekdays; // DateTime.weekday: 1=周一 .. 7=周日
  int color; // 调色板索引
  String icon; // 语义图标 key
  String note;

  FixedEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.weekdays,
    this.color = 0,
    this.icon = 'block',
    this.note = '',
  });

  bool get overnight => end <= start;

  /// 该事件在 [day] 这一天占据的分钟区间（可能 0、1、2 段）。
  List<List<int>> segmentsOn(DateTime day) {
    final out = <List<int>>[];
    final prev = day.subtract(const Duration(days: 1));
    if (weekdays.contains(day.weekday)) {
      out.add([start, overnight ? kDayMinutes : end]);
    }
    if (overnight && weekdays.contains(prev.weekday)) {
      out.add([0, end]);
    }
    return out;
  }

  bool occursOn(DateTime day) => segmentsOn(day).isNotEmpty;

  FixedEvent copy() => FixedEvent(
        id: id,
        title: title,
        start: start,
        end: end,
        weekdays: {...weekdays},
        color: color,
        icon: icon,
        note: note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'start': start,
        'end': end,
        'weekdays': weekdays.toList()..sort(),
        'color': color,
        'icon': icon,
        'note': note,
      };

  static FixedEvent fromJson(Map<String, dynamic> j) => FixedEvent(
        id: j['id'] as String,
        title: j['title'] as String? ?? '未命名',
        start: j['start'] as int? ?? 0,
        end: j['end'] as int? ?? 60,
        weekdays: {...(j['weekdays'] as List).cast<int>()},
        color: j['color'] as int? ?? 0,
        icon: j['icon'] as String? ?? 'block',
        note: j['note'] as String? ?? '',
      );
}

// ---------------------------------------------------------------- 灵活任务

/// 待办池里的任务，只有被安排到时间轴（Placement）后才占用时间。
class Task {
  final String id;
  String title;
  int estimate; // 预估分钟数，拖到时间轴时的默认块长
  bool done;
  int color;
  int priority; // 0 普通 / 1 重要 / 2 紧急
  final DateTime createdAt;
  String note;

  Task({
    required this.id,
    required this.title,
    this.estimate = 30,
    this.done = false,
    this.color = 0,
    this.priority = 0,
    DateTime? createdAt,
    this.note = '',
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'estimate': estimate,
        'done': done,
        'color': color,
        'priority': priority,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  static Task fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String? ?? '未命名',
        estimate: j['estimate'] as int? ?? 30,
        done: j['done'] as bool? ?? false,
        color: j['color'] as int? ?? 0,
        priority: j['priority'] as int? ?? 0,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        note: j['note'] as String? ?? '',
      );
}

/// 一次「放进时间轴」的安排。
class Placement {
  final String id;
  final String taskId;
  DateTime day; // 可拖动改日期
  int start;
  int duration;

  Placement({
    required this.id,
    required this.taskId,
    required this.day,
    required this.start,
    required this.duration,
  });

  int get end => start + duration;

  Map<String, dynamic> toJson() => {
        'id': id,
        'taskId': taskId,
        'day': dateKey(day),
        'start': start,
        'duration': duration,
      };

  static Placement fromJson(Map<String, dynamic> j) => Placement(
        id: j['id'] as String,
        taskId: j['taskId'] as String,
        day: parseDateKey(j['day'] as String),
        start: j['start'] as int? ?? 0,
        duration: j['duration'] as int? ?? 30,
      );
}

// ---------------------------------------------------------------- 设置

class AppSettings {
  String themeId; // light / dark / oled
  TimeUnit unit;
  DateTime rangeStart; // 时间轴第一列
  int columnCount; // 列数不写死，假期可扩展
  DateTime semesterEnd; // 假期倒计时终点
  int snapMinutes; // 拖放吸附粒度
  bool showNowLine;

  AppSettings({
    this.themeId = 'light',
    this.unit = TimeUnit.hours,
    DateTime? rangeStart,
    this.columnCount = 2,
    DateTime? semesterEnd,
    this.snapMinutes = 15,
    this.showNowLine = true,
  })  : rangeStart = rangeStart ?? _nextWeekend(),
        semesterEnd = semesterEnd ?? DateTime(DateTime.now().year, 12, 31);

  static DateTime _nextWeekend() {
    final now = dateOnly(DateTime.now());
    // 学期中默认展示本周末（周六起，两列）
    final delta = (DateTime.saturday - now.weekday + 7) % 7;
    return now.add(Duration(days: delta));
  }

  List<DateTime> get days =>
      List.generate(columnCount, (i) => rangeStart.add(Duration(days: i)));

  AppSettings copy() => AppSettings(
        themeId: themeId,
        unit: unit,
        rangeStart: rangeStart,
        columnCount: columnCount,
        semesterEnd: semesterEnd,
        snapMinutes: snapMinutes,
        showNowLine: showNowLine,
      );

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'unit': unit.name,
        'rangeStart': dateKey(rangeStart),
        'columnCount': columnCount,
        'semesterEnd': dateKey(semesterEnd),
        'snapMinutes': snapMinutes,
        'showNowLine': showNowLine,
      };

  static AppSettings fromJson(Map<String, dynamic> j) => AppSettings(
        themeId: j['themeId'] as String? ?? 'light',
        unit: TimeUnit.values.firstWhere(
          (u) => u.name == j['unit'],
          orElse: () => TimeUnit.hours,
        ),
        rangeStart: parseDateKey(j['rangeStart'] as String),
        columnCount: j['columnCount'] as int? ?? 2,
        semesterEnd: parseDateKey(j['semesterEnd'] as String),
        snapMinutes: j['snapMinutes'] as int? ?? 15,
        showNowLine: j['showNowLine'] as bool? ?? true,
      );
}

// ---------------------------------------------------------------- 日程聚合

/// 一个绘制在时间轴上的块（固定事件或已排任务）。
class TimelineBlock {
  final String id;
  final String title;
  final int start;
  final int end;
  final int color;
  final String kind; // 'fixed' | 'task'
  final bool done;
  final String note;
  final String? refId; // 固定事件 id 或任务 id

  const TimelineBlock({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.color,
    required this.kind,
    this.done = false,
    this.note = '',
    this.refId,
  });

  int get duration => end - start;
}

/// 同列内重叠块的横向分栏结果。
class LaidBlock {
  final TimelineBlock block;
  final int lane;
  final int lanes;
  const LaidBlock(this.block, this.lane, this.lanes);
}

class Schedule {
  final List<FixedEvent> events;
  final List<Task> tasks;
  final List<Placement> placements;

  Schedule({List<FixedEvent>? events, List<Task>? tasks, List<Placement>? placements})
      : events = events ?? [],
        tasks = tasks ?? [],
        placements = placements ?? [];

  Task? taskById(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  Placement? placementById(String id) {
    for (final p in placements) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Placement> placementsOn(DateTime day) => placements
      .where((p) => dateKey(p.day) == dateKey(day))
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  /// 某天要绘制的全部块（固定事件已按跨天拆分）。
  List<TimelineBlock> blocksOn(DateTime day) {
    final out = <TimelineBlock>[];
    for (final e in events) {
      for (final seg in e.segmentsOn(day)) {
        out.add(TimelineBlock(
          id: '${e.id}@${seg[0]}',
          title: e.title,
          start: seg[0],
          end: seg[1],
          color: e.color,
          kind: 'fixed',
          note: e.note,
          refId: e.id,
        ));
      }
    }
    for (final p in placementsOn(day)) {
      final t = taskById(p.taskId);
      out.add(TimelineBlock(
        id: p.id,
        title: t?.title ?? '（任务已删除）',
        start: p.start,
        end: p.end,
        color: t?.color ?? 0,
        kind: 'task',
        done: t?.done ?? false,
        note: t?.note ?? '',
        refId: p.taskId,
      ));
    }
    out.sort((a, b) => a.start.compareTo(b.start));
    return out;
  }

  /// 相邻/重叠块分栏，避免互相遮挡。
  static List<LaidBlock> layout(List<TimelineBlock> blocks) {
    final res = <LaidBlock>[];
    final sorted = [...blocks]..sort((a, b) => a.start.compareTo(b.start));
    var cluster = <TimelineBlock>[];
    var clusterEnd = -1;

    void flush() {
      if (cluster.isEmpty) return;
      final laneEnds = <int>[];
      final laneOf = <String, int>{};
      for (final b in cluster) {
        var lane = -1;
        for (var i = 0; i < laneEnds.length; i++) {
          if (laneEnds[i] <= b.start) {
            lane = i;
            break;
          }
        }
        if (lane < 0) {
          lane = laneEnds.length;
          laneEnds.add(b.end);
        } else {
          laneEnds[lane] = b.end;
        }
        laneOf[b.id] = lane;
      }
      for (final b in cluster) {
        res.add(LaidBlock(b, laneOf[b.id]!, laneEnds.length));
      }
      cluster = [];
      clusterEnd = -1;
    }

    for (final b in sorted) {
      if (cluster.isNotEmpty && b.start >= clusterEnd) flush();
      cluster.add(b);
      clusterEnd = math.max(clusterEnd, b.end);
    }
    flush();
    return res;
  }

  /// 某天被占用的原始分钟区间（含跨天固定事件），不排序去重。
  List<List<int>> occupiedOn(DateTime day) {
    final segs = <List<int>>[];
    for (final e in events) {
      segs.addAll(e.segmentsOn(day));
    }
    for (final p in placementsOn(day)) {
      segs.add([p.start, math.min(p.end, kDayMinutes)]);
    }
    return segs.where((s) => s[1] > s[0]).toList();
  }

  /// [day] 这天 [from, to] 区间内还剩多少可自由支配的分钟数。
  int freeMinutes(DateTime day, {int from = 0, int to = kDayMinutes}) {
    final segs = occupiedOn(day)
        .map((s) => [math.max(s[0], from), math.min(s[1], to)])
        .where((s) => s[1] > s[0])
        .toList()
      ..sort((a, b) => a[0].compareTo(b[0]));
    var free = 0;
    var cursor = from;
    for (final s in segs) {
      if (s[0] > cursor) free += s[0] - cursor;
      cursor = math.max(cursor, s[1]);
    }
    if (cursor < to) free += to - cursor;
    return free;
  }

  /// 今天从 [nowMinutes] 到 24:00 的空闲分钟数（「今日剩余可支配」）。
  int freeLeftToday(DateTime now) {
    final today = dateOnly(now);
    final nowMin = now.hour * 60 + now.minute;
    return freeMinutes(today, from: nowMin);
  }

  /// 已排任务的总时长 / 固定事件总时长（供统计卡使用）。
  int plannedMinutes() => placements.fold(0, (a, p) => a + p.duration);

  int fixedMinutesPerDay(DateTime day) =>
      occupiedOn(day).fold(0, (a, s) => a + (s[1] - s[0]));

  Map<String, dynamic> toJson() => {
        'version': 1,
        'events': events.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'placements': placements.map((p) => p.toJson()).toList(),
      };

  static Schedule fromJson(Map<String, dynamic> j) => Schedule(
        events: (j['events'] as List? ?? [])
            .map((e) => FixedEvent.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tasks: (j['tasks'] as List? ?? [])
            .map((e) => Task.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        placements: (j['placements'] as List? ?? [])
            .map((e) => Placement.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

// ---------------------------------------------------------------- 默认模板

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(999)}';

/// 学期中示例：规律作息 + 两个待办。
Schedule seedSchedule() {
  const allDays = {1, 2, 3, 4, 5, 6, 7};
  return Schedule(
    events: [
      FixedEvent(
        id: 'seed_sleep',
        title: '睡眠',
        start: 23 * 60 + 30,
        end: 7 * 60,
        weekdays: {...allDays},
        color: 5,
        icon: 'moon',
      ),
      FixedEvent(
        id: 'seed_breakfast',
        title: '早餐',
        start: 7 * 60 + 30,
        end: 8 * 60,
        weekdays: {...allDays},
        color: 3,
        icon: 'meal',
      ),
      FixedEvent(
        id: 'seed_lunch',
        title: '午饭',
        start: 12 * 60,
        end: 12 * 60 + 40,
        weekdays: {...allDays},
        color: 3,
        icon: 'meal',
      ),
      FixedEvent(
        id: 'seed_dinner',
        title: '晚饭',
        start: 18 * 60,
        end: 18 * 60 + 40,
        weekdays: {...allDays},
        color: 3,
        icon: 'meal',
      ),
      FixedEvent(
        id: 'seed_exercise',
        title: '运动',
        start: 17 * 60,
        end: 18 * 60,
        weekdays: {2, 4, 6},
        color: 1,
        icon: 'run',
      ),
      FixedEvent(
        id: 'seed_class',
        title: '自习',
        start: 9 * 60,
        end: 11 * 60 + 30,
        weekdays: {6, 7},
        color: 2,
        icon: 'book',
      ),
    ],
    tasks: [
      Task(id: 'seed_t1', title: '数学作业（第三章）', estimate: 90, color: 2, priority: 1),
      Task(id: 'seed_t2', title: '英语阅读 30 页', estimate: 45, color: 2),
      Task(id: 'seed_t3', title: '整理物理错题', estimate: 60, color: 2, priority: 2),
    ],
  );
}
