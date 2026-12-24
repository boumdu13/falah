import Flutter
import UIKit
import AVFoundation
import CoreLocation
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, AVAudioPlayerDelegate {
  private var audioPlayer: AVAudioPlayer?
  private var channelsRegistered = false
  private var audioChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    GeneratedPluginRegistrant.register(with: self)
    registerChannelsIfNeeded()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    registerChannelsIfNeeded()
  }

  private func registerChannelsIfNeeded() {
    guard !channelsRegistered else { return }
    guard let controller = window?.rootViewController as? FlutterViewController else { return }
    channelsRegistered = true

    let geoChannel = FlutterMethodChannel(name: "com.falah/geocoder", binaryMessenger: controller.binaryMessenger)
    geoChannel.setMethodCallHandler { call, result in
      if call.method == "reverseGeocode",
         let args = call.arguments as? [String: Any],
         let lat = args["lat"] as? Double,
         let lon = args["lon"] as? Double {
        let lang = (args["lang"] as? String) ?? "fr"
        let loc = CLLocation(latitude: lat, longitude: lon)
        CLGeocoder().reverseGeocodeLocation(loc, preferredLocale: Locale(identifier: lang)) { placemarks, _ in
          result(placemarks?.first?.locality ?? placemarks?.first?.administrativeArea ?? "")
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let aChannel = FlutterMethodChannel(name: "com.falah/audio", binaryMessenger: controller.binaryMessenger)
    self.audioChannel = aChannel
    aChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      if call.method == "playMuezzin",
         let args = call.arguments as? [String: Any],
         let muezzin = args["muezzin"] as? String {
        do {
          try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
          try AVAudioSession.sharedInstance().setActive(true)
          let mp3Path = Bundle.main.bundlePath + "/Frameworks/App.framework/flutter_assets/assets/audio/adhan_\(muezzin).mp3"
          let url = FileManager.default.fileExists(atPath: mp3Path)
            ? URL(fileURLWithPath: mp3Path)
            : Bundle.main.url(forResource: "falah_\(muezzin)", withExtension: "caf")
          guard let url = url else {
            result("NOT_FOUND: falah_\(muezzin).caf")
            return
          }
          self.audioPlayer?.stop()
          self.audioPlayer = try AVAudioPlayer(contentsOf: url)
          self.audioPlayer?.delegate = self
          self.audioPlayer?.volume = 1.0
          self.audioPlayer?.prepareToPlay()
          self.audioPlayer?.play()
          result("OK")
        } catch {
          result("ERR: \(error.localizedDescription)")
        }
      } else if call.method == "stopMuezzin" {
        self.audioPlayer?.stop()
        result("OK")
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    audioChannel?.invokeMethod("onAdhanFinished", arguments: nil)
  }
}
