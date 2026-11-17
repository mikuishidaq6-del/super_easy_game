import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../widgets/record_charts.dart';

/// きろく画面：この1週間の体調とセルフケアを、看護師さんに見せられる形でまとめる
class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  static const _days = 7;
  static const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // 今日から6日前まで（新しい順）
    final days = List.generate(
        _days, (i) => DateTime(today.year, today.month, today.day - i));
    final records = days.map(game.recordFor).toList();

    final openedDays = records.where((r) => r != null).length;
    final faceDays = records.where((r) => r?.faceScale != null).length;
    final gargleDone =
        records.fold<int>(0, (sum, r) => sum + (r?.gargleCount ?? 0));
    final gargleTarget = records.fold<int>(
        0, (sum, r) => sum + (r?.faceScale != null ? r!.gargleTarget : 0));

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text('きろく', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFF6F7FB),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _Header(game: game),
            const SizedBox(height: 12),
            _WeekSummary(
              openedDays: openedDays,
              faceDays: faceDays,
              gargleDone: gargleDone,
              gargleTarget: gargleTarget,
            ),
            const SizedBox(height: 16),
            const Text(
              'グラフ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            RecordCharts(
              recordFor: game.recordFor,
              dayFromTransplant: game.daysFromTransplantAt,
              firstRecordedDay: game.firstRecordedDay,
            ),
            const SizedBox(height: 20),
            const Text(
              'この1週間',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < days.length; i++)
              _DayRow(
                day: days[i],
                record: records[i],
                isToday: i == 0,
                weekday: _weekdays[days[i].weekday - 1],
                dayFromTransplant: game.daysFromTransplantAt(days[i]),
              ),
            const SizedBox(height: 20),
            _ExportButton(game: game),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final GameProvider game;

  const _Header({required this.game});

  @override
  Widget build(BuildContext context) {
    final label = game.transplantDayLabel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              game.playerName ?? 'プレイヤー',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
          if (label != null)
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFFB0662B),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeekSummary extends StatelessWidget {
  final int openedDays;
  final int faceDays;
  final int gargleDone;
  final int gargleTarget;

  const _WeekSummary({
    required this.openedDays,
    required this.faceDays,
    required this.gargleDone,
    required this.gargleTarget,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            emoji: '🐱',
            label: 'ひらいた日',
            value: '$openedDays / ${RecordsScreen._days}日',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            emoji: '🙂',
            label: '体調を入力',
            value: '$faceDays / ${RecordsScreen._days}日',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            emoji: '💧',
            label: 'うがい',
            value: gargleTarget > 0 ? '$gargleDone / $gargleTarget回' : '$gargleDone回',
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;

  const _SummaryTile({
    required this.emoji,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF6F7683),
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          FittedBox(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final DateTime day;
  final DailyRecord? record;
  final bool isToday;
  final String weekday;
  final int? dayFromTransplant;

  const _DayRow({
    required this.day,
    required this.record,
    required this.isToday,
    required this.weekday,
    required this.dayFromTransplant,
  });

  @override
  Widget build(BuildContext context) {
    final r = record;
    final face = r?.face;
    final dayLabel = dayFromTransplant == null
        ? null
        : 'Day ${dayFromTransplant! > 0 ? '+' : ''}$dayFromTransplant';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _cardDecoration(
        highlight: isToday,
      ),
      child: Row(
        children: [
          // 日付
          SizedBox(
            width: 74,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isToday ? '今日' : '${day.month}/${day.day}($weekday)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w900),
                ),
                if (dayLabel != null)
                  Text(
                    dayLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB0662B),
                    ),
                  ),
              ],
            ),
          ),
          // 体調
          SizedBox(
            width: 92,
            child: face == null
                ? Text(
                    r == null ? '—' : '未入力',
                    style: const TextStyle(color: Color(0xFFA0A6B2)),
                  )
                : Row(
                    children: [
                      Text(face.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          face.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
          ),
          // うがい
          Expanded(
            child: r == null
                ? const SizedBox.shrink()
                : _GargleBar(
                    count: r.gargleCount,
                    target: r.faceScale != null ? r.gargleTarget : 0,
                  ),
          ),
        ],
      ),
    );
  }
}

class _GargleBar extends StatelessWidget {
  final int count;
  final int target;

  const _GargleBar({required this.count, required this.target});

  @override
  Widget build(BuildContext context) {
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          target > 0 ? '💧 $count / $target回' : '💧 $count回',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        if (target > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFE9EDF5),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF5AAAE7)),
            ),
          ),
      ],
    );
  }
}

class _ExportButton extends StatelessWidget {
  final GameProvider game;

  const _ExportButton({required this.game});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: game.exportCsv()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('全期間の記録をコピーしました。メールなどに貼り付けて送れます'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: game.recordedDays == 0 ? null : () => _copy(context),
          icon: const Icon(Icons.copy_rounded),
          label: const Text('記録をコピー（CSV）'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          '記録はこの端末の中だけに保存されています。',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: Color(0xFF8A90A0)),
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration({bool highlight = false}) {
  return BoxDecoration(
    color: highlight ? const Color(0xFFFFF9F0) : Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(
      color: highlight ? const Color(0xFFE7CFAF) : const Color(0xFFE7EAF1),
    ),
  );
}