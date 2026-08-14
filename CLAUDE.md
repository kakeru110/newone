# CLAUDE.md — 今どこ駅(ImaDokoEki)

このドキュメントは、iOS/watchOSアプリ「今どこ駅」の実装をClaude Codeに引き継ぐための
仕様書です。壁打ちで固めた設計をすべて反映しています。矛盾や不明点があれば、
実装前に確認してから進めてください。

## 1. コンセプト

電車に乗っている時、「今どこの駅かわからない」をGPSだけで一瞬で解消するアプリ。
ロック画面・ダイナミックアイランド・Apple Watchで、アプリを開かず一瞥するだけで
現在地(次の駅・残り時間)がわかることを最優先する。

**対象は電車のみ**。徒歩・車・バス・タクシーは意図的に対象外(理由: 徒歩/車は
既存の地図アプリで代替可能、バスは停留所データの精度・GPS判定の難易度が高く
MVPでは費用対効果が低いため)。

**差別化ポイント(NAVITIMEとの違い)**: NAVITIMEは事前のルート検索が必須。本アプリは
ルート検索不要、GPSのみで自動的に動作する点が核心的な差別化。

## 2. 名称・ブランド

- アプリ名: **今どこ駅**(カタカナ「イマドコ」はNTTドコモの「イマドコサーチ」と
  被るため採用しない)
- アイコンコンセプト: 駅名標(白地+路線カラー帯の看板)モチーフ。中央に「?」を配置し、
  「?」の点だけを光るオレンジの現在地ピンに置き換える。配色はivory背景+オリジナル
  ティール帯(実在路線カラーは避ける)+濃紺の「?」+アンバーの現在地ドット。
  文字(ロゴタイプ)はアイコンに含めない。
- 参考SVG: `ImaDokoEki_icon_v2_1024.svg`(このプロジェクトに同梱)

## 3. 表示仕様

- **メイン表示**: 次の駅名(最重要、常に一番大きく)
- **出発駅**: 至近判定→停車確定した駅を離れた時点で記憶し、「◯◯ 発」として小さく併記
- **残り時間(ETA)がメイン情報、距離は補助**: 「あと2分」を主役、「600m」はサブ
- **駅至近時**: ETA/距離表示をやめ「まもなく到着」固定表示に切り替え

## 4. コア判定ロジック

### 4.1 至近判定(ヒステリシス)
- 150m以内で「至近」に入る、250m以上離れたら「至近」から抜ける
- チャタリング(GPSブレによる表示の頻繁な切り替え)防止のため、入る閾値と
  抜ける閾値をあえてずらしている

### 4.2 停車確定(通過駅の誤判定防止)
- 至近圏内で、速度が時速2km未満の状態が8秒以上継続 → 「本当に停車した」と確定
- 確定していない状態で速度が戻った場合(=通過駅だった)は出発駅として記録しない

### 4.3 増減表示
- 進行方向(コンパス/heading)は一切使わない。電車内ではスマホの向きが一定でなく、
  車体の磁気干渉もあるため信頼できないと判断
- 前回距離との単純比較のみで「近づいている/離れている」を判定

### 4.4 ETA計算
- 距離 ÷ 現在速度(直近60秒の移動平均)。瞬間速度は使わない
- 至近判定中は0秒(「まもなく到着」表示に置き換わる)
- 速度取得不可・低速すぎる場合はETA非表示にフォールバック

### 4.5 移動状態(3状態、速度の移動平均ベース)
| 状態 | 条件 | 用途 |
|---|---|---|
| running | 時速10km以上 | 通常表示(ETA・距離あり) |
| slow | 時速10km未満が2分以上継続 | ETA・距離を隠し、駅名のみの控えめ表示 |
| stationary | 時速1km未満が5分以上継続 | セッション自動終了のトリガー |

## 5. セッション起動・終了

- **自動起動**: 待機中は`startMonitoringSignificantLocationChanges()`(省電力、
  500m移動毎に1回程度)で監視。時速10km以上の継続移動を検知したら、本格監視
  (`startUpdatingLocation`、distanceFilter=50m)+Live Activity開始に切り替える
- **手動起動/終了**: いつでもボタンで可能。自動起動を待たず即座に開始したい場合用
- **自動終了**: stationary状態(静止5分)を検知したら自動終了
- 自動起動には「常に」権限(`NSLocationAlwaysAndWhenInUseUsageDescription`)が必要。
  審査対策として理由を明記すること(「電車に乗ったことを自動検知するため」等)

## 6. GPS途絶対応

- 60秒以上位置更新がない場合、`signalLost = true`として表示をグレーアウト
  (「GPS信号待ち・情報が古い可能性があります」)
- **未実装・今後の拡張**: 地下区間突入直前の速度・方向を記憶し、経過時間×平均速度で
  位置を推定し続ける「デッドレコニング」。将来的には通勤ルートの実測平均所要時間
  データを蓄積し、地下区間でも「まもなく新宿(推定)」のように表示する構想あり

## 7. Live Activity / Widget / Watch

- **Live Activity(ActivityKit)**: ロック画面+ダイナミックアイランドの主表示。
  これが「唯一信頼できるリアルタイム表示」という位置づけ
- **Watch文字盤コンプリケーション(WidgetKit)**: OSの更新頻度予算に依存するため
  リアルタイム性は保証されない。「数分前の情報」であることを明示し、あくまで補助
- **Watch Smart Stackミラーリング**: watchOS 10+はLive Activityが自動的にWatchの
  Smart Stackに表示される。こちらがWatchでのリアルタイム表示の主役
- App Group経由でWidget/Watch間のデータを共有(`SharedLocationStore`)
- WatchConnectivityの`updateApplicationContext`でiPhone→Watch間の最新状態を送信

## 8. 音声アナウンス機能(未実装、次フェーズ)

- `AVSpeechSynthesizer`でのTTS読み上げ。「まもなく田町です」等、実際の車内
  アナウンスに近い文言
- **イヤホン接続時のみ**発動(`AVAudioSession.currentRoute`で判定)。スピーカー
  再生時は発動しない(車内で音が漏れて迷惑にならないようにするため)
- 音楽・ポッドキャスト再生中は`.duckOthers`で一時的に音量を下げて割り込む
- 1駅につき1回だけ発火するようガード(至近判定のヒステリシスを流用)
- Info.plistに`Background Modes > Audio, AirPlay, and Picture in Picture`の追加が必要

## 9. 通勤ルート機能(未実装、次フェーズ)

- ユーザーが目的駅を設定した時点で1回だけ`MKDirections`(`transportType = .transit`)
  を叩き、乗換駅・目的駅を`StationRole`(`.transfer` / `.destination`)としてタグ付け
- 経路上の駅を通過するたびに毎回通知すると煩わしいため、**視覚情報(Live Activity)は
  常時表示、音声での割り込み通知だけ「いつもの通勤ですか? [はい/いいえ]」の
  ワンタップ確認を挟む**設計とする。GPSだけでは「今日この経路の先どこへ行くか」を
  事前判定できないため、この一瞬の確認で誤発火を防ぐ
- 将来的に「過去に同じ時間帯・経路で"はい"と答えた回数」から自動スキップする
  学習型への拡張も検討中(優先度低)

## 10. 終電モード(未実装、次フェーズ)

多段階アラートで、酔って寝過ごすのを防ぐ専用モード。通常モードとは別にON/OFF切替。

| 段階 | タイミング | 内容 |
|---|---|---|
| 予告 | 目的駅の2駅前 | Watch軽め振動1回 |
| 警戒 | 1駅前 | Watch強め振動、複数回 |
| 到着直前 | 目的駅の至近判定 | Watch連続タップ + iPhone本体で大音量サウンド(マナーモード貫通、`AVAudioSession`の`.playback`カテゴリ使用) + フルスクリーン表示(タップして反応するまで鳴り続ける) |

- 第三者(家族等)への自動通知機能は**実装しない**(本人利用の範囲に限定する方針)

## 11. その他の追加機能案(優先度低、アイデアのみ)

- Watchの無音Taptic振動での乗換・到着予告(終電モードと共通化できる可能性あり)
- 降車検知時の「忘れ物ありませんか?」リマインド
- ETAのワンタップ共有(お迎え依頼など)
- 個人の実測データに基づく遅延検知(外部API不要、普段の所要時間との差分のみで判定)

## 12. マネタイズ方針

- 基本機能は永久無料(後から有料化しない、を最初から明言する設計)
- 広告は導入しない(ロック画面で一瞥するUXと相性が悪いため)
- 投げ銭(寄付型IAP)+ 追加機能の買い切り課金(目的駅・乗換駅機能など)を軸に検討
- 現時点では収益化より、まず「使われるものを作る」ことを優先する方針

## 13. 技術スタック・既存ファイル

Swift / SwiftUI / CoreLocation / MapKit / WidgetKit / ActivityKit / WatchConnectivity。
以下のファイル一式が `NearbyStationProject.zip` としてすでに作成済み(このMDと
同じ場所に置いてあります)。ここからの続きとして実装を進めてください。

```
NearbyStationApp/
├── NearbyStationApp.swift
├── ContentView.swift
├── Models/
│   ├── MovementState.swift
│   ├── StationCandidate.swift
│   └── StationActivityAttributes.swift
├── Services/
│   ├── LocationManager.swift
│   ├── StationFinder.swift
│   ├── SpeedAverager.swift
│   ├── MovementTracker.swift
│   ├── StationTracker.swift
│   ├── LiveActivityController.swift
│   ├── SharedLocationStore.swift
│   ├── WatchSessionManager.swift
│   └── SessionCoordinator.swift  ← 全サービスを統合するコーディネーター
NearbyStationWidgetExtension/
└── NearbyStationLiveActivity.swift
NearbyStationWatch/
├── NearbyStationWatchApp.swift
├── WatchContentView.swift
└── Services/(SharedLocationStore.swift, StationActivityAttributes.swift, WatchSessionManager.swift)
NearbyStationWatchWidget/
└── NearbyStationComplication.swift
README.md  ← Xcodeでのターゲット作成手順、App Groups設定、Info.plist項目
```

## 14. 実装済み範囲 / 未実装範囲(サマリ)

**実装済み**: 距離増減、ヒステリシス、停車確定、出発駅記憶、ETA概算、3状態管理、
自動/手動起動、GPS途絶検知(グレーアウトのみ)、Live Activity、Watch同期、
文字盤コンプリケーション、駅データのオフライン化(下記参照)

**未実装(このMDの8〜11節を参照して優先度順に実装)**:
1. 音声アナウンス(イヤホン限定・ダッキング)
2. 通勤ルート登録・乗換タグ付け・確認プロンプト方式の音声通知
3. 終電モード(多段階アラート、マナーモード貫通)
4. Watch無音振動アラート
5. GPS途絶時のデッドレコニング推定表示
6. バッテリー最適化の詳細チューニング

## 15. 駅データ(オフライン化済み)

- 当初`StationFinder`はMKLocalSearchで「駅」をオンライン検索していたが、精度・安定性の
  問題(駅以外の施設がヒットする、地方で駅が見つからない等)があったため、全国約8850駅の
  座標データ(`NearbyStationApp/Resources/stations.json`)をアプリにバンドルする方式に変更
- 出典: [ekidata.jp](https://ekidata.jp/) / 公共交通オープンデータ協議会
  ([piuccio/open-data-jp-railway-stations](https://github.com/piuccio/open-data-jp-railway-stations)
  経由で整形取得)。商用組み込み可、クレジット表記は任意(利用規約確認済み)
- `StationDataStore`が起動時にJSONを読み込み、0.05度(約5km四方)グリッドに分割して保持。
  `StationFinder.findNearbyStations`はネットワーク不要の同期メソッドになった
  (旧: `async throws`、MKLocalSearch経由)
- 駅名の表記ゆれ(読み仮名なし等)や、グループ駅(乗換可能な複数路線の駅)の座標は
  路線ごとの平均値に丸めている点に注意。将来的に路線情報・読み仮名が必要になったら
  `stations.json`の元データ(`open-data-jp-railway-stations`の`stations.json`)に
  追加フィールドがあるので再生成すること

## 16. 環境上の注意

開発者(依頼者)はまだMac環境を持っておらず、クラウドMacレンタル(MacinCloud等)を
検討中。実機はiPhone 17e、Apple Watch Series 6を保有。Windows PCからの開発が前提と
なる可能性があるため、ビルド・実機テストの手順について質問された場合は、
クラウドMac経由のリモートビルドを前提に案内すること。
