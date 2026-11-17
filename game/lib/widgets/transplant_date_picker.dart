import 'package:flutter/material.dart';

/// 輸注日を選ぶカレンダー（初回設定と設定画面で共通）
///
/// - 入院は輸注の1週間前ごろが多いので、未設定なら「1週間後」を選んだ状態で開く
/// - 輸注前の人も設定できるよう、1年後まで選べる
/// - カレンダーが基本。右上の✏️で手入力にも切り替えられる
Future<DateTime?> showTransplantDatePicker(
  BuildContext context, {
  DateTime? current,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final first = DateTime(2000);
  final last = DateTime(today.year + 1, today.month, today.day);

  var initial = current ?? today.add(const Duration(days: 7));
  // 範囲外の日付が保存されていても落ちないようにする
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;

  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    initialEntryMode: DatePickerEntryMode.calendar,
    helpText: '輸注日を選択',
    fieldLabelText: '輸注日',
    fieldHintText: '年/月/日',
    errorFormatText: '日付の形で入力してください（例：2026/11/01）',
    errorInvalidText: '選べない日付です',
  );
}

/// 2026年11月1日 の形
String formatJapaneseDate(DateTime date) =>
    '${date.year}年${date.month}月${date.day}日';
