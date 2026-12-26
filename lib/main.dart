import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/menu_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // 横屏锁定：游戏是横向世界，竖屏只会把画面缩成一条。
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const AngryBirdsApp());
}

class AngryBirdsApp extends StatelessWidget {
  const AngryBirdsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '愤怒的小鸟',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFFE23B2E),
        scaffoldBackgroundColor: const Color(0xFF6EC6F2),
      ),
      home: const MenuScreen(),
    );
  }
}
