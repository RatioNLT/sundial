// 条件导出：有 dart:io 的平台用文件，其余（Web）用 localStorage
export 'md_web.dart' if (dart.library.io) 'md_io.dart';
