import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:angry_birds/main.dart';

void main() {
  testWidgets('菜单显示标题和按钮', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const AngryBirdsApp());
    // 启动后的更新检查有一个 2 秒延迟计时器，推进时钟让它触发完。
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('愤怒的小鸟'), findsWidgets);
    expect(find.text('开始游戏'), findsOneWidget);
    expect(find.text('玩法说明'), findsOneWidget);
  });

  testWidgets('可以进入关卡选择并看到全部关卡', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const AngryBirdsApp());
    await tester.tap(find.text('开始游戏'));
    await tester.pumpAndSettle();
    // 让启动后的 2 秒更新检查计时器走完，避免测试结束时仍有未决定时器。
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('选择关卡'), findsOneWidget);
    expect(find.text('初来乍到'), findsOneWidget);
  });
}
