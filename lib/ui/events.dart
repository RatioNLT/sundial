// Sundial — 固定事件管理（按周循环）
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';

class FixedEventsPage extends StatelessWidget {
  final AppController c;
  final Palette palette;

  const FixedEventsPage({super.key, required this.c, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final events = [...c.schedule.events]
      ..sort((a, b) => a.start.compareTo(b.start));

    return Scaffold(
      appBar: AppBar(title: const Text('固定事件')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.brightness == Brightness.dark ? Colors.black : Colors.white,
        onPressed: () => showEventEditor(context, c, p, null),
        icon: const Icon(Icons.add),
        label: const Text('新建'),
      ),
      body: events.isEmpty
          ? Center(
              child: Text('还没有固定事件',
                  style: TextStyle(color: p.inkMuted, fontSize: 13)),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    '低频修改、按周循环：睡眠、三餐、上课、运动……',
                    style: TextStyle(color: p.inkMuted, fontSize: 11.5),
                  ),
                ),
                for (final e in events) _EventTile(
                  event: e,
                  palette: p,
                  onTap: () => showEventEditor(context, c, p, e),
                ),
              ],
            ),
    );
  }
}

class _EventTile extends StatelessWidget {
  final FixedEvent event;
  final Palette palette;
  final VoidCallback onTap;

  const _EventTile({
    required this.event,
    required this.palette,
    required this.onTap,
  });

  String get _days {
    if (event.weekdays.length == 7) return '每天';
    if (event.weekdays.length == 5 &&
        event.weekdays.containsAll({1, 2, 3, 4, 5})) return '工作日';
    if (event.weekdays.length == 2 &&
        event.weekdays.containsAll({6, 7})) return '周末';
    final ds = event.weekdays.toList()..sort();
    return ds.map((d) => '周${weekdayLabel(d)}').join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final bc = blockColor(p, event.color);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bc.fill,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(iconFor(event.icon), size: 17, color: bc.strong),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title,
                        style: TextStyle(
                            color: p.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      '${hhmm(event.start)}–${hhmm(event.end)}${event.overnight ? '（次日）' : ''} · $_days',
                      style: TextStyle(color: p.inkMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

IconData iconFor(String key) => switch (key) {
      'moon' => Icons.bedtime_outlined,
      'meal' => Icons.restaurant_outlined,
      'book' => Icons.menu_book_outlined,
      'run' => Icons.directions_run,
      'class' => Icons.school_outlined,
      'phone' => Icons.smartphone_outlined,
      _ => Icons.square_outlined,
    };

const _iconChoices = ['block', 'moon', 'meal', 'book', 'class', 'run', 'phone'];

Future<void> showEventEditor(
  BuildContext context,
  AppController c,
  Palette p,
  FixedEvent? editing,
) async {
  final base = editing?.copy() ??
      FixedEvent(
        id: newId(),
        title: '',
        start: 8 * 60,
        end: 9 * 60,
        weekdays: {1, 2, 3, 4, 5, 6, 7},
        color: 0,
      );
  final titleCtrl = TextEditingController(text: base.title);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        Future<void> pickTime({required bool isStart}) async {
          final current = isStart ? base.start : base.end;
          final t = await showTimePicker(
            context: ctx,
            initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
            builder: (c2, child) => MediaQuery(
              data: MediaQuery.of(c2).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
          );
          if (t != null) {
            setSt(() {
              final m = t.hour * 60 + t.minute;
              if (isStart) {
                base.start = m;
              } else {
                base.end = m;
              }
            });
          }
        }

        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(editing == null ? '新建固定事件' : '编辑固定事件',
                    style: TextStyle(
                        color: p.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  autofocus: editing == null,
                  style: TextStyle(color: p.ink, fontSize: 14),
                  decoration: const InputDecoration(hintText: '睡眠 / 早饭 / 上课'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _TimeButton(
                        label: '开始',
                        value: hhmm(base.start),
                        palette: p,
                        onTap: () => pickTime(isStart: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TimeButton(
                        label: '结束',
                        value: hhmm(base.end),
                        palette: p,
                        onTap: () => pickTime(isStart: false),
                      ),
                    ),
                  ],
                ),
                if (base.end <= base.start)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('结束早于开始，将按「跨到第二天」处理',
                        style: TextStyle(color: p.inkMuted, fontSize: 10.5)),
                  ),
                const SizedBox(height: 14),
                Text('重复', style: TextStyle(color: p.inkMuted, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text('周${weekdayLabel(d)}'),
                        selected: base.weekdays.contains(d),
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) => setSt(() {
                          if (v) {
                            base.weekdays.add(d);
                          } else {
                            base.weekdays.remove(d);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('颜色与图标', style: TextStyle(color: p.inkMuted, fontSize: 12)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 10,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, i) {
                      final bc = blockColor(p, i);
                      final sel = base.color == i;
                      return GestureDetector(
                        onTap: () => setSt(() => base.color = i),
                        child: Container(
                          width: 30,
                          decoration: BoxDecoration(
                            color: bc.fill,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sel ? bc.strong : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final k in _iconChoices)
                      GestureDetector(
                        onTap: () => setSt(() => base.icon = k),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: base.icon == k
                                ? p.accent.withValues(alpha: 0.16)
                                : p.surfaceAlt,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: base.icon == k ? p.accent : p.line,
                            ),
                          ),
                          child: Icon(iconFor(k),
                              size: 17,
                              color: base.icon == k ? p.accent : p.inkMuted),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (editing != null)
                      TextButton.icon(
                        onPressed: () {
                          c.deleteEvent(editing.id);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline, size: 17),
                        label: const Text('删除'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty || base.weekdays.isEmpty) return;
                        base.title = title;
                        if (editing == null) {
                          c.addEvent(base);
                        } else {
                          c.updateEvent(base);
                        }
                        Navigator.pop(ctx);
                      },
                      child: const Text('保存'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  titleCtrl.dispose();
}

class _TimeButton extends StatelessWidget {
  final String label;
  final String value;
  final Palette palette;
  final VoidCallback onTap;

  const _TimeButton({
    required this.label,
    required this.value,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: p.inkMuted, fontSize: 11)),
            const Spacer(),
            Text(value,
                style: TextStyle(
                    color: p.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
  }
}
