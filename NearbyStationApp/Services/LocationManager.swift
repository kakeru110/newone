import Foundation
import CoreLocation

final class LocationManager: NSObject, ObservableObject {
    private let manager = CLLocationManager()

    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private var significantChangeHandler: ((CLLocation) -> Void)?
    private var continuousHandler: ((CLLocation) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 50
        authorizationStatus = manager.authorizationStatus
    }

    func requestInitialPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func requestUpgradeToAlways() {
        manager.requestAlwaysAuthorization()
    }

    func startSignificantChangeMonitoring(handler: @escaping (CLLocation) -> Void) {
        significantChangeHandler = handler
        manager.startMonitoringSignificantLocationChanges()
    }

    func stopSignificantChangeMonitoring() {
        significantChangeHandler = nil
        manager.stopMonitoringSignificantLocationChanges()
    }

    func startContinuousUpdates(handler: @escaping (CLLocation) -> Void) {
        continuousHandler = handler
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.startUpdatingLocation()
    }

    func stopContinuousUpdates() {
        continuousHandler = nil
        manager.allowsBackgroundLocationUpdates = false
        manager.stopUpdatingLocation()
    }
}

extension LocationManager: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        guard location.horizontalAccuracy >= 0, location.horizontalAccuracy < 200 else { return }

        continuousHandler?(location)
        significantChangeHandler?(location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("位置情報エラー: \(error.localizedDescription)")
    }
}
