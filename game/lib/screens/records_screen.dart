import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/record_charts.dart';
import '../widgets/ui.dart';

/// きろく画面：体調とセルフケアを、看護師さんに見せられる形でまとめる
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

    final who = [
      game.playerName ?? 'プレイヤー',
      if (game.transplantDayLabel != null) game.transplantDayLabel!,
    ].join('　');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            ScreenHeading(title: 'きろく', subtitle: who),
            const SizedBox(height: 20),
            const SectionTitle('この1週間'),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(
                      label: 'ひらいた日',
                      value: '$openedDays',
                      unit: '/ $_days日',
                    ),
                    const VerticalDivider(),
                    _Stat(
                      label: '体調を入力',
                      value: '$faceDays',
                      unit: '/ $_days日',
                    ),
                    const VerticalDivider(),
                    _Stat(
                      label: 'うがい',
                      value: '$gargleDone',
                      unit: gargleTarget > 0 ? '/ $gargleTarget回' : '回',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < days.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    _DayRow(
                      day: days[i],
                      record: records[i],
                      isToday: i == 0,
                      weekday: _weekdays[days[i].weekday - 1],
                      dayFromTransplant: game.daysFromTransplantAt(days[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            const SectionTitle('グラフ'),
            RecordCharts(
              recordFor: game.recordFor,
              dayFromTransplant: game.daysFromTransplantAt,
              firstRecordedDay: game.firstRecordedDay,
            ),
            const SizedBox(height: 28),
            _ExportButton(game: game),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _Stat({required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: AppText.small, textAlign: TextAlign.center),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 3),
                Text(unit, style: AppText.label),
              ],
            ),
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
      color: isToday ? AppColors.primarySoft.withValues(alpha: 0.5) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isToday ? '今日' : '${day.month}/${day.day}($weekday)',
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
                if (dayLabel != null)
                  Text(
                    dayLabel,
                    style: AppText.small.copyWith(
                        color: AppColors.day, fontWeight: FontWeight.w800),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 104,
            child: face == null
                ? Text(r == null ? '—' : '体調 未入力', style: AppText.small)
                : Row(
                    children: [
                      Text(face.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          face.label,
                          maxLines: 2,
                          style: AppText.small.copyWith(color: AppColors.ink),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 8),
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
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        if (target > 0) ...[
          const SizedBox(height: 5),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            color: progress >= 1 ? AppColors.good : AppColors.water,
            backgroundColor: AppColors.waterSoft,
          ),
        ],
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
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
        ),
        const SizedBox(height: 8),
        const Text(
          '記録はこの端末の中だけに保存されています。',
          textAlign: TextAlign.center,
          style: AppText.small,
        ),
      ],
    );
  }
}
