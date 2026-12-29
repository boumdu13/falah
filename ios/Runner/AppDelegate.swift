import Flutter
import UIKit
import AVFoundation
import CoreLocation
import UserNotifications
import WatchConnectivity

@main
@objc class AppDelegate: FlutterAppDelegate, AVAudioPlayerDelegate, WCSessionDelegate {
  private var audioPlayer: AVAudioPlayer?
  private var audioChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    GeneratedPluginRegistrant.register(with: self)

        if let controller = window?.rootViewController as? FlutterViewController {
            let hapticChannel = FlutterMethodChannel(name: "falah/haptics", binaryMessenger: controller.binaryMessenger)
            hapticChannel.setMethodCallHandler { call, result in
                if call.method == "qiblaLock" {
                    let rigid = UIImpactFeedbackGenerator(style: .rigid)
                    let heavy = UIImpactFeedbackGenerator(style: .heavy)
                    rigid.prepare()
                    heavy.prepare()
                    rigid.impactOccurred(intensity: 0.9)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { heavy.impactOccurred(intensity: 1.0) }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) { rigid.impactOccurred(intensity: 1.0) }
                    result(nil)
                } else if call.method == "tasbihTap" {
                    let medium = UIImpactFeedbackGenerator(style: .medium)
                    medium.prepare()
                    medium.impactOccurred(intensity: 0.75)
                    result(nil)
                } else if call.method == "tasbihMilestone" {
                    let heavy = UIImpactFeedbackGenerator(style: .heavy)
                    let rigid = UIImpactFeedbackGenerator(style: .rigid)
                    heavy.prepare()
                    rigid.prepare()
                    heavy.impactOccurred(intensity: 1.0)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { rigid.impactOccurred(intensity: 1.0) }
                    result(nil)
                } else if call.method == "qiblaTick" {
                    let light = UIImpactFeedbackGenerator(style: .light)
                    light.impactOccurred(intensity: 0.55)
                    result(nil)
                } else {
                    result(FlutterMethodNotImplemented)
                }
            }
        }


    if WCSession.isSupported() {
      WCSession.default.delegate = self
      WCSession.default.activate()
    }

    if let registrar = self.registrar(forPlugin: "FalahNativeChannels") {
      let messenger = registrar.messenger()

      let geoChannel = FlutterMethodChannel(name: "com.falah/geocoder", binaryMessenger: messenger)
      geoChannel.setMethodCallHandler { call, result in
        if call.method == "reverseGeocode",
           let args = call.arguments as? [String: Any],
           let lat = args["lat"] as? Double,
           let lon = args["lon"] as? Double {
          let lang = (args["lang"] as? String) ?? "fr"
          let loc = CLLocation(latitude: lat, longitude: lon)
          CLGeocoder().reverseGeocodeLocation(loc, preferredLocale: Locale(identifier: lang)) { placemarks, _ in
            let pm = placemarks?.first
            let city = pm?.locality ?? pm?.administrativeArea ?? ""
            let iso = pm?.isoCountryCode ?? ""
            result("\(city)|\(iso)")
          }
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

      func ensureSoundsInstalled(registrar: FlutterPluginRegistrar) {
      let fm = FileManager.default
      guard let libDir = fm.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
      let soundsDir = libDir.appendingPathComponent("Sounds", isDirectory: true)
      try? fm.createDirectory(at: soundsDir, withIntermediateDirectories: true)
      let ids = ["aqsa", "makkah", "madinah", "algeria", "algerie2", "algerie3", "mezghena", "boulaidi", "reunion", "omarhisham", "alimala"]
      for m in ids {
        let key = registrar.lookupKey(forAsset: "assets/audio/falah_\(m).caf")
        if let srcUrl = Bundle.main.url(forResource: key, withExtension: nil) {
          let dstUrl = soundsDir.appendingPathComponent("falah_\(m).caf")
          if fm.fileExists(atPath: dstUrl.path) { try? fm.removeItem(at: dstUrl) }
          try? fm.copyItem(at: srcUrl, to: dstUrl)
        }
      }
    }

      ensureSoundsInstalled(registrar: registrar)
      let aChannel = FlutterMethodChannel(name: "com.falah/audio", binaryMessenger: messenger)
      self.audioChannel = aChannel
      aChannel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        if call.method == "playMuezzin",
           let args = call.arguments as? [String: Any],
           let muezzin = args["muezzin"] as? String {
          do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)

            let assetKey = registrar.lookupKey(forAsset: "assets/audio/adhan_\(muezzin).mp3")
            let mp3Url = Bundle.main.url(forResource: assetKey, withExtension: nil)
            let cafUrl = Bundle.main.url(forResource: "falah_\(muezzin)", withExtension: "caf")

            guard let url = mp3Url ?? cafUrl else {
              result("NOT_FOUND: \(assetKey)")
              return
            }

            self.audioPlayer?.stop()
            self.audioPlayer = try AVAudioPlayer(contentsOf: url)
            self.audioPlayer?.delegate = self
            self.audioPlayer?.volume = 1.0
            self.audioPlayer?.prepareToPlay()
            let started = self.audioPlayer?.play() ?? false
            result(started ? "OK" : "PLAY_FALSE")
          } catch {
            result("ERR: \(error.localizedDescription)")
          }
        } else if call.method == "stopMuezzin" {
          self.audioPlayer?.stop()
          try? AVAudioSession.sharedInstance().setActive(false)
          result("OK")
        } else if call.method == "scheduleNativeAdhan",
                  let args = call.arguments as? [String: Any],
                  let muezzin = args["muezzin"] as? String {
          let delay = (args["seconds"] as? Double) ?? 5.0
          let title = (args["title"] as? String) ?? "Falah"
          let body = (args["body"] as? String) ?? "Adhan"
          let id = (args["id"] as? String) ?? "falah_test_5s"
          self.audioPlayer?.stop()
          try? AVAudioSession.sharedInstance().setActive(false)
          ensureSoundsInstalled(registrar: registrar)
          let fm = FileManager.default
          let soundsDir = fm.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Sounds", isDirectory: true)
          let validMuezzin = fm.fileExists(atPath: soundsDir.appendingPathComponent("falah_\(muezzin).caf").path) ? muezzin : "aqsa"
          let cafName = "falah_\(validMuezzin).caf"
          let cafFileUrl = soundsDir.appendingPathComponent(cafName)
          guard fm.fileExists(atPath: cafFileUrl.path) else {
            result("MISSING_IN_LIB_SOUNDS: \(cafName)")
            return
          }
          var bgTask: UIBackgroundTaskIdentifier = .invalid
          bgTask = UIApplication.shared.beginBackgroundTask(withName: "FalahTestAdhan") {
            UIApplication.shared.endBackgroundTask(bgTask)
            bgTask = .invalid
          }
          let center = UNUserNotificationCenter.current()
          center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: cafName))
            if #available(iOS 15.0, *) {
              content.interruptionLevel = .timeSensitive
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1.0, delay), repeats: false)
            let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            center.removePendingNotificationRequests(withIdentifiers: [id])
            center.add(req) { err in
              DispatchQueue.main.asyncAfter(deadline: .now() + max(1.0, delay)) {
                if let url = Bundle.main.url(forResource: "falah_\(muezzin)", withExtension: "caf") {
                  let session = AVAudioSession.sharedInstance()
                  try? session.setCategory(.playback, mode: .default, options: [])
                  try? session.setActive(true)
                  self.audioPlayer?.stop()
                  self.audioPlayer = try? AVAudioPlayer(contentsOf: url)
                  self.audioPlayer?.volume = 1.0
                  self.audioPlayer?.play()
                }
                if bgTask != .invalid {
                  UIApplication.shared.endBackgroundTask(bgTask)
                  bgTask = .invalid
                }
              }
              DispatchQueue.main.async {
                if let err = err {
                  result("ADD_ERR: \(err.localizedDescription)")
                } else {
                  result("OK: \(cafName) (granted=\(granted))")
                }
              }
            }
          }
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

      let wChannel = FlutterMethodChannel(name: "com.falah/watch", binaryMessenger: messenger)
      wChannel.setMethodCallHandler { call, result in
        if call.method == "syncPrayers", let args = call.arguments as? [String: Any] {
          if WCSession.isSupported() && WCSession.default.activationState == .activated && WCSession.default.isPaired && WCSession.default.isWatchAppInstalled {
            try? WCSession.default.updateApplicationContext(args)
          }
          result(true)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    audioChannel?.invokeMethod("onAdhanFinished", arguments: nil)
  }

  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
  func sessionDidBecomeInactive(_ session: WCSession) {}
  func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
}
