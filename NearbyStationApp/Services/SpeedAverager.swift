import Foundation

/// 直近N秒間の速度の移動平均を計算する。
/// GPSの瞬間的なブレ・駅到着直前の減速などによる誤判定を防ぐために使用する。
final class SpeedAverager {
    private var samples: [(timestamp: Date, speed: Double)] = []
    private let windowSeconds: TimeInterval

    init(windowSeconds: TimeInterval = 60) {
        self.windowSeconds = windowSeconds
    }

    /// speedはCLLocation.speed(m/s)。負の値(取得失敗)は無視する。
    func addSample(speed: Double, at date: Date = Date()) {
        guard speed >= 0 else { return }
        samples.append((date, speed))
        let cutoff = date.addingTimeInterval(-windowSeconds)
        samples.removeAll { $0.timestamp < cutoff }
    }

    var averageSpeedMetersPerSecond: Double? {
        guard !samples.isEmpty else { return nil }
        let total = samples.reduce(0.0) { $0 + $1.speed }
        return total / Double(samples.count)
    }

    var averageSpeedKmh: Double? {
        guard let mps = averageSpeedMetersPerSecond else { return nil }
        return mps * 3.6
    }

    /// 直近continuousSeconds秒間、ずっと閾値未満だったか判定する。
    /// データが浅い(監視期間をカバーしきれていない)場合は安全側でfalseを返す。
    func hasBeenBelow(thresholdKmh: Double, forSeconds continuousSeconds: TimeInterval, now: Date = Date()) -> Bool {
        let windowStart = now.addingTimeInterval(-continuousSeconds)
        let relevant = samples.filter { $0.timestamp >= windowStart }
        guard !relevant.isEmpty else { return false }
        guard let earliest = relevant.map({ $0.timestamp }).min(), earliest <= windowStart.addingTimeInterval(5) else {
            return false
        }
        return relevant.allSatisfy { $0.speed * 3.6 < thresholdKmh }
    }

    var lastSampleDate: Date? {
        samples.last?.timestamp
    }

    func reset() {
        samples.removeAll()
    }
}
