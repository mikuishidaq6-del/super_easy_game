# データ設計資料（2026-10-25 更新）

アプリのデータは、すべて `GameProvider`（`lib/providers/game_provider.dart`）が持ち、端末内（SharedPreferences）に保存しています。

---

## 保存しているデータ

| キー | 型 | 内容 |
|---|---|---|
| `player_name` | String | プレイヤー名 |
| `transplant_date` | String（日付） | 移植日 |
| `usage_purpose` | String | 利用目的 |
| `privacy_consent` | bool | 同意したか |
| `anonymous_player_id` | String | 端末ごとの匿名ID（自動生成） |
| `total_exp` | int | 累計EXP（プレイヤーレベルはここから計算） |
| `login_streak` | int | 連続ログイン日数 |
| `last_login_date` | String（日時） | 最後に体調入力した日時 |
| `today_face_scale` | int | 今日の体調（1〜5） |
| `today_gargle_count` | int | 今日のうがい回数 |
| `today_activities` | String（JSON） | 今日記録したアクティビティ |
| `coins` | int | 所持コイン（初期値100） |
| `food_inventory` | String（JSON） | 持っている食べ物と個数 |
| `pet_hunger` | int | 満腹度（0〜100） |
| `hunger_updated_at` | String（日時） | 満腹度を最後に計算した日時 |
| `pet_affection` | int | なつき度（0〜100） |
| `pats_today` | int | 今日なでた回数 |
| `pet_care_date` | String（日時） | なでなで回数を最後にリセットした日 |
| `last_cleaned_at` | String（日時） | 最後に掃除した日時 |
| `daily_history` | String（JSON） | 日付ごとの記録（下の DailyRecord）。`{ "2026-10-25": {...}, ... }` |

清潔度とフンの数は保存せず、`last_cleaned_at` からの経過時間で毎回計算しています。

---

## 計算ルール

| 項目 | ルール |
|---|---|
| プレイヤーレベル | `累計EXP ÷ 100 + 1` |
| 体調入力 | +20 EXP（どの体調でも同じ）、+5コイン。1日1回 |
| 連続ログイン | 2日目以降 +連続日数×2 EXP（最大30）、7日ごとに +50 EXP |
| うがい | 1回 +20 EXP・+2コイン。目標回数まで（とても辛い5 / 辛い6 / 普通7 / 良い・とても良い8） |
| 輸注日の表示 | 輸注日＝Day 0。日付だけで数える。輸注前「輸注まで〇日」/ 当日「今日は輸注の日」/ 輸注後「移植後〇日」 |
| 満腹度 | 45分ごとに -1%（0%で止まる）。端数の時間は次回に持ち越し |
| なつき度 | 下がらない |
| 清潔度 | 掃除から2分ごとに -1%（0%で止まる） |
| フン | 掃除から5分ごとに +1個（12個で止まる） |
| なでなで | 1回 なつき度 +5%、1日5回まで |
| 食べ物 | 満腹度 +（ミルク15 / おさかな30 / ケーキ50）。満腹度100%のときはあげられない |

---

## モデル（`lib/models/game_models.dart`）

### FaceScale（フェイススケール）

| 値 | 絵文字 | ラベル | キャラコメント |
|---|---|---|---|
| 1 | 😞 | とても辛い | 今日は休む日でも大丈夫だよ |
| 2 | 😕 | 辛い | ゆっくりでいいよ |
| 3 | 😐 | 普通 | 今日も来てくれてありがとう |
| 4 | 🙂 | まあまあ良い | いい感じだね！ |
| 5 | 😄 | とても良い | いい日だね！一緒に楽しもう！ |

### HealthActivity（健康アクティビティ）

| id | 名前 | EXP | コイン | 最大回数 |
|---|---|---|---|---|
| gargle | うがい | 20 | 2 | 8（実際の目標は体調で5〜8回） |

### DailyRecord（1日分の記録）

アプリを開いた日・何かをした日に作られ、保存のたびに今日の分が更新されます。記録がない日＝アプリを開かなかった日です。
（最初の設計にあった歩数・歯磨き・シャワーなどの項目は、今は使っていないので外しました。）

| フィールド | 型 | 内容 |
|---|---|---|
| date | String | 'yyyy-MM-dd' |
| faceScale | int? | 体調（1〜5）。未入力なら null |
| gargleCount | int | うがいした回数 |
| gargleTarget | int | その日のうがい目標回数 |
| feedCount | int | ごはんをあげた回数 |
| patCount | int | なでた回数 |
| cleanCount | int | 掃除した回数 |

### CSV書き出し（きろく画面の「記録をコピー」）

全期間を日付の古い順に1行1日で出します。

```
date,day_from_transplant,face_scale,face_label,gargle_count,gargle_target,feed_count,pat_count,clean_count
2026-10-25,12,3,普通,5,7,1,2,1
```

`day_from_transplant` は輸注日を0とした日数（輸注前はマイナス）です。

### 今は使っていないモデル

`User` / `Item` は最初の設計で作ったもので、今のアプリからは使われていません。

（`CharacterStage` は、プレイヤーレベル制に切り替えたため削除しました。）

---

## 今は使っていないデータ

以下は最初の設計（歩数・セルフケア・進化あり）のときに作ったもので、今のアプリからは読み込まれていません。

| ファイル | 内容 | 状態 |
|---|---|---|
| `data/level_table.csv` | レベル1〜100の必要EXP（指数カーブ） | 未使用（今は100 EXPごとの固定） |
| `data/step_rewards.csv` | 歩数→EXP | 未使用（歩数機能はMVPで除外） |
| `data/character_state.csv` | 歩数→キャラの状態 | 未使用（同上） |
| `data/action_rewards.csv` | 行動ごとのEXP | 未使用。うがいの値（5 EXP・5回）も古い |
| `lib/models/Data_loader.dart` | 上のCSVを読み込む | どこからも呼ばれていない |

レベルの上がり方を指数カーブ（`level_table.csv`）に戻す場合や、歩数機能を復活させる場合に再利用できます。使わないと決まったら削除し、`pubspec.yaml` の `- data/` も消してください。