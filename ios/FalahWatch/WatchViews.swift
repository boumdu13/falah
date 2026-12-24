import SwiftUI
struct WatchPrayersView: View {
@ObservedObject var store: WatchPrayerStore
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
.foregroundColor(Color(red: 0.78, green: 0.61, blue: 0.23))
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
Text(time).font(.footnote.monospacedDigit().bold())
.foregroundColor(Color(red: 0.78, green: 0.61, blue: 0.23))
}
.padding(.vertical, 5)
.padding(.horizontal, 8)
.background(Color.white.opacity(0.10))
.cornerRadius(10)
}
}
struct WatchQiblaView: View {
@ObservedObject var store: WatchPrayerStore
var body: some View {
VStack(spacing: 8) {
Text("Qibla")
.font(.headline)
.foregroundColor(Color(red: 0.78, green: 0.61, blue: 0.23))
ZStack {
Circle()
.stroke(store.isAligned ? Color.green : Color(red: 0.78, green: 0.61, blue: 0.23), lineWidth: 3)
.frame(width: 110, height: 110)
Image(systemName: "location.north.fill")
.resizable()
.scaledToFit()
.frame(width: 34, height: 34)
.foregroundColor(store.isAligned ? .green : Color(red: 0.78, green: 0.61, blue: 0.23))
.rotationEffect(.degrees(store.qiblaAngle))
}
Text(store.isAligned ? "✓ Kaaba" : "(Int(abs(store.qiblaAngle)))°")
.font(.caption.bold())
.foregroundColor(store.isAligned ? .green : .secondary)
}
}
}
