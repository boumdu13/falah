import Foundation
#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif

final class QiblaHapticManager {
    static let shared = QiblaHapticManager()
    
    private var isAligned = false
    private var lastTickDegree: Int?
    
    #if os(iOS)
    private let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let tickGenerator = UIImpactFeedbackGenerator(style: .light)
    #endif
    
    private init() {}
    
    func prepare() {
        #if os(iOS)
        heavyGenerator.prepare()
        rigidGenerator.prepare()
        tickGenerator.prepare()
        #endif
    }
    
    func update(angleDifference: Double) {
        let absDiff = abs(angleDifference)
        let lockTolerance = 2.0
        let approachZone = 15.0
        
        let currentlyAligned = absDiff <= lockTolerance
        
        if currentlyAligned && !isAligned {
            triggerLockHaptic()
            lastTickDegree = nil
        } else if !currentlyAligned && absDiff <= approachZone {
            let currentStep = Int(absDiff / 3.0)
            if lastTickDegree != currentStep {
                triggerTickHaptic()
                lastTickDegree = currentStep
            }
        } else if absDiff > approachZone {
            lastTickDegree = nil
        }
        
        isAligned = currentlyAligned
    }
    
    private func triggerLockHaptic() {
        #if os(iOS)
        rigidGenerator.impactOccurred(intensity: 0.9)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            self?.heavyGenerator.impactOccurred(intensity: 1.0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) { [weak self] in
            self?.rigidGenerator.impactOccurred(intensity: 1.0)
        }
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            WKInterfaceDevice.current().play(.directionUp)
        }
        #endif
    }
    
    private func triggerTickHaptic() {
        #if os(iOS)
        tickGenerator.impactOccurred(intensity: 0.55)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }
}
