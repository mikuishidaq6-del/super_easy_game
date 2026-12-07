// モデル：ゲームの状態を管理するデータモデル

/// フェイススケール（1〜5の5段階）
enum FaceScale {
  veryBad(1, '😞', 'とても辛い', '今日は休む日でも大丈夫だよ'),
  bad(2, '😕', '辛い', 'ゆっくりでいいよ'),
  neutral(3, '😐', '普通', '今日も来てくれてありがとう'),
  good(4, '🙂', 'まあまあ良い', 'いい感じだね！'),
  veryGood(5, '😄', 'とても良い', 'いい日だね！一緒に楽しもう！');

  const FaceScale(this.value, this.emoji, this.label, this.characterMessage);
  final int value;
  final String emoji;
  final String label;
  final String characterMessage;

  /// フェイススケールに応じた経験値ボーナス
  /// パターンB：どの体調でも同じEXP（来ただけでOKの精神）
  double get expMultiplier {
    return 1.0;
  }
}

// ※ CharacterStage（たまご→でんせつの進化段階）は、
//   プレイヤーレベル制に切り替えたため削除しました。

/// ユーザーデータ
class User {
  int level;
  int exp;
  int coin;
  int streakDays;
  String lastLoginDate;

  User({
    required this.level,
    required this.exp,
    required this.coin,
    required this.streakDays,
    required this.lastLoginDate,
  });
}

/// 1日分の記録（日付ごとに端末内へ保存し、きろく画面・CSV書き出しに使う）
///
/// 記録があること自体が「その日アプリを開いた」ことを表す。
/// 将来セルフケアの項目を増やすときは、ここにフィールドを足して
/// toJson / fromJson / GameProvider.exportCsv にも追加する。
class DailyRecord {
  /// 'yyyy-MM-dd'
  final String date;

  /// 体調（1〜5）。入力していない日は null
  int? faceScale;
  int gargleCount;
  int gargleTarget;

  /// ごはんをあげた回数
  int feedCount;

  /// なでた回数
  int patCount;

  /// 掃除した回数
  int cleanCount;

  DailyRecord({
    required this.date,
    this.faceScale,
    this.gargleCount = 0,
    this.gargleTarget = 0,
    this.feedCount = 0,
    this.patCount = 0,
    this.cleanCount = 0,
  });

  FaceScale? get face => faceScale == null
      ? null
      : FaceScale.values.firstWhere(
          (f) => f.value == faceScale,
          orElse: () => FaceScale.neutral,
        );

  Map<String, dynamic> toJson() => {
        'date': date,
        'faceScale': faceScale,
        'gargleCount': gargleCount,
        'gargleTarget': gargleTarget,
        'feedCount': feedCount,
        'patCount': patCount,
        'cleanCount': cleanCount,
      };

  factory DailyRecord.fromJson(Map<String, dynamic> json) => DailyRecord(
        date: json['date'] as String,
        faceScale: (json['faceScale'] as num?)?.toInt(),
        gargleCount: (json['gargleCount'] as num?)?.toInt() ?? 0,
        gargleTarget: (json['gargleTarget'] as num?)?.toInt() ?? 0,
        feedCount: (json['feedCount'] as num?)?.toInt() ?? 0,
        patCount: (json['patCount'] as num?)?.toInt() ?? 0,
        cleanCount: (json['cleanCount'] as num?)?.toInt() ?? 0,
      );
}

/// アイテムデータ
class Item {
  String itemId;
  String itemName;
  int ownedCount;

  Item({
    required this.itemId,
    required this.itemName,
    required this.ownedCount,
  });
}

/// 健康アクティビティ
class HealthActivity {
  final String id;
  final String name;
  final String emoji;
  final int expReward;
  final int coinReward; // 1回ごとにもらえるコイン
  final int maxCount; // 1日の最大実施回数

  const HealthActivity({
    required this.id,
    required this.name,
    required this.emoji,
    required this.expReward,
    this.coinReward = 0,
    this.maxCount = 1,
  });

  static const List<HealthActivity> all = [
    HealthActivity(
      id: 'gargle',
      name: 'うがい',
      emoji: '💧',
      expReward: 20,
      coinReward: 2, // 目標5〜8回 → 1日10〜16コイン
      maxCount: 8,
    ),
  ];
}
