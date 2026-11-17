import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../models/game_models.dart';

/// うがい記録画面
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  static const double _pageHorizontalPadding = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: Text(
          'うがい記録',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFF6F7FB),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            _pageHorizontalPadding,
            8,
            _pageHorizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              _ActivityCard(activity: HealthActivity.all.first),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatefulWidget {
  final HealthActivity activity;

  const _ActivityCard({required this.activity});

  @override
  State<_ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<_ActivityCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 220),
      vsync: this,
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onTap(GameProvider game) async {
    final expGained = await game.recordActivity(widget.activity);
    if (expGained > 0) {
      _controller.forward().then((_) => _controller.reverse());
      setState(() {
        _feedbackMessage = '+$expGained EXP';
        if (game.lastActionLeveledUp) {
          _feedbackMessage = 'レベルアップ！ +$expGained EXP';
        }
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() => _feedbackMessage = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final game = context.watch<GameProvider>();

    if (widget.activity.id == 'gargle') {
      return _GargleCard(activity: widget.activity);
    }
    final isDone = game.isActivityDone(widget.activity.id);

    return ScaleTransition(
      scale: _scaleAnim,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDone ? const Color(0xFFF0FAF2) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDone ? const Color(0xFFB9E7C0) : const Color(0xFFE8EAF0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            _ActivityIcon(
              emoji: widget.activity.emoji,
              isDone: isDone,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.activity.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF222222),
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      _feedbackMessage ??
                          '+${widget.activity.expReward} EXP',
                      key: ValueKey(_feedbackMessage ?? 'default'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _feedbackMessage != null
                            ? const Color(0xFF2E9B52)
                            : const Color(0xFF7A7F8A),
                        fontWeight: _feedbackMessage != null
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            isDone
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFF5E4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '完了',
                      style: TextStyle(
                        color: Color(0xFF2E7D32),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: () => _onTap(game),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF5A67D8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '記録',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _ActivityIcon extends StatelessWidget {
  final String emoji;
  final bool isDone;
  final double size;

  const _ActivityIcon({
    required this.emoji,
    required this.isDone,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFFE8F7EC) : const Color(0xFFF5F6FA),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            emoji,
            style: TextStyle(fontSize: size * 0.5),
          ),
        ),
        if (isDone)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Color(0xFF34A853),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.check,
                size: 13,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

/// うがいは体調に応じて目標回数が変わる専用カード
class _GargleCard extends StatefulWidget {
  final HealthActivity activity;

  const _GargleCard({required this.activity});

  @override
  State<_GargleCard> createState() => _GargleCardState();
}

class _GargleCardState extends State<_GargleCard> {
  String? _feedbackMessage;

  Future<void> _onTap(GameProvider game) async {
    final expGained = await game.recordActivity(widget.activity);
    if (expGained > 0) {
      setState(() {
        _feedbackMessage =
            '+$expGained EXP';
        if (game.lastActionLeveledUp) {
          _feedbackMessage = 'レベルアップ！ +$expGained EXP';
        }
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() => _feedbackMessage = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final game = context.watch<GameProvider>();
    final count = game.gargleCount;
    final target = game.gargleTargetForToday();
    final isDone = count >= target;
    final dotCount = target.clamp(1, 12);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFF0FAF2) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDone ? const Color(0xFFB9E7C0) : const Color(0xFFE8EAF0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ActivityIcon(
                emoji: widget.activity.emoji,
                isDone: isDone,
                size: 72,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.activity.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '1回ごとに +${widget.activity.expReward} EXP',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF5B6472),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: List.generate(dotCount, (i) {
              final filled = i < count;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == dotCount - 1 ? 0 : 6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 52,
                    decoration: BoxDecoration(
                      color: filled
                          ? const Color(0xFF5AAAE7)
                          : const Color(0xFFF1F4F8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: filled
                            ? const Color(0xFF5AAAE7)
                            : const Color(0xFFE0E5EB),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      filled ? '✓' : '${i + 1}',
                      style: TextStyle(
                        color: filled ? Colors.white : const Color(0xFF8B93A1),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Text(
            '今日の記録：$count / $target回',
            style: theme.textTheme.titleMedium?.copyWith(
              color: const Color(0xFF2C3A4A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          if (_feedbackMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF8EF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _feedbackMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF2E9B52),
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (!isDone)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _onTap(game),
                icon: const Icon(Icons.water_drop_outlined, size: 22),
                label: const Text(
                  'うがいを記録する',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2B90D9),
                  side: const BorderSide(
                    color: Color(0xFFB8D8EE),
                  ),
                  backgroundColor: const Color(0xFFF9FCFF),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFDFF5E4),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                '今日のうがい完了',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
