// 移动端 / 桌面端：待办写成沙盒里的单个 .md 文件
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class MdBackend {
  static const defaultContent = '''
# 待办

- [ ] 把「写作业」拖到周六上午
- [ ] 周末读完《xxx》第三章
- [x] 睡前把手机放远一点

> 这一页是单个 Markdown 文件，随便写。
''';

  static Future<String> path() async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/todo.md';
  }

  static Future<String> read() async {
    final f = File(await path());
    if (!await f.exists()) {
      await f.writeAsString(defaultContent);
      return defaultContent;
    }
    return f.readAsString();
  }

  static Future<void> write(String content) async {
    final f = File(await path());
    await f.writeAsString(content);
  }

  static Future<void> clear() async {
    final f = File(await path());
    if (await f.exists()) await f.delete();
  }
}
