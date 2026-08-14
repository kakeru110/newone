import Foundation
import WatchConnectivity
import WidgetKit

final class WatchSessionManager: NSObject, WCSessionDelegate, ObservableObject {
    static let shared = WatchSessionManager()

    @Published private(set) var latestState: StationActivityAttributes.ContentState?

    private override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
        latestState = SharedLocationStore.load()
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.latestState = SharedLocationStore.load()
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: applicationContext),
              let state = try? JSONDecoder().decode(StationActivityAttributes.ContentState.self, from: data) else {
            return
        }
        DispatchQueue.main.async {
            self.latestState = state
            SharedLocationStore.save(state)
        }
    }
}
