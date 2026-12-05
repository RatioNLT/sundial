// Sundial — 响应式外壳：手机（时间轴 + 底部待办抽屉）/ 平板（时间轴 + 常驻待办池）
import 'package:flutter/material.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';
import 'countdown.dart';
import 'events.dart';
import 'pool.dart';
import 'settings.dart';
import 'timeline.dart';
import 'todo.dart';

class HomePage extends StatefulWidget {
  final AppController c;

  const HomePage({super.key, required this.c});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AppController get c => widget.c;
  bool _poolOpen = false;

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(milliseconds: 1600),
      ));
  }

  Future<void> _openPoolSheet(Palette p) async {
    setState(() => _poolOpen = true);
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.56,
        child: PoolPanel(
          c: c,
          palette: p,
          compact: true,
          placingTaskId: c.placingTaskId,
          onSelect: (t) {
            Navigator.pop(ctx);
            setState(() => c.placingTaskId = t.id);
            _toast('点时间轴空白处放下「${t.title}」');
          },
        ),
      ),
    );
    if (mounted) setState(() => _poolOpen = false);
  }

  void _cycleTheme() {
    const order = ['light', 'dark', 'oled'];
    final i = order.indexOf(c.settings.themeId);
    final next = order[(i + 1) % order.length];
    c.setTheme(next);
    _toast('主题：${paletteOf(next).name}');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final p = paletteOf(c.settings.themeId);
        final wide = MediaQuery.of(context).size.width >= 880;

        final timeline = Timeline(
          c: c,
          interactive: true,
          onTapBlock: (block) => _onTapBlock(block, p),
          onTapSlot: (day, minute) => _onTapSlot(day, minute, p),
        );

        final content = Column(
          children: [
            CountdownStrip(c: c, palette: p, compact: !wide),
            if (c.placingTaskId != null) _placingBanner(p),
            Expanded(child: timeline),
          ],
        );

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.accent, width: 1.6),
                  ),
                  child: Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: 2,
                      height: 7,
                      color: p.accent,
                      margin: const EdgeInsets.only(bottom: 4),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Text('日晷'),
                const SizedBox(width: 8),
                Text(
                  wide ? 'Sundial · 平板' : 'Sundial',
                  style: TextStyle(
                      color: p.inkMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w400),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: '切换主题',
                onPressed: _cycleTheme,
                icon: Icon(
                  c.settings.themeId == 'light'
                      ? Icons.light_mode_outlined
                      : (c.settings.themeId == 'oled'
                          ? Icons.contrast
                          : Icons.dark_mode_outlined),
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: '待办 Markdown',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => MarkdownTodoPage(c: c, palette: p)),
                ),
                icon: const Icon(Icons.checklist_rtl, size: 20),
              ),
              IconButton(
                tooltip: '设置',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SettingsPage(c: c, palette: p)),
                ),
                icon: const Icon(Icons.tune, size: 20),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: wide
                ? Row(
                    children: [
                      Expanded(child: content),
                      _PoolRail(c: c, palette: p, onSelect: (t) {
                        setState(() => c.placingTaskId = t.id);
                        _toast('点时间轴空白处放下「${t.title}」，或直接拖过去');
                      }, placingTaskId: c.placingTaskId),
                    ],
                  )
                : content,
          ),
          floatingActionButton: wide
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: c.placingTaskId != null ? p.surface : p.accent,
                  foregroundColor: c.placingTaskId != null
                      ? p.ink
                      : (p.brightness == Brightness.dark
                          ? Colors.black
                          : Colors.white),
                  onPressed: () {
                    if (c.placingTaskId != null) {
                      setState(() => c.placingTaskId = null);
                      return;
                    }
                    _openPoolSheet(p);
                  },
                  icon: Icon(
                    c.placingTaskId != null
                        ? Icons.close
                        : (_poolOpen ? Icons.keyboard_arrow_down : Icons.drag_indicator),
                    size: 20,
                  ),
                  label: Text(c.placingTaskId != null ? '取消落位' : '排期'),
                ),
        );
      },
    );
  }

  Widget _placingBanner(Palette p) {
    final t = c.schedule.taskById(c.placingTaskId!);
    return Container(
      color: p.accent.withValues(alpha: 0.12),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Row(
        children: [
          Icon(Icons.my_location, size: 15, color: p.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '点时间轴空白处放下「${t?.title ?? ''}」· ${t?.estimate ?? 30} 分钟',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.accent, fontSize: 11.5),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => c.placingTaskId = null),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  Future<void> _onTapBlock(TimelineBlock block, Palette p) async {
    if (block.kind == 'fixed') {
      final e = c.schedule.events.firstWhere(
        (x) => x.id == block.refId,
        orElse: () => FixedEvent(
            id: '', title: '', start: 0, end: 1, weekdays: const {}),
      );
      if (e.id.isEmpty) return;
      await showEventEditor(context, c, p, e);
      return;
    }

    final placement = c.schedule.placementById(block.id);
    if (placement == null) return;
    final task = c.schedule.taskById(placement.taskId);

    await showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(task?.title ?? '任务',
                  style: TextStyle(
                      color: p.ink, fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${shortDate(placement.day)} ${hhmm(placement.start)}–${hhmm(placement.end)}',
                style: TextStyle(color: p.inkMuted, fontSize: 11.5),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(task?.done == true
                  ? Icons.undo
                  : Icons.check_circle_outline),
              title: Text(task?.done == true ? '标记为未完成' : '完成这项'),
              onTap: () {
                if (task != null) c.toggleTaskDone(task.id);
                Navigator.pop(ctx);
              },
            ),
            Row(
              children: [
                const SizedBox(width: 8),
                Text('时长', style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    c.resizePlacement(placement.id, placement.duration - 15);
                    Navigator.pop(ctx);
                  },
                  child: const Text('-15 分钟'),
                ),
                TextButton(
                  onPressed: () {
                    c.resizePlacement(placement.id, placement.duration + 15);
                    Navigator.pop(ctx);
                  },
                  child: const Text('+15 分钟'),
                ),
                const SizedBox(width: 8),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('移出时间轴'),
              subtitle: const Text('任务回到待办池'),
              onTap: () {
                c.removePlacement(placement.id);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onTapSlot(DateTime day, int minute, Palette p) {
    final id = c.placingTaskId;
    if (id == null) return;
    c.placeTask(id, day, minute);
    setState(() {});
    _toast('已排到 ${shortDate(day)} ${hhmm(minute)}');
  }
}

class _PoolRail extends StatelessWidget {
  final AppController c;
  final Palette palette;
  final ValueChanged<Task> onSelect;
  final String? placingTaskId;

  const _PoolRail({
    required this.c,
    required this.palette,
    required this.onSelect,
    this.placingTaskId,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      width: 306,
      decoration: BoxDecoration(
        color: p.bg,
        border: Border(left: BorderSide(color: p.line)),
      ),
      child: PoolPanel(
        c: c,
        palette: p,
        compact: false,
        immediateDrag: true,
        placingTaskId: placingTaskId,
        onSelect: onSelect,
      ),
    );
  }
}
