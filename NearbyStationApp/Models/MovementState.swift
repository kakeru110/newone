import Foundation

/// 電車の移動状態(速度の移動平均から判定)
enum MovementState: String, Codable {
    case running     // 電車並みの速度(時速10km以上)が継続
    case slow        // 低速(徒歩相当など)。ETA計算・表示を止める
    case stationary  // ほぼ静止。自動終了のトリガーになる
}

/// Live Activity / Watch表示のモード(MovementState + 至近判定から導出)
enum DisplayMode: String, Codable {
    case running   // 通常表示: 出発駅+次駅+ETA+距離
    case arriving  // 至近: 「まもなく到着」固定表示
    case slow      // 低速: ETA・距離を隠し、駅名のみの控えめ表示
}
