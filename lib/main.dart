// Sundial 日晷 — 入口
import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';
import 'ui/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final c = AppController();
  await c.load();
  runApp(SundialApp(c: c));
}

class SundialApp extends StatelessWidget {
  final AppController c;
  const SundialApp({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final p = paletteOf(c.settings.themeId);
        return MaterialApp(
          title: '日晷 Sundial',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(p),
          home: c.ready
              ? HomePage(c: c)
              : Scaffold(
                  backgroundColor: p.bg,
                  body: Center(
                    child: Text('日晷',
                        style: TextStyle(color: p.inkMuted, fontSize: 14)),
                  ),
                ),
        );
      },
    );
  }
}
