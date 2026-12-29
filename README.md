# 愤怒的小鸟（Flutter 版）

用纯 Flutter + Canvas 自绘实现的《愤怒的小鸟》风格弹射物理游戏：不依赖任何游戏引擎或图片素材，画面全部由 `CustomPainter` 绘制；物理（重力、碰撞、冲量、材质耐久、破坏）为手写实现；音效由脚本程序化合成打包在项目内。

## 运行

```bash
flutter pub get
flutter run            # 桌面 / 模拟器直接运行
flutter run -d chrome  # 浏览器运行
flutter build apk      # 打包 Android 安装包
flutter test           # 运行测试
```

要求 Flutter 3.50+（项目使用 `material_ui` 包作为 Material 组件库）。游戏按 1600×900 逻辑世界绘制，由 `game/viewport.dart` 统一缩放，平板与手机（横屏/竖屏、刘海与安全区）都自适应铺满，UI 点击区域按屏幕尺寸换算成最小可点尺寸。

## 玩法

- 在左侧弹弓上按住小鸟向后拖拽，松手发射；拖拽时显示抛物线预测轨迹。
- 飞行途中点击画面触发小鸟技能：
  - 红鸟：普通弹射；
  - 黄鸟：空中加速冲刺；
  - 黑鸟：引爆炸弹，范围伤害。
- 目标是消灭全部绿猪；木块、石块、冰块有不同的耐久和重量，冰块最脆、石块最硬。
- 每关根据过关时剩余小鸟数评 1~3 星（剩 ≥2 只 3 星，剩 1 只 2 星，否则 1 星），并记录最高分；关卡选择页有重置进度按钮，进度在本次运行内有效。
- 主界面/游戏内都有音效开关，关闭后立即静音。

## 音效

`assets/audio/` 下 15 段 WAV 音效，均由 `tools/gen_sfx.py`（Python 标准库，无外部依赖）合成，随构建一起打包：

| cue | 资源 | 说明 |
|-----|------|------|
| 拉弓 | `slingshot_stretch.wav` | 按拉距连续变调、变音量 |
| 发射 | `slingshot_launch.wav` | 松手弹射 |
| 飞行 | `bird_fly.wav` | 红鸟起飞/飞行 |
| 撞击 | `impact_wood.wav` `impact_stone.wav` `impact_ice.wav` | 鸟或方块砸到对应材质 |
| 碎裂 | `break_wood.wav` `break_stone.wav` `break_ice.wav` | 方块被打碎 |
| 猪 | `pig_hit.wav` `pig_pop.wav` | 被砸中 / 被消灭 |
| 爆炸 | `explosion.wav` | 黑鸟炸弹 |
| 计分 | `score.wav` | 加分飘字 |
| 结算 | `level_clear.wav` `level_fail.wav` | 过关 / 失败 |

`lib/game/audio.dart` 用 `audioplayers` 的 `AudioPool` 预加载音频池：每个音效有固定声道数与最小重放间隔（毫秒），同类音效在短时间内不会无限叠加爆音，拉弓音为单路循环并按拉距实时改速率。音频初始化或播放失败都会被静默吞掉，不会影响游戏流程。

## 关卡

| # | 名称 | 难度 | 设计 |
|---|------|------|------|
| 1 | 初来乍到 | 入门 | 单层木屋，两只猪 |
| 2 | 双子塔 | 简单 | 两座木塔加石/冰混合掩体 |
| 3 | 石之城堡 | 中等 | 石柱加石梁的重型堡垒，顶层木屋 |
| 4 | 黑鸟空袭 | 困难 | 三根石柱支撑大平台，木屋藏在上面，配黑鸟 |
| 5 | 三重门 | 困难 | 三道石柱门廊，门后藏猪，逐层推进 |
| 6 | 石柱回廊 | 困难 | 石柱长廊，猪群躲在柱间的木棚里 |
| 7 | 铁壁囚笼 | 专家 | 石板围成的囚笼，猪关在里面，要从薄弱处破口 |
| 8 | 云端高塔 | 专家 | 石基叠石的高塔，塔身和塔顶各有猪 |
| 9 | 猪猪迷宫 | 专家 | 曲折的木石通道，猪分散在迷宫各处 |
| 10 | 连城火线 | 地狱 | 两座石城加中间木桥，猪守桥头与城下 |
| 11 | 钢铁堡垒 | 地狱 | 三层钢铁堡垒，层层加固 |
| 12 | 终极围城 | 地狱 | 环形石墙围城，内层木屋与冰柱，猪群环形分布 |

## 目录结构

```
lib/
  main.dart                 应用入口与主题
  screens/
    menu_screen.dart        主菜单（开始游戏 / 玩法说明）
    level_select_screen.dart 关卡选择（星级与最高分展示、进度重置）
    game_screen.dart        游戏画面、输入手势、结算弹窗
  game/
    vec.dart                2D 向量
    entities.dart           实体定义（方块材质、小鸟类型、猪、粒子、飘字）
    levels.dart             世界常量与 12 个关卡数据
    physics.dart            手写物理：碰撞检测、冲量求解、位置修正
    game.dart               规则与状态机（拉弓、发射、技能、爆炸、计分、胜负、音效 cue）
    painter.dart            全部画面绘制（天空、山林、弹弓、小鸟、猪、方块、UI）
    audio.dart              音效池（预加载、变调、限流、静音）
    viewport.dart           逻辑世界 → 屏幕的自适应缩放与安全区
    progress.dart           关卡星级/最高分记录
assets/audio/               15 段合成音效（wav）
assets/branding/            应用图标（app_icon.svg 矢量源 + 各平台导出）
tools/gen_sfx.py            音效合成脚本
tools/gen_icon.py           应用图标生成脚本（SVG → 各尺寸 PNG / ico / icns / Android 自适应前景）
test/
  widget_test.dart              菜单与关卡选择的组件测试
  playability_test.dart         随机对局模拟（各关可被击打、前两关可通关）
  playability_smart_test.dart   贪心求解器评估 12 个关卡均可通关
  levels_stability_test.dart    静置 30 秒不塌不伤人（物理稳定性回归）
  render_and_gesture_test.dart  各状态绘制出图 + 拖拽发射组件测试
  paint_launch_test.dart        拉弓/发射绘制回归
  aspect_ratio_test.dart        多种屏幕比例（手机/平板/横竖屏）布局不溢出
  layout_robust_test.dart       极端尺寸/安全区下 UI 布局稳健性
  sfx_test.dart                 音效 cue 与资源打包一致性
```

## 说明

- 进度只保存在内存（`GameProgress`），关闭应用即重置，不读写本地存储，因此无需额外插件权限。
- 物理参数：重力 1500 px/s²，子步长 1/240 s 内做多次顺序冲量迭代，地面为静态平面；方块按材质（木/石/冰）有不同耐久与密度，伤害阈值避免静置自损。
- 画面没有任何外部图片素材；运行期唯一的静态资源是 `assets/audio/` 里由脚本合成的 wav 音效。
- 应用图标（桌面 / 任务栏 / 启动器上那张图）是一只红色小鸟：`assets/branding/app_icon.svg` 是矢量源，`tools/gen_icon.py` 由它生成所有导出件（`app_icon_1024.png`、`app_icon.ico`、`app_icon.icns`、`png/icon_16..512.png`、Android 传统 mipmap 与自适应图标前景 `ic_launcher_foreground.png`、Web favicon/PWA 图标），改图标只改 SVG 再跑一次脚本即可。
- 在线更新：启动时请求 GitHub 最新 Release，有新版本就弹窗，下载 APK 后调起系统安装。**v1.0.2 起改用仓库内固定的 release 签名，与 v1.0.0 / v1.0.1 的 debug 签名不同——装了旧版的设备要先卸载再装，否则系统会拒绝覆盖**；从 v1.0.2 起发的新版之间可以正常覆盖升级。首次在线安装还需要系统里允许「安装未知应用」，授权后回到游戏再点一次「立即安装」。
