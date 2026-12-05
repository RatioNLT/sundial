// Sundial — 持久化与全局状态
// 存储：shared_preferences 保存日程/设置；待办用单个 .md 文件（移动端沙盒），Web 端降级到 localStorage。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'model.dart';

const _kSchedule = 'sundial.schedule.v1';
const _kSettings = 'sundial.settings.v1';
const _kTodoWeb = 'sundial.todo.md';

class MdFile {
  /// 待办 Markdown 文件位置；Web 端为 localStorage 键。
  static Future<String> path() async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/todo.md';
  }

  static Future<String> read() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kTodoWeb) ?? _defaultMd;
    }
    final f = File(await path());
    if (!await f.exists()) {
      await f.writeAsString(_defaultMd);
      return _defaultMd;
    }
    return f.readAsString();
  }

  static Future<void> write(String content) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTodoWeb, content);
      return;
    }
    final f = File(await path());
    await f.writeAsString(content);
  }

  static const _defaultMd = '''
# 待办

- [ ] 把「写作业」拖到周六上午
- [ ] 周末读完《xxx》第三章
- [x] 睡前把手机放远一点

> 这一页是单个 Markdown 文件，随便写。
''';
}

class AppController extends ChangeNotifier {
  Schedule schedule = Schedule();
  AppSettings settings = AppSettings();
  String todoMd = '';

  bool ready = false;
  String? lastSavedAt;

  /// 手机端「编辑模式」里正在等待落位的任务（点选模式）。
  String? placingTaskId;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSched = prefs.getString(_kSchedule);
    final rawSet = prefs.getString(_kSettings);
    if (rawSched == null) {
      schedule = seedSchedule();
    } else {
      try {
        schedule = Schedule.fromJson(
            Map<String, dynamic>.from(jsonDecode(rawSched) as Map));
      } catch (e) {
        debugPrint('schedule 解析失败，使用模板: $e');
        schedule = seedSchedule();
      }
    }
    if (rawSet != null) {
      try {
        settings = AppSettings.fromJson(
            Map<String, dynamic>.from(jsonDecode(rawSet) as Map));
      } catch (e) {
        debugPrint('settings 解析失败: $e');
      }
    }
    try {
      todoMd = await MdFile.read();
    } catch (e) {
      debugPrint('todo.md 读取失败: $e');
      todoMd = '';
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSchedule, jsonEncode(schedule.toJson()));
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
    lastSavedAt = TimeOfDayish.nowString();
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  // ------------------------------------------------------------- 设置
  void updateSettings(void Function(AppSettings s) f) {
    f(settings);
    _changed();
  }

  void setTheme(String id) => updateSettings((s) => s.themeId = id);
  void setUnit(TimeUnit u) => updateSettings((s) => s.unit = u);

  // ------------------------------------------------------------- 任务
  void addTask({required String title, int estimate = 30, int color = 2, int priority = 0}) {
    if (title.trim().isEmpty) return;
    schedule.tasks.add(Task(
      id: newId(),
      title: title.trim(),
      estimate: estimate.clamp(5, 480),
      color: color,
      priority: priority,
    ));
    _changed();
  }

  void renameTask(String id, String title) {
    final t = schedule.taskById(id);
    if (t == null) return;
    t.title = title.trim().isEmpty ? t.title : title.trim();
    _changed();
  }

  void setTaskEstimate(String id, int estimate) {
    final t = schedule.taskById(id);
    if (t == null) return;
    t.estimate = estimate.clamp(5, 480);
    _changed();
  }

  void setTaskPriority(String id, int priority) {
    final t = schedule.taskById(id);
    if (t == null) return;
    t.priority = priority.clamp(0, 2);
    _changed();
  }

  void toggleTaskDone(String id) {
    final t = schedule.taskById(id);
    if (t == null) return;
    t.done = !t.done;
    _changed();
  }

  void deleteTask(String id) {
    schedule.tasks.removeWhere((t) => t.id == id);
    schedule.placements.removeWhere((p) => p.taskId == id);
    _changed();
  }

  // ------------------------------------------------------------- 排期
  Placement placeTask(String taskId, DateTime day, int startMin, {int? duration}) {
    final t = schedule.taskById(taskId);
    final dur = (duration ?? t?.estimate ?? 30).clamp(5, kDayMinutes);
    final start = startMin.clamp(0, kDayMinutes - 5);
    final p = Placement(
      id: newId(),
      taskId: taskId,
      day: dateOnly(day),
      start: start,
      duration: dur,
    );
    schedule.placements.add(p);
    placingTaskId = null;
    _changed();
    return p;
  }

  void movePlacement(String placementId, DateTime day, int startMin) {
    final p = schedule.placementById(placementId);
    if (p == null) return;
    p.day = dateOnly(day);
    p.start = startMin.clamp(0, kDayMinutes - 5);
    _changed();
  }

  void resizePlacement(String placementId, int duration) {
    final p = schedule.placementById(placementId);
    if (p == null) return;
    p.duration = duration.clamp(5, kDayMinutes);
    _changed();
  }

  void removePlacement(String placementId) {
    schedule.placements.removeWhere((p) => p.id == placementId);
    _changed();
  }

  /// 把某个已排任务退回待办池（保留任务本身）。
  void unplaceTask(String taskId) {
    schedule.placements.removeWhere((p) => p.taskId == taskId);
    _changed();
  }

  // ------------------------------------------------------------- 固定事件
  void addEvent(FixedEvent e) {
    schedule.events.add(e);
    _changed();
  }

  void updateEvent(FixedEvent e) {
    final i = schedule.events.indexWhere((x) => x.id == e.id);
    if (i < 0) return;
    schedule.events[i] = e;
    _changed();
  }

  void deleteEvent(String id) {
    schedule.events.removeWhere((e) => e.id == id);
    _changed();
  }

  // ------------------------------------------------------------- 待办 md
  Future<void> saveTodo(String content) async {
    todoMd = content;
    notifyListeners();
    try {
      await MdFile.write(content);
    } catch (e) {
      debugPrint('todo.md 写入失败: $e');
    }
  }

  // ------------------------------------------------------------- 数据导出/重置
  Future<String> exportJson() async {
    final payload = {
      'app': 'sundial',
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'schedule': schedule.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> resetAll() async {
    schedule = seedSchedule();
    settings = AppSettings();
    todoMd = await MdFile.read().then((v) => v).catchError((_) => '');
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kTodoWeb);
    } else {
      try {
        final f = File(await MdFile.path());
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    todoMd = await MdFile.read();
    _changed();
  }
}

/// 小工具：本地时间戳文案（避免引入 intl 依赖）。
class TimeOfDayish {
  static String nowString() {
    final n = DateTime.now();
    return '${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }
}
