import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'home_screen.dart';

/// 体調入力のあと：猫がひとこと返して、もらったEXPとコインを見せる
class CharacterReactionScreen extends StatefulWidget {
  final FaceScale face;
  final int expGained;
  final bool leveledUp;

  const CharacterReactionScreen({
    super.key,
    required this.face,
    required this.expGained,
    required this.leveledUp,
  });

  @override
  State<CharacterReactionScreen> createState() =>
      _CharacterReactionScreenState();
}

class _CharacterReactionScreenState extends State<CharacterReactionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final CurvedAnimation _bounce = CurvedAnimation(
      parent: _enter, curve: const Interval(0, 0.7, curve: Curves.elasticOut));
  late final CurvedAnimation _fade = CurvedAnimation(
      parent: _enter, curve: const Interval(0.35, 1, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _enter.value = 1;
      } else {
        _enter.forward();
      }
    });
  }

  @override
  void dispose() {
    _bounce.dispose();
    _fade.dispose();
    _enter.dispose();
    super.dispose();
  }

  /// 体調ごとの、画面上部のやわらかい色
  Color get _tint => switch (widget.face) {
        FaceScale.veryBad => const Color(0xFFE6E8F4),
        FaceScale.bad => const Color(0xFFE3EEF8),
        FaceScale.neutral => const Color(0xFFE9F2E8),
        FaceScale.good => const Color(0xFFFBF1D8),
        FaceScale.veryGood => const Color(0xFFFCE6D6),
      };

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_tint, AppColors.canvas],
            stops: const [0, 0.7],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                FadeTransition(
                  opacity: _fade,
                  child: SpeechBubble(widget.face.characterMessage, fontSize: 19),
                ),
                const SizedBox(height: 6),
                ScaleTransition(
                  scale: _bounce,
                  alignment: Alignment.bottomCenter,
                  child: const CatImage(height: 190),
                ),
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _fade,
                  child: _Rewards(
                    expGained: widget.expGained,
                    leveledUp: widget.leveledUp,
                    level: game.playerLevel,
                  ),
                ),
                const Spacer(flex: 3),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (route) => false,
                    ),
                    child: const Text('ホームへ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rewards extends StatelessWidget {
  final int expGained;
  final bool leveledUp;
  final int level;

  const _Rewards({
    required this.expGained,
    required this.leveledUp,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    if (expGained <= 0) {
      return const Text('今日の調子を更新しました', style: AppText.bodySub);
    }
    return Column(
      children: [
        if (leveledUp) ...[
          Text('レベルアップ！ Lv.$level',
              style: AppText.title.copyWith(color: AppColors.primary)),
          const SizedBox(height: 10),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _Chip(text: '+$expGained EXP', color: AppColors.primarySoft),
            _Chip(
                text: '🪙 +${GameProvider.dailyCoinReward}',
                color: AppColors.coinSoft),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color color;

  const _Chip({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
    );
  }
}
