import Foundation
import CoreLocation
import Combine

@MainActor
final class SessionCoordinator: NSObject, ObservableObject {

    @Published private(set) var isSessionActive = false
    @Published private(set) var displayState: StationActivityAttributes.ContentState?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private let locationManager = LocationManager()
    private let stationFinder = StationFinder()
    private let stationTracker = StationTracker()
    private let movementTracker = MovementTracker()
    private let liveActivityController = LiveActivityController()

    private var staleCheckTimer: Timer?
    private let staleThresholdSeconds: TimeInterval = 60

    override init() {
        super.init()
        movementTracker.delegate = self
    }

    func start() {
        locationManager.requestInitialPermission()
        locationManager.startSignificantChangeMonitoring { [weak self] location in
            self?.handleBackgroundLocation(location)
        }
        authorizationStatus = locationManager.authorizationStatus
    }

    func upgradeToAlwaysPermission() {
        locationManager.requestUpgradeToAlways()
    }

    func toggleManualSession() {
        if isSessionActive {
            endSession()
        } else {
            beginSession()
        }
    }

    private func handleBackgroundLocation(_ location: CLLocation) {
        movementTracker.processSpeedSample(max(location.speed, 0))
    }

    private func beginSession() {
        guard !isSessionActive else { return }
        isSessionActive = true
        stationTracker.reset()
        movementTracker.setSessionActive(true)
        movementTracker.forceState(.running)

        locationManager.startContinuousUpdates { [weak self] location in
            guard let self else { return }
            self.movementTracker.processSpeedSample(max(location.speed, 0))
            Task { await self.handleLocationUpdate(location) }
        }

        startStaleCheckTimer()
    }

    private func endSession() {
        guard isSessionActive else { return }
        isSessionActive = false
        movementTracker.setSessionActive(false)
        locationManager.stopContinuousUpdates()
        liveActivityController.end()
        displayState = nil
        stopStaleCheckTimer()
    }

    private func handleLocationUpdate(_ location: CLLocation) async {
        guard isSessionActive else { return }
        do {
            let candidates = try await stationFinder.findNearbyStations(around: location)
            guard let result = stationTracker.evaluate(
                candidates: candidates,
                at: location,
                averageSpeedMps: movementTracker.averageSpeedMetersPerSecond
            ) else { return }

            let mode: DisplayMode = result.isAtStation
                ? .arriving
                : (movementTracker.currentState == .slow ? .slow : .running)

            let state = StationActivityAttributes.ContentState(
                departureStationName: result.departureStationName,
                nextStationName: result.primary.name,
                distanceMeters: Int(result.primaryDistance),
                etaSeconds: result.etaSeconds,
                isApproaching: result.isApproachingPrimary,
                isAtStation: result.isAtStation,
                displayMode: mode,
                stationRole: nil,
                signalLost: false,
                updatedAt: Date()
            )

            publish(state)
        } catch {
            print("駅検索に失敗しました: \(error.localizedDescription)")
        }
    }

    private func publish(_ state: StationActivityAttributes.ContentState) {
        displayState = state
        SharedLocationStore.save(state)
        WatchSessionManager.shared.send(state)

        if liveActivityController.isRunning {
            liveActivityController.update(state)
        } else {
            liveActivityController.start(initialState: state)
        }
    }

    private func startStaleCheckTimer() {
        stopStaleCheckTimer()
        staleCheckTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkStaleness()
            }
        }
    }

    private func stopStaleCheckTimer() {
        staleCheckTimer?.invalidate()
        staleCheckTimer = nil
    }

    private func checkStaleness() {
        guard isSessionActive, var state = displayState else { return }
        let elapsed = Date().timeIntervalSince(state.updatedAt)
        let shouldBeStale = elapsed > staleThresholdSeconds
        guard shouldBeStale != state.signalLost else { return }

        state.signalLost = shouldBeStale
        publish(state)
    }
}

extension SessionCoordinator: MovementTrackerDelegate {
    nonisolated func movementTracker(_ tracker: MovementTracker, didChangeState state: MovementState) {
        Task { @MainActor in
            guard var current = self.displayState else { return }
            let mode: DisplayMode = current.isAtStation ? .arriving : (state == .slow ? .slow : .running)
            current.displayMode = mode
            self.publish(current)
        }
    }

    nonisolated func movementTrackerDidRequestAutoStart(_ tracker: MovementTracker) {
        Task { @MainActor in
            self.beginSession()
        }
    }

    nonisolated func movementTrackerDidRequestAutoStop(_ tracker: MovementTracker) {
        Task { @MainActor in
            self.endSession()
        }
    }
}
