import Flutter
import UIKit
import CoreLocation
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, AVAudioPlayerDelegate {
  var audioPlayer: AVAudioPlayer?
  var audioChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    let geoChannel = FlutterMethodChannel(
      name: "com.falah/geocoder",
      binaryMessenger: messenger
    )
    geoChannel.setMethodCallHandler { call, result in
      guard call.method == "reverseGeocode",
            let args = call.arguments as? [String: Any],
            let lat = args["lat"] as? Double,
            let lon = args["lon"] as? Double else {
        result(FlutterMethodNotImplemented)
        return
      }
      let lang = args["lang"] as? String ?? "ar"
      let location = CLLocation(latitude: lat, longitude: lon)
      CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Locale(identifier: lang)) { placemarks, _ in
        if let p = placemarks?.first {
          let parts = [p.locality ?? p.subAdministrativeArea, p.country].compactMap { $0 }
          result(parts.joined(separator: ", "))
        } else {
          result(nil)
        }
      }
    }

    let channel = FlutterMethodChannel(
      name: "com.falah/audio",
      binaryMessenger: messenger
    )
    self.audioChannel = channel

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      if call.method == "playAdhan",
         let args = call.arguments as? [String: Any],
         let assetName = args["asset"] as? String {
        self.audioPlayer?.stop()
        let key = FlutterDartProject.lookupKey(forAsset: assetName)
        let path = Bundle.main.path(forResource: key, ofType: nil)
          ?? Bundle.main.path(forResource: (assetName as NSString).lastPathComponent, ofType: nil)

        guard let validPath = path else {
          result(FlutterError(code: "NOT_FOUND", message: "Fichier introuvable: \(assetName)", details: nil))
          return
        }

        do {
          let session = AVAudioSession.sharedInstance()
          try session.setCategory(.playback, mode: .default, options: [])
          try session.setActive(true)
          let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: validPath))
          player.delegate = self
          player.volume = 1.0
          player.prepareToPlay()
          let started = player.play()
          self.audioPlayer = player
          result(started)
        } catch {
          result(FlutterError(code: "AUDIO_ERR", message: error.localizedDescription, details: nil))
        }
      } else if call.method == "stopAdhan" {
        self.audioPlayer?.stop()
        result(true)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    audioChannel?.invokeMethod("onAdhanFinished", arguments: nil)
  }
}
