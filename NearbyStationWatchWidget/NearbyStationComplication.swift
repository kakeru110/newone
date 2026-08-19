import WidgetKit
import SwiftUI

struct StationEntry: TimelineEntry {
    let date: Date
    let state: StationActivityAttributes.ContentState?
}

struct StationComplicationProvider: TimelineProvider {
    func placeholder(in context: Context) -> StationEntry {
        StationEntry(date: Date(), state: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (StationEntry) -> Void) {
        completion(StationEntry(date: Date(), state: SharedLocationStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StationEntry>) -> Void) {
        let state = SharedLocationStore.load()
        let entry = StationEntry(date: Date(), state: state)
        let nextUpdate = Date().addingTimeInterval(15 * 60)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

@main
struct NearbyStationComplication: Widget {
    let kind = "NearbyStationComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StationComplicationProvider()) { entry in
            ComplicationView(entry: entry)
        }
        .configurationDisplayName("最寄駅")
        .description("直近の駅情報を表示します(数分程度の遅延があります)")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

private struct ComplicationView: View {
    @Environment(\.widgetFamily) var family
    let entry: StationEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(entry.state?.nextStationName ?? "---")

        case .accessoryCircular:
            VStack {
                Text(shortName(entry.state?.nextStationName))
                    .font(.headline)
            }

        default:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.state?.nextStationName ?? "受信待ち")
                    .font(.headline)
                if let departure = entry.state?.departureStationName {
                    Text("\(departure)から")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Text(relativeText(entry.state?.updatedAt))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func shortName(_ name: String?) -> String {
        guard let name else { return "---" }
        return String(name.prefix(2))
    }

    private func relativeText(_ date: Date?) -> String {
        guard let date else { return "" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
