import Foundation
import ActivityKit

final class LiveActivityController {
    private var activity: Activity<StationActivityAttributes>?

    var isRunning: Bool { activity != nil }

    func start(initialState: StationActivityAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("Live Activityが無効です(iOS設定でオフ、または非対応)")
            return
        }
        if activity != nil { return }

        let attributes = StationActivityAttributes(startedAt: Date())
        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: initialState, staleDate: nil)
            )
        } catch {
            print("Live Activity開始失敗: \(error.localizedDescription)")
        }
    }

    func update(_ state: StationActivityAttributes.ContentState) {
        guard let activity else { return }
        Task {
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    func end() {
        guard let activity else { return }
        Task {
            await activity.end(.init(state: activity.content.state, staleDate: nil), dismissalPolicy: .immediate)
        }
        self.activity = nil
    }
}
