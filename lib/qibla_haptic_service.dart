import 'package:flutter/services.dart';

class QiblaHapticService {
  static bool _isAligned = false;
  static int? _lastTickStep;

  static Future<void> update(double angleDifference) async {
    final absDiff = angleDifference.abs();
    const lockTolerance = 2.5;
    const approachZone = 15.0;
    final currentlyAligned = absDiff <= lockTolerance;

    if (currentlyAligned && !_isAligned) {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 90));
      await HapticFeedback.vibrate();
      _lastTickStep = null;
    } else if (!currentlyAligned && absDiff <= approachZone) {
      final step = (absDiff / 3.0).floor();
      if (_lastTickStep != step) {
        await HapticFeedback.selectionClick();
        _lastTickStep = step;
      }
    } else if (absDiff > approachZone) {
      _lastTickStep = null;
    }
    _isAligned = currentlyAligned;
  }

  static Future<void> tasbihTap() async {
    await HapticFeedback.mediumImpact();
  }

  static Future<void> tasbihMilestone() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.vibrate();
  }
}
