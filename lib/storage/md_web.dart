// Web：没有文件系统，待办落到 localStorage（键 sundial.todo.md）
import 'package:shared_preferences/shared_preferences.dart';

class MdBackend {
  static const _key = 'sundial.todo.md';

  static const defaultContent = '''
# 待办

- [ ] 把「写作业」拖到周六上午
- [ ] 周末读完《xxx》第三章
- [x] 睡前把手机放远一点

> 这一页是单个 Markdown 文件，随便写。
''';

  static Future<String> path() async => 'localStorage:$_key';

  static Future<String> read() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_key);
    if (v == null) {
      await prefs.setString(_key, defaultContent);
      return defaultContent;
    }
    return v;
  }

  static Future<void> write(String content) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, content);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
