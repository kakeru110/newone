import Foundation
import CoreLocation

/// アプリにバンドルされた全国駅データ(Resources/stations.json)から近傍駅を検索するローカルストア。
/// データ出典: ekidata.jp / 公共交通オープンデータ協議会
/// (https://github.com/piuccio/open-data-jp-railway-stations 経由、商用利用可)。
/// ネットワーク不要・オフラインで動作するため、MKLocalSearchより高速・安定。
final class StationDataStore {
    static let shared = StationDataStore()

    private struct RawStation: Decodable {
        let name: String
        let lat: Double
        let lon: Double
    }

    private struct GridKey: Hashable {
        let latBucket: Int
        let lonBucket: Int
    }

    /// 緯度・経度をこの間隔(度)でバケット化する。日本付近では一辺およそ5km四方となり、
    /// 想定する検索半径(〜2km)を3x3バケットの走査で確実にカバーできる。
    private let gridSize: Double = 0.05

    private var grid: [GridKey: [StationCandidate]] = [:]

    private init() {
        loadStations()
    }

    private func loadStations() {
        guard let url = Bundle.main.url(forResource: "stations", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([RawStation].self, from: data) else {
            assertionFailure("stations.jsonの読み込みに失敗しました")
            return
        }

        for station in raw {
            let coordinate = CLLocationCoordinate2D(latitude: station.lat, longitude: station.lon)
            let candidate = StationCandidate(name: station.name, coordinate: coordinate)
            grid[gridKey(for: coordinate), default: []].append(candidate)
        }
    }

    private func gridKey(for coordinate: CLLocationCoordinate2D) -> GridKey {
        GridKey(
            latBucket: Int((coordinate.latitude / gridSize).rounded(.down)),
            lonBucket: Int((coordinate.longitude / gridSize).rounded(.down))
        )
    }

    /// 指定地点から半径radiusMeters以内の駅を返す(順序は保証しない)。
    func stations(near location: CLLocation, radiusMeters: Double) -> [StationCandidate] {
        let center = gridKey(for: location.coordinate)
        var result: [StationCandidate] = []

        for dLat in -1...1 {
            for dLon in -1...1 {
                let key = GridKey(latBucket: center.latBucket + dLat, lonBucket: center.lonBucket + dLon)
                guard let bucket = grid[key] else { continue }
                for candidate in bucket where candidate.distance(from: location) <= radiusMeters {
                    result.append(candidate)
                }
            }
        }
        return result
    }
}
