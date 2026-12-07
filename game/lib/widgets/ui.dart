import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 切り抜いた猫の絵（背景が透明）
class CatImage extends StatelessWidget {
  final double height;

  const CatImage({super.key, required this.height});

  /// 画像の縦横比（cat_room.png は 559×600）
  static const aspect = 559 / 600;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/cat_room.png',
      height: height,
      width: height * aspect,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => SizedBox(
        height: height,
        width: height * aspect,
        child: FittedBox(child: Text('🐱', style: TextStyle(fontSize: height))),
      ),
    );
  }
}

/// 白い面。カードを並べすぎないよう、まとまりごとに1枚だけ使う。
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    this.radius = AppRadius.panel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

/// 画面の見出し（左寄せ）と、その下の一言
class ScreenHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const ScreenHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.display),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: AppText.bodySub),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          Padding(padding: const EdgeInsets.only(top: 4), child: trailing!),
        ],
      ],
    );
  }
}

/// 区切りの小見出し
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(text, style: AppText.headline)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 所持コイン
class CoinChip extends StatelessWidget {
  final int coins;
  final bool large;

  const CoinChip({super.key, required this.coins, this.large = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'コイン $coins枚',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: large ? 14 : 10, vertical: large ? 8 : 6),
        decoration: BoxDecoration(
          color: AppColors.coinSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.coin.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🪙', style: TextStyle(fontSize: large ? 18 : 15)),
            const SizedBox(width: 4),
            Text(
              '$coins',
              style: TextStyle(
                fontSize: large ? 17 : 15,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 猫のふきだし（しっぽが下向き）
class SpeechBubble extends StatelessWidget {
  final String text;
  final double fontSize;

  const SpeechBubble(this.text, {super.key, this.fontSize = 15});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              height: 1.45,
              color: AppColors.ink,
            ),
          ),
        ),
        CustomPaint(size: const Size(16, 8), painter: _TailPainter()),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, -1)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, -1)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.surface);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0),
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 入力欄の上のラベル＋補足
class FieldBlock extends StatelessWidget {
  final String label;
  final Widget child;
  final String? helper;

  const FieldBlock({
    super.key,
    required this.label,
    required this.child,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.headline.copyWith(fontSize: 15)),
        const SizedBox(height: 8),
        child,
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: AppText.small),
        ],
      ],
    );
  }
}

/// 押すとカレンダーなどを開く、入力欄の見た目のボタン
class PickerField extends StatelessWidget {
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;

  const PickerField({
    super.key,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: const BorderSide(color: AppColors.line, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? placeholder,
                  style: value == null
                      ? AppText.body.copyWith(color: AppColors.inkMuted)
                      : AppText.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Icon(icon, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
