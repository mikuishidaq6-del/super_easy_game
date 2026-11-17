import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../models/game_models.dart';

/// ゲーム全体の状態を管理するProvider
class GameProvider extends ChangeNotifier {
  // --- 永続化キー ---
  static const _keyExp = 'total_exp';
  static const _keyLoginStreak = 'login_streak';
  static const _keyLastLoginDate = 'last_login_date';
  static const _keyTodayFaceScale = 'today_face_scale';
  static const _keyTodayActivities = 'today_activities';
  static const _keyGargleCount = 'today_gargle_count';
  static const _keyTransplantDate = 'transplant_date';
  static const _keyPlayerName = 'player_name';
  static const _keyUsagePurpose = 'usage_purpose';
  static const _keyPrivacyConsent = 'privacy_consent';
  static const _keyAnonymousPlayerId = 'anonymous_player_id';
  static const _keyCoins = 'coins';
  static const _keyPetHunger = 'pet_hunger';
  static const _keyFoodInventory = 'food_inventory';
  static const _keyPetAffection = 'pet_affection';
  static const _keyPatsToday = 'pats_today';
  static const _keyPetCareDate = 'pet_care_date';
  static const _keyLastCleanedAt = 'last_cleaned_at';
  static const _keyHungerUpdatedAt = 'hunger_updated_at';
  static const _keyDailyHistory = 'daily_history';

  // --- ゲームバランス用の定数（ここを変えれば調整できる） ---
  /// プレイヤーレベル1つあたりに必要なEXP
  static const expPerLevel = 100;

  /// 1日の初回体調入力でもらえるコイン
  static const dailyCoinReward = 5;

  /// 1日になでなでできる回数
  static const maxPatsPerDay = 5;

  /// 清潔度が1%下がるまでの時間（分）
  static const cleanlinessDropMinutes = 2;

  /// フンが1個増えるまでの時間（分）
  static const poopIntervalMinutes = 5;

  /// 部屋に出るフンの最大数
  static const maxPoops = 12;

  /// 満腹度が1%下がるまでの時間（分）
  /// 45分 → 1日で約32%減る。満タンから0%まで約3日。
  /// うがいを全部やった日の収入（約20コイン）で、ミルク2本（+30%）を
  /// 買える程度に合わせている
  static const hungerDropMinutes = 45;

  // --- 状態変数 ---
  int _totalExp = 0;
  int _loginStreak = 0;
  DateTime? _lastLoginDate;
  DateTime? _transplantDate;
  String? _playerName;
  String? _usagePurpose;
  bool _privacyConsent = false;
  String? _anonymousPlayerId;
  FaceScale? _todayFaceScale;
  Set<String> _todayActivities = {};
  int _gargleCount = 0;
  int _coins = 100;
  int _petHunger = 70;
  Map<String, int> _foodInventory = {};
  int _petAffection = 0;
  int _petCleanliness = 100;
  int _patsToday = 0;
  DateTime? _petCareDate;
  int _poopCount = 0;

  /// 最後に掃除した時刻。清潔度とフンの数はここからの経過時間で決まる
  DateTime? _lastCleanedAt;

  /// 満腹度を最後に計算した時刻
  DateTime? _hungerUpdatedAt;

  /// 日付（'yyyy-MM-dd'）ごとの記録
  Map<String, DailyRecord> _history = {};
  bool _initialized = false;
  bool _lastActionLeveledUp = false;

  // --- Getters ---
  int get totalExp => _totalExp;
  int get loginStreak => _loginStreak;
  FaceScale? get todayFaceScale => _todayFaceScale;
  Set<String> get todayActivities => Set.unmodifiable(_todayActivities);
  int get gargleCount => _gargleCount;
  int get coins => _coins;
  int get petHunger => _petHunger;
  Map<String, int> get foodInventory => Map.unmodifiable(_foodInventory);
  int get playerLevel => (_totalExp ~/ expPerLevel) + 1;
  double get playerLevelProgress => (_totalExp % expPerLevel) / expPerLevel;
  int get expToNextPlayerLevel => expPerLevel - (_totalExp % expPerLevel);
  int get petAffection => _petAffection;
  int get petCleanliness => _petCleanliness;
  int get patsToday => _patsToday;
  int get patsRemaining => maxPatsPerDay - _patsToday;
  int get poopCount => _poopCount;
  bool get lastActionLeveledUp => _lastActionLeveledUp;
  DateTime? get transplantDate => _transplantDate;
  String? get playerName => _playerName;
  String? get usagePurpose => _usagePurpose;
  bool get privacyConsent => _privacyConsent;
  String? get anonymousPlayerId => _anonymousPlayerId;
  bool get hasProfile =>
      _playerName != null &&
      _playerName!.trim().isNotEmpty &&
      _usagePurpose != null &&
      _usagePurpose!.isNotEmpty &&
      _transplantDate != null &&
      _privacyConsent &&
      _anonymousPlayerId != null;
  /// 輸注日（Day 0）から今日までの日数。輸注前はマイナス。未設定ならnull
  int? get daysFromTransplant => daysFromTransplantAt(DateTime.now());

  int? daysFromTransplantAt(DateTime now) {
    if (_transplantDate == null) return null;
    // 時刻のずれで1日ずれないよう、日付だけで比べる
    final today = DateTime.utc(now.year, now.month, now.day);
    final day0 = DateTime.utc(
        _transplantDate!.year, _transplantDate!.month, _transplantDate!.day);
    return today.difference(day0).inDays;
  }

  /// 画面に出す経過日数の文言
  /// 輸注前：輸注まで〇日 / 当日：今日は輸注の日 / 輸注後：移植後〇日
  String? get transplantDayLabel => transplantDayLabelAt(DateTime.now());

  String? transplantDayLabelAt(DateTime now) {
    final days = daysFromTransplantAt(now);
    if (days == null) return null;
    if (days < 0) return '輸注まで${-days}日';
    if (days == 0) return '今日は輸注の日';
    return '移植後${days}日';
  }

  int get daysSinceTransplant => daysFromTransplant ?? 0;

  /// 指定した日の記録。アプリを開かなかった日は null
  DailyRecord? recordFor(DateTime day) => _history[_dateKey(day)];

  /// 記録のある日数
  int get recordedDays => _history.length;

  /// いちばん古い記録の日。記録がなければ null
  DateTime? get firstRecordedDay {
    if (_history.isEmpty) return null;
    final first = (_history.keys.toList()..sort()).first;
    return DateTime.parse(first);
  }

  /// 全期間の記録をCSVにする（日付の古い順）
  String exportCsv() {
    const header = 'date,day_from_transplant,face_scale,face_label,'
        'gargle_count,gargle_target,feed_count,pat_count,clean_count';
    final keys = _history.keys.toList()..sort();
    final lines = keys.map((key) {
      final r = _history[key]!;
      final day = daysFromTransplantAt(DateTime.parse(key));
      return [
        r.date,
        day ?? '',
        r.faceScale ?? '',
        r.face?.label ?? '',
        r.gargleCount,
        r.gargleTarget,
        r.feedCount,
        r.patCount,
        r.cleanCount,
      ].join(',');
    });
    return [header, ...lines].join('\n');
  }
  bool get initialized => _initialized;
  bool get hasTodayFaceInput => _todayFaceScale != null;
  bool get canInputFaceToday => _todayFaceScale == null;

  /// 初期化（アプリ起動時に呼ぶ）
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _totalExp = prefs.getInt(_keyExp) ?? 0;
    _loginStreak = prefs.getInt(_keyLoginStreak) ?? 0;
    _coins = prefs.getInt(_keyCoins) ?? 100;
    _petHunger = prefs.getInt(_keyPetHunger) ?? 70;
    final foodJson = prefs.getString(_keyFoodInventory);
    if (foodJson != null) {
      final decoded = jsonDecode(foodJson) as Map<String, dynamic>;
      _foodInventory = decoded.map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      );
    }
    _petAffection = prefs.getInt(_keyPetAffection) ?? 0;
    _patsToday = prefs.getInt(_keyPatsToday) ?? 0;
    final careDate = prefs.getString(_keyPetCareDate);
    _petCareDate = careDate == null ? null : DateTime.tryParse(careDate);
    final lastCleanedAt = prefs.getString(_keyLastCleanedAt);
    _lastCleanedAt =
        lastCleanedAt == null ? null : DateTime.tryParse(lastCleanedAt);
    final hungerUpdatedAt = prefs.getString(_keyHungerUpdatedAt);
    _hungerUpdatedAt =
        hungerUpdatedAt == null ? null : DateTime.tryParse(hungerUpdatedAt);
    _playerName = prefs.getString(_keyPlayerName);
    _usagePurpose = prefs.getString(_keyUsagePurpose);
    _privacyConsent = prefs.getBool(_keyPrivacyConsent) ?? false;
    _anonymousPlayerId =
        prefs.getString(_keyAnonymousPlayerId) ?? _generateAnonymousPlayerId();
    await prefs.setString(_keyAnonymousPlayerId, _anonymousPlayerId!);

    final transplantDateStr = prefs.getString(_keyTransplantDate);
    if (transplantDateStr != null) {
      _transplantDate = DateTime.tryParse(transplantDateStr);
    }

    final lastLoginStr = prefs.getString(_keyLastLoginDate);
    if (lastLoginStr != null) {
      _lastLoginDate = DateTime.tryParse(lastLoginStr);
    }

    final faceScaleValue = prefs.getInt(_keyTodayFaceScale);
    if (faceScaleValue != null) {
      _todayFaceScale = FaceScale.values.firstWhere(
        (f) => f.value == faceScaleValue,
        orElse: () => FaceScale.neutral,
      );
    } else {
      _todayFaceScale = null;
    }

    final activitiesJson = prefs.getString(_keyTodayActivities);
    if (activitiesJson != null) {
      final List<dynamic> list = jsonDecode(activitiesJson);
      _todayActivities = list.cast<String>().toSet();
    } else {
      _todayActivities = {};
    }
    _gargleCount = prefs.getInt(_keyGargleCount) ?? 0;

    final historyJson = prefs.getString(_keyDailyHistory);
    if (historyJson != null) {
      final decoded = jsonDecode(historyJson) as Map<String, dynamic>;
      _history = decoded.map(
        (key, value) => MapEntry(
            key, DailyRecord.fromJson(value as Map<String, dynamic>)),
      );
    }

    _resetDailyStateIfNeeded();
    _resetPetCareIfNeeded();
    _applyEnvironmentDecay(DateTime.now());
    _applyHungerDecay(DateTime.now());
    // アプリを開いた日として今日の記録を作る（来ただけでOK）
    if (hasProfile) await _save();

    _initialized = true;
    notifyListeners();
  }

  /// フェイスを選択して経験値を加算
  Future<int> selectFaceScale(FaceScale face) async {
    if (_todayFaceScale != null) {
      return 0;
    }

    final previousLevel = playerLevel;
    _lastActionLeveledUp = false;
    final today = _todayString();
    final isNewDay = _lastLoginDate == null ||
        DateFormat('yyyy-MM-dd').format(_lastLoginDate!) != today;

    int expGained = 0;
    int streakBonus = 0;

    if (isNewDay) {
      // ログインストリーク更新
      final yesterday = DateFormat('yyyy-MM-dd')
          .format(DateTime.now().subtract(const Duration(days: 1)));
      if (_lastLoginDate != null &&
          DateFormat('yyyy-MM-dd').format(_lastLoginDate!) == yesterday) {
        _loginStreak++;
      } else {
        _loginStreak = 1; // 初回 or ストリーク途切れ
      }

      // ベース経験値（ログインボーナス）
      expGained = (20 * face.expMultiplier).round();

      // 連続ログインボーナス（7日ごとに大ボーナス）
      if (_loginStreak % 7 == 0) {
        streakBonus = 50;
      } else if (_loginStreak > 1) {
        streakBonus = (_loginStreak * 2).clamp(0, 30);
      }
      expGained += streakBonus;

      _lastLoginDate = DateTime.now();
      _todayFaceScale = face;
      _coins += dailyCoinReward;
      // 新しい日のアクティビティをリセット
      _todayActivities = {};
      _gargleCount = 0;
    } else {
      // 同じ日は再入力のみ（経験値は初回のみ）
      _todayFaceScale = face;
      expGained = 0;
    }

    _totalExp += expGained;
    _lastActionLeveledUp = playerLevel > previousLevel;
    await _save();
    notifyListeners();
    return expGained;
  }

  /// 健康アクティビティを記録
  Future<int> recordActivity(HealthActivity activity) async {
    final previousLevel = playerLevel;
    _lastActionLeveledUp = false;
    if (activity.id == 'gargle') {
      final target = gargleTargetForToday();
      if (_gargleCount >= target) return 0;
      _gargleCount++;
      _totalExp += activity.expReward;
      _coins += activity.coinReward;
      _lastActionLeveledUp = playerLevel > previousLevel;
      await _save();
      notifyListeners();
      return activity.expReward;
    }

    if (_todayActivities.contains(activity.id)) return 0;
    _todayActivities.add(activity.id);
    _totalExp += activity.expReward;
    _coins += activity.coinReward;
    _lastActionLeveledUp = playerLevel > previousLevel;
    await _save();
    notifyListeners();
    return activity.expReward;
  }

  bool isActivityDone(String activityId) {
    if (activityId == 'gargle') return _gargleCount >= gargleTargetForToday();
    return _todayActivities.contains(activityId);
  }

  int activityCount(String activityId) {
    if (activityId == 'gargle') return _gargleCount;
    return _todayActivities.contains(activityId) ? 1 : 0;
  }

  int gargleTargetForToday() {
    switch (_todayFaceScale ?? FaceScale.neutral) {
      case FaceScale.veryBad:
        return 5;
      case FaceScale.bad:
        return 6;
      case FaceScale.neutral:
        return 7;
      case FaceScale.good:
      case FaceScale.veryGood:
        return 8;
    }
  }

  @visibleForTesting
  void setTodayFaceScaleForTest(FaceScale face) {
    _todayFaceScale = face;
  }

  void setTransplantDate(DateTime date) {
    _transplantDate = date;
  }

  /// テスト用：最後に掃除した時刻を差し替えて、汚れ具合を再計算する
  @visibleForTesting
  void setLastCleanedAtForTest(DateTime lastCleanedAt, {DateTime? now}) {
    _lastCleanedAt = lastCleanedAt;
    _applyEnvironmentDecay(now ?? DateTime.now());
  }

  /// テスト用：満腹度と、その値になった時刻を差し替えて再計算する
  @visibleForTesting
  void setHungerForTest(int hunger, DateTime updatedAt, {DateTime? now}) {
    _petHunger = hunger;
    _hungerUpdatedAt = updatedAt;
    _applyHungerDecay(now ?? DateTime.now());
  }

  /// テスト用：食べ物を持たせる
  @visibleForTesting
  void addFoodForTest(String foodId, int count) {
    _foodInventory[foodId] = (_foodInventory[foodId] ?? 0) + count;
  }

  Future<void> saveProfile({
    required String playerName,
    required DateTime transplantDate,
    required String usagePurpose,
    required bool privacyConsent,
  }) async {
    _playerName = playerName.trim();
    _transplantDate = transplantDate;
    _usagePurpose = usagePurpose;
    _privacyConsent = privacyConsent;
    _anonymousPlayerId ??= _generateAnonymousPlayerId();
    await _save();
    notifyListeners();
  }

  /// 設定画面から：プレイヤー名と輸注日を変更する。
  /// 輸注日が延期・変更になっても、記録（履歴）はそのまま残る。
  /// Day番号は表示のたびに今の輸注日から計算し直す。
  Future<bool> updateProfile({
    required String playerName,
    required DateTime transplantDate,
  }) async {
    final name = playerName.trim();
    if (name.isEmpty) return false;
    _playerName = name;
    _transplantDate = transplantDate;
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> buyFood(String foodId, int price) async {
    if (_coins < price) return false;
    _coins -= price;
    _foodInventory[foodId] = (_foodInventory[foodId] ?? 0) + 1;
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> feedPet(String foodId, int hungerGain) async {
    _applyHungerDecay(DateTime.now()); // 食べる前に、今の満腹度にそろえる
    final owned = _foodInventory[foodId] ?? 0;
    if (owned <= 0 || _petHunger >= 100) return false;
    _foodInventory[foodId] = owned - 1;
    _petHunger = (_petHunger + hungerGain).clamp(0, 100);
    _todayRecord().feedCount++;
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> patPet() async {
    _resetPetCareIfNeeded();
    if (_patsToday >= maxPatsPerDay) return false;
    _patsToday++;
    _petAffection = (_petAffection + 5).clamp(0, 100);
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> cleanRoom() async {
    _lastCleanedAt = DateTime.now();
    _petCleanliness = 100;
    _poopCount = 0;
    _todayRecord().cleanCount++;
    await _save();
    notifyListeners();
  }

  /// ホーム画面から定期的に呼ぶ。
  /// 部屋の汚れを更新し、日付が変わっていたら「今日の記録」もリセットする
  /// （アプリを開いたまま日付をまたいでも、体調入力ができるようにするため）
  Future<void> tickPetEnvironment() async {
    final before = (
      _petCleanliness,
      _poopCount,
      _petHunger,
      _todayFaceScale,
      _patsToday,
    );
    final now = DateTime.now();
    _resetDailyStateIfNeeded();
    _resetPetCareIfNeeded();
    _applyEnvironmentDecay(now);
    _applyHungerDecay(now);
    final after = (
      _petCleanliness,
      _poopCount,
      _petHunger,
      _todayFaceScale,
      _patsToday,
    );
    if (before == after) return;
    await _save();
    notifyListeners();
  }

  void _resetDailyStateIfNeeded() {
    final today = _todayString();
    final lastLoginDay = _lastLoginDate == null
        ? null
        : DateFormat('yyyy-MM-dd').format(_lastLoginDate!);

    if (lastLoginDay == null || lastLoginDay != today) {
      _todayFaceScale = null;
      _todayActivities = {};
      _gargleCount = 0;
    }
  }

  void _resetPetCareIfNeeded() {
    final today = _todayString();
    final careDay = _petCareDate == null
        ? null
        : DateFormat('yyyy-MM-dd').format(_petCareDate!);
    if (careDay != today) {
      _patsToday = 0;
      _petCareDate = DateTime.now();
    }
  }

  /// 最後に掃除してからの経過時間で、清潔度とフンの数を決める。
  /// （以前は「前回更新してからの経過分」で計算していたため、
  ///   10秒ごとの更新では端数が切り捨てられ続け、アプリを開いている間は
  ///   汚れが一切進まなかった）
  void _applyEnvironmentDecay(DateTime now) {
    _lastCleanedAt ??= now;
    final minutes = now.difference(_lastCleanedAt!).inMinutes;
    _petCleanliness =
        (100 - minutes ~/ cleanlinessDropMinutes).clamp(0, 100);
    _poopCount = (minutes ~/ poopIntervalMinutes).clamp(0, maxPoops);
  }

  /// 満腹度を時間経過で下げる。
  /// 食べ物で途中から増えるので、清潔度と違って「値＋最後に計算した時刻」で持ち、
  /// 下げた分だけ時刻を進める（端数の時間は次回に持ち越す）
  void _applyHungerDecay(DateTime now) {
    _hungerUpdatedAt ??= now;
    final minutes = now.difference(_hungerUpdatedAt!).inMinutes;
    final drops = minutes ~/ hungerDropMinutes;
    if (drops <= 0) return;
    _petHunger = (_petHunger - drops).clamp(0, 100);
    _hungerUpdatedAt =
        _hungerUpdatedAt!.add(Duration(minutes: drops * hungerDropMinutes));
  }

  String _todayString() => _dateKey(DateTime.now());

  String _dateKey(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

  DailyRecord _todayRecord() {
    final key = _todayString();
    return _history.putIfAbsent(key, () => DailyRecord(date: key));
  }

  /// 今日の状態を今日の記録に写す（保存のたびに呼ぶ）
  void _syncTodayRecord() {
    final record = _todayRecord();
    record.faceScale = _todayFaceScale?.value;
    record.gargleCount = _gargleCount;
    record.gargleTarget = gargleTargetForToday();
    record.patCount = _patsToday;
  }

  String _generateAnonymousPlayerId() {
    final random = Random.secure();
    final timestamp = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return 'local-$timestamp-$suffix';
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyExp, _totalExp);
    await prefs.setInt(_keyLoginStreak, _loginStreak);
    await prefs.setInt(_keyCoins, _coins);
    await prefs.setInt(_keyPetHunger, _petHunger);
    await prefs.setString(_keyFoodInventory, jsonEncode(_foodInventory));
    await prefs.setInt(_keyPetAffection, _petAffection);
    await prefs.setInt(_keyPatsToday, _patsToday);
    if (_petCareDate != null) {
      await prefs.setString(_keyPetCareDate, _petCareDate!.toIso8601String());
    }
    if (_lastCleanedAt != null) {
      await prefs.setString(
          _keyLastCleanedAt, _lastCleanedAt!.toIso8601String());
    }
    if (_hungerUpdatedAt != null) {
      await prefs.setString(
          _keyHungerUpdatedAt, _hungerUpdatedAt!.toIso8601String());
    }
    if (_playerName != null) {
      await prefs.setString(_keyPlayerName, _playerName!);
    }
    if (_usagePurpose != null) {
      await prefs.setString(_keyUsagePurpose, _usagePurpose!);
    }
    await prefs.setBool(_keyPrivacyConsent, _privacyConsent);
    if (_anonymousPlayerId != null) {
      await prefs.setString(_keyAnonymousPlayerId, _anonymousPlayerId!);
    }
    if (_lastLoginDate != null) {
      await prefs.setString(
          _keyLastLoginDate, _lastLoginDate!.toIso8601String());
    }
    if (_transplantDate != null) {
      await prefs.setString(
          _keyTransplantDate, _transplantDate!.toIso8601String());
    }
    if (_todayFaceScale != null) {
      await prefs.setInt(_keyTodayFaceScale, _todayFaceScale!.value);
    } else {
      await prefs.remove(_keyTodayFaceScale);
    }
    await prefs.setString(
        _keyTodayActivities, jsonEncode(_todayActivities.toList()));
    await prefs.setInt(_keyGargleCount, _gargleCount);

    _syncTodayRecord();
    await prefs.setString(
      _keyDailyHistory,
      jsonEncode(_history.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }
}