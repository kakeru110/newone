import Foundation
import CoreLocation

struct StationCandidate: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let coordinate: CLLocationCoordinate2D

    func distance(from location: CLLocation) -> CLLocationDistance {
        let stationLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return location.distance(from: stationLocation)
    }

    static func == (lhs: StationCandidate, rhs: StationCandidate) -> Bool {
        lhs.name == rhs.name
            && lhs.coordinate.latitude == rhs.coordinate.latitude
            && lhs.coordinate.longitude == rhs.coordinate.longitude
    }
}
