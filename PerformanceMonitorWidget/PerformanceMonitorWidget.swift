import WidgetKit
import SwiftUI

struct WidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: StatsEntry

    var body: some View {
        WidgetStatsView(stats: entry.stats, family: family)
            .widgetURL(URL(string: "cyberpunkperformancemonitor://show"))
    }
}

struct PerformanceMonitorWidget: Widget {
    let kind = "CyberpunkPerformanceMonitorWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StatsTimelineProvider()) { entry in
            WidgetEntryView(entry: entry)
                .containerBackground(Theme.deepSpace, for: .widget)
        }
        .configurationDisplayName("Cyberpunk Performance Monitor")
        .description("Monitor CPU, memory, and disk pressure from a cyberpunk HUD.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
