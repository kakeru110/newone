import Foundation

protocol MovementTrackerDelegate: AnyObject {
    func movementTracker(_ tracker: MovementTracker, didChangeState state: MovementState)
    func movementTrackerDidRequestAutoStart(_ tracker: MovementTracker)
    func movementTrackerDidRequestAutoStop(_ tracker: MovementTracker)
}

/// 速度の移動平均から走行中/低速/静止を判定し、
/// セッション未開始時は自動起動のタイミングを、セッション中は自動終了のタイミングを通知する。
final class MovementTracker {
    weak var delegate: MovementTrackerDelegate?

    private let speedAverager = SpeedAverager(windowSeconds: 60)
    private(set) var currentState: MovementState = .stationary

    private let runningThresholdKmh: Double = 10.0
    private let stationaryThresholdKmh: Double = 1.0
    private let slowConfirmSeconds: TimeInterval = 120
    private let stationaryConfirmSeconds: TimeInterval = 300

    private var isSessionActive = false

    func setSessionActive(_ active: Bool) {
        isSessionActive = active
        if !active { speedAverager.reset() }
    }

    func processSpeedSample(_ speedMetersPerSecond: Double, at date: Date = Date()) {
        speedAverager.addSample(speed: speedMetersPerSecond, at: date)
        guard let avgKmh = speedAverager.averageSpeedKmh else { return }

        if !isSessionActive {
            if avgKmh >= runningThresholdKmh {
                delegate?.movementTrackerDidRequestAutoStart(self)
            }
            return
        }

        switch currentState {
        case .running:
            if speedAverager.hasBeenBelow(thresholdKmh: stationaryThresholdKmh, forSeconds: stationaryConfirmSeconds, now: date) {
                transition(to: .stationary)
            } else if speedAverager.hasBeenBelow(thresholdKmh: runningThresholdKmh, forSeconds: slowConfirmSeconds, now: date) {
                transition(to: .slow)
            }
        case .slow:
            if speedAverager.hasBeenBelow(thresholdKmh: stationaryThresholdKmh, forSeconds: stationaryConfirmSeconds, now: date) {
                transition(to: .stationary)
            } else if avgKmh >= runningThresholdKmh {
                transition(to: .running)
            }
        case .stationary:
            delegate?.movementTrackerDidRequestAutoStop(self)
        }
    }

    func forceState(_ state: MovementState) {
        currentState = state
        delegate?.movementTracker(self, didChangeState: state)
    }

    private func transition(to newState: MovementState) {
        guard newState != currentState else { return }
        currentState = newState
        delegate?.movementTracker(self, didChangeState: newState)
    }

    var averageSpeedMetersPerSecond: Double? {
        speedAverager.averageSpeedMetersPerSecond
    }

    var lastSampleDate: Date? {
        speedAverager.lastSampleDate
    }
}
