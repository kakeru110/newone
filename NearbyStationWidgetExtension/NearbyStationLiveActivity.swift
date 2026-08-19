import ActivityKit
import WidgetKit
import SwiftUI

@main
struct NearbyStationLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StationActivityAttributes.self) { context in
            LockScreenView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    LockScreenView(state: context.state)
                        .padding(.vertical, 4)
                }
            } compactLeading: {
                Image(systemName: compactIcon(for: context.state))
            } compactTrailing: {
                Text(String(context.state.nextStationName.prefix(2)))
                    .font(.caption2)
            } minimal: {
                Image(systemName: "tram.fill")
            }
        }
    }

    private func compactIcon(for state: StationActivityAttributes.ContentState) -> String {
        switch state.displayMode {
        case .arriving: return "checkmark.circle"
        case .running: return state.isApproaching ? "arrow.down" : "arrow.up"
        case .slow: return "figure.walk"
        }
    }
}

private struct LockScreenView: View {
    let state: StationActivityAttributes.ContentState

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if let departure = state.departureStationName {
                    Text("\(departure) 発")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(state.nextStationName)
                    .font(.title2).bold()

                switch state.displayMode {
                case .arriving:
                    Text("まもなく到着")
                        .font(.subheadline)
                        .foregroundColor(.green)
                case .running:
                    HStack(spacing: 4) {
                        Image(systemName: state.isApproaching ? "arrow.down" : "arrow.up")
                        if let eta = state.etaSeconds {
                            Text("あと\(etaText(eta))")
                        }
                        Text("(\(distanceText(state.distanceMeters)))")
                            .foregroundColor(.secondary)
                    }
                    .font(.subheadline)
                    .foregroundColor(state.isApproaching ? .green : .orange)
                case .slow:
                    Text("低速移動中")
                        .font(.caption)
                        .foregroundColor(.orange)
                }

                if state.signalLost {
                    Text("GPS信号待ち")
                        .font(.caption2)
                        .foregroundColor(.red)
                }
            }
            Spacer()
        }
        .padding()
        .opacity(state.signalLost ? 0.5 : 1.0)
    }
}

private func etaText(_ seconds: Double) -> String {
    if seconds < 60 { return "1分未満" }
    let minutes = Int((seconds / 60).rounded())
    return "\(minutes)分"
}

private func distanceText(_ meters: Int) -> String {
    let rounded = (meters / 100) * 100
    if rounded >= 1000 {
        return String(format: "%.1fkm", Double(rounded) / 1000)
    }
    return "\(rounded)m"
}
