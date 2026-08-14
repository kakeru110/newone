import Foundation
import CoreLocation

final class StationTracker {

    private let enterThreshold: CLLocationDistance = 150
    private let exitThreshold: CLLocationDistance = 250
    private let stopSpeedThresholdKmh: Double = 2.0
    private let stopConfirmSeconds: TimeInterval = 8

    private var lastDistances: [String: CLLocationDistance] = [:]
    private(set) var isAtStation: Bool = false
    private var currentAtStationName: String?
    private(set) var departureStationName: String?

    private var lowSpeedSince: Date?
    private var stationConfirmedStopped = false

    struct TrackedResult {
        var primary: StationCandidate
        var primaryDistance: CLLocationDistance
        var isApproachingPrimary: Bool
        var isAtStation: Bool
        var departureStationName: String?
        var etaSeconds: Double?
    }

    func evaluate(
        candidates: [StationCandidate],
        at location: CLLocation,
        averageSpeedMps: Double?,
        now: Date = Date()
    ) -> TrackedResult? {
        guard !candidates.isEmpty else { return nil }

        let withDistances = candidates
            .map { ($0, $0.distance(from: location)) }
            .sorted { $0.1 < $1.1 }

        guard let (primaryStation, primaryDistance) = withDistances.first else { return nil }

        let previousDistance = lastDistances[primaryStation.name]
        let isApproaching = previousDistance.map { primaryDistance < $0 } ?? true

        updateAtStationFlag(stationName: primaryStation.name, distance: primaryDistance)
        updateStopConfirmation(speedKmh: (averageSpeedMps ?? 0) * 3.6, now: now)

        lastDistances = [primaryStation.name: primaryDistance]

        let eta: Double?
        if isAtStation {
            eta = 0
        } else if let speed = averageSpeedMps, speed > 0.5 {
            eta = primaryDistance / speed
        } else {
            eta = nil
        }

        return TrackedResult(
            primary: primaryStation,
            primaryDistance: primaryDistance,
            isApproachingPrimary: isApproaching,
            isAtStation: isAtStation,
            departureStationName: departureStationName,
            etaSeconds: eta
        )
    }

    func reset() {
        lastDistances.removeAll()
        isAtStation = false
        currentAtStationName = nil
        departureStationName = nil
        lowSpeedSince = nil
        stationConfirmedStopped = false
    }

    private func updateAtStationFlag(stationName: String, distance: CLLocationDistance) {
        let wasAtStation = isAtStation

        if isAtStation {
            if distance > exitThreshold || stationName != currentAtStationName {
                if stationConfirmedStopped, let leavingName = currentAtStationName {
                    departureStationName = leavingName
                }
                isAtStation = false
                currentAtStationName = nil
                lowSpeedSince = nil
                stationConfirmedStopped = false

                if distance <= enterThreshold {
                    isAtStation = true
                    currentAtStationName = stationName
                }
            }
        } else {
            if distance <= enterThreshold {
                isAtStation = true
                currentAtStationName = stationName
            }
        }

        if !wasAtStation && isAtStation {
            lowSpeedSince = nil
            stationConfirmedStopped = false
        }
    }

    private func updateStopConfirmation(speedKmh: Double, now: Date) {
        guard isAtStation else { return }

        if speedKmh < stopSpeedThresholdKmh {
            if lowSpeedSince == nil {
                lowSpeedSince = now
            }
            if let since = lowSpeedSince, now.timeIntervalSince(since) >= stopConfirmSeconds {
                stationConfirmedStopped = true
            }
        } else {
            if !stationConfirmedStopped {
                lowSpeedSince = nil
            }
        }
    }
}
