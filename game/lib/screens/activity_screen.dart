import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// うがい記録画面
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  static final _gargle =
      HealthActivity.all.firstWhere((a) => a.id == 'gargle');

  String? _feedback;
  Timer? _feedbackTimer;
  bool _busy = false;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  Future<void> _record(GameProvider game) async {
    if (_busy) return;
    _busy = true;
    final exp = await game.recordActivity(_gargle);
    _busy = false;
    if (!mounted || exp <= 0) return;

    _feedbackTimer?.cancel();
    setState(() {
      _feedback = game.lastActionLeveledUp
          ? 'レベルアップ！ Lv.${game.playerLevel}'
          : '+$exp EXP　🪙+${_gargle.coinReward}';
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final count = game.gargleCount;
    final target = game.gargleTargetForToday();
    final done = count >= target;
    final face = game.todayFaceScale;

    final subtitle = face == null
        ? '今日の目標は $target回'
        : '今日の目標は $target回（体調 ${face.emoji} ${face.label}）';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            ScreenHeading(title: 'うがい', subtitle: subtitle),
            if (face == null) ...[
              const SizedBox(height: 4),
              const Text('体調を入力すると、その日に合った目標になります。',
                  style: AppText.small),
            ],
            const SizedBox(height: 28),
            Center(child: _GargleRing(count: count, target: target)),
            const SizedBox(height: 20),
            // ごほうびの表示。高さを固定して、出ても下のボタンが動かないようにする
            SizedBox(
              height: 40,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _feedback == null
                      ? const SizedBox.shrink()
                      : _RewardChip(key: ValueKey(_feedback), text: _feedback!),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 64,
              child: done
                  ? Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.goodSoft,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Text(
                        '今日のうがい、ぜんぶできました',
                        style: AppText.headline.copyWith(color: AppColors.good),
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: () => _record(game),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.water,
                        textStyle: AppText.button.copyWith(fontSize: 18),
                      ),
                      icon: const Icon(Icons.water_drop, size: 24),
                      label: const Text('うがいした'),
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              '1回ごとに +${_gargle.expReward} EXP と 🪙${_gargle.coinReward}',
              textAlign: TextAlign.center,
              style: AppText.label,
            ),
            const SizedBox(height: 32),
            const Panel(
              color: AppColors.waterSoft,
              borderColor: AppColors.waterSoft,
              child: Text(
                'うがいは、口の中を清潔に保つための大切なセルフケアです。体調がつらい日は、目標の回数が少なくなります。',
                style: AppText.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 今日の回数と目標を表す輪
class _GargleRing extends StatelessWidget {
  final int count;
  final int target;

  const _GargleRing({required this.count, required this.target});

  @override
  Widget build(BuildContext context) {
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;
    final left = max(0, target - count);

    return Semantics(
      label: 'うがい 今日 $count回 目標 $target回',
      excludeSemantics: true,
      child: SizedBox(
        width: 224,
        height: 224,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => CustomPaint(
            painter: _RingPainter(progress: value, segments: target),
            child: child,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 64,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text('/ $target回', style: AppText.headline.copyWith(color: AppColors.inkSub)),
                const SizedBox(height: 4),
                Text(
                  left == 0 ? '達成！' : 'あと$left回',
                  style: AppText.label.copyWith(
                    color: left == 0 ? AppColors.good : AppColors.water,
                    fontWeight: FontWeight.w800,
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

class _RingPainter extends CustomPainter {
  final double progress;

  /// 目標の回数ぶん、輪に小さな切れ目を入れる
  final int segments;

  _RingPainter({required this.progress, required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..color = AppColors.waterSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, pi * 2, false, track);

    if (progress > 0) {
      final fill = Paint()
        ..color = progress >= 1 ? AppColors.good : AppColors.water
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -pi / 2, pi * 2 * progress, false, fill);
    }

    // 区切り（1回ぶんずつ）
    if (segments > 1) {
      final tick = Paint()
        ..color = AppColors.surface
        ..strokeWidth = 3;
      final c = size.center(Offset.zero);
      final rOut = size.width / 2;
      final rIn = rOut - stroke;
      for (var i = 0; i < segments; i++) {
        final a = -pi / 2 + pi * 2 * i / segments;
        canvas.drawLine(
          c + Offset(cos(a), sin(a)) * rIn,
          c + Offset(cos(a), sin(a)) * rOut,
          tick,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.segments != segments;
}

class _RewardChip extends StatelessWidget {
  final String text;

  const _RewardChip({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.coinSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
    );
  }
}
