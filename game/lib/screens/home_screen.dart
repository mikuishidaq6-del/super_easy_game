import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import 'activity_screen.dart';
import 'face_input_screen.dart';
import 'records_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _PetRoom(),
          ActivityScreen(),
          ShopScreen(),
          RecordsScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 76,
          color: const Color(0xFF302D3A),
          child: Row(
            children: [
              _BottomButton(
                icon: Icons.water_drop_outlined,
                label: 'うがい',
                selected: _currentIndex == 1,
                onPressed: () => setState(() => _currentIndex = 1),
              ),
              _BottomButton(
                icon: Icons.home_rounded,
                label: 'ホーム',
                selected: _currentIndex == 0,
                onPressed: () => setState(() => _currentIndex = 0),
              ),
              _BottomButton(
                icon: Icons.storefront_outlined,
                label: 'ショップ',
                selected: _currentIndex == 2,
                onPressed: () => setState(() => _currentIndex = 2),
              ),
              _BottomButton(
                icon: Icons.event_note_outlined,
                label: 'きろく',
                selected: _currentIndex == 3,
                onPressed: () => setState(() => _currentIndex = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PetRoom extends StatefulWidget {
  const _PetRoom();

  @override
  State<_PetRoom> createState() => _PetRoomState();
}

class _PetRoomState extends State<_PetRoom> {
  final _random = Random();
  Timer? _movementTimer;
  Timer? _environmentTimer;
  Timer? _logTimer;
  Alignment _petAlignment = const Alignment(0.1, 0.15);
  bool _showFoodTray = false;
  String? _activityLog;

  @override
  void initState() {
    super.initState();
    _movementTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() {
        _petAlignment = Alignment(
          -0.65 + _random.nextDouble() * 1.3,
          -0.35 + _random.nextDouble() * 0.8,
        );
      });
    });
    _environmentTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) return;
      context.read<GameProvider>().tickPetEnvironment();
    });
  }

  @override
  void dispose() {
    _movementTimer?.cancel();
    _environmentTimer?.cancel();
    _logTimer?.cancel();
    super.dispose();
  }

  void _showLog(String message) {
    _logTimer?.cancel();
    setState(() => _activityLog = message);
    _logTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _activityLog = null);
    });
  }

  Future<void> _feed(BuildContext context, FoodItem food) async {
    final game = context.read<GameProvider>();
    final success = await game.feedPet(food.id, food.hungerGain);
    if (!context.mounted) return;
    _showLog(
      success ? '${food.name}を食べました' : 'その食べ物は持っていないか、おなかがいっぱいです',
    );
  }

  Future<void> _pat(BuildContext context) async {
    final success = await context.read<GameProvider>().patPet();
    if (!context.mounted || success) return;
    _showLog('今日はもう十分なでなでしました。また明日ね');
  }

  Future<void> _clean(BuildContext context) async {
    await context.read<GameProvider>().cleanRoom();
    if (!context.mounted) return;
    _showLog('お部屋がきれいになりました');
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final ownedFoods = foodItems
        .where((food) => (game.foodInventory[food.id] ?? 0) > 0)
        .toList();

    return Stack(
      children: [
        const Positioned.fill(child: _RoomBackground()),
        if (_activityLog != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 76,
            right: 12,
            width: min(
              MediaQuery.sizeOf(context).width * 2 / 3,
              max(120, MediaQuery.sizeOf(context).width - 220),
            ),
            child: _ActivityLog(message: _activityLog!),
          ),
        SafeArea(
          child: Column(
            children: [
              _TopStatusBar(game: game),
              Align(
                alignment: Alignment.topLeft,
                child: _PetNeeds(game: game),
              ),
              Expanded(
                child: Stack(
                  children: [
                    ..._buildPoops(game.poopCount),
                    AnimatedAlign(
                      alignment: _petAlignment,
                      duration: const Duration(milliseconds: 1400),
                      curve: Curves.easeInOut,
                      child: Image.asset(
                        'assets/images/cat_stage_3.png',
                        height: 230,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Text(
                          '🐱',
                          style: TextStyle(fontSize: 120),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (game.canInputFaceToday)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FaceInputScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.mood_outlined),
                    label: const Text('今日の調子を入力'),
                  ),
                ),
              if (_showFoodTray) _FoodTray(foods: ownedFoods, onFeed: _feed),
              _PetActionBar(
                showFoodTray: _showFoodTray,
                onFood: () => setState(() => _showFoodTray = !_showFoodTray),
                onPat: () => _pat(context),
                onClean: () => _clean(context),
                patsRemaining: game.patsRemaining,
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildPoops(int poopCount) {
    const positions = [
      Alignment(-0.72, 0.68),
      Alignment(0.65, 0.6),
      Alignment(-0.45, 0.35),
      Alignment(0.38, 0.25),
      Alignment(0.8, 0.05),
      Alignment(-0.82, -0.1),
      Alignment(0.05, 0.7),
      Alignment(-0.1, 0.42),
      Alignment(0.72, -0.3),
      Alignment(-0.6, -0.35),
      Alignment(0.3, -0.5),
      Alignment(-0.25, -0.6),
    ];
    return List.generate(
      poopCount.clamp(0, positions.length),
      (index) => Align(
        alignment: positions[index],
        child: const Text('💩', style: TextStyle(fontSize: 28)),
      ),
    );
  }
}

class _ActivityLog extends StatelessWidget {
  final String message;

  const _ActivityLog({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xEE302D3A),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FoodTray extends StatelessWidget {
  final List<FoodItem> foods;
  final Future<void> Function(BuildContext, FoodItem) onFeed;

  const _FoodTray({required this.foods, required this.onFeed});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xEEFFF9F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7CFAF)),
      ),
      child: foods.isEmpty
          ? const Center(child: Text('持っている食べ物がありません。ショップで買ってね'))
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foods.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final food = foods[index];
                final count =
                    context.watch<GameProvider>().foodInventory[food.id] ?? 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onFeed(context, food),
                  child: Container(
                    width: 72,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9B8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(food.emoji, style: const TextStyle(fontSize: 28)),
                        Text('${food.name} x$count',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _PetActionBar extends StatelessWidget {
  final bool showFoodTray;
  final VoidCallback onFood;
  final VoidCallback onPat;
  final VoidCallback onClean;
  final int patsRemaining;

  const _PetActionBar({
    required this.showFoodTray,
    required this.onFood,
    required this.onPat,
    required this.onClean,
    required this.patsRemaining,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xEEFFF9F0),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
              child: _ActionButton(
                  icon: '🍽',
                  label: '食べ物',
                  selected: showFoodTray,
                  onPressed: onFood)),
          Expanded(
              child: _ActionButton(
                  icon: '🖐', label: 'なでなで($patsRemaining)', onPressed: onPat)),
          Expanded(
              child:
                  _ActionButton(icon: '🧹', label: '掃除', onPressed: onClean)),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor:
            selected ? const Color(0xFFFFE9B8) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _TopStatusBar extends StatelessWidget {
  final GameProvider game;

  const _TopStatusBar({required this.game});

  @override
  Widget build(BuildContext context) {
    final dayLabel = game.transplantDayLabel;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: const Color(0xEEFFF9F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7CFAF)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.playerName ?? 'プレイヤー',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16),
                ),
                if (dayLabel != null) ...[
                  const SizedBox(height: 2),
                  // 輸注前：輸注まで〇日 / 当日：今日は輸注の日 / 輸注後：移植後〇日
                  Text(
                    dayLabel,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB0662B),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _StatusChip(label: 'Lv.${game.playerLevel}', icon: '⭐'),
              const SizedBox(height: 3),
              SizedBox(
                width: 72,
                child: LinearProgressIndicator(
                  value: game.playerLevelProgress,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFFE8A83E),
                  backgroundColor: const Color(0xFFF2D9A4),
                ),
              ),
              Text(
                '次まで ${game.expToNextPlayerLevel} EXP',
                style:
                    const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(width: 8),
          _StatusChip(label: '${game.coins}', icon: '🪙'),
          IconButton(
            tooltip: '設定',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.only(left: 4),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.settings_outlined,
                color: Color(0xFF8A6A4A), size: 22),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _PetNeeds extends StatelessWidget {
  final GameProvider game;

  const _PetNeeds({required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 12, top: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Color(0xEFFFFFFF),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(18)),
        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ペットのようす', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text('🍽  満腹度  ${game.petHunger}%'),
          Text('💛  なつき度  ${game.petAffection}%'),
          Text('✨  清潔度  ${game.petCleanliness}%'),
          const SizedBox(height: 5),
          SizedBox(
            width: 160,
            child: LinearProgressIndicator(
              value: game.petCleanliness / 100,
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFF62B6CB),
              backgroundColor: const Color(0xFFDDECEF),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final String icon;

  const _StatusChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9B8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$icon $label',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
    );
  }
}

class _BottomButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  const _BottomButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: selected ? const Color(0xFFFFD166) : Colors.white70,
                size: 28),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: selected ? const Color(0xFFFFD166) : Colors.white70,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _RoomBackground extends StatelessWidget {
  const _RoomBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _RoomPainter());
  }
}

class _RoomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFEACB), Color(0xFFFFF7E9)],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    paint.shader = null;
    paint.color = const Color(0xFFEFC99F);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * .76, size.width, size.height * .24),
        paint);
    paint.color = const Color(0x22B2764A);
    for (var index = 0; index < 8; index++) {
      canvas.drawCircle(
          Offset(size.width * .1 + index * 75, size.height * .2), 34, paint);
    }
    paint.color = const Color(0x66FFFFFF);
    for (var index = 0; index < 6; index++) {
      canvas.drawRect(
          Rect.fromLTWH(
              index * size.width / 6, size.height * .12, 2, size.height * .55),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}