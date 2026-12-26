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
    pigs: [
      PigDef(1150, 762, 28),
      PigDef(1150, 596, 28),
    ],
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
    pigs: [
      PigDef(1010, 598, 28),
      PigDef(1350, 598, 28),
    ],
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
];
