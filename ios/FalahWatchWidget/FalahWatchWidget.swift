import WidgetKit
import SwiftUI

struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let prayerName: String
    let prayerTime: String
    let targetDate: Date
    let city: String
}

struct PrayerWidgetProvider: TimelineProvider {
    private let suiteName = "group.com.falah.app.shared"

    func placeholder(in context: Context) -> PrayerWidgetEntry {
        PrayerWidgetEntry(
            date: Date(),
            prayerName: "Asr",
            prayerTime: "15:25",
            targetDate: Date().addingTimeInterval(3600),
            city: "Tlemcen"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        completion(computeEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        let now = Date()
        let entry = computeEntry(for: now)
        let refreshDate = entry.targetDate > now ? entry.targetDate.addingTimeInterval(1) : now.addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }

    private func computeEntry(for now: Date) -> PrayerWidgetEntry {
        let d = UserDefaults(suiteName: suiteName) ?? UserDefaults.standard
        let city = d.string(forKey: "w_city") ?? "Tlemcen"
        let lang = d.string(forKey: "w_lang") ?? "fr"
        let times = [
            d.string(forKey: "w_fajr") ?? "06:12",
            d.string(forKey: "w_sunrise") ?? "07:45",
            d.string(forKey: "w_dhuhr") ?? "12:55",
            d.string(forKey: "w_asr") ?? "15:25",
            d.string(forKey: "w_maghrib") ?? "17:48",
            d.string(forKey: "w_isha") ?? "19:12"
        ]
        let labels: [String] = {
            switch lang {
            case "ar": return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
            case "en": return ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
            default:   return ["Fajr", "Lever", "Dhuhr", "Asr", "Maghrib", "Isha"]
            }
        }()

        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: now)

        for (i, tStr) in times.enumerated() {
            let parts = tStr.split(separator: ":").compactMap { Int($0) }
            if parts.count == 2 {
                var tc = comps
                tc.hour = parts[0]
                tc.minute = parts[1]
                tc.second = 0
                if let target = cal.date(from: tc), target > now {
                    return PrayerWidgetEntry(date: now, prayerName: labels[i], prayerTime: tStr, targetDate: target, city: city)
                }
            }
        }

        let fajrParts = times[0].split(separator: ":").compactMap { Int($0) }
        let tomorrow = cal.date(byAdding: .day, value: 1, to: now) ?? now
        var tc = cal.dateComponents([.year, .month, .day], from: tomorrow)
        tc.hour = fajrParts.count == 2 ? fajrParts[0] : 6
        tc.minute = fajrParts.count == 2 ? fajrParts[1] : 12
        tc.second = 0
        let fallbackTarget = cal.date(from: tc) ?? now.addingTimeInterval(3600)
        return PrayerWidgetEntry(date: now, prayerName: labels[0], prayerTime: times[0], targetDate: fallbackTarget, city: city)
    }
}

struct FalahComplicationView: View {
    @Environment(\.widgetFamily) var family
    var entry: PrayerWidgetEntry
    private let gold = Color(red: 0.78, green: 0.61, blue: 0.23)

    var body: some View {
        switch family {
        case .accessoryRectangular:
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.prayerName) • \(entry.prayerTime)")
                        .font(.caption.bold())
                        .foregroundColor(gold)
                    Text(entry.targetDate, style: .timer)
                        .font(.title3.monospacedDigit().bold())
                        .foregroundColor(.white)
                    Text(entry.city)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .containerBackground(.clear, for: .widget)

        case .accessoryCircular:
            VStack(spacing: 1) {
                Text(entry.prayerName.prefix(4))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(gold)
                Text(entry.targetDate, style: .timer)
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .minimumScaleFactor(0.7)
            }
            .containerBackground(.clear, for: .widget)

        case .accessoryCorner:
            Text(entry.targetDate, style: .timer)
                .font(.caption2.monospacedDigit().bold())
                .foregroundColor(gold)
                .widgetLabel {
                    Text("\(entry.prayerName) \(entry.prayerTime)")
                }
                .containerBackground(.clear, for: .widget)

        default:
            HStack(spacing: 4) {
                Text("\(entry.prayerName) (\(entry.prayerTime)) -")
                Text(entry.targetDate, style: .timer)
            }
            .containerBackground(.clear, for: .widget)
        }
    }
}

@main
struct FalahWatchWidget: Widget {
    let kind: String = "FalahWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerWidgetProvider()) { entry in
            FalahComplicationView(entry: entry)
        }
        .configurationDisplayName("Falah • Prochaine Prière")
        .description("Compte à rebours en direct jusqu'à la prochaine prière.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryCircular,
            .accessoryCorner,
            .accessoryInline
        ])
    }
}
