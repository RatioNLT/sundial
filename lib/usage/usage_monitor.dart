// Sundial — 前台应用监测（Android 专属）
//
// 设计目标：静默记录前台 App，产出可导出的 Raw JSON。
// 权限按「代价 / 稳定性」四级降级：UsageStatsManager → 无障碍服务 → Shizuku → Root。
// 本文件只做 Dart 侧的封装；原生实现在 android/app/src/main/kotlin/.../UsageBridge.kt。
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum UsagePermission { granted, denied, unsupported }

/// 一段前台使用记录（来自 UsageStats / 无障碍事件）。
class UsageSample {
  final String packageName;
  final String? appLabel;
  final DateTime start;
  final DateTime end;

  const UsageSample({
    required this.packageName,
    this.appLabel,
    required this.start,
    required this.end,
  });

  int get seconds => end.difference(start).inSeconds;

  Map<String, dynamic> toJson() => {
        'package': packageName,
        if (appLabel != null) 'label': appLabel,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'seconds': seconds,
      };
}

/// 原生桥：所有平台调用都收敛到这里，非 Android 平台返回明确的不支持。
class UsageMonitor {
  static const MethodChannel _ch = MethodChannel('dev.sundial/usage');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// 当前使用「哪一级」权限在工作：usage_stats / accessibility / shizuku / root / none
  static Future<String> activeTier() async {
    if (!isSupported) return 'none';
    try {
      final v = await _ch.invokeMethod<String>('activeTier');
      return v ?? 'none';
    } on PlatformException catch (e) {
      debugPrint('activeTier 失败: $e');
      return 'none';
    }
  }

  static Future<UsagePermission> permissionState() async {
    if (!isSupported) return UsagePermission.unsupported;
    try {
      final v = await _ch.invokeMethod<bool>('hasPermission') ?? false;
      return v ? UsagePermission.granted : UsagePermission.denied;
    } on PlatformException {
      return UsagePermission.denied;
    }
  }

  /// 跳到系统「使用情况访问」设置页。
  static Future<void> openUsageAccessSettings() async {
    if (!isSupported) return;
    try {
      await _ch.invokeMethod('openUsageAccessSettings');
    } on PlatformException catch (e) {
      debugPrint('打开设置失败: $e');
    }
  }

  /// 查询 [from, to) 内的前台使用区间。
  static Future<List<UsageSample>> query(DateTime from, DateTime to) async {
    if (!isSupported) return const [];
    try {
      final raw = await _ch.invokeMethod<String>('queryUsage', {
        'from': from.millisecondsSinceEpoch,
        'to': to.millisecondsSinceEpoch,
      });
      if (raw == null) return const [];
      final list = jsonDecode(raw) as List;
      return list.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return UsageSample(
          packageName: m['package'] as String,
          appLabel: m['label'] as String?,
          start: DateTime.fromMillisecondsSinceEpoch(m['start'] as int),
          end: DateTime.fromMillisecondsSinceEpoch(m['end'] as int),
        );
      }).toList();
    } on PlatformException catch (e) {
      debugPrint('queryUsage 失败: $e');
      return const [];
    }
  }

  /// 导出 Raw JSON（原始区间，不做聚合）。
  static Future<String> exportRawJson(DateTime from, DateTime to) async {
    final samples = await query(from, to);
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'sundial',
      'kind': 'foreground_usage',
      'generatedAt': DateTime.now().toIso8601String(),
      'range': {
        'from': from.toIso8601String(),
        'to': to.toIso8601String(),
      },
      'samples': samples.map((s) => s.toJson()).toList(),
    });
  }
}
