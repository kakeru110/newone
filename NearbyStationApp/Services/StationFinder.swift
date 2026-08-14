import Foundation
import CoreLocation
import MapKit

final class StationFinder {

    func findNearbyStations(around location: CLLocation, radiusMeters: Double = 2000) async throws -> [StationCandidate] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "駅"
        request.region = MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: radiusMeters,
            longitudinalMeters: radiusMeters
        )
        if #available(iOS 16.0, *) {
            request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.publicTransport])
        }

        let search = MKLocalSearch(request: request)
        let response = try await search.start()

        return response.mapItems.compactMap { item -> StationCandidate? in
            guard let name = item.name else { return nil }
            return StationCandidate(name: name, coordinate: item.placemark.coordinate)
        }
    }
}
