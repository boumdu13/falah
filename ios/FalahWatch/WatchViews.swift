import SwiftUI

struct WatchMainView: View {
    @ObservedObject var store: WatchPrayerStore

    private let gold = Color(red: 0.78, green: 0.61, blue: 0.23)

    private var labels: [String] {
        switch store.lang {
        case "ar": return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
        case "en": return ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
        default:   return ["Fajr", "Lever", "Dhuhr", "Asr", "Maghrib", "Isha"]
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                Text(store.city)
                    .font(.headline)
                    .foregroundColor(gold)

                HStack(spacing: 12) {
                    ZStack {
                        // Repère fixe en haut (12h) pour visualiser l'alignement exact
                        Capsule()
                            .fill(store.isAligned ? Color.green : Color.white.opacity(0.4))
                            .frame(width: 3, height: 7)
                            .offset(y: -27)

                        Circle()
                            .stroke(store.isAligned ? Color.green : gold, lineWidth: 2.5)
                            .frame(width: 54, height: 54)

                        Image(systemName: "location.north.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .foregroundColor(store.isAligned ? .green : gold)
                            .rotationEffect(.degrees(store.qiblaAngle))
                            .animation(.easeOut(duration: 0.15), value: store.qiblaAngle)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text("Qibla")
                                .font(.caption.bold())
                                .foregroundColor(store.isAligned ? .green : gold)

                            // Petit témoin lumineux vert quand pile sur la Qibla
                            if store.isAligned {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 8, height: 8)
                                    .shadow(color: .green, radius: 4)
                            }
                        }

                        Text(store.isAligned ? "✓ Kaaba" : "\(Int(abs(store.qiblaAngle)))°")
                            .font(.footnote.monospacedDigit().bold())
                            .foregroundColor(store.isAligned ? .green : .white)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .background(store.isAligned ? Color.green.opacity(0.18) : Color.white.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(store.isAligned ? Color.green.opacity(0.8) : Color.clear, lineWidth: 1.5)
                )
                .cornerRadius(12)
                .animation(.easeInOut(duration: 0.2), value: store.isAligned)

                prayerRow(labels[0], store.fajr)
                prayerRow(labels[1], store.sunrise)
                prayerRow(labels[2], store.dhuhr)
                prayerRow(labels[3], store.asr)
                prayerRow(labels[4], store.maghrib)
                prayerRow(labels[5], store.isha)
            }
            .padding(.horizontal, 6)
        }
    }

    private func prayerRow(_ name: String, _ time: String) -> some View {
        HStack {
            Text(name).font(.footnote.weight(.semibold))
            Spacer()
            Text(time)
                .font(.footnote.monospacedDigit().bold())
                .foregroundColor(gold)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(Color.white.opacity(0.10))
        .cornerRadius(10)
    }
}
