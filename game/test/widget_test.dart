import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:super_easy_game/models/game_models.dart';
import 'package:super_easy_game/providers/game_provider.dart';
import 'package:super_easy_game/screens/home_screen.dart';
import 'package:super_easy_game/screens/profile_setup_screen.dart';
import 'package:super_easy_game/screens/records_screen.dart';
import 'package:super_easy_game/theme/app_theme.dart';

void main() {
  testWidgets('ごはんのトレイを開いても、猫と上の表示の位置は変わらない', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = GameProvider();
    await tester.runAsync(() => game.selectFaceScale(FaceScale.good));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: game,
        child: MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      ),
    );
    await tester.pump();

    final cat = find.byKey(const ValueKey('room-cat'));
    final needs = find.text('まんぷく');
    final catBefore = tester.getTopLeft(cat);
    final needsBefore = tester.getTopLeft(needs);

    await tester.tap(find.text('ごはん'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('持っているごはんがありません'), findsOneWidget);
    expect(tester.getTopLeft(cat), catBefore);
    expect(tester.getTopLeft(needs), needsBefore);

    // 閉じても同じ
    await tester.tap(find.text('ごはん'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getTopLeft(cat), catBefore);

    // タイマーと猫の呼吸アニメーションを止めてから終わる
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('猫をなでると、なでた回数が増える', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = GameProvider();
    await tester.runAsync(() => game.selectFaceScale(FaceScale.good));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: game,
        child: MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('なでる'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.patsToday, 1);
    expect(find.text('ゴロゴロ…'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('はじめの設定から「ご利用にあたって」が開ける', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: GameProvider(),
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );

    await tester.ensureVisible(find.text('「ご利用にあたって」を読む'));
    await tester.tap(find.text('「ご利用にあたって」を読む'));
    await tester.pumpAndSettle();

    expect(find.text('医療行為ではありません'), findsOneWidget);
    await tester.tap(find.text('とじる'));
    await tester.pumpAndSettle();
    expect(find.text('医療行為ではありません'), findsNothing);
  });

  testWidgets('きろく画面にグラフが出て、4週間に切り替えられる', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = GameProvider();
    await tester.runAsync(() async {
      await game.selectFaceScale(FaceScale.good);
      await game.recordActivity(HealthActivity.all.first);
    });

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: game,
        child: const MaterialApp(home: RecordsScreen()),
      ),
    );

    expect(find.text('体調'), findsOneWidget);
    expect(find.text('うがい回数'), findsOneWidget);
    // 最初は今日が選ばれていて、今日の内容が出ている
    expect(find.text('💧 1 / 8回'), findsWidgets);

    // 記録が今日の分しかないので、前にも次にも進めない
    IconButton button(String tooltip) => tester.widget<IconButton>(
        find.ancestor(
            of: find.byTooltip(tooltip), matching: find.byType(IconButton)));
    expect(button('前の期間').onPressed, isNull);
    expect(button('次の期間').onPressed, isNull);

    await tester.ensureVisible(find.text('4週間'));
    await tester.tap(find.text('4週間'));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('古い記録があれば ◀ でさかのぼって、今日にもどれる', (tester) async {
    // 40日前の記録を入れておく
    final old = DateTime.now().subtract(const Duration(days: 40));
    final key = '${old.year.toString().padLeft(4, '0')}-'
        '${old.month.toString().padLeft(2, '0')}-'
        '${old.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'daily_history':
          '{"$key":{"date":"$key","faceScale":2,"gargleCount":3,"gargleTarget":6}}',
    });
    final game = GameProvider();
    await tester.runAsync(game.initialize);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: game,
        child: const MaterialApp(home: RecordsScreen()),
      ),
    );

    await tester.ensureVisible(find.byTooltip('前の期間'));
    await tester.tap(find.byTooltip('前の期間'));
    await tester.pump();
    expect(find.text('今日にもどる'), findsOneWidget);

    await tester.tap(find.text('今日にもどる'));
    await tester.pump();
    expect(find.text('今日にもどる'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
