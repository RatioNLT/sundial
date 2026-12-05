// Sundial — 极简 To-Do List（单个 .md 文件，渲染 + 勾选 + 纯文本编辑）
import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';

class MarkdownTodoPage extends StatefulWidget {
  final AppController c;
  final Palette palette;

  const MarkdownTodoPage({super.key, required this.c, required this.palette});

  @override
  State<MarkdownTodoPage> createState() => _MarkdownTodoPageState();
}

class _MarkdownTodoPageState extends State<MarkdownTodoPage> {
  late TextEditingController _edit;
  bool _editing = false;
  String? _pathHint;

  AppController get c => widget.c;
  Palette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    _edit = TextEditingController(text: c.todoMd);
    _loadPath();
  }

  Future<void> _loadPath() async {
    try {
      final path = await MdFile.path();
      if (mounted) setState(() => _pathHint = path);
    } catch (_) {
      if (mounted) setState(() => _pathHint = 'localStorage:sundial.todo.md');
    }
  }

  @override
  void dispose() {
    _edit.dispose();
    super.dispose();
  }

  Future<void> _toggle(int lineIndex, bool value) async {
    final lines = c.todoMd.split('\n');
    if (lineIndex >= lines.length) return;
    final line = lines[lineIndex];
    final m = RegExp(r'^(\s*[-*+]\s+)\[([ xX])\](\s.*)$').firstMatch(line);
    if (m == null) return;
    lines[lineIndex] = '${m.group(1)}[${value ? 'x' : ' '}]${m.group(3)}';
    final next = lines.join('\n');
    await c.saveTodo(next);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = _parseTodos(c.todoMd);
    final done = items.where((e) => e.done).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('待办'),
        actions: [
          if (!_editing)
            IconButton(
              tooltip: '纯文本编辑',
              icon: const Icon(Icons.edit_note),
              onPressed: () {
                _edit.text = c.todoMd;
                setState(() => _editing = true);
              },
            )
          else ...[
            TextButton(
              onPressed: () {
                setState(() {
                  _editing = false;
                  _edit.text = c.todoMd;
                });
              },
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                await c.saveTodo(_edit.text);
                if (mounted) setState(() => _editing = false);
              },
              child: const Text('保存'),
            ),
          ],
        ],
      ),
      body: _editing
          ? _editor()
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              children: [
                if (items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Text('$done / ${items.length} 完成',
                            style: TextStyle(color: p.inkMuted, fontSize: 11.5)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: items.isEmpty ? 0 : done / items.length,
                              minHeight: 3,
                              backgroundColor: p.surfaceAlt,
                              color: p.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ..._renderLines(c.todoMd),
                const SizedBox(height: 18),
                Text(
                  '文件：${_pathHint ?? '…'}',
                  style: TextStyle(
                      color: p.inkMuted.withValues(alpha: 0.7), fontSize: 9.5),
                ),
              ],
            ),
    );
  }

  Widget _editor() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Column(
        children: [
          Expanded(
            child: TextField(
              controller: _edit,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: TextStyle(
                color: p.ink,
                fontSize: 13.5,
                height: 1.5,
                fontFamily: 'monospace',
                fontFamilyFallback: const ['Roboto Mono', 'Menlo'],
              ),
              decoration: const InputDecoration(
                hintText: '- [ ] 新的一条\n- [x] 已经做过的\n# 标题也可以写',
                alignLabelWithHint: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '单个 .md 文件 · 支持 - [ ] / - [x]',
                  style: TextStyle(color: p.inkMuted, fontSize: 10.5),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _edit.text = '- [ ] ';
                }),
                icon: const Icon(Icons.add, size: 15),
                label: const Text('新一条'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _renderLines(String md) {
    final lines = md.split('\n');
    final out = <Widget>[];
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trimRight();

      if (trimmed.trim().isEmpty) {
        out.add(const SizedBox(height: 8));
        i++;
        continue;
      }

      final todo = _todoRegex.firstMatch(trimmed);
      if (todo != null) {
        final checked = todo.group(2)!.toLowerCase() == 'x';
        final text = todo.group(3)!.trim();
        final idx = i;
        out.add(_TodoRow(
          text: text,
          checked: checked,
          palette: p,
          onChanged: (v) => _toggle(idx, v),
        ));
        i++;
        continue;
      }

      if (trimmed.startsWith('#')) {
        final level = trimmed.split(' ').first.length;
        final text = trimmed.replaceFirst(RegExp(r'^#+\s*'), '');
        out.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            text,
            style: TextStyle(
              color: p.ink,
              fontSize: level <= 1 ? 18 : (level == 2 ? 15.5 : 13.5),
              fontWeight: FontWeight.w700,
            ),
          ),
        ));
        i++;
        continue;
      }

      if (trimmed.startsWith('>')) {
        out.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: p.line, width: 2.5)),
          ),
          child: Text(
            trimmed.replaceFirst(RegExp(r'^>\s?'), ''),
            style: TextStyle(
                color: p.inkMuted, fontSize: 12, fontStyle: FontStyle.italic),
          ),
        ));
        i++;
        continue;
      }

      if (RegExp(r'^\s*[-*+]\s+').hasMatch(trimmed)) {
        out.add(Padding(
          padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, right: 8),
                child: Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                      color: p.inkMuted, shape: BoxShape.circle),
                ),
              ),
              Expanded(child: _inline(trimmed.replaceFirst(RegExp(r'^\s*[-*+]\s+'), ''))),
            ],
          ),
        ));
        i++;
        continue;
      }

      out.add(Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 2),
        child: _inline(trimmed),
      ));
      i++;
    }
    return out;
  }

  /// 极简行内 Markdown：**粗体** / `代码` / *斜体*
  Widget _inline(String text) {
    final spans = <TextSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*|`(.+?)`|(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)');
    var last = 0;
    for (final m in pattern.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      if (m.group(1) != null) {
        spans.add(TextSpan(
            text: m.group(1),
            style: const TextStyle(fontWeight: FontWeight.w700)));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(
          text: m.group(2),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            backgroundColor: p.surfaceAlt,
          ),
        ));
      } else if (m.group(3) != null) {
        spans.add(TextSpan(
            text: m.group(3),
            style: const TextStyle(fontStyle: FontStyle.italic)));
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(
      TextSpan(
        children: spans,
        style: TextStyle(color: p.ink, fontSize: 13, height: 1.45),
      ),
    );
  }

  static final _todoRegex = RegExp(r'^(\s*[-*+]\s+)\[([ xX])\](\s.*)$');
}

class _TodoRow extends StatelessWidget {
  final String text;
  final bool checked;
  final Palette palette;
  final ValueChanged<bool> onChanged;

  const _TodoRow({
    required this.text,
    required this.checked,
    required this.palette,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!checked),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              height: 20,
              child: Checkbox(
                value: checked,
                onChanged: (v) => onChanged(v ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: p.line, width: 1.6),
                activeColor: p.accent,
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  text,
                  style: TextStyle(
                    color: checked ? p.inkMuted : p.ink,
                    fontSize: 13,
                    height: 1.4,
                    decoration: checked ? TextDecoration.lineThrough : null,
                    decorationColor: p.inkMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoItem {
  final bool done;
  const _TodoItem(this.done);
}

List<_TodoItem> _parseTodos(String md) {
  final re = RegExp(r'^\s*[-*+]\s+\[([ xX])\]', multiLine: true);
  return re
      .allMatches(md)
      .map((m) => _TodoItem(m.group(1)!.toLowerCase() == 'x'))
      .toList();
}
