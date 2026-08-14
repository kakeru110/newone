import SwiftUI
import CoreLocation

struct ContentView: View {
    @StateObject private var coordinator = SessionCoordinator()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                statusLabel

                if let state = coordinator.displayState {
                    StationDisplayView(state: state)
                } else {
                    Text("移動を開始すると駅情報が表示されます\n(時速10km以上が続くと自動的にも始まります)")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }

                Spacer()

                VStack(spacing: 12) {
                    Button(action: coordinator.toggleManualSession) {
                        Label(
                            coordinator.isSessionActive ? "移動を終了" : "手動で移動を開始",
                            systemImage: coordinator.isSessionActive ? "stop.circle" : "play.circle"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    if coordinator.authorizationStatus != .authorizedAlways {
                        Button("自動起動を有効にする(「常に」許可が必要)") {
                            coordinator.upgradeToAlwaysPermission()
                        }
                        .font(.footnote)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .padding(.top, 32)
            .navigationTitle("現在地")
            .onAppear { coordinator.start() }
        }
    }

    private var statusLabel: some View {
        Text(coordinator.isSessionActive ? "セッション中" : "待機中")
            .font(.headline)
            .foregroundColor(.secondary)
    }
}

struct StationDisplayView: View {
    let state: StationActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 8) {
            if let departure = state.departureStationName {
                Text("\(departure) 発")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Text(state.nextStationName)
                .font(.system(size: 40, weight: .bold))

            switch state.displayMode {
            case .arriving:
                Text("まもなく到着")
                    .font(.title3)
                    .foregroundColor(.green)
            case .running:
                HStack(spacing: 6) {
                    Image(systemName: state.isApproaching ? "arrow.down" : "arrow.up")
                    if let eta = state.etaSeconds {
                        Text("あと\(etaText(eta))")
                    } else {
                        Text(distanceText(state.distanceMeters))
                    }
                }
                .font(.title3)
                .foregroundColor(state.isApproaching ? .green : .orange)

                Text(distanceText(state.distanceMeters))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            case .slow:
                Text("低速移動中")
                    .font(.footnote)
                    .foregroundColor(.orange)
            }

            if state.signalLost {
                Text("GPS信号待ち・情報が古い可能性があります")
                    .font(.caption2)
                    .foregroundColor(.red)
            }
        }
        .opacity(state.signalLost ? 0.5 : 1.0)
    }
}

func etaText(_ seconds: Double) -> String {
    if seconds < 60 { return "1分未満" }
    let minutes = Int((seconds / 60).rounded())
    return "\(minutes)分"
}

func distanceText(_ meters: Int) -> String {
    let rounded = (meters / 100) * 100
    if rounded >= 1000 {
        return String(format: "%.1fkm", Double(rounded) / 1000)
    }
    return "\(rounded)m"
}
