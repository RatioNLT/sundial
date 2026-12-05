// Sundial — 倒计时与统计（假期剩余 / 今日剩余可支配），单位可切换
import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../model.dart';
import '../store.dart';
import '../theme.dart';

class CountdownStrip extends StatefulWidget {
  final AppController c;
  final Palette palette;
  final bool compact;

  const CountdownStrip({
    super.key,
    required this.c,
    required this.palette,
    this.compact = false,
  });

  @override
  State<CountdownStrip> createState() => _CountdownStripState();
}

class _CountdownStripState extends State<CountdownStrip> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final p = widget.palette;
    final unit = c.settings.unit;
    final now = DateTime.now();

    final endOfSemester =
        dateOnly(c.settings.semesterEnd).add(const Duration(days: 1));
    final holidayLeft = endOfSemester.difference(now).inSeconds;
    final freeLeftSec = c.schedule.freeLeftToday(now) * 60;
    final totalFreeSec = c.schedule.freeMinutes(dateOnly(now)) * 60;

    return Container(
      padding: EdgeInsets.fromLTRB(12, widget.compact ? 8 : 10, 12, 8),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Metric(
                  palette: p,
                  label: '假期剩余',
                  value: holidayLeft <= 0
                      ? '已结束'
                      : unit.formatSeconds(holidayLeft),
                  icon: Icons.beach_access_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  palette: p,
                  label: '今日剩余可支配',
                  value: unit.formatSeconds(freeLeftSec),
                  subtitle: '全天空闲 ${unit.formatMinutes(totalFreeSec ~/ 60)}',
                  icon: Icons.hourglass_bottom,
                  accent: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 26,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final u in TimeUnit.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _UnitChip(
                      label: u.label,
                      hint: u.hint,
                      selected: unit == u,
                      palette: p,
                      onTap: () => c.setUnit(u),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final Palette palette;
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final bool accent;

  const _Metric({
    required this.palette,
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: accent ? p.accent : p.inkMuted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.inkMuted, fontSize: 10.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: accent ? p.accent : p.ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (subtitle != null)
            Text(subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.inkMuted, fontSize: 9.5)),
        ],
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  final String label;
  final String hint;
  final bool selected;
  final Palette palette;
  final VoidCallback onTap;

  const _UnitChip({
    required this.label,
    required this.hint,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Tooltip(
      message: hint,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? p.accent.withValues(alpha: 0.16) : p.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.accent.withValues(alpha: 0.55) : p.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: selected ? p.accent : p.inkMuted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
