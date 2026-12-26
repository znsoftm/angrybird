import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/menu_screen.dart';
import 'update/update_dialog.dart';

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

final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

class AngryBirdsApp extends StatefulWidget {
  const AngryBirdsApp({super.key});

  @override
  State<AngryBirdsApp> createState() => _AngryBirdsAppState();
}

class _AngryBirdsAppState extends State<AngryBirdsApp> {
  @override
  void initState() {
    super.initState();
    // 启动后静默检查一次更新：有新版才弹窗，没网/失败不打扰。
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      final ctx = _navKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      await checkForUpdates(ctx, manual: false);
    });
  }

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
      navigatorKey: _navKey,
      home: const MenuScreen(),
    );
  }
}
