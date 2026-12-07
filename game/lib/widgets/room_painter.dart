import 'dart:math';

import 'package:flutter/material.dart';

/// 部屋の時間帯。窓の外と部屋の明るさが、実際の時刻に合わせて変わる。
enum RoomPhase {
  morning, // 5〜9時
  day, // 10〜15時
  evening, // 16〜18時
  night; // 19〜4時

  static RoomPhase at(DateTime time) {
    final h = time.hour;
    if (h >= 5 && h < 10) return RoomPhase.morning;
    if (h >= 10 && h < 16) return RoomPhase.day;
    if (h >= 16 && h < 19) return RoomPhase.evening;
    return RoomPhase.night;
  }

  RoomColors get colors => switch (this) {
        RoomPhase.morning => const RoomColors(
            wallTop: Color(0xFFF6EEF5),
            wallBottom: Color(0xFFFBF4EF),
            floor: Color(0xFFE9D6BF),
            floorLine: Color(0xFFDDC6AA),
            baseboard: Color(0xFFFFFCF8),
            skyTop: Color(0xFFBFDDF2),
            skyBottom: Color(0xFFFCE1CF),
            rug: Color(0xFFE6E0F6),
            curtain: Color(0xFFDCD5F3),
            frame: Color(0xFFFFFFFF),
            light: Color(0xFFFFE7A8),
          ),
        RoomPhase.day => const RoomColors(
            wallTop: Color(0xFFEEF0F8),
            wallBottom: Color(0xFFF8F7FA),
            floor: Color(0xFFE6D3BA),
            floorLine: Color(0xFFD8C3A6),
            baseboard: Color(0xFFFFFFFF),
            skyTop: Color(0xFF8EC6EC),
            skyBottom: Color(0xFFDCF0FB),
            rug: Color(0xFFE2DDF5),
            curtain: Color(0xFFD9D3F2),
            frame: Color(0xFFFFFFFF),
            light: Color(0xFFFFF4C2),
          ),
        RoomPhase.evening => const RoomColors(
            wallTop: Color(0xFFF4E4E4),
            wallBottom: Color(0xFFF9EFE8),
            floor: Color(0xFFE2C6A8),
            floorLine: Color(0xFFD2B190),
            baseboard: Color(0xFFFFF8F2),
            skyTop: Color(0xFFE99A93),
            skyBottom: Color(0xFFF7D49E),
            rug: Color(0xFFEAD9EE),
            curtain: Color(0xFFE2D2EE),
            frame: Color(0xFFFFFBF7),
            light: Color(0xFFFFC27A),
          ),
        RoomPhase.night => const RoomColors(
            wallTop: Color(0xFF3B4066),
            wallBottom: Color(0xFF4A4F76),
            floor: Color(0xFF5D5877),
            floorLine: Color(0xFF524D6B),
            baseboard: Color(0xFF6B6791),
            skyTop: Color(0xFF1C2350),
            skyBottom: Color(0xFF37407A),
            rug: Color(0xFF6A6491),
            curtain: Color(0xFF7E77AD),
            frame: Color(0xFFD5D3E6),
            light: Color(0xFFFFF4C4),
          ),
      };
}

class RoomColors {
  final Color wallTop, wallBottom, floor, floorLine, baseboard;
  final Color skyTop, skyBottom, rug, curtain, frame, light;

  const RoomColors({
    required this.wallTop,
    required this.wallBottom,
    required this.floor,
    required this.floorLine,
    required this.baseboard,
    required this.skyTop,
    required this.skyBottom,
    required this.rug,
    required this.curtain,
    required this.frame,
    required this.light,
  });
}

/// 育成部屋の背景（壁・窓・床・ラグ）
class RoomPainter extends CustomPainter {
  final RoomPhase phase;

  /// 壁と床の境目（上からの位置）
  final double floorY;

  /// 窓の位置。小さすぎる画面では null（窓を描かない）
  final Rect? window;

  RoomPainter({required this.phase, required this.floorY, this.window});

  @override
  void paint(Canvas canvas, Size size) {
    final c = phase.colors;
    final wall = Rect.fromLTWH(0, 0, size.width, floorY);
    final floor = Rect.fromLTRB(0, floorY, size.width, size.height);

    // 壁
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.wallTop, c.wallBottom],
        ).createShader(wall),
    );

    if (window != null) _paintWindow(canvas, window!, c);

    // 床と床板
    canvas.drawRect(floor, Paint()..color = c.floor);
    final plank = Paint()
      ..color = c.floorLine
      ..strokeWidth = 1.2;
    var y = floorY;
    var gap = 14.0;
    while (y < size.height) {
      y += gap;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), plank);
      gap *= 1.28; // 手前ほど板の幅を広く
    }

    // 幅木
    canvas.drawRect(
      Rect.fromLTWH(0, floorY - 7, size.width, 7),
      Paint()..color = c.baseboard,
    );

    // ラグ
    final rugCenter = Offset(size.width / 2, floorY + floor.height * 0.42);
    final rug = Rect.fromCenter(
      center: rugCenter,
      width: size.width * 0.82,
      height: max(40, floor.height * 0.42),
    );
    canvas.drawOval(rug, Paint()..color = c.rug);
    canvas.drawOval(
      rug.deflate(10),
      Paint()
        ..color = c.frame.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintWindow(Canvas canvas, Rect w, RoomColors c) {
    final radius = Radius.circular(min(18, w.width * 0.12));

    // 窓から入る光（床に向かう台形）。夜は描かない
    if (phase != RoomPhase.night) {
      final beam = Path()
        ..moveTo(w.left + 6, w.bottom)
        ..lineTo(w.right - 6, w.bottom)
        ..lineTo(w.right + w.width * 0.15, floorY)
        ..lineTo(w.left - w.width * 0.35, floorY)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.light.withValues(alpha: 0.35),
              c.light.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTRB(w.left, w.bottom, w.right, floorY)),
      );
    }

    // 空
    final glass = RRect.fromRectAndRadius(w, radius);
    canvas.save();
    canvas.clipRRect(glass);
    canvas.drawRect(
      w,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.skyTop, c.skyBottom],
        ).createShader(w),
    );

    final r = w.shortestSide * 0.13;
    switch (phase) {
      case RoomPhase.morning:
        _sun(canvas, Offset(w.left + w.width * 0.3, w.bottom - w.height * 0.22),
            r, c.light);
      case RoomPhase.day:
        _sun(canvas, Offset(w.left + w.width * 0.7, w.top + w.height * 0.25),
            r, c.light);
        _cloud(canvas, Offset(w.left + w.width * 0.3, w.top + w.height * 0.55),
            w.width * 0.22);
      case RoomPhase.evening:
        _sun(canvas, Offset(w.left + w.width * 0.55, w.bottom - w.height * 0.12),
            r * 1.2, c.light);
      case RoomPhase.night:
        final star = Paint()..color = Colors.white.withValues(alpha: 0.85);
        const stars = [
          Offset(0.18, 0.2), Offset(0.42, 0.12), Offset(0.3, 0.45),
          Offset(0.62, 0.62), Offset(0.15, 0.72), Offset(0.84, 0.82),
          Offset(0.5, 0.86),
        ];
        for (final s in stars) {
          canvas.drawCircle(
            Offset(w.left + s.dx * w.width, w.top + s.dy * w.height),
            1.6,
            star,
          );
        }
        // 三日月
        final m = Offset(w.left + w.width * 0.72, w.top + w.height * 0.28);
        canvas.saveLayer(w, Paint());
        canvas.drawCircle(m, r, Paint()..color = c.light);
        canvas.drawCircle(m + Offset(r * 0.45, -r * 0.25), r * 0.85,
            Paint()..blendMode = BlendMode.clear);
        canvas.restore();
    }
    canvas.restore();

    // 窓わく
    final frame = Paint()
      ..color = c.frame
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawRRect(glass, frame);
    final bar = Paint()
      ..color = c.frame
      ..strokeWidth = 4;
    canvas.drawLine(Offset(w.center.dx, w.top), Offset(w.center.dx, w.bottom), bar);
    canvas.drawLine(Offset(w.left, w.center.dy), Offset(w.right, w.center.dy), bar);

    // カーテン（左右）
    final curtain = Paint()..color = c.curtain;
    final cw = w.width * 0.16;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(w.left - cw * 0.6, w.top - 10, w.left + cw * 0.4, w.bottom + 18),
        bottomLeft: const Radius.circular(10),
        bottomRight: const Radius.circular(18),
      ),
      curtain,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(w.right - cw * 0.4, w.top - 10, w.right + cw * 0.6, w.bottom + 18),
        bottomLeft: const Radius.circular(18),
        bottomRight: const Radius.circular(10),
      ),
      curtain,
    );
    // カーテンレール
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w.left - cw * 0.8, w.top - 16, w.right + cw * 0.8, w.top - 10),
        const Radius.circular(3),
      ),
      Paint()..color = c.frame,
    );
  }

  void _sun(Canvas canvas, Offset center, double r, Color color) {
    canvas.drawCircle(center, r * 2.2, Paint()..color = color.withValues(alpha: 0.25));
    canvas.drawCircle(center, r, Paint()..color = color);
  }

  void _cloud(Canvas canvas, Offset center, double width) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.9);
    final h = width * 0.32;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: width, height: h),
        Radius.circular(h / 2),
      ),
      p,
    );
    canvas.drawCircle(center + Offset(-width * 0.12, -h * 0.45), h * 0.55, p);
    canvas.drawCircle(center + Offset(width * 0.14, -h * 0.35), h * 0.45, p);
  }

  @override
  bool shouldRepaint(covariant RoomPainter old) =>
      old.phase != phase || old.floorY != floorY || old.window != window;
}
