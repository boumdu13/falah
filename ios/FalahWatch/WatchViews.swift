import WatchKit
import SwiftUI
import Combine

struct WatchPrayersView: View {
    @ObservedObject var store: WatchPrayerStore
    @State private var now = Date()
    @State private var tasbihCount = 0
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var labels: [String] {
        switch store.lang {
        case "ar": return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
        case "en": return ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
        default:   return ["Fajr", "Lever", "Dhuhr", "Asr", "Maghrib", "Isha"]
        }
    }

    private var nextPrayerInfo: (index: Int, name: String, countdown: String) {
        let times = [store.fajr, store.sunrise, store.dhuhr, store.asr, store.maghrib, store.isha]
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: now)
        for (i, tStr) in times.enumerated() {
            let p = tStr.split(separator: ":").compactMap { Int($0) }
            if p.count == 2 {
                var tc = comps; tc.hour = p[0]; tc.minute = p[1]; tc.second = 0
                if let d = cal.date(from: tc), d > now {
                    let s = Int(d.timeIntervalSince(now))
                    return (i, labels[i], String(format: "%02d:%02d:%02d", s/3600, (s%3600)/60, s%60))
                }
            }
        }
        let fp = store.fajr.split(separator: ":").compactMap { Int($0) }
        if fp.count == 2, let tom = cal.date(byAdding: .day, value: 1, to: now) {
            var tc = cal.dateComponents([.year, .month, .day], from: tom); tc.hour = fp[0]; tc.minute = fp[1]; tc.second = 0
            if let d = cal.date(from: tc) {
                let s = max(0, Int(d.timeIntervalSince(now)))
                return (0, labels[0], String(format: "%02d:%02d:%02d", s/3600, (s%3600)/60, s%60))
            }
        }
        return (0, labels[0], "--:--:--")
    }

    var body: some View {
        let next = nextPrayerInfo
        let gold = Color(red: 0.78, green: 0.61, blue: 0.23)
        let qiblaColor = store.isAligned ? Color.green : gold

        ScrollView {
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.city)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.secondary)
                        Text(next.name)
                            .font(.footnote.bold())
                            .foregroundColor(gold)
                        Text(next.countdown)
                            .font(.headline.monospacedDigit().bold())
                            .foregroundColor(.white)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 2) {
                        ZStack {
                            Circle()
                                .fill(store.isAligned ? Color.green.opacity(0.22) : Color.black.opacity(0.3))
                                .frame(width: 52, height: 52)
                            Circle()
                                .stroke(qiblaColor, lineWidth: store.isAligned ? 3 : 2)
                                .frame(width: 52, height: 52)
                            Image(systemName: "location.north.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 18, height: 18)
                                .foregroundColor(qiblaColor)
                                .rotationEffect(.degrees(store.qiblaAngle))
                        }
                        Text(store.isAligned ? "✓ Qibla" : "\(Int(abs(store.qiblaAngle)))°")
                        .onChange(of: store.qiblaAngle) { _, newAngle in QiblaHapticManager.shared.update(angleDifference: newAngle) }
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(store.isAligned ? .green : gold)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(gold.opacity(0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(store.isAligned ? Color.green.opacity(0.8) : gold.opacity(0.6), lineWidth: 1)
                )
                .cornerRadius(14)

                prayerRow(labels[0], store.fajr, isNext: next.index == 0)
                prayerRow(labels[1], store.sunrise, isNext: next.index == 1)
                prayerRow(labels[2], store.dhuhr, isNext: next.index == 2)
                prayerRow(labels[3], store.asr, isNext: next.index == 3)
                prayerRow(labels[4], store.maghrib, isNext: next.index == 4)
                prayerRow(labels[5], store.isha, isNext: next.index == 5)

                HStack {
                    Button {
                        tasbihCount += 1
                        if tasbihCount % 33 == 0 {
                            WKInterfaceDevice.current().play(.success)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                WKInterfaceDevice.current().play(.directionUp)
                            }
                        } else {
                            WKInterfaceDevice.current().play(.click)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "hand.tap.fill")
                                .foregroundColor(gold)
                            Text("Tasbih")
                                .font(.footnote.bold())
                            Spacer()
                            Text("\(tasbihCount)")
                                .font(.headline.monospacedDigit().bold())
                                .foregroundColor(gold)
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                    }
                    .buttonStyle(.plain)

                    if tasbihCount > 0 {
                        Button {
                            WKInterfaceDevice.current().play(.click)
                            tasbihCount = 0
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                                .padding(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(gold.opacity(0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(gold.opacity(0.5), lineWidth: 1)
                )
                .cornerRadius(10)
            }
            .padding(.horizontal, 6)
        }
        .onReceive(timer) { now = $0 }
    }

    private func prayerRow(_ name: String, _ time: String, isNext: Bool) -> some View {
        let gold = Color(red: 0.78, green: 0.61, blue: 0.23)
        return HStack {
            Text(name)
                .font(.footnote.weight(isNext ? .bold : .semibold))
                .foregroundColor(isNext ? gold : .primary)
            Spacer()
            Text(time)
                .font(.footnote.monospacedDigit().bold())
                .foregroundColor(gold)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(isNext ? gold.opacity(0.18) : Color.white.opacity(0.10))
        .cornerRadius(10)
    }
}
