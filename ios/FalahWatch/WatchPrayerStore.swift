import Foundation
import Combine
import WatchConnectivity
import CoreLocation
import WatchKit
import WidgetKit

final class WatchPrayerStore: NSObject, ObservableObject, WCSessionDelegate, CLLocationManagerDelegate {
    @Published var city: String = "Tlemcen"
    @Published var lang: String = "fr"
    @Published var fajr: String = "--:--"
    @Published var sunrise: String = "--:--"
    @Published var dhuhr: String = "--:--"
    @Published var asr: String = "--:--"
    @Published var maghrib: String = "--:--"
    @Published var isha: String = "--:--"
    @Published var qiblaAngle: Double = 0.0
    @Published var isAligned: Bool = false

    private var lat: Double = 34.8828
    private var lon: Double = -1.3167
    private var fajrAngle: Double = 18.0
    private var ishaAngle: Double = 17.0
    private var heading: Double = 0.0
    private var wasAligned: Bool = false
    private var hasRemotePayload: Bool = false
    private let locationManager = CLLocationManager()
    private let suiteName = "group.com.falah.app.shared"

    override init() {
        super.init()
        loadCache()
        if !hasRemotePayload {
            computeLocalPrayers()
        }
        recalcQibla()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        if CLLocationManager.headingAvailable() {
            locationManager.startUpdatingHeading()
        }
        locationManager.startUpdatingLocation()
    }

    private func loadCache() {
        let d = UserDefaults(suiteName: suiteName) ?? UserDefaults.standard
        if let c = d.string(forKey: "w_city") { city = c }
        if let l = d.string(forKey: "w_lang") { lang = l }
        let savedLat = d.double(forKey: "w_lat")
        let savedLon = d.double(forKey: "w_lon")
        if savedLat != 0 || savedLon != 0 {
            lat = savedLat
            lon = savedLon
        }
        if let f = d.string(forKey: "w_fajr"), f != "06:12" {
            fajr = f
            sunrise = d.string(forKey: "w_sunrise") ?? sunrise
            dhuhr = d.string(forKey: "w_dhuhr") ?? dhuhr
            asr = d.string(forKey: "w_asr") ?? asr
            maghrib = d.string(forKey: "w_maghrib") ?? maghrib
            isha = d.string(forKey: "w_isha") ?? isha
            hasRemotePayload = true
        }
    }

    private func saveToDefaults() {
        let d = UserDefaults(suiteName: suiteName) ?? UserDefaults.standard
        d.set(city, forKey: "w_city")
        d.set(lang, forKey: "w_lang")
        d.set(fajr, forKey: "w_fajr")
        d.set(sunrise, forKey: "w_sunrise")
        d.set(dhuhr, forKey: "w_dhuhr")
        d.set(asr, forKey: "w_asr")
        d.set(maghrib, forKey: "w_maghrib")
        d.set(isha, forKey: "w_isha")
        d.set(lat, forKey: "w_lat")
        d.set(lon, forKey: "w_lon")
    }

    private func applyPayload(_ payload: [String: Any]) {
        DispatchQueue.main.async {
            if let v = payload["city"] as? String { self.city = v }
            if let v = payload["lang"] as? String { self.lang = v }
            if let v = payload["fajr"] as? String { self.fajr = v }
            if let v = payload["sunrise"] as? String { self.sunrise = v }
            if let v = payload["dhuhr"] as? String { self.dhuhr = v }
            if let v = payload["asr"] as? String { self.asr = v }
            if let v = payload["maghrib"] as? String { self.maghrib = v }
            if let v = payload["isha"] as? String { self.isha = v }
            if let la = payload["lat"] as? Double, let lo = payload["lon"] as? Double {
                self.lat = la
                self.lon = lo
            }
            self.hasRemotePayload = true
            self.saveToDefaults()
            self.recalcQibla()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let ctx = session.receivedApplicationContext
        if !ctx.isEmpty { applyPayload(ctx) }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        applyPayload(applicationContext)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        applyPayload(message)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        lat = loc.coordinate.latitude
        lon = loc.coordinate.longitude
        if !hasRemotePayload {
            computeLocalPrayers()
        }
        recalcQibla()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        recalcQibla()
    }

    // Calcul astronomique NOAA / Adhan autonome pour la date du jour et les coordonnées GPS
    func computeLocalPrayers(for date: Date = Date()) {
        let cal = Calendar(identifier: .gregorian)
        let tzSeconds = Double(TimeZone.current.secondsFromGMT(for: date))
        let tzHours = tzSeconds / 3600.0
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        guard let y = comps.year, let m = comps.month, let d = comps.day else { return }

        let jd = julianDay(year: y, month: m, day: d) - lon / (15.0 * 24.0)
        let dSun = jd - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * dSun)
        let q = fixAngle(280.459 + 0.98564736 * dSun)
        let L = fixAngle(q + 1.915 * sin(deg2rad(g)) + 0.020 * sin(deg2rad(2 * g)))
        let e = 23.439 - 0.00000036 * dSun
        let ra = rad2deg(atan2(cos(deg2rad(e)) * sin(deg2rad(L)), cos(deg2rad(L)))) / 15.0
        let eqt = q / 15.0 - fixHour(ra)
        let decl = rad2deg(asin(sin(deg2rad(e)) * sin(deg2rad(L))))

        let transit = 12.0 + tzHours - lon / 15.0 - eqt
        let fajrT = transit - sunAngleTime(angle: fajrAngle, decl: decl, lat: lat)
        let sunriseT = transit - sunAngleTime(angle: 0.833, decl: decl, lat: lat)
        let dhuhrT = transit + (1.0 / 60.0)
        let asrT = transit + asrTime(factor: 1.0, decl: decl, lat: lat)
        let maghribT = transit + sunAngleTime(angle: 0.833, decl: decl, lat: lat)
        let ishaT = transit + sunAngleTime(angle: ishaAngle, decl: decl, lat: lat)

        fajr = formatTime(fajrT)
        sunrise = formatTime(sunriseT)
        dhuhr = formatTime(dhuhrT)
        asr = formatTime(asrT)
        maghrib = formatTime(maghribT)
        isha = formatTime(ishaT)

        saveToDefaults()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func julianDay(year: Int, month: Int, day: Int) -> Double {
        var y = year, m = month
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(Double(y) / 100.0)
        let b = 2.0 - a + floor(a / 4.0)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + b - 1524.5
    }

    private func sunAngleTime(angle: Double, decl: Double, lat: Double) -> Double {
        let num = -sin(deg2rad(angle)) - sin(deg2rad(decl)) * sin(deg2rad(lat))
        let den = cos(deg2rad(decl)) * cos(deg2rad(lat))
        let val = max(-1.0, min(1.0, num / den))
        return rad2deg(acos(val)) / 15.0
    }

    private func asrTime(factor: Double, decl: Double, lat: Double) -> Double {
        let angle = -rad2deg(atan(1.0 / (factor + tan(deg2rad(abs(lat - decl))))))
        return sunAngleTime(angle: angle, decl: decl, lat: lat)
    }

    private func formatTime(_ hours: Double) -> String {
        let h = fixHour(hours + 0.5 / 60.0)
        let hh = Int(floor(h))
        let mm = Int(floor((h - Double(hh)) * 60.0))
        return String(format: "%02d:%02d", hh, mm)
    }

    private func deg2rad(_ d: Double) -> Double { d * .pi / 180.0 }
    private func rad2deg(_ r: Double) -> Double { r * 180.0 / .pi }
    private func fixAngle(_ a: Double) -> Double { a - 360.0 * floor(a / 360.0) }
    private func fixHour(_ a: Double) -> Double { a - 24.0 * floor(a / 24.0) }

    private func recalcQibla() {
        let kaabaLat = 21.422487 * .pi / 180.0
        let kaabaLon = 39.826206 * .pi / 180.0
        let userLat = lat * .pi / 180.0
        let userLon = lon * .pi / 180.0
        let dLon = kaabaLon - userLon
        let y = sin(dLon) * cos(kaabaLat)
        let x = cos(userLat) * sin(kaabaLat) - sin(userLat) * cos(kaabaLat) * cos(dLon)
        var bearing = atan2(y, x) * 180.0 / .pi
        if bearing < 0 { bearing += 360.0 }
        var diff = bearing - heading
        while diff > 180 { diff -= 360 }
        while diff < -180 { diff += 360 }

        let aligned = abs(diff) <= 5.0
        if aligned && !wasAligned {
            WKInterfaceDevice.current().play(.success)
        }
        wasAligned = aligned
        qiblaAngle = diff
        isAligned = aligned
    }
}
