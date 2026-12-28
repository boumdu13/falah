import WidgetKit
import SwiftUI

struct FalahPrayerEntry: TimelineEntry {
    let date: Date
    let nextName: String
    let nextTime: String
    let city: String
    let hijri: String
}

struct FalahProvider: TimelineProvider {
    private let suite = UserDefaults(suiteName: "group.com.falah.shared") ?? .standard

    func placeholder(in context: Context) -> FalahPrayerEntry {
        FalahPrayerEntry(date: Date(), nextName: "العشاء", nextTime: "19:27", city: "تلمسان", hijri: "١٩ رجب ١٤٤٨")
    }

    func getSnapshot(in context: Context, completion: @escaping (FalahPrayerEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FalahPrayerEntry>) -> Void) {
        let entry = loadEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> FalahPrayerEntry {
        FalahPrayerEntry(
            date: Date(),
            nextName: suite.string(forKey: "next_prayer_name") ?? "العشاء",
            nextTime: suite.string(forKey: "next_prayer_time") ?? "19:27",
            city: suite.string(forKey: "city_name") ?? "تلمسان",
            hijri: suite.string(forKey: "hijri_date") ?? "١٩ رجب ١٤٤٨"
        )
    }
}

struct FalahHomeWidgetEntryView: View {
    var entry: FalahProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.city).font(.caption.bold()).foregroundColor(Color(red: 0.79, green: 0.61, blue: 0.23))
            Text(entry.nextName).font(.title3.bold()).foregroundColor(.white)
            Text(entry.nextTime).font(.title2.bold()).foregroundColor(Color(red: 0.95, green: 0.84, blue: 0.55))
            Text(entry.hijri).font(.caption2).foregroundColor(.white.opacity(0.75))
        }
        .padding(12)
        .containerBackground(Color(red: 0.05, green: 0.11, blue: 0.10), for: .widget)
    }
}

@main
struct FalahHomeWidget: Widget {
    let kind: String = "FalahHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FalahProvider()) { entry in
            FalahHomeWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("فلاح • مواقيت الصلاة")
        .description("عرض الصلاة القادمة ومواقيت اليوم.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
