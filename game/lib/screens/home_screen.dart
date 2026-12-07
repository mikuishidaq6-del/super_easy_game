import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/food.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/room_painter.dart';
import '../widgets/ui.dart';
import 'activity_screen.dart';
import 'face_input_screen.dart';
import 'records_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

/// 下のタブ（ホーム・うがい・ショップ・きろく）
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          PetRoom(onOpenShop: () => _goTo(2)),
          const ActivityScreen(),
          const ShopScreen(),
          const RecordsScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'ホーム',
            ),
            NavigationDestination(
              icon: Icon(Icons.water_drop_outlined),
              selectedIcon: Icon(Icons.water_drop),
              label: 'うがい',
            ),
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'ショップ',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note),
              label: 'きろく',
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 育成部屋
// ---------------------------------------------------------------------------

/// 部屋の中の配置。画面の大きさだけで決まり、トレイの開け閉めでは変わらない。
class RoomLayout {
  final Size size;
  final double safeTop;

  RoomLayout(this.size, this.safeTop);

  static const side = 12.0;
  static const gap = 10.0;
  static const headerH = 68.0;
  static const needsH = 112.0;
  static const needsW = 176.0;
  static const dockH = 76.0;

  /// トレイ（食べ物の一覧）の高さ。猫はこの上を歩くので、トレイに隠れない
  static const trayH = 92.0;

  double get headerTop => safeTop + 8;
  double get needsTop => headerTop + headerH + gap;
  double get needsBottom => needsTop + needsH;
  double get floorY => max(size.height * 0.5, needsBottom + 28);
  double get dockTop => size.height - side - dockH;

  double get catH => (size.height * 0.24).clamp(120.0, 200.0);
  double get catW => catH * CatImage.aspect;

  // 猫の左上の位置が動ける範囲
  double get catTopMin => max(floorY - catH * 0.45, needsBottom + 8);
  double get catTopMax => max(catTopMin, dockTop - gap - trayH - catH);
  double get catLeftMin => side;
  double get catLeftMax => max(side, size.width - side - catW);

  /// フンが出る範囲
  Rect get poopArea => Rect.fromLTRB(
        side + 8,
        floorY + 14,
        max(side + 9, size.width - side - 40),
        max(floorY + 15, dockTop - gap - 36),
      );

  /// 窓。あいている壁の右側に置く。せまい画面では出さない
  Rect? get window {
    final left = max(needsW + side + 28, size.width * 0.56);
    final right = size.width - 34;
    final top = needsTop + 8;
    final bottom = floorY - 34;
    if (right - left < 90 || bottom - top < 80) return null;
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

class PetRoom extends StatefulWidget {
  final VoidCallback onOpenShop;

  const PetRoom({super.key, required this.onOpenShop});

  @override
  State<PetRoom> createState() => _PetRoomState();
}

class _PetRoomState extends State<PetRoom> with SingleTickerProviderStateMixin {
  final _random = Random();
  Timer? _walkTimer;
  Timer? _environmentTimer;
  Timer? _bubbleTimer;
  late final AnimationController _breath;

  /// 猫の位置（動ける範囲の中の割合 0〜1）
  Offset _cat = const Offset(0.5, 0.6);
  bool _facingRight = false;
  bool _trayOpen = false;
  String? _bubble;
  int _heartsKey = 0;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _walkTimer = Timer.periodic(const Duration(seconds: 5), (_) => _wander());
    _environmentTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) return;
      context.read<GameProvider>().tickPetEnvironment();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 「動きを減らす」設定の人には、呼吸の動きを止める
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _walkTimer?.cancel();
    _environmentTimer?.cancel();
    _bubbleTimer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  void _wander() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    final next = Offset(_random.nextDouble(), _random.nextDouble());
    setState(() {
      if ((next.dx - _cat.dx).abs() > 0.05) _facingRight = next.dx > _cat.dx;
      _cat = next;
    });
  }

  void _say(String text, {bool hearts = false}) {
    _bubbleTimer?.cancel();
    setState(() {
      _bubble = text;
      if (hearts) _heartsKey++;
    });
    _bubbleTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  Future<void> _feed(FoodItem food) async {
    final ok = await context.read<GameProvider>().feedPet(food.id, food.hungerGain);
    if (!mounted) return;
    _say(ok ? '${food.emoji} おいしい！' : 'おなかいっぱい…');
  }

  Future<void> _pat() async {
    final ok = await context.read<GameProvider>().patPet();
    if (!mounted) return;
    if (ok) {
      _say('ゴロゴロ…', hearts: true);
    } else {
      _say('きょうはもう満足。\nまたあしたね');
    }
  }

  Future<void> _clean() async {
    final game = context.read<GameProvider>();
    final hadPoop = game.poopCount > 0;
    await game.cleanRoom();
    if (!mounted) return;
    _say(hadPoop ? 'すっきり！' : 'ぴかぴかだね');
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final safeTop = MediaQuery.paddingOf(context).top;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // 部屋の上の表示は大きさが決まっているので、端末の文字サイズ設定は1.3倍までにする
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: LayoutBuilder(
      builder: (context, constraints) {
        final layout = RoomLayout(constraints.biggest, safeTop);
        final catLeft = layout.catLeftMin +
            _cat.dx * (layout.catLeftMax - layout.catLeftMin);
        final catTop =
            layout.catTopMin + _cat.dy * (layout.catTopMax - layout.catTopMin);

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: RoomPainter(
                  phase: RoomPhase.at(DateTime.now()),
                  floorY: layout.floorY,
                  window: layout.window,
                ),
              ),
            ),
            ..._poops(game.poopCount, layout.poopArea),
            AnimatedPositioned(
              key: const ValueKey('room-cat'),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 2200),
              curve: Curves.easeInOut,
              left: catLeft,
              top: catTop,
              child: _Cat(
                height: layout.catH,
                facingRight: _facingRight,
                bubble: _bubble,
                heartsKey: _heartsKey,
                breath: _breath,
                onTap: _pat,
              ),
            ),
            Positioned(
              top: layout.headerTop,
              left: RoomLayout.side,
              right: RoomLayout.side,
              height: RoomLayout.headerH,
              child: _StatusHeader(game: game),
            ),
            Positioned(
              top: layout.needsTop,
              left: RoomLayout.side,
              width: RoomLayout.needsW,
              height: RoomLayout.needsH,
              child: _NeedsPanel(game: game),
            ),
            // 下の操作（重ねて表示するので、開け閉めしても部屋や猫は動かない）
            Positioned(
              left: RoomLayout.side,
              right: RoomLayout.side,
              bottom: RoomLayout.side,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (game.canInputFaceToday) ...[
                    _FaceInputButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const FaceInputScreen()),
                      ),
                    ),
                    const SizedBox(height: RoomLayout.gap),
                  ],
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SizeTransition(
                        sizeFactor: animation,
                        axisAlignment: 1,
                        child: child,
                      ),
                    ),
                    child: _trayOpen
                        ? Padding(
                            key: const ValueKey('tray'),
                            padding:
                                const EdgeInsets.only(bottom: RoomLayout.gap),
                            child: _FoodTray(
                              game: game,
                              onFeed: _feed,
                              onOpenShop: () {
                                setState(() => _trayOpen = false);
                                widget.onOpenShop();
                              },
                            ),
                          )
                        : const SizedBox(key: ValueKey('no-tray'), width: double.infinity),
                  ),
                  _ActionDock(
                    trayOpen: _trayOpen,
                    patsRemaining: game.patsRemaining,
                    hasPoop: game.poopCount > 0,
                    onFood: () => setState(() => _trayOpen = !_trayOpen),
                    onPat: _pat,
                    onClean: _clean,
                  ),
                ],
              ),
            ),
          ],
        );
      },
      ),
    );
  }

  List<Widget> _poops(int count, Rect area) {
    // 毎回同じ場所に出る（数が増えても、前からあるフンは動かない）
    const spots = [
      Offset(0.08, 0.72), Offset(0.86, 0.6), Offset(0.3, 0.35),
      Offset(0.66, 0.24), Offset(0.95, 0.05), Offset(0.02, 0.1),
      Offset(0.48, 0.82), Offset(0.4, 0.55), Offset(0.78, 0.9),
      Offset(0.2, 0.92), Offset(0.58, 0.02), Offset(0.12, 0.4),
    ];
    return [
      for (var i = 0; i < count.clamp(0, spots.length); i++)
        Positioned(
          left: area.left + spots[i].dx * area.width,
          top: area.top + spots[i].dy * area.height,
          child: const IgnorePointer(
            child: Text('💩', style: TextStyle(fontSize: 26)),
          ),
        ),
    ];
  }
}

/// 猫本体。ふきだしとハートは猫の上に重ねるので、出ても猫の位置は変わらない
class _Cat extends StatelessWidget {
  final double height;
  final bool facingRight;
  final String? bubble;
  final int heartsKey;
  final Animation<double> breath;
  final VoidCallback onTap;

  const _Cat({
    required this.height,
    required this.facingRight,
    required this.bubble,
    required this.heartsKey,
    required this.breath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = height * CatImage.aspect;
    return Semantics(
      button: true,
      label: '猫。タップするとなでます',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 足元の影
              Positioned(
                left: width * 0.18,
                right: width * 0.18,
                bottom: -2,
                height: height * 0.09,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F3349).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: breath,
                  builder: (context, child) => Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scaleX: 1 + breath.value * 0.012,
                    scaleY: 1 + breath.value * 0.025,
                    child: child,
                  ),
                  child: Transform.flip(
                    flipX: facingRight,
                    child: CatImage(height: height),
                  ),
                ),
              ),
              if (heartsKey > 0)
                Positioned(
                  left: -20,
                  right: -20,
                  top: height * 0.05,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(heartsKey),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOut,
                      builder: (context, t, _) => Opacity(
                        opacity: (1 - t).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, -40 * t),
                          child: const Text(
                            '💗  💗',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: -60,
                right: -60,
                bottom: height - 4,
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: bubble == null
                        ? const SizedBox.shrink()
                        : Center(
                            key: ValueKey(bubble),
                            child: SpeechBubble(bubble!, fontSize: 14),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 上のバー：名前・輸注日からの日数・レベル・コイン・設定
class _StatusHeader extends StatelessWidget {
  final GameProvider game;

  const _StatusHeader({required this.game});

  @override
  Widget build(BuildContext context) {
    final dayLabel = game.transplantDayLabel;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.playerName ?? 'プレイヤー',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline.copyWith(height: 1.2),
                ),
                if (dayLabel != null)
                  Text(
                    dayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(
                      color: AppColors.day,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
              ],
            ),
          ),
          _LevelRing(
            level: game.playerLevel,
            progress: game.playerLevelProgress,
            expToNext: game.expToNextPlayerLevel,
          ),
          const SizedBox(width: 8),
          CoinChip(coins: game.coins),
          IconButton(
            tooltip: '設定',
            icon: const Icon(Icons.settings_outlined, color: AppColors.inkSub),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

/// レベルと、次のレベルまでの進み具合（輪）
class _LevelRing extends StatelessWidget {
  final int level;
  final double progress;
  final int expToNext;

  const _LevelRing({
    required this.level,
    required this.progress,
    required this.expToNext,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'レベル$level　次のレベルまで $expToNext EXP',
      triggerMode: TooltipTriggerMode.tap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 500),
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 4,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.primarySoft,
                color: AppColors.primary,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Lv',
                    style: TextStyle(
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkSub)),
                Text(
                  '$level',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 左上：満腹度・なつき度・清潔度
class _NeedsPanel extends StatelessWidget {
  final GameProvider game;

  const _NeedsPanel({required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _NeedRow(
              icon: '🍚', label: 'まんぷく', value: game.petHunger, color: AppColors.hunger),
          _NeedRow(
              icon: '💗', label: 'なつき', value: game.petAffection, color: AppColors.affection),
          _NeedRow(
              icon: '✨', label: 'せいけつ', value: game.petCleanliness, color: AppColors.clean),
        ],
      ),
    );
  }
}

class _NeedRow extends StatelessWidget {
  final String icon;
  final String label;
  final int value;
  final Color color;

  const _NeedRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    style: AppText.small.copyWith(color: AppColors.inkSub, height: 1.2)),
              ),
              Text(
                '$value%',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value / 100),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOut,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              borderRadius: BorderRadius.circular(6),
              color: color,
              backgroundColor: color.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}

/// 今日の体調がまだのときだけ出るボタン
class _FaceInputButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _FaceInputButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.wb_sunny_outlined),
        label: const Text('きょうの調子をおしえて'),
      ),
    );
  }
}

/// 持っている食べ物の一覧（ごはんボタンで開く）
class _FoodTray extends StatelessWidget {
  final GameProvider game;
  final Future<void> Function(FoodItem) onFeed;
  final VoidCallback onOpenShop;

  const _FoodTray({
    required this.game,
    required this.onFeed,
    required this.onOpenShop,
  });

  @override
  Widget build(BuildContext context) {
    final owned = foodItems
        .where((f) => (game.foodInventory[f.id] ?? 0) > 0)
        .toList();

    return Container(
      height: RoomLayout.trayH,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.line),
      ),
      child: owned.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '持っているごはんがありません',
                      style: AppText.label,
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenShop,
                    child: const Text('ショップへ'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(8),
              itemCount: owned.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final food = owned[i];
                final count = game.foodInventory[food.id] ?? 0;
                return Material(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    onTap: () => onFeed(food),
                    child: SizedBox(
                      width: 96,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(food.emoji,
                                  style: const TextStyle(fontSize: 28)),
                              const SizedBox(height: 2),
                              Text(
                                food.name,
                                style: AppText.small
                                    .copyWith(color: AppColors.ink),
                              ),
                              Text('×$count', style: AppText.small),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// 下の3つのボタン
class _ActionDock extends StatelessWidget {
  final bool trayOpen;
  final int patsRemaining;
  final bool hasPoop;
  final VoidCallback onFood;
  final VoidCallback onPat;
  final VoidCallback onClean;

  const _ActionDock({
    required this.trayOpen,
    required this.patsRemaining,
    required this.hasPoop,
    required this.onFood,
    required this.onPat,
    required this.onClean,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: RoomLayout.dockH,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _DockButton(
              icon: '🍚',
              label: 'ごはん',
              selected: trayOpen,
              onTap: onFood,
            ),
          ),
          Expanded(
            child: _DockButton(
              icon: '🖐️',
              label: 'なでる',
              badge: patsRemaining > 0 ? 'あと$patsRemaining' : null,
              dimmed: patsRemaining <= 0,
              onTap: onPat,
            ),
          ),
          Expanded(
            child: _DockButton(
              icon: '🧹',
              label: 'そうじ',
              badge: hasPoop ? '!' : null,
              onTap: onClean,
            ),
          ),
        ],
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final String icon;
  final String label;
  final String? badge;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  const _DockButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.selected = false,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.45 : 1,
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 24, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Positioned(
                  top: 2,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
