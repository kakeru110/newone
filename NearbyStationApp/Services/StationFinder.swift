import Foundation
import CoreLocation

/// バンドルされた全国駅データ(StationDataStore)から近傍駅を検索する。
final class StationFinder {

    func findNearbyStations(around location: CLLocation, radiusMeters: Double = 2000) -> [StationCandidate] {
        StationDataStore.shared.stations(near: location, radiusMeters: radiusMeters)
    }
}
