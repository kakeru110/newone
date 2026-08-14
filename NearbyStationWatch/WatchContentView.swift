import SwiftUI

struct WatchContentView: View {
    @ObservedObject private var sessionManager = WatchSessionManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let state = sessionManager.latestState {
                    if let departure = state.departureStationName {
                        Text("\(departure) 発")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Text(state.nextStationName)
                        .font(.title2).bold()
                        .multilineTextAlignment(.center)

                    switch state.displayMode {
                    case .arriving:
                        Text("まもなく到着")
                            .font(.headline)
                            .foregroundColor(.green)
                    case .running:
                        VStack(spacing: 2) {
                            if let eta = state.etaSeconds {
                                Text("あと\(etaText(eta))")
                                    .font(.headline)
                            }
                            Text(distanceText(state.distanceMeters))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    case .slow:
                        Text("低速移動中")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    Text(relativeUpdatedText(state.updatedAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    if state.signalLost {
                        Text("GPS信号待ち")
                            .font(.caption2)
                            .foregroundColor(.red)
                    }
                } else {
                    Text("まだ情報がありません\niPhone側でセッションを開始してください")
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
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

private func relativeUpdatedText(_ date: Date) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    formatter.locale = Locale(identifier: "ja_JP")
    return formatter.localizedString(for: date, relativeTo: Date())
}
