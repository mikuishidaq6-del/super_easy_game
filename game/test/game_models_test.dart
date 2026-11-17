import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:super_easy_game/models/game_models.dart';
import 'package:super_easy_game/providers/game_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // 保存処理（SharedPreferences）をテスト用のメモリ上に置き換える
    SharedPreferences.setMockInitialValues({});
  });

  group('FaceScale tests', () {
    test('FaceScale has 5 values', () {
      expect(FaceScale.values.length, 5);
    });

    test('FaceScale values are 1-5', () {
      expect(FaceScale.veryBad.value, 1);
      expect(FaceScale.bad.value, 2);
      expect(FaceScale.neutral.value, 3);
      expect(FaceScale.good.value, 4);
      expect(FaceScale.veryGood.value, 5);
    });

    test('expMultiplier is the same for every face (来ただけでOK)', () {
      for (final face in FaceScale.values) {
        expect(face.expMultiplier, 1.0);
      }
    });
  });

  group('HealthActivity tests', () {
    test('Only gargle activity remains in MVP scope', () {
      expect(HealthActivity.all.length, 1);
      expect(HealthActivity.all.first.id, 'gargle');
      expect(HealthActivity.all.first.name, 'うがい');
    });

    test('Gargle activity provides a positive exp reward', () {
      final gargle = HealthActivity.all.first;
      expect(gargle.expReward, greaterThan(0));
    });
  });

  group('Player level tests', () {
    test('Starts at level 1 with 0 exp', () {
      final provider = GameProvider();
      expect(provider.playerLevel, 1);
      expect(provider.playerLevelProgress, 0);
      expect(provider.expToNextPlayerLevel, GameProvider.expPerLevel);
    });

    test('Face input gives exp and daily coins', () async {
      final provider = GameProvider();
      final coinsBefore = provider.coins;
      final exp = await provider.selectFaceScale(FaceScale.neutral);
      expect(exp, 20);
      expect(provider.totalExp, 20);
      expect(provider.coins, coinsBefore + GameProvider.dailyCoinReward);
    });

    test('Face input is counted only once per day', () async {
      final provider = GameProvider();
      await provider.selectFaceScale(FaceScale.good);
      final second = await provider.selectFaceScale(FaceScale.veryGood);
      expect(second, 0);
      expect(provider.totalExp, 20);
    });

    test('Level goes up every 100 exp and lastActionLeveledUp is set',
        () async {
      final provider = GameProvider();
      provider.setTodayFaceScaleForTest(FaceScale.veryGood); // 目標8回
      final gargle = HealthActivity.all.first; // +20 EXP

      for (var i = 0; i < 4; i++) {
        await provider.recordActivity(gargle);
        expect(provider.lastActionLeveledUp, isFalse);
      }
      expect(provider.totalExp, 80);
      expect(provider.playerLevel, 1);

      await provider.recordActivity(gargle);
      expect(provider.totalExp, 100);
      expect(provider.playerLevel, 2);
      expect(provider.lastActionLeveledUp, isTrue);
    });
  });

  group('Gargle tests', () {
    test('Gargle goal changes by face condition', () {
      final provider = GameProvider();
      provider.setTodayFaceScaleForTest(FaceScale.veryBad);
      expect(provider.gargleTargetForToday(), 5);

      provider.setTodayFaceScaleForTest(FaceScale.bad);
      expect(provider.gargleTargetForToday(), 6);

      provider.setTodayFaceScaleForTest(FaceScale.neutral);
      expect(provider.gargleTargetForToday(), 7);

      provider.setTodayFaceScaleForTest(FaceScale.good);
      expect(provider.gargleTargetForToday(), 8);
    });

    test('Gargle gives coins', () async {
      final provider = GameProvider();
      provider.setTodayFaceScaleForTest(FaceScale.neutral);
      final gargle = HealthActivity.all.first;
      final coinsBefore = provider.coins;
      await provider.recordActivity(gargle);
      expect(provider.coins, coinsBefore + gargle.coinReward);
      expect(gargle.coinReward, greaterThan(0));
    });

    test('Gargle stops giving exp after the daily goal', () async {
      final provider = GameProvider();
      provider.setTodayFaceScaleForTest(FaceScale.veryBad); // 目標5回
      final gargle = HealthActivity.all.first;
      for (var i = 0; i < 5; i++) {
        await provider.recordActivity(gargle);
      }
      expect(await provider.recordActivity(gargle), 0);
      expect(provider.gargleCount, 5);
    });
  });

  group('Pet room tests', () {
    test('Cleanliness and poops follow time since last cleaning', () {
      final provider = GameProvider();
      final now = DateTime(2026, 10, 25, 12, 0);

      provider.setLastCleanedAtForTest(now, now: now);
      expect(provider.petCleanliness, 100);
      expect(provider.poopCount, 0);

      // 10分後：清潔度 -5、フン 2個
      provider.setLastCleanedAtForTest(
        now.subtract(const Duration(minutes: 10)),
        now: now,
      );
      expect(provider.petCleanliness, 95);
      expect(provider.poopCount, 2);

      // 1日後：下限・上限で止まる
      provider.setLastCleanedAtForTest(
        now.subtract(const Duration(days: 1)),
        now: now,
      );
      expect(provider.petCleanliness, 0);
      expect(provider.poopCount, GameProvider.maxPoops);
    });

    test('Cleaning resets the room', () async {
      final provider = GameProvider();
      provider.setLastCleanedAtForTest(
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(provider.poopCount, greaterThan(0));

      await provider.cleanRoom();
      expect(provider.petCleanliness, 100);
      expect(provider.poopCount, 0);
    });

    test('Hunger drops over time and keeps the leftover minutes', () {
      final provider = GameProvider();
      final start = DateTime(2026, 10, 25, 12, 0);
      const step = GameProvider.hungerDropMinutes;

      // 1回分にちょっと足りない → 下がらない
      provider.setHungerForTest(80, start,
          now: start.add(const Duration(minutes: step - 1)));
      expect(provider.petHunger, 80);

      // 2回分＋端数 → 2下がる
      provider.setHungerForTest(80, start,
          now: start.add(const Duration(minutes: step * 2 + 10)));
      expect(provider.petHunger, 78);

      // とても長い時間 → 0で止まる
      provider.setHungerForTest(80, start,
          now: start.add(const Duration(days: 30)));
      expect(provider.petHunger, 0);
    });

    test('Feeding raises hunger and uses up food', () async {
      final provider = GameProvider();
      provider.setHungerForTest(50, DateTime.now());
      provider.addFoodForTest('milk', 1);

      expect(await provider.feedPet('milk', 15), isTrue);
      expect(provider.petHunger, 65);
      expect(provider.foodInventory['milk'], 0);
      expect(await provider.feedPet('milk', 15), isFalse);
    });

    test('Pats are limited per day', () async {
      final provider = GameProvider();
      for (var i = 0; i < GameProvider.maxPatsPerDay; i++) {
        expect(await provider.patPet(), isTrue);
      }
      expect(await provider.patPet(), isFalse);
      expect(provider.patsRemaining, 0);
    });
  });

  group('Daily history tests', () {
    test('Today record follows face input, gargle and pet care', () async {
      final provider = GameProvider();
      await provider.selectFaceScale(FaceScale.bad); // 目標6回
      final gargle = HealthActivity.all.first;
      await provider.recordActivity(gargle);
      await provider.recordActivity(gargle);
      await provider.patPet();
      await provider.cleanRoom();

      final record = provider.recordFor(DateTime.now())!;
      expect(record.faceScale, 2);
      expect(record.gargleCount, 2);
      expect(record.gargleTarget, 6);
      expect(record.patCount, 1);
      expect(record.cleanCount, 1);
      expect(record.feedCount, 0);
    });

    test('Feeding is counted', () async {
      final provider = GameProvider();
      provider.setHungerForTest(10, DateTime.now());
      provider.addFoodForTest('milk', 2);
      await provider.feedPet('milk', 15);
      await provider.feedPet('milk', 15);
      expect(provider.recordFor(DateTime.now())!.feedCount, 2);
    });

    test('No record for days the app was not opened', () {
      final provider = GameProvider();
      expect(
        provider.recordFor(DateTime.now().subtract(const Duration(days: 3))),
        isNull,
      );
    });

    test('History survives an app restart', () async {
      final first = GameProvider();
      await first.selectFaceScale(FaceScale.good);

      final second = GameProvider();
      await second.initialize();
      expect(second.recordFor(DateTime.now())?.faceScale, 4);
    });

    test('DailyRecord JSON round trip', () {
      final record = DailyRecord(
        date: '2026-10-25',
        faceScale: 3,
        gargleCount: 5,
        gargleTarget: 7,
        feedCount: 1,
        patCount: 2,
        cleanCount: 1,
      );
      final copy = DailyRecord.fromJson(record.toJson());
      expect(copy.toJson(), record.toJson());
      expect(copy.face, FaceScale.neutral);
    });

    test('CSV has a header and one line per recorded day', () async {
      final provider = GameProvider();
      provider.setTransplantDate(
          DateTime.now().subtract(const Duration(days: 12)));
      await provider.selectFaceScale(FaceScale.neutral);

      final lines = provider.exportCsv().split('\n');
      expect(lines.first, startsWith('date,day_from_transplant,face_scale'));
      expect(lines.length, 2);
      expect(lines[1], contains(',12,3,普通,0,7,'));
    });
  });

  group('Profile tests', () {
    test('Days since transplant are tracked from transplant date', () {
      final provider = GameProvider();
      provider.setTransplantDate(
          DateTime.now().subtract(const Duration(days: 12)));
      expect(provider.daysSinceTransplant, 12);
    });

    test('Transplant day label: before / Day 0 / after', () {
      final provider = GameProvider();
      provider.setTransplantDate(DateTime(2026, 11, 1));

      // 時刻に関係なく、日付だけで数える
      expect(provider.transplantDayLabelAt(DateTime(2026, 10, 25, 23, 59)),
          '輸注まで7日');
      expect(provider.transplantDayLabelAt(DateTime(2026, 10, 31, 0, 1)),
          '輸注まで1日');
      expect(provider.transplantDayLabelAt(DateTime(2026, 11, 1, 12, 0)),
          '今日は輸注の日');
      expect(provider.transplantDayLabelAt(DateTime(2026, 11, 2, 8, 0)),
          '移植後1日');
      expect(provider.transplantDayLabelAt(DateTime(2027, 2, 9)),
          '移植後100日');
    });

    test('Profile can be updated and history is kept', () async {
      final provider = GameProvider();
      await provider.saveProfile(
        playerName: 'たくと',
        transplantDate: DateTime(2026, 11, 1),
        usagePurpose: 'キャラクターを育てたい',
        privacyConsent: true,
      );
      await provider.selectFaceScale(FaceScale.good);

      // 輸注日が延期になった
      final ok = await provider.updateProfile(
        playerName: '  たくと2 ',
        transplantDate: DateTime(2026, 11, 8),
      );
      expect(ok, isTrue);
      expect(provider.playerName, 'たくと2');
      expect(provider.transplantDayLabelAt(DateTime(2026, 11, 1)),
          '輸注まで7日');
      expect(provider.recordFor(DateTime.now())?.faceScale, 4);
    });

    test('Empty name is rejected', () async {
      final provider = GameProvider();
      final ok = await provider.updateProfile(
        playerName: '   ',
        transplantDate: DateTime(2026, 11, 1),
      );
      expect(ok, isFalse);
    });

    test('No transplant label before the date is set', () {
      final provider = GameProvider();
      expect(provider.transplantDayLabel, isNull);
    });

    test('Face input is allowed only once per day', () {
      final provider = GameProvider();
      expect(provider.canInputFaceToday, isTrue);

      provider.setTodayFaceScaleForTest(FaceScale.good);
      expect(provider.canInputFaceToday, isFalse);
    });
  });
}