import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:super_easy_game/models/game_models.dart';
import 'package:super_easy_game/providers/game_provider.dart';
import 'package:super_easy_game/screens/records_screen.dart';

void main() {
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