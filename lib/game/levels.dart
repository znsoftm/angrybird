import 'entities.dart';

/// 世界尺寸与地面高度（逻辑坐标）。
const double kWorldW = 1600;
const double kWorldH = 900;
const double kGroundTop = 790;

/// 弹弓锚点（小鸟待发位置）。
const double kAnchorX = 250;
const double kAnchorY = 580;

class BlockDef {
  final double x, y, w, h;
  final BlockMaterial mat;
  const BlockDef(this.x, this.y, this.w, this.h, this.mat);
}

class PigDef {
  final double x, y, r;
  const PigDef(this.x, this.y, [this.r = 28]);
}

class LevelDef {
  final String name;
  final String difficulty;
  final List<BlockDef> blocks;
  final List<PigDef> pigs;
  final List<BirdType> birds;
  const LevelDef({
    required this.name,
    required this.difficulty,
    required this.blocks,
    required this.pigs,
    required this.birds,
  });
}

/// 所有关卡定义（坐标为各物体中心，y 向下）。
const List<LevelDef> kLevels = [
  LevelDef(
    name: '初来乍到',
    difficulty: '入门',
    blocks: [
      BlockDef(1000, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1300, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1150, 637, 360, 26, BlockMaterial.wood),
    ],
    pigs: [PigDef(1150, 762, 28), PigDef(1150, 596, 28)],
    birds: [BirdType.red, BirdType.red, BirdType.red],
  ),
  LevelDef(
    name: '双子塔',
    difficulty: '简单',
    blocks: [
      // 左塔
      BlockDef(970, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1050, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1010, 638, 150, 24, BlockMaterial.wood),
      // 右塔
      BlockDef(1310, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1390, 720, 26, 140, BlockMaterial.wood),
      BlockDef(1350, 638, 150, 24, BlockMaterial.wood),
      // 中央石墩与冰块
      BlockDef(1180, 740, 60, 100, BlockMaterial.stone),
      BlockDef(1180, 670, 60, 40, BlockMaterial.ice),
    ],
    pigs: [PigDef(1010, 598, 28), PigDef(1350, 598, 28)],
    birds: [BirdType.red, BirdType.yellow, BirdType.red],
  ),
  LevelDef(
    name: '石之城堡',
    difficulty: '中等',
    blocks: [
      // 一层石柱与石板
      BlockDef(1000, 710, 34, 160, BlockMaterial.stone),
      BlockDef(1260, 710, 34, 160, BlockMaterial.stone),
      BlockDef(1130, 614, 320, 32, BlockMaterial.stone),
      // 二层木柱与木板
      BlockDef(1060, 528, 26, 140, BlockMaterial.wood),
      BlockDef(1200, 528, 26, 140, BlockMaterial.wood),
      BlockDef(1130, 445, 180, 26, BlockMaterial.wood),
      // 两侧冰柱 + 木头
      BlockDef(930, 740, 30, 100, BlockMaterial.ice),
      BlockDef(930, 660, 70, 60, BlockMaterial.wood),
      BlockDef(1330, 740, 30, 100, BlockMaterial.ice),
      BlockDef(1330, 660, 70, 60, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1130, 570, 28),
      PigDef(1130, 406, 26),
      PigDef(1330, 602, 28),
      PigDef(930, 602, 28),
    ],
    birds: [BirdType.red, BirdType.black, BirdType.yellow, BirdType.red],
  ),
  LevelDef(
    name: '黑鸟空袭',
    difficulty: '困难',
    blocks: [
      // 三个石墩
      BlockDef(1050, 740, 60, 100, BlockMaterial.stone),
      BlockDef(1250, 740, 60, 100, BlockMaterial.stone),
      BlockDef(1450, 740, 60, 100, BlockMaterial.stone),
      // 两块长木板
      BlockDef(1125, 677, 250, 26, BlockMaterial.wood),
      BlockDef(1375, 677, 250, 26, BlockMaterial.wood),
      // 左塔二层
      BlockDef(1070, 634, 24, 60, BlockMaterial.ice),
      BlockDef(1230, 634, 24, 60, BlockMaterial.ice),
      BlockDef(1150, 590, 220, 28, BlockMaterial.stone),
      // 右塔二层
      BlockDef(1310, 634, 24, 60, BlockMaterial.ice),
      BlockDef(1430, 634, 24, 60, BlockMaterial.ice),
      BlockDef(1370, 590, 200, 28, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1150, 634, 30),
      PigDef(1350, 634, 30),
      PigDef(1150, 552, 24),
      PigDef(1370, 552, 24),
    ],
    birds: [BirdType.yellow, BirdType.black, BirdType.black],
  ),
  // ---------------- 第二幕：困难 ~ 地狱 ----------------
  LevelDef(
    name: '三重门',
    difficulty: '困难',
    blocks: [
      // 石柱门 A
      BlockDef(1000, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1100, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1050, 627, 126, 26, BlockMaterial.wood),
      // 石柱门 B
      BlockDef(1180, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1280, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1230, 627, 126, 26, BlockMaterial.wood),
      // 石柱门 C
      BlockDef(1360, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1460, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1410, 627, 126, 26, BlockMaterial.wood),
      // 横跨 A、B 的石板
      BlockDef(1140, 598, 320, 32, BlockMaterial.stone),
      // 右侧冰柱
      BlockDef(1520, 740, 28, 100, BlockMaterial.ice),
      BlockDef(1520, 666, 64, 48, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1050, 762, 28),
      PigDef(1230, 762, 28),
      PigDef(1410, 762, 28),
      PigDef(1140, 556, 26),
    ],
    birds: [BirdType.red, BirdType.yellow, BirdType.black, BirdType.red],
  ),
  LevelDef(
    name: '石柱回廊',
    difficulty: '困难',
    blocks: [
      // 一排石柱
      BlockDef(960, 730, 32, 120, BlockMaterial.stone),
      BlockDef(1100, 730, 32, 120, BlockMaterial.stone),
      BlockDef(1240, 730, 32, 120, BlockMaterial.stone),
      BlockDef(1380, 730, 32, 120, BlockMaterial.stone),
      // 石柱上的长石板
      BlockDef(1170, 653, 480, 34, BlockMaterial.stone),
      // 石板上的木柱与木梁
      BlockDef(1050, 586, 26, 100, BlockMaterial.wood),
      BlockDef(1290, 586, 26, 100, BlockMaterial.wood),
      BlockDef(1170, 524, 300, 24, BlockMaterial.wood),
      // 石板两侧的冰块
      BlockDef(1000, 606, 48, 60, BlockMaterial.ice),
      BlockDef(1340, 606, 48, 60, BlockMaterial.ice),
    ],
    pigs: [
      PigDef(1030, 764, 26),
      PigDef(1170, 764, 26),
      PigDef(1110, 488, 24),
      PigDef(1230, 488, 24),
    ],
    birds: [BirdType.red, BirdType.yellow, BirdType.yellow, BirdType.black],
  ),
  LevelDef(
    name: '铁壁囚笼',
    difficulty: '专家',
    blocks: [
      // 石墙与石顶
      BlockDef(1120, 690, 30, 200, BlockMaterial.stone),
      BlockDef(1300, 690, 30, 200, BlockMaterial.stone),
      BlockDef(1210, 572, 240, 36, BlockMaterial.stone),
      // 左侧冰塔
      BlockDef(1030, 730, 28, 120, BlockMaterial.ice),
      BlockDef(1030, 654, 64, 32, BlockMaterial.wood),
      // 右侧冰塔
      BlockDef(1390, 730, 28, 120, BlockMaterial.ice),
      BlockDef(1390, 654, 64, 32, BlockMaterial.wood),
      BlockDef(1390, 618, 40, 40, BlockMaterial.ice),
    ],
    pigs: [
      PigDef(1175, 764, 26),
      PigDef(1245, 764, 26),
      PigDef(1210, 530, 24),
      PigDef(1030, 614, 24),
    ],
    birds: [BirdType.yellow, BirdType.black, BirdType.black, BirdType.red],
  ),
  LevelDef(
    name: '云端高塔',
    difficulty: '专家',
    blocks: [
      // 底层石柱
      BlockDef(1100, 730, 30, 120, BlockMaterial.stone),
      BlockDef(1200, 730, 30, 120, BlockMaterial.stone),
      BlockDef(1150, 656, 160, 28, BlockMaterial.stone),
      // 二层石柱
      BlockDef(1110, 597, 26, 90, BlockMaterial.stone),
      BlockDef(1190, 597, 26, 90, BlockMaterial.stone),
      BlockDef(1150, 540, 130, 24, BlockMaterial.stone),
      // 三层石柱
      BlockDef(1110, 493, 24, 70, BlockMaterial.stone),
      BlockDef(1190, 493, 24, 70, BlockMaterial.stone),
      BlockDef(1150, 444, 130, 28, BlockMaterial.stone),
    ],
    pigs: [
      PigDef(1150, 764, 26),
      PigDef(1150, 616, 26),
      PigDef(1150, 504, 24),
      PigDef(1150, 406, 24),
    ],
    birds: [BirdType.red, BirdType.yellow, BirdType.yellow, BirdType.red],
  ),
  LevelDef(
    name: '猪猪迷宫',
    difficulty: '专家',
    blocks: [
      // 立柱
      BlockDef(1000, 715, 26, 150, BlockMaterial.wood),
      BlockDef(1150, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1300, 715, 26, 150, BlockMaterial.stone),
      BlockDef(1450, 715, 26, 150, BlockMaterial.wood),
      // 三段屋顶
      BlockDef(1075, 627, 144, 26, BlockMaterial.wood),
      BlockDef(1225, 627, 144, 26, BlockMaterial.wood),
      BlockDef(1375, 627, 144, 26, BlockMaterial.wood),
      // 屋顶装饰
      BlockDef(1225, 588, 52, 52, BlockMaterial.stone),
      BlockDef(1030, 584, 34, 60, BlockMaterial.ice),
      BlockDef(1420, 584, 34, 60, BlockMaterial.ice),
    ],
    pigs: [
      PigDef(1075, 764, 26),
      PigDef(1225, 764, 26),
      PigDef(1375, 764, 26),
      PigDef(1110, 590, 24),
      PigDef(1315, 590, 24),
    ],
    birds: [
      BirdType.yellow,
      BirdType.black,
      BirdType.red,
      BirdType.red,
      BirdType.yellow,
    ],
  ),
  LevelDef(
    name: '连城火线',
    difficulty: '地狱',
    blocks: [
      // 左城：木柱 + 石顶
      BlockDef(1000, 725, 26, 130, BlockMaterial.wood),
      BlockDef(1160, 725, 26, 130, BlockMaterial.wood),
      BlockDef(1080, 644, 200, 32, BlockMaterial.stone),
      // 右城：石柱 + 木顶
      BlockDef(1260, 725, 28, 130, BlockMaterial.stone),
      BlockDef(1420, 725, 28, 130, BlockMaterial.stone),
      BlockDef(1340, 644, 200, 32, BlockMaterial.wood),
      // 两城之间的木桥
      BlockDef(1210, 616, 90, 24, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1040, 766, 24),
      PigDef(1120, 766, 24),
      PigDef(1300, 766, 24),
      PigDef(1380, 766, 24),
      PigDef(1340, 604, 24),
      PigDef(1210, 580, 24),
    ],
    birds: [BirdType.red, BirdType.yellow, BirdType.black, BirdType.yellow],
  ),
  LevelDef(
    name: '钢铁堡垒',
    difficulty: '地狱',
    blocks: [
      // 三根石柱与石顶
      BlockDef(1010, 700, 34, 180, BlockMaterial.stone),
      BlockDef(1220, 700, 40, 180, BlockMaterial.stone),
      BlockDef(1430, 700, 34, 180, BlockMaterial.stone),
      BlockDef(1220, 592, 460, 36, BlockMaterial.stone),
      // 顶层木架
      BlockDef(1100, 519, 24, 110, BlockMaterial.wood),
      BlockDef(1340, 519, 24, 110, BlockMaterial.wood),
      BlockDef(1220, 450, 300, 28, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1085, 766, 24),
      PigDef(1165, 766, 24),
      PigDef(1290, 766, 24),
      PigDef(1370, 766, 24),
      PigDef(1220, 548, 26),
      PigDef(1220, 410, 26),
    ],
    birds: [
      BirdType.yellow,
      BirdType.black,
      BirdType.black,
      BirdType.yellow,
      BirdType.red,
    ],
  ),
  LevelDef(
    name: '终极围城',
    difficulty: '地狱',
    blocks: [
      // 中央主堡
      BlockDef(1150, 710, 32, 160, BlockMaterial.stone),
      BlockDef(1290, 710, 32, 160, BlockMaterial.stone),
      BlockDef(1220, 612, 190, 36, BlockMaterial.stone),
      // 左塔
      BlockDef(1000, 735, 26, 110, BlockMaterial.wood),
      BlockDef(1090, 735, 26, 110, BlockMaterial.wood),
      BlockDef(1045, 666, 140, 28, BlockMaterial.wood),
      // 右塔
      BlockDef(1350, 735, 26, 110, BlockMaterial.wood),
      BlockDef(1440, 735, 26, 110, BlockMaterial.wood),
      BlockDef(1395, 666, 140, 28, BlockMaterial.wood),
    ],
    pigs: [
      PigDef(1195, 766, 24),
      PigDef(1245, 766, 24),
      PigDef(1220, 568, 26),
      PigDef(1045, 764, 26),
      PigDef(1045, 626, 26),
      PigDef(1395, 764, 26),
      PigDef(1395, 626, 26),
    ],
    birds: [
      BirdType.red,
      BirdType.yellow,
      BirdType.yellow,
      BirdType.black,
      BirdType.black,
    ],
  ),
];
