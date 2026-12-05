// Sundial — 前台应用监测（Android 专属）：授权、查看、导出 Raw JSON
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model.dart';
import '../theme.dart';
import '../usage/usage_monitor.dart';

class MonitorPage extends StatefulWidget {
  final Palette palette;

  const MonitorPage({super.key, required this.palette});

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  String _tier = 'none';
  bool _granted = false;
  bool _loading = false;
  List<UsageSample> _samples = const [];

  Palette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (!UsageMonitor.isSupported) return;
    setState(() => _loading = true);
    final tier = await UsageMonitor.activeTier();
    final perm = await UsageMonitor.permissionState();
    final now = DateTime.now();
    final samples = await UsageMonitor.query(
      now.subtract(const Duration(hours: 24)),
      now,
    );
    if (!mounted) return;
    setState(() {
      _tier = tier;
      _granted = perm == UsagePermission.granted;
      _samples = samples;
      _loading = false;
    });
  }

  Map<String, int> _aggregate() {
    final m = <String, int>{};
    for (final s in _samples) {
      m[s.packageName] = (m[s.packageName] ?? 0) + s.seconds;
    }
    return m;
  }

  Future<void> _export() async {
    final now = DateTime.now();
    final json = await UsageMonitor.exportRawJson(
      now.subtract(const Duration(hours: 24)),
      now,
    );
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Raw JSON 已复制（${_samples.length} 条区间）'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agg = _aggregate().entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = agg.fold<int>(0, (s, e) => s + e.value);

    return Scaffold(
      appBar: AppBar(
        title: const Text('应用监测'),
        actions: [
          if (UsageMonitor.isSupported)
            IconButton(
              tooltip: '刷新',
              onPressed: _loading ? null : _refresh,
              icon: const Icon(Icons.refresh, size: 20),
            ),
        ],
      ),
      body: !UsageMonitor.isSupported
          ? _unsupported()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
              children: [
                _statusCard(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _actionButton(
                        icon: Icons.settings_outlined,
                        label: '去授权',
                        onTap: UsageMonitor.openUsageAccessSettings,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _actionButton(
                        icon: Icons.ios_share,
                        label: '导出 Raw JSON',
                        onTap: _samples.isEmpty ? null : _export,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '最近 24 小时${total > 0 ? ' · 共 ${_fmt(total)}' : ''}',
                  style: TextStyle(
                      color: p.inkMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                        child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))),
                  )
                else if (agg.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    child: Text(
                      _granted
                          ? '没有拿到记录。部分 ROM 需要先授权，或最近 24 小时确实没怎么用手机。'
                          : '还没授权「使用情况访问」，点上面「去授权」。',
                      style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.5),
                    ),
                  )
                else
                  for (final e in agg.take(15))
                    _bar(
                      label: e.key,
                      seconds: e.value,
                      ratio: total == 0 ? 0 : e.value / total,
                    ),
                const SizedBox(height: 22),
                _privacyNote(),
              ],
            ),
    );
  }

  Widget _unsupported() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.android, size: 34, color: p.inkMuted),
            const SizedBox(height: 12),
            Text('仅 Android 可用',
                style: TextStyle(
                    color: p.ink, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              '前台应用监测依赖系统的 UsageStats / 无障碍服务，\n在其他平台上不采集任何数据。',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard() {
    final ok = _granted;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ok ? Icons.verified_user_outlined : Icons.lock_outline,
                  size: 17, color: ok ? p.accent : p.now),
              const SizedBox(width: 8),
              Text(
                ok ? '已授权（${_tier == 'usage_stats' ? 'UseStats' : _tier}）' : '未授权',
                style: TextStyle(
                    color: ok ? p.accent : p.now,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (_samples.isNotEmpty)
                Text('${_samples.length} 段',
                    style: TextStyle(color: p.inkMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '记录「哪个 App 在前台、从几点到几点」，只存包名与时间，不上传任何内容。',
            style: TextStyle(color: p.inkMuted, fontSize: 11.5, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.line),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _bar({required String label, required int seconds, required double ratio}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.ink, fontSize: 11.5)),
              ),
              Text(_fmt(seconds),
                  style: TextStyle(
                      color: p.inkMuted,
                      fontSize: 10.5,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.02, 1.0),
              minHeight: 4,
              backgroundColor: p.surfaceAlt,
              color: p.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _privacyNote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 15, color: p.inkMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '数据只在本机。导出的 Raw JSON 走剪贴板/系统分享，去向由你决定。'
              '关掉「使用情况访问」权限即刻停止采集。',
              style: TextStyle(color: p.inkMuted, fontSize: 10.5, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    if (h > 0) return '${h}h${m}m';
    return '${m}m';
  }
}
