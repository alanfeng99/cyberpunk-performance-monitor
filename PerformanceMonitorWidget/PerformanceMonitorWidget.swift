import WidgetKit
import SwiftUI

struct WidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: StatsEntry

    var body: some View {
        WidgetStatsView(stats: entry.stats, family: family)
            .widgetURL(URL(string: "perfmonitor://show"))
    }
}

struct PerformanceMonitorWidget: Widget {
    let kind = "PerformanceMonitorWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StatsTimelineProvider()) { entry in
            WidgetEntryView(entry: entry)
                .containerBackground(Theme.deepSpace, for: .widget)
        }
        .configurationDisplayName("System Monitor")
        .description("Monitor CPU, memory, and disk usage at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
