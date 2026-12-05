// Sundial — 设置
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';
import 'events.dart';
import 'monitor.dart';
import 'todo.dart';

class SettingsPage extends StatelessWidget {
  final AppController c;
  final Palette palette;

  const SettingsPage({super.key, required this.c, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 40),
        children: [
          _Section(palette: p, title: '外观', children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  for (final id in ['light', 'dark', 'oled'])
                    Expanded(
                      child: _ThemeCard(
                        themeId: id,
                        selected: c.settings.themeId == id,
                        onTap: () => c.setTheme(id),
                      ),
                    ),
                ],
              ),
            ),
          ]),
          _Section(palette: p, title: '时间轴', children: [
            _Tile(
              palette: p,
              title: '显示列数',
              subtitle: '学期中常用 2 列（周末）；假期可扩到 7 列以上',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                    onPressed: c.settings.columnCount <= 1
                        ? null
                        : () => c.updateSettings((s) => s.columnCount--),
                  ),
                  Text('${c.settings.columnCount}',
                      style: TextStyle(
                          color: p.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    onPressed: c.settings.columnCount >= 14
                        ? null
                        : () => c.updateSettings((s) => s.columnCount++),
                  ),
                ],
              ),
            ),
            _Tile(
              palette: p,
              title: '起始日期',
              subtitle: c.settings.columnCount == 1
                  ? shortDate(c.settings.rangeStart)
                  : '${shortDate(c.settings.rangeStart)} → ${shortDate(c.settings.rangeStart.add(Duration(days: c.settings.columnCount - 1)))}',
              trailing: const Icon(Icons.calendar_month_outlined, size: 18),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: c.settings.rangeStart,
                  firstDate: DateTime(DateTime.now().year - 2),
                  lastDate: DateTime(DateTime.now().year + 3),
                );
                if (picked != null) {
                  c.updateSettings((s) => s.rangeStart = dateOnly(picked));
                }
              },
            ),
            _Tile(
              palette: p,
              title: '跳到本周末',
              subtitle: '把时间轴切回本周六起',
              trailing: const Icon(Icons.weekend_outlined, size: 18),
              onTap: () {
                final now = dateOnly(DateTime.now());
                final delta = (DateTime.saturday - now.weekday + 7) % 7;
                c.updateSettings((s) {
                  s.rangeStart = now.add(Duration(days: delta));
                  s.columnCount = 2;
                });
              },
            ),
            _Tile(
              palette: p,
              title: '拖放吸附',
              subtitle: '落位时间的对齐粒度',
              trailing: DropdownButton<int>(
                value: c.settings.snapMinutes,
                underline: const SizedBox.shrink(),
                style: TextStyle(color: p.ink, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 分钟')),
                  DropdownMenuItem(value: 10, child: Text('10 分钟')),
                  DropdownMenuItem(value: 15, child: Text('15 分钟')),
                  DropdownMenuItem(value: 30, child: Text('30 分钟')),
                ],
                onChanged: (v) =>
                    c.updateSettings((s) => s.snapMinutes = v ?? 15),
              ),
            ),
            SwitchListTile(
              value: c.settings.showNowLine,
              onChanged: (v) => c.updateSettings((s) => s.showNowLine = v),
              title: Text('时间流逝线', style: TextStyle(color: p.ink, fontSize: 13.5)),
              subtitle: Text('过去的时段虚化，线下正常显示',
                  style: TextStyle(color: p.inkMuted, fontSize: 11)),
              dense: true,
            ),
          ]),
          _Section(palette: p, title: '倒计时', children: [
            _Tile(
              palette: p,
              title: '假期结束日',
              subtitle: '到这一天的 24:00 为止',
              trailing: Text(shortDate(c.settings.semesterEnd),
                  style: TextStyle(color: p.accent, fontSize: 13)),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: c.settings.semesterEnd,
                  firstDate: DateTime(DateTime.now().year - 1),
                  lastDate: DateTime(DateTime.now().year + 5),
                );
                if (picked != null) {
                  c.updateSettings((s) => s.semesterEnd = dateOnly(picked));
                }
              },
            ),
            _Tile(
              palette: p,
              title: '时长单位',
              subtitle: '当前示例：${c.settings.unit.hint}',
              trailing: Text(c.settings.unit.label,
                  style: TextStyle(color: p.accent, fontSize: 13)),
              onTap: () => showUnitSheet(context, c, p),
            ),
          ]),
          _Section(palette: p, title: '内容', children: [
            _Tile(
              palette: p,
              title: '固定事件',
              subtitle: '${c.schedule.events.length} 个 · 睡眠、三餐、上课……',
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => FixedEventsPage(c: c, palette: p)),
              ),
            ),
            _Tile(
              palette: p,
              title: '待办 Markdown',
              subtitle: '单个 .md 文件',
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MarkdownTodoPage(c: c, palette: p)),
              ),
            ),
          ]),
          _Section(palette: p, title: '应用监测', children: [
            _Tile(
              palette: p,
              title: '前台应用记录',
              subtitle: '只记录包名与时间，可导出 Raw JSON',
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MonitorPage(palette: p)),
              ),
            ),
          ]),
          _Section(palette: p, title: '数据', children: [
            _Tile(
              palette: p,
              title: '导出 JSON',
              subtitle: '日程 + 设置，可直接复制',
              trailing: const Icon(Icons.ios_share, size: 18),
              onTap: () => _showExport(context, c, p),
            ),
            _Tile(
              palette: p,
              title: '重置为示例数据',
              subtitle: '会清空当前日程与待办',
              trailing: Icon(Icons.restart_alt, size: 18, color: p.now),
              onTap: () => _confirmReset(context, c, p),
            ),
          ]),
          const SizedBox(height: 20),
          Center(
            child: Text('Sundial 日晷 · v0.1.0-rc.1 · GPL-3.0',
                style: TextStyle(
                    color: p.inkMuted.withValues(alpha: 0.7), fontSize: 10.5)),
          ),
        ],
      ),
    );
  }

  Future<void> _showExport(BuildContext context, AppController c, Palette p) async {
    final json = await c.exportJson();
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text('导出 JSON', style: TextStyle(color: p.ink, fontSize: 15)),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: SingleChildScrollView(
              child: SelectableText(
                json,
                style: TextStyle(
                  color: p.inkMuted,
                  fontSize: 10.5,
                  fontFamily: 'monospace',
                  height: 1.35,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已复制到剪贴板')),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('复制'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, AppController c, Palette p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text('重置？', style: TextStyle(color: p.ink, fontSize: 15)),
        content: Text('当前日程安排与待办会回到示例状态，且不可撤销。',
            style: TextStyle(color: p.inkMuted, fontSize: 12.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('重置')),
        ],
      ),
    );
    if (ok == true) await c.resetAll();
  }
}

Future<void> showUnitSheet(BuildContext context, AppController c, Palette p) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: p.surface,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final u in TimeUnit.values)
            ListTile(
              leading: Icon(
                c.settings.unit == u
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 19,
                color: c.settings.unit == u ? p.accent : p.inkMuted,
              ),
              title: Text(u.label, style: TextStyle(color: p.ink, fontSize: 13.5)),
              subtitle: Text(u.hint, style: TextStyle(color: p.inkMuted, fontSize: 11)),
              onTap: () {
                c.setUnit(u);
                Navigator.pop(ctx);
              },
            ),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  final Palette palette;
  final String title;
  final List<Widget> children;

  const _Section({
    required this.palette,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
            child: Text(
              title,
              style: TextStyle(
                color: p.inkMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final Palette palette;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _Tile({
    required this.palette,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w500)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        style: TextStyle(color: p.inkMuted, fontSize: 11)),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String themeId;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.themeId,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tp = paletteOf(themeId);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: tp.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? tp.accent : tp.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 4,
                decoration: BoxDecoration(
                  color: tp.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 6),
              Text(tp.name,
                  style: TextStyle(
                      color: tp.ink, fontSize: 10.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(themeId == 'oled' ? '#000000' : (themeId == 'light' ? '米白' : '墨蓝'),
                  style: TextStyle(color: tp.inkMuted, fontSize: 8.5)),
            ],
          ),
        ),
      ),
    );
  }
}
