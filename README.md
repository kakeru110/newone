# 今どこ駅(NearbyStation) プロジェクト README

Mac環境が準備でき次第、このフォルダ構成のままXcodeにファイルを追加してください。
続きの実装はCLAUDE.mdを読んだClaude Codeに任せられます。

## 0. XcodeGenで自動セットアップ(推奨)

`project.yml`に4つのTarget・App Groups・Info.plistの設定を定義済みです。手作業で
「1〜3節」を行う代わりに、以下のコマンドだけで`.xcodeproj`を自動生成できます。

```
# 初回のみ: XcodeGenをソースからビルド(Homebrewは管理者権限が必要なため、
# Managed/PAYGプランではSwift Package Manager経由でのビルドを推奨)
git clone https://github.com/yonaskolb/XcodeGen.git
cd XcodeGen
swift build -c release
cp .build/release/xcodegen ~/xcodegen   # 使いやすい場所にコピー

# リポジトリのルートで実行
cd ~/newoned
~/xcodegen generate
open NearbyStationApp.xcodeproj
```

生成後に必要な手動作業は以下だけです。

- 各TargetのSigning & Capabilitiesで、Teamを自分のApple Developerアカウントに設定
- `project.yml`および`SharedLocationStore.appGroupID`(2箇所)の
  `com.yourname.nearbystation` / `group.com.yourname.nearbystation` を、実際に
  取得したApp Group IDに置き換えて`xcodegen generate`を再実行

これで2節以降の手動Target作成・ファイルのドラッグ&ドロップ・Capability設定は
基本的に不要になります。読み替えとして残しておきます(XcodeGenが失敗した場合の
手動フォールバック用)。

## 1. Xcodeでのターゲット作成(手動で行う場合のフォールバック手順)

1. 新規プロジェクト作成: iOS App, Product Name = `NearbyStationApp`, Interface = SwiftUI
2. Target追加: File > New > Target > Widget Extension
   - 名前: `NearbyStationWidgetExtension`
   - 「Include Live Activity」にチェック
3. Target追加: File > New > Target > watchOS > App
   - 名前: `NearbyStationWatch`
4. Target追加: File > New > Target > watchOS > Widget Extension
   - 名前: `NearbyStationWatchWidget`

## 2. ファイルの配置

このフォルダ構成通りに、対応するTargetへファイルをドラッグ&ドロップしてください。

```
NearbyStationApp/            → アプリ本体Target
NearbyStationWidgetExtension/→ Widget Extension Target
NearbyStationWatch/          → Watch App Target
NearbyStationWatchWidget/    → Watch Widget Extension Target
```

### 重要: Target Membership(共有ファイル)

`NearbyStationApp/Models/StationActivityAttributes.swift` は
**アプリ本体とNearbyStationWidgetExtensionの両方**にチェックを入れてください。

Watch側は別モジュールになるため、`NearbyStationWatch/Services/StationActivityAttributes.swift`
という型定義のみの複製ファイルを用意しています。

### 重要: 駅データリソース

`NearbyStationApp/Resources/stations.json`(全国約8850駅の座標データ)を、
**NearbyStationAppのTargetのみ**にチェックを入れてBundle Resourcesに含めてください
(Widget/Watch側は不要。アプリ本体が検索した結果をSharedLocationStore経由で共有する)。

データ出典: [ekidata.jp](https://ekidata.jp/) / 公共交通オープンデータ協議会
([piuccio/open-data-jp-railway-stations](https://github.com/piuccio/open-data-jp-railway-stations) 経由)。
ekidata.jpの利用規約上、加工データの商用組み込みは許可されており、クレジット表記は任意
(表記歓迎とのこと)。

## 3. App Groups設定

4つのTarget全てで、Signing & Capabilities > + Capability > App Groups を追加し、
**同じ**App Group IDを設定してください(例: `group.com.yourname.nearbystation`)。
コード中の `SharedLocationStore.appGroupID`(2箇所)も同じ値に書き換えてください。

## 4. Background Modes

`NearbyStationApp` Targetの Signing & Capabilities で `Location updates` にチェック。

## 5. Info.plist(NearbyStationApp Target)

| Key | 値の例 |
|---|---|
| `NSLocationWhenInUseUsageDescription` | 現在地から最寄り駅までの距離を表示するために使用します |
| `NSLocationAlwaysAndWhenInUseUsageDescription` | 電車に乗ったことを自動検知し、駅情報を自動表示するために使用します |
| `NSSupportsLiveActivities` | YES (Boolean) |

## 6. Signing

各Targetの Signing & Capabilities で Team を自分のApple IDに設定。

## 7. 実装済み範囲・未実装範囲

詳細はCLAUDE.mdの13〜14節を参照してください。
