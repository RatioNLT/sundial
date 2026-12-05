// Sundial — 时间轴（列数可变、拖放排期、时间流逝线）
import 'dart:async';
import 'dart:ui' show FontFeature;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';

const double kHourHeight = 56;
const double kGutterWidth = 44;
const double kHeaderHeight = 56;
const double kMinColWidth = 118;
const double kDayHeight = kHourHeight * 24;

double yForMinute(int minute) => minute / 60 * kHourHeight;

int minuteForY(double y) => (y / kHourHeight * 60).round();

class Timeline extends StatefulWidget {
  final AppController c;
  final bool interactive;
  final ValueChanged<TimelineBlock>? onTapBlock;
  final void Function(DateTime day, int minute)? onTapSlot;

  const Timeline({
    super.key,
    required this.c,
    this.interactive = true,
    this.onTapBlock,
    this.onTapSlot,
  });

  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline> {
  final _v = ScrollController();
  final _h = ScrollController();
  Timer? _ticker;
  bool _didAutoScroll = false;

  AppController get c => widget.c;
  Palette get p => paletteOf(c.settings.themeId);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _v.dispose();
    _h.dispose();
    super.dispose();
  }

  void _autoScrollToNow() {
    if (_didAutoScroll) return;
    if (!_v.hasClients) return;
    final now = DateTime.now();
    final target = yForMinute(now.hour * 60 + now.minute) - 140;
    final max = _v.position.maxScrollExtent;
    _v.jumpTo(target.clamp(0, max));
    _didAutoScroll = true;
  }

  @override
  Widget build(BuildContext context) {
    final days = c.settings.days;
    final today = dateOnly(DateTime.now());

    return LayoutBuilder(builder: (context, cons) {
      final avail = cons.maxWidth - kGutterWidth;
      final colW = math.max(kMinColWidth, avail / days.length);
      final contentW = kGutterWidth + colW * days.length;
      final bodyH = math.max(160.0, cons.maxHeight - kHeaderHeight);

      WidgetsBinding.instance.addPostFrameCallback((_) => _autoScrollToNow());

      final header = SizedBox(
        height: kHeaderHeight,
        width: contentW,
        child: Row(
          children: [
            const SizedBox(width: kGutterWidth),
            for (final d in days)
              SizedBox(
                width: colW,
                child: _DayHeader(
                  day: d,
                  isToday: dateKey(d) == dateKey(today),
                  palette: p,
                  freeMinutes: c.schedule.freeMinutes(d),
                ),
              ),
          ],
        ),
      );

      final body = SizedBox(
        height: bodyH,
        width: contentW,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: kGutterWidth, height: kDayHeight, child: _Gutter(palette: p)),
            for (final d in days)
              SizedBox(
                width: colW,
                height: kDayHeight,
                child: _DayColumn(
                  key: ValueKey('col_${dateKey(d)}'),
                  controller: c,
                  day: d,
                  palette: p,
                  interactive: widget.interactive,
                  placingTaskId: c.placingTaskId,
                  onTapSlot: widget.onTapSlot,
                  onTapBlock: widget.onTapBlock,
                ),
              ),
          ],
        ),
      );

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _h,
        child: SizedBox(
          width: math.max(contentW, cons.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              Expanded(
                child: SingleChildScrollView(
                  controller: _v,
                  child: body,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ------------------------------------------------------------------ 表头

class _DayHeader extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final Palette palette;
  final int freeMinutes;

  const _DayHeader({
    required this.day,
    required this.isToday,
    required this.palette,
    required this.freeMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final color = isToday ? p.accent : p.ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Text(
                dayLabel(day),
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                shortDate(day),
                style: TextStyle(color: p.inkMuted, fontSize: 11.5),
              ),
              if (isToday) ...[
                const SizedBox(width: 6),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '空闲 ${_fmt(freeMinutes)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.inkMuted, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  String _fmt(int m) {
    final h = m ~/ 60;
    final mm = m % 60;
    return mm == 0 ? '${h}h' : '${h}h${mm}m';
  }
}

// ------------------------------------------------------------------ 左侧刻度

class _Gutter extends StatelessWidget {
  final Palette palette;
  const _Gutter({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        for (var h = 1; h < 24; h++)
          Positioned(
            top: yForMinute(h * 60) - 7,
            right: 6,
            child: Text(
              two(h),
              style: TextStyle(
                color: p.inkMuted,
                fontSize: 10,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        Positioned(
          top: 0,
          right: 6,
          child: Text(
            '00',
            style: TextStyle(color: p.inkMuted.withValues(alpha: 0.5), fontSize: 10),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ 单日列

class _DayColumn extends StatefulWidget {
  final AppController controller;
  final DateTime day;
  final Palette palette;
  final bool interactive;
  final String? placingTaskId;
  final ValueChanged<TimelineBlock>? onTapBlock;
  final void Function(DateTime day, int minute)? onTapSlot;

  const _DayColumn({
    super.key,
    required this.controller,
    required this.day,
    required this.palette,
    required this.interactive,
    this.placingTaskId,
    this.onTapBlock,
    this.onTapSlot,
  });

  @override
  State<_DayColumn> createState() => _DayColumnState();
}

class _DayColumnState extends State<_DayColumn> {
  final _stackKey = GlobalKey();
  bool _hovering = false;

  AppController get c => widget.controller;
  Palette get p => widget.palette;

  int _minuteAt(Offset globalOffset, {double dyAdjust = 0}) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return 0;
    final local = box.globalToLocal(globalOffset + Offset(0, dyAdjust));
    final raw = minuteForY(local.dy);
    return snapTo(raw, c.settings.snapMinutes).clamp(0, kDayMinutes - 5);
  }

  void _dropTask(Task task, Offset globalOffset) {
    if (!widget.interactive) return;
    final minute = _minuteAt(globalOffset, dyAdjust: 16);
    c.placeTask(task.id, widget.day, minute);
  }

  void _placeSelectedAt(double localY) {
    final id = widget.placingTaskId;
    if (id == null) return;
    final raw = minuteForY(localY);
    c.placeTask(id, widget.day, snapTo(raw, c.settings.snapMinutes).clamp(0, kDayMinutes - 5));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final blocks = c.schedule.blocksOn(widget.day);
    final laid = Schedule.layout(blocks);
    final now = DateTime.now();
    final isToday = dateKey(widget.day) == dateKey(dateOnly(now));
    final nowMin = now.hour * 60 + now.minute;
    final placing = widget.placingTaskId != null;

    final grid = Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          left: BorderSide(color: p.line),
          top: BorderSide(color: p.line),
        ),
      ),
      child: Stack(
        key: _stackKey,
        children: [
          // 小时网格
          for (var h = 0; h < 24; h++) ...[
            Positioned(
              top: yForMinute(h * 60),
              left: 0,
              right: 0,
              child: Container(height: 1, color: p.line.withValues(alpha: 0.7)),
            ),
            Positioned(
              top: yForMinute(h * 60 + 30),
              left: 0,
              right: 0,
              child: Container(height: 0.5, color: p.line.withValues(alpha: 0.35)),
            ),
          ],
          // 块
          ..._buildLaid(laid, p),
          // 时间流逝：已过去部分虚化
          if (isToday && c.settings.showNowLine)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: yForMinute(nowMin),
              child: IgnorePointer(
                child: Container(
                  color: p.bg.withValues(alpha: 0.62),
                ),
              ),
            ),
          if (isToday && c.settings.showNowLine) _nowLine(p, nowMin),
          if (placing)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: p.accent.withValues(alpha: 0.5), width: 1.5),
                    color: p.accent.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    Widget target = DragTarget<Task>(
      onWillAcceptWithDetails: (d) => widget.interactive,
      onMove: (_) {
        if (!_hovering) setState(() => _hovering = true);
      },
      onLeave: (_) {
        if (_hovering) setState(() => _hovering = false);
      },
      onAcceptWithDetails: (d) {
        setState(() => _hovering = false);
        _dropTask(d.data, d.offset);
      },
      builder: (context, candidate, rejected) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            if (placing) {
              _placeSelectedAt(d.localPosition.dy);
            } else if (widget.onTapSlot != null) {
              final raw = minuteForY(d.localPosition.dy);
              widget.onTapSlot!(widget.day, snapTo(raw, c.settings.snapMinutes));
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              border: Border.all(
                color: _hovering ? p.accent.withValues(alpha: 0.7) : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: grid,
          ),
        );
      },
    );

    return target;
  }

  List<Widget> _buildLaid(List<LaidBlock> laid, Palette p) {
    final out = <Widget>[];
    for (final lb in laid) {
      final align = lb.lanes == 1
          ? Alignment.centerLeft
          : Alignment(-1 + 2 * lb.lane / (lb.lanes - 1), 0);
      out.add(Positioned(
        top: yForMinute(lb.block.start) + 1,
        height: math.max(yForMinute(lb.block.duration) - 2, 8),
        left: 0,
        right: 0,
        child: FractionallySizedBox(
          widthFactor: 1 / lb.lanes,
          alignment: align,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, right: 3),
            child: _BlockChip(
              block: lb.block,
              palette: p,
              onTap: widget.onTapBlock,
            ),
          ),
        ),
      ));
    }
    return out;
  }

  Widget _nowLine(Palette p, int nowMin) {
    return Positioned(
      top: yForMinute(nowMin),
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(left: 0),
              decoration: BoxDecoration(color: p.now, shape: BoxShape.circle),
            ),
            Expanded(child: Container(height: 1.4, color: p.now)),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ 时间块

class _BlockChip extends StatelessWidget {
  final TimelineBlock block;
  final Palette palette;
  final ValueChanged<TimelineBlock>? onTap;

  const _BlockChip({required this.block, required this.palette, this.onTap});

  @override
  Widget build(BuildContext context) {
    final bc = blockColor(palette, block.color);
    final hpx = yForMinute(block.duration);
    final compact = hpx < 34;
    final veryCompact = hpx < 22;
    final isFixed = block.kind == 'fixed';

    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(block),
      child: Container(
        decoration: BoxDecoration(
          color: bc.fill,
          borderRadius: BorderRadius.circular(compact ? 6 : 9),
          border: Border(
            left: BorderSide(color: bc.strong, width: 3),
            top: BorderSide(color: bc.strong.withValues(alpha: 0.25)),
            right: BorderSide(color: bc.strong.withValues(alpha: 0.25)),
            bottom: BorderSide(color: bc.strong.withValues(alpha: 0.25)),
          ),
        ),
        padding: EdgeInsets.fromLTRB(6, veryCompact ? 0 : 4, 4, 2),
        child: veryCompact
            ? Row(
                children: [
                  Flexible(
                    child: Text(
                      block.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: bc.onColor,
                        fontSize: 10,
                        height: 1.1,
                        fontWeight: isFixed ? FontWeight.w500 : FontWeight.w600,
                        decoration: block.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    block.title,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: bc.onColor,
                      fontSize: compact ? 10.5 : 12,
                      height: 1.15,
                      fontWeight: isFixed ? FontWeight.w500 : FontWeight.w600,
                      decoration: block.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (!compact)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${hhmm(block.start)}–${hhmm(block.end)}',
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          color: bc.onColor.withValues(alpha: 0.72),
                          fontSize: 9.5,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// 拖拽时跟随手指的幽灵块。
class TaskGhost extends StatelessWidget {
  final Task task;
  final Palette palette;
  const TaskGhost({super.key, required this.task, required this.palette});

  @override
  Widget build(BuildContext context) {
    final bc = blockColor(palette, task.color);
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 168,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bc.fill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: bc.strong, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.drag_indicator, size: 14, color: bc.strong),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: bc.onColor, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
