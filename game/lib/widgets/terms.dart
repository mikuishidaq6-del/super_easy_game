import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 「ご利用にあたって」の本文（β版のたたき台。チームとオーナーさんで確認してから公開する）
const termsSections = <(String, String)>[
  (
    'このアプリについて',
    '移植支援アプリは、造血幹細胞移植を受ける方が、体調が悪い日でも負担なくセルフケアを続けられるように作った、育成ゲーム型の記録アプリです。現在はβ版（試験公開）です。',
  ),
  (
    '医療行為ではありません',
    'このアプリは診断・治療・医療上の判断を行うものではありません。うがいの目標回数などは、続けやすさのための目安です。\n'
        '体調が心配なとき、熱が出たとき、いつもと違うと感じたときは、アプリではなく、病院の指示どおりに医師・看護師へ連絡してください。',
  ),
  (
    'データについて',
    '入力した内容（ニックネーム、輸注日、体調、うがいの回数など）は、お使いの端末（ブラウザ）の中だけに保存されます。インターネット上のサーバーへは送信しません。\n'
        '「記録をコピー」を使った場合は、貼り付け先（メールなど）に送った内容だけが外に出ます。',
  ),
  (
    'データが消えることがあります',
    '次のような場合、記録やレベルが消えることがあります。\n'
        '・ブラウザの履歴やサイトデータを削除したとき\n'
        '・別の端末やブラウザで開いたとき（データは引き継がれません）\n'
        '・iPhoneでホーム画面に追加せず、ブラウザで開いたまましばらく使わなかったとき\n'
        '大事な記録は、きろく画面の「記録をコピー」で控えをとっておくと安心です。',
  ),
  (
    'β版について',
    '試験公開中のため、不具合があったり、予告なく内容が変わったり、公開を終了したりすることがあります。',
  ),
];

/// 「ご利用にあたって」を表示する
Future<void> showTermsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sheet),
      ),
      title: const Text('ご利用にあたって', style: AppText.title),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (title, body) in termsSections) ...[
              Text(title, style: AppText.headline.copyWith(fontSize: 16)),
              const SizedBox(height: 4),
              Text(body, style: AppText.body.copyWith(fontSize: 14)),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('とじる'),
        ),
      ],
    ),
  );
}

/// Web版（PWA）のときだけ出す「ホーム画面に追加してね」の案内
class HomeScreenTip extends StatelessWidget {
  const HomeScreenTip({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();

    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final how = isIos
        ? 'Safari の下にある共有ボタン（□に↑）→「ホーム画面に追加」'
        : 'ブラウザ右上の︙メニュー →「ホーム画面に追加」または「アプリをインストール」';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warnSoft,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.warnLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📱 ホーム画面に追加してください',
            style: AppText.headline.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            '$how\n'
            'ホーム画面から開くと、アプリのように使えて、記録も消えにくくなります。',
            style: AppText.body.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
