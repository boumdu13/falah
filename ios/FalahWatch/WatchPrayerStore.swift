import Foundation
import CoreLocation
import WatchConnectivity
import WatchKit

final class WatchPrayerStore: NSObject, ObservableObject, WCSessionDelegate, CLLocationManagerDelegate {
    @Published var city: String = "Tlemcen"
    @Published var lang: String = "ar"
    @Published var fajr: String = "06:28"
    @Published var sunrise: String = "08:01"
    @Published var dhuhr: String = "13:07"
    @Published var asr: String = "15:52"
    @Published var maghrib: String = "18:13"
    @Published var isha: String = "19:37"
    @Published var qiblaAngle: Double = 0
    @Published var isAligned: Bool = false

    private var lat: Double = 34.8828
    private var lon: Double = -1.3167
    private var wasAligned = false
    private let locManager = CLLocationManager()

    override init() {
        super.init()
        loadCached()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
        locManager.delegate = self
        locManager.requestWhenInUseAuthorization()
        locManager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            locManager.startUpdatingHeading()
        }
    }

    private func loadCached() {
        let d = UserDefaults.standard
        city = d.string(forKey: "city") ?? city
        lang = d.string(forKey: "lang") ?? lang
        fajr = d.string(forKey: "fajr") ?? fajr
        sunrise = d.string(forKey: "sunrise") ?? sunrise
        dhuhr = d.string(forKey: "dhuhr") ?? dhuhr
        asr = d.string(forKey: "asr") ?? asr
        maghrib = d.string(forKey: "maghrib") ?? maghrib
        isha = d.string(forKey: "isha") ?? isha
        if d.object(forKey: "lat") != nil { lat = d.double(forKey: "lat") }
        if d.object(forKey: "lon") != nil { lon = d.double(forKey: "lon") }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}


func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
DispatchQueue.main.async {
let d = UserDefaults.standard
if let v = applicationContext["city"] as? String { self.city = v; d.set(v, forKey: "city") }
if let v = applicationContext["lang"] as? String { self.lang = v; d.set(v, forKey: "lang") }
if let v = applicationContext["fajr"] as? String { self.fajr = v; d.set(v, forKey: "fajr") }
if let v = applicationContext["sunrise"] as? String { self.sunrise = v; d.set(v, forKey: "sunrise") }
if let v = applicationContext["dhuhr"] as? String { self.dhuhr = v; d.set(v, forKey: "dhuhr") }
if let v = applicationContext["asr"] as? String { self.asr = v; d.set(v, forKey: "asr") }
if let v = applicationContext["maghrib"] as? String { self.maghrib = v; d.set(v, forKey: "maghrib") }
if let v = applicationContext["isha"] as? String { self.isha = v; d.set(v, forKey: "isha") }
if let v = applicationContext["lat"] as? Double { self.lat = v; d.set(v, forKey: "lat") }
if let v = applicationContext["lon"] as? Double { self.lon = v; d.set(v, forKey: "lon") }
}
}
func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last {
            self.lat = loc.coordinate.latitude
            self.lon = loc.coordinate.longitude
            UserDefaults.standard.set(self.lat, forKey: "lat")
            UserDefaults.standard.set(self.lon, forKey: "lon")
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
let heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
let bearing = qiblaBearing(lat: lat, lon: lon)
var diff = (bearing - heading).truncatingRemainder(dividingBy: 360)
if diff > 180 { diff -= 360 }
if diff < -180 { diff += 360 }
DispatchQueue.main.async {
self.qiblaAngle = diff
let aligned = abs(diff) <= 2.0
self.isAligned = aligned
if aligned && !self.wasAligned {
WKInterfaceDevice.current().play(.success)
}
self.wasAligned = aligned
}
}
private func qiblaBearing(lat: Double, lon: Double) -> Double {
let kLat = 21.4225 * .pi / 180
let kLon = 39.8262 * .pi / 180
let l1 = lat * .pi / 180
let dLon = kLon - (lon * .pi / 180)
let y = sin(dLon) * cos(kLat)
let x = cos(l1) * sin(kLat) - sin(l1) * cos(kLat) * cos(dLon)
return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
}
}
