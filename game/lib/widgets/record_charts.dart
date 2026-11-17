import 'dart:math';

import 'package:flutter/material.dart';

import '../models/game_models.dart';

// グラフの色（アプリ内の体調カード・うがいカードと同じ色）
const _faceColor = Color(0xFFA98FEF);
const _gargleColor = Color(0xFF5AAAE7);
const _gridColor = Color(0xFFE9EDF5);
const _axisTextColor = Color(0xFF8A90A0);
const _targetColor = Color(0xFF6F7683);
const _selectedBandColor = Color(0xFFF3F4F8);

// 2つのグラフで左右の余白をそろえて、日付の位置を一致させる
const _padLeft = 34.0;
const _padRight = 8.0;
const _padTop = 10.0;
const _padBottom = 22.0;

const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

/// きろく画面のグラフ：体調（折れ線）とうがい回数（棒）
///
/// - 1週間 / 4週間 を切り替えられる
/// - ◀ ▶ で前の期間にさかのぼれる（いちばん古い記録の期間まで）
/// - グラフをタップ（または横になぞる）すると、その日の内容が下に出る
/// - アプリを開かなかった日は何も描かない（折れ線もそこで切れる）
class RecordCharts extends StatefulWidget {
  final DailyRecord? Function(DateTime day) recordFor;
  final int? Function(DateTime day) dayFromTransplant;

  /// いちばん古い記録の日（◀ でどこまで戻れるかに使う）
  final DateTime? firstRecordedDay;

  const RecordCharts({
    super.key,
    required this.recordFor,
    required this.dayFromTransplant,
    required this.firstRecordedDay,
  });

  @override
  State<RecordCharts> createState() => _RecordChartsState();
}

class _RecordChartsState extends State<RecordCharts> {
  int _range = 7;

  /// 何期間さかのぼっているか（0 ＝ 今日までの期間）
  int _offset = 0;
  int _selected = 6; // 古い順に並べたときの番号。最初は今日

  List<DateTime> _days() {
    final now = DateTime.now();
    final endDay = now.day - _offset * _range;
    // 古い順（左が古く、右端が期間の最後の日）
    return List.generate(
      _range,
      (i) => DateTime(now.year, now.month, endDay - (_range - 1 - i)),
    );
  }

  bool _canGoBack(List<DateTime> days) {
    final first = widget.firstRecordedDay;
    if (first == null) return false;
    final firstDay = DateTime(first.year, first.month, first.day);
    return days.first.isAfter(firstDay);
  }

  void _move(int delta) => setState(() {
        _offset = (_offset + delta).clamp(0, 1 << 20);
        _selected = _range - 1;
      });

  String _periodLabel(List<DateTime> days) {
    final start = days.first;
    final end = days.last;
    final thisYear = DateTime.now().year;
    String fmt(DateTime d) =>
        d.year == thisYear ? '${d.month}/${d.day}' : '${d.year}/${d.month}/${d.day}';
    return '${fmt(start)} 〜 ${fmt(end)}';
  }

  void _selectAt(double dx, double width) {
    final slot = (width - _padLeft - _padRight) / _range;
    final index = ((dx - _padLeft) / slot).floor().clamp(0, _range - 1);
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final days = _days();
    final records = days.map(widget.recordFor).toList();
    final selected = _selected.clamp(0, days.length - 1);
    final endsToday = _offset == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('1週間')),
              ButtonSegment(value: 28, label: Text('4週間')),
            ],
            selected: {_range},
            showSelectedIcon: false,
            onSelectionChanged: (value) => setState(() {
              _range = value.first;
              _offset = 0;
              _selected = _range - 1;
            }),
          ),
        ),
        const SizedBox(height: 6),
        // ◀ 期間 ▶
        Row(
          children: [
            IconButton(
              tooltip: '前の期間',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: _canGoBack(days) ? () => _move(1) : null,
            ),
            Expanded(
              child: Text(
                _periodLabel(days),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: '次の期間',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: endsToday ? null : () => _move(-1),
            ),
          ],
        ),
        if (!endsToday)
          Center(
            child: TextButton(
              onPressed: () => setState(() {
                _offset = 0;
                _selected = _range - 1;
              }),
              child: const Text('今日にもどる'),
            ),
          ),
        const SizedBox(height: 4),
        _ChartCard(
          title: '体調',
          child: _TapArea(
            onSelect: _selectAt,
            child: CustomPaint(
              painter: _FaceChartPainter(
                days: days,
                records: records,
                selected: selected,
                endsToday: endsToday,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _ChartCard(
          title: 'うがい回数',
          trailing: const _TargetLegend(),
          child: _TapArea(
            onSelect: _selectAt,
            child: CustomPaint(
              painter: _GargleChartPainter(
                days: days,
                records: records,
                selected: selected,
                endsToday: endsToday,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _SelectedDayCard(
          day: days[selected],
          record: records[selected],
          isToday: endsToday && selected == days.length - 1,
          dayFromTransplant: widget.dayFromTransplant(days[selected]),
        ),
      ],
    );
  }
}

/// タップ・横なぞりで日を選ぶ
class _TapArea extends StatelessWidget {
  final void Function(double dx, double width) onSelect;
  final Widget child;

  const _TapArea({required this.onSelect, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => onSelect(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => onSelect(d.localPosition.dx, width),
          child: SizedBox(height: 160, width: width, child: child),
        );
      },
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _ChartCard({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EAF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _TargetLegend extends StatelessWidget {
  const _TargetLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 2,
          decoration: BoxDecoration(
            color: _targetColor,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(width: 4),
        const Text(
          'その日の目標',
          style: TextStyle(fontSize: 11, color: _axisTextColor),
        ),
      ],
    );
  }
}

/// 選んだ日の内容
class _SelectedDayCard extends StatelessWidget {
  final DateTime day;
  final DailyRecord? record;
  final bool isToday;
  final int? dayFromTransplant;

  const _SelectedDayCard({
    required this.day,
    required this.record,
    required this.isToday,
    required this.dayFromTransplant,
  });

  @override
  Widget build(BuildContext context) {
    final r = record;
    final face = r?.face;
    final dateText = '${day.month}/${day.day}(${_weekdays[day.weekday - 1]})'
        '${isToday ? '・今日' : ''}';
    final dayText = dayFromTransplant == null
        ? null
        : 'Day ${dayFromTransplant! > 0 ? '+' : ''}$dayFromTransplant';

    String faceText;
    if (r == null) {
      faceText = '記録なし';
    } else if (face == null) {
      faceText = '体調 未入力';
    } else {
      faceText = '${face.emoji} ${face.label}';
    }

    String gargleText = '';
    if (r != null) {
      gargleText = r.faceScale != null && r.gargleTarget > 0
          ? '💧 ${r.gargleCount} / ${r.gargleTarget}回'
          : '💧 ${r.gargleCount}回';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7CFAF)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dateText,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w900)),
              if (dayText != null)
                Text(dayText,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB0662B))),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              faceText,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          Text(gargleText,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 描画
// ---------------------------------------------------------------------------

Rect _plotRect(Size size) => Rect.fromLTRB(
    _padLeft, _padTop, size.width - _padRight, size.height - _padBottom);

double _slotWidth(Rect plot, int n) => plot.width / n;

double _xOf(Rect plot, int n, int i) =>
    plot.left + _slotWidth(plot, n) * (i + 0.5);

void _drawText(
  Canvas canvas,
  String text,
  Offset anchor, {
  double fontSize = 10,
  Color color = _axisTextColor,
  TextAlign align = TextAlign.center,
  FontWeight weight = FontWeight.w600,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontSize: fontSize, color: color, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  // anchor は「横：align の位置、縦：文字の中心」
  final dx = switch (align) {
    TextAlign.right => anchor.dx - painter.width,
    TextAlign.left => anchor.dx,
    _ => anchor.dx - painter.width / 2,
  };
  painter.paint(canvas, Offset(dx, anchor.dy - painter.height / 2));
}

/// 選んだ日の背景の帯
void _drawSelectedBand(Canvas canvas, Rect plot, int n, int selected) {
  final slot = _slotWidth(plot, n);
  final rect = Rect.fromLTWH(
      plot.left + slot * selected, plot.top - 4, slot, plot.height + 8);
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, const Radius.circular(6)),
    Paint()..color = _selectedBandColor,
  );
}

/// 下の日付ラベル。1週間は毎日、4週間は右端から7日おき
void _drawDayLabels(Canvas canvas, Rect plot, List<DateTime> days,
    int selected, bool endsToday) {
  final n = days.length;
  final step = n <= 7 ? 1 : 7;
  for (var i = 0; i < n; i++) {
    final fromEnd = n - 1 - i;
    if (fromEnd % step != 0 && i != selected) continue;
    final d = days[i];
    final label =
        endsToday && fromEnd == 0 ? '今日' : '${d.month}/${d.day}';
    _drawText(
      canvas,
      label,
      Offset(_xOf(plot, n, i), plot.bottom + _padBottom / 2 + 2),
      color: i == selected ? const Color(0xFF222222) : _axisTextColor,
      weight: i == selected ? FontWeight.w900 : FontWeight.w600,
    );
  }
}

/// 体調の折れ線（縦軸：1〜5の顔）
class _FaceChartPainter extends CustomPainter {
  final List<DateTime> days;
  final List<DailyRecord?> records;
  final int selected;
  final bool endsToday;

  _FaceChartPainter({
    required this.days,
    required this.records,
    required this.selected,
    required this.endsToday,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size);
    final n = days.length;
    double yOf(int v) => plot.top + (5 - v) / 4 * plot.height;

    _drawSelectedBand(canvas, plot, n, selected);

    // 横の目盛り線と顔
    final gridPaint = Paint()
      ..color = _gridColor
      ..strokeWidth = 1;
    for (final face in FaceScale.values) {
      final y = yOf(face.value);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _drawText(canvas, face.emoji, Offset(_padLeft - 18, y), fontSize: 14);
    }

    // 折れ線（記録のない日で切る）
    final linePaint = Paint()
      ..color = _faceColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    var penDown = false;
    for (var i = 0; i < n; i++) {
      final v = records[i]?.faceScale;
      if (v == null) {
        penDown = false;
        continue;
      }
      final p = Offset(_xOf(plot, n, i), yOf(v));
      if (penDown) {
        path.lineTo(p.dx, p.dy);
      } else {
        path.moveTo(p.dx, p.dy);
        penDown = true;
      }
    }
    canvas.drawPath(path, linePaint);

    // 点（白いふち付き）。4週間のときは少し小さく
    final radius = n <= 7 ? 5.0 : 4.0;
    for (var i = 0; i < n; i++) {
      final v = records[i]?.faceScale;
      if (v == null) continue;
      final p = Offset(_xOf(plot, n, i), yOf(v));
      canvas.drawCircle(p, radius + 2, Paint()..color = Colors.white);
      canvas.drawCircle(
          p, i == selected ? radius + 1.5 : radius, Paint()..color = _faceColor);
    }

    _drawDayLabels(canvas, plot, days, selected, endsToday);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// うがい回数の棒（＋その日の目標の線）
class _GargleChartPainter extends CustomPainter {
  final List<DateTime> days;
  final List<DailyRecord?> records;
  final int selected;
  final bool endsToday;

  _GargleChartPainter({
    required this.days,
    required this.records,
    required this.selected,
    required this.endsToday,
  });

  int _targetOf(DailyRecord? r) =>
      r != null && r.faceScale != null ? r.gargleTarget : 0;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size);
    final n = days.length;

    var maxY = 8;
    for (final r in records) {
      if (r == null) continue;
      maxY = max(maxY, max(r.gargleCount, _targetOf(r)));
    }
    double yOf(num v) => plot.bottom - v / maxY * plot.height;

    _drawSelectedBand(canvas, plot, n, selected);

    // 横の目盛り線（0・半分・最大）
    final gridPaint = Paint()
      ..color = _gridColor
      ..strokeWidth = 1;
    for (final v in {0, (maxY / 2).round(), maxY}) {
      final y = yOf(v);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _drawText(canvas, '$v', Offset(_padLeft - 8, y), align: TextAlign.right);
    }

    final slot = _slotWidth(plot, n);
    final barWidth = min(18.0, slot * 0.6);
    final barPaint = Paint()..color = _gargleColor;
    final targetPaint = Paint()
      ..color = _targetColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < n; i++) {
      final r = records[i];
      if (r == null) continue;
      final cx = _xOf(plot, n, i);

      // 棒（上の角だけ丸く、下は0の線にそろえる）
      if (r.gargleCount > 0) {
        final rect = Rect.fromLTRB(cx - barWidth / 2, yOf(r.gargleCount),
            cx + barWidth / 2, plot.bottom);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          barPaint,
        );
      }

      // その日の目標
      final target = _targetOf(r);
      if (target > 0) {
        final y = yOf(target);
        canvas.drawLine(
          Offset(cx - barWidth / 2 - 3, y),
          Offset(cx + barWidth / 2 + 3, y),
          targetPaint,
        );
      }
    }

    // 選んだ日だけ回数を棒の上に出す
    final sel = records[selected];
    if (sel != null && sel.gargleCount > 0) {
      _drawText(
        canvas,
        '${sel.gargleCount}',
        Offset(_xOf(plot, n, selected),
            max(plot.top, yOf(sel.gargleCount) - 9)),
        fontSize: 11,
        color: const Color(0xFF222222),
        weight: FontWeight.w900,
      );
    }

    _drawDayLabels(canvas, plot, days, selected, endsToday);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}