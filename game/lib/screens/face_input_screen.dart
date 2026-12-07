import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'character_reaction_screen.dart';

/// 体調入力：「きょうの調子は？」を1タップで答える
class FaceInputScreen extends StatefulWidget {
  const FaceInputScreen({super.key});

  @override
  State<FaceInputScreen> createState() => _FaceInputScreenState();
}

class _FaceInputScreenState extends State<FaceInputScreen> {
  FaceScale? _selected;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final game = context.read<GameProvider>();
      if (!game.canInputFaceToday && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> _onFaceTap(FaceScale face) async {
    if (_submitting) return; // 連打で2回記録されないようにする
    _submitting = true;
    setState(() => _selected = face);
    await Future.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;
    final game = context.read<GameProvider>();
    final expGained = await game.selectFaceScale(face);

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => CharacterReactionScreen(
          face: face,
          expGained: expGained,
          leveledUp: game.lastActionLeveledUp,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    // 上から「とても良い」→「とても辛い」の順
    final faces = FaceScale.values.reversed.toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            if (game.loginStreak > 1)
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.warnSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.warnLine),
                  ),
                  child: Text(
                    '🔥 ${game.loginStreak}日つづけて来てくれました',
                    style: AppText.label.copyWith(
                        color: AppColors.day, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const Center(child: SpeechBubble('きょうの調子は？', fontSize: 18)),
            const SizedBox(height: 4),
            const Center(child: CatImage(height: 150)),
            const SizedBox(height: 8),
            const Text(
              '1つえらぶだけで大丈夫です。',
              textAlign: TextAlign.center,
              style: AppText.bodySub,
            ),
            const SizedBox(height: 20),
            for (final face in faces) ...[
              _FaceOption(
                face: face,
                selected: _selected == face,
                dimmed: _selected != null && _selected != face,
                onTap: () => _onFaceTap(face),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _FaceOption extends StatelessWidget {
  final FaceScale face;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  const _FaceOption({
    required this.face,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: dimmed ? 0.4 : 1,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: [
                  Text(face.emoji, style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(face.label,
                        style: AppText.headline.copyWith(fontSize: 18)),
                  ),
                  if (selected)
                    const Icon(Icons.check_circle, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
