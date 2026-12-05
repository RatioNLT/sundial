// Sundial — 待办池 / 灵活任务
import 'package:flutter/material.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';
import 'timeline.dart' show TaskGhost;

class PoolPanel extends StatelessWidget {
  final AppController c;
  final Palette palette;
  final bool compact; // 手机底部抽屉（长按拖动 + 点选落位）
  final bool immediateDrag; // 平板：直接拖拽
  final String? placingTaskId;
  final ValueChanged<Task> onSelect;

  const PoolPanel({
    super.key,
    required this.c,
    required this.palette,
    required this.onSelect,
    this.compact = false,
    this.immediateDrag = false,
    this.placingTaskId,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final open = c.schedule.tasks.where((t) => !t.done).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    final done = c.schedule.tasks.where((t) => t.done).toList();
    final planned = c.schedule.placements.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, compact ? 8 : 14, 10, 6),
          child: Row(
            children: [
              if (compact)
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: p.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Text('待办池',
                  style: TextStyle(
                      color: p.ink, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('${open.length} 项 · 已排 $planned',
                  style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
              const Spacer(),
              IconButton(
                tooltip: '新建任务',
                onPressed: () => showAddTaskDialog(context, c, p),
                icon: const Icon(Icons.add_circle_outline, size: 22),
                color: p.accent,
              ),
            ],
          ),
        ),
        if (compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 13, color: p.inkMuted),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '点任务 → 再点时间轴落位；也可长按拖到时间轴',
                    style: TextStyle(color: p.inkMuted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: open.isEmpty && done.isEmpty
              ? _empty(p)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  children: [
                    for (final t in open)
                      _TaskTile(
                        task: t,
                        palette: p,
                        compact: compact,
                        immediateDrag: !compact && immediateDrag,
                        selected: placingTaskId == t.id,
                        onTap: () => onSelect(t),
                        onLongMenu: () => _taskMenu(context, c, p, t),
                      ),
                    if (done.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                        child: Text('已完成 ${done.length}',
                            style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                      ),
                      for (final t in done)
                        _TaskTile(
                          task: t,
                          palette: p,
                          compact: compact,
                          immediateDrag: !compact && immediateDrag,
                          selected: false,
                          onTap: () => onSelect(t),
                          onLongMenu: () => _taskMenu(context, c, p, t),
                        ),
                    ],
                    const SizedBox(height: 8),
                    _plannedSection(context, p),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _empty(Palette p) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, color: p.inkMuted, size: 34),
            const SizedBox(height: 10),
            Text('池子空了',
                style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('点右上角 + 加一个灵活任务',
                style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }

  Widget _plannedSection(BuildContext context, Palette p) {
    final placed = c.schedule.placements.where((pl) {
      final t = c.schedule.taskById(pl.taskId);
      return t != null && !t.done;
    }).toList()
      ..sort((a, b) => a.day.compareTo(b.day) != 0
          ? a.day.compareTo(b.day)
          : a.start.compareTo(b.start));
    if (placed.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Text('已排上时间轴',
              style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final pl in placed)
              InputChip(
                label: Text(
                  '${shortDate(pl.day)} ${hhmm(pl.start)} · ${c.schedule.taskById(pl.taskId)!.title}',
                  style: const TextStyle(fontSize: 11),
                ),
                onDeleted: () => c.removePlacement(pl.id),
                deleteIcon: const Icon(Icons.close, size: 13),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _taskMenu(
      BuildContext context, AppController c, Palette p, Task t) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(t.done ? Icons.undo : Icons.check_circle_outline),
              title: Text(t.done ? '标记为未完成' : '标记为完成'),
              onTap: () {
                c.toggleTaskDone(t.id);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('重命名 / 改预估时长'),
              onTap: () {
                Navigator.pop(ctx);
                showAddTaskDialog(context, c, p, editing: t);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('删除任务'),
              subtitle: const Text('会同时移除它在时间轴上的安排'),
              onTap: () {
                c.deleteTask(t.id);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  final Palette palette;
  final bool compact;
  final bool immediateDrag;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongMenu;

  const _TaskTile({
    required this.task,
    required this.palette,
    required this.compact,
    required this.immediateDrag,
    required this.selected,
    required this.onTap,
    required this.onLongMenu,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final bc = blockColor(p, task.color);

    final tile = Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        color: selected ? bc.fill : p.surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: selected ? bc.strong : p.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: task.done ? null : onTap,
        onLongPress: onLongMenu,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 26,
                decoration: BoxDecoration(
                  color: bc.strong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: task.done ? p.inkMuted : p.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        decoration: task.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text('${task.estimate} 分钟',
                            style: TextStyle(color: p.inkMuted, fontSize: 10.5)),
                        if (task.priority > 0) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: (task.priority == 2 ? p.now : bc.strong)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              task.priority == 2 ? '紧急' : '重要',
                              style: TextStyle(
                                fontSize: 9,
                                color: task.priority == 2 ? p.now : bc.strong,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.my_location : Icons.drag_indicator,
                size: 15,
                color: selected ? p.accent : p.inkMuted.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );

    if (task.done) return tile;

    final feedback = TaskGhost(task: task, palette: p);
    final ghost = Opacity(opacity: 0.35, child: tile);

    if (immediateDrag) {
      return Draggable<Task>(
        data: task,
        feedback: feedback,
        childWhenDragging: ghost,
        child: tile,
      );
    }
    return LongPressDraggable<Task>(
      data: task,
      feedback: feedback,
      childWhenDragging: ghost,
      child: tile,
    );
  }
}

Future<void> showAddTaskDialog(
  BuildContext context,
  AppController c,
  Palette p, {
  Task? editing,
}) async {
  final titleCtrl = TextEditingController(text: editing?.title ?? '');
  int estimate = editing?.estimate ?? 30;
  int priority = editing?.priority ?? 0;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(editing == null ? '新建灵活任务' : '编辑任务',
            style: TextStyle(color: p.ink, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                style: TextStyle(color: p.ink, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: '写作业 / 背单词 / 整理错题',
                  isDense: true,
                ),
                onSubmitted: (_) => _submit(ctx, c, editing, titleCtrl.text, estimate, priority),
              ),
              const SizedBox(height: 14),
              Text('预估时长 ${estimate} 分钟',
                  style: TextStyle(color: p.inkMuted, fontSize: 12)),
              Slider(
                value: estimate.toDouble(),
                min: 10,
                max: 240,
                divisions: 46,
                activeColor: p.accent,
                label: '$estimate 分钟',
                onChanged: (v) => setSt(() => estimate = (v / 5).round() * 5),
              ),
              const SizedBox(height: 4),
              Text('优先级', style: TextStyle(color: p.inkMuted, fontSize: 12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < 3; i++)
                    ChoiceChip(
                      label: Text(const ['普通', '重要', '紧急'][i]),
                      selected: priority == i,
                      onSelected: (_) => setSt(() => priority = i),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            onPressed: () =>
                _submit(ctx, c, editing, titleCtrl.text, estimate, priority),
            child: Text(editing == null ? '加入池子' : '保存'),
          ),
        ],
      ),
    ),
  );
}

void _submit(BuildContext ctx, AppController c, Task? editing, String title,
    int estimate, int priority) {
  if (title.trim().isEmpty) return;
  if (editing == null) {
    c.addTask(title: title, estimate: estimate, priority: priority);
  } else {
    c.renameTask(editing.id, title);
    c.setTaskEstimate(editing.id, estimate);
    c.setTaskPriority(editing.id, priority);
  }
  Navigator.pop(ctx);
}
