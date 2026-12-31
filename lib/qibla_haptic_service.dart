import 'dart:io';
import 'package:flutter/services.dart';

class QiblaHapticService {
  static const MethodChannel _channel = MethodChannel('falah/haptics');
  static bool _isAligned = false;
  static int? _lastTickStep;
  static double? _smoothedAngle;

  static double smoothAngle(double rawAngle) {
    double norm = ((rawAngle % 360) + 360) % 360;
    if (norm > 180) norm -= 360;

    if (_smoothedAngle == null) {
      _smoothedAngle = norm;
      return norm;
    }
    double diff = norm - _smoothedAngle!;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;

    final alpha = Platform.isAndroid ? 0.28 : 0.45;
    _smoothedAngle = _smoothedAngle! + alpha * diff;
    if (_smoothedAngle! > 180) _smoothedAngle = _smoothedAngle! - 360;
    if (_smoothedAngle! < -180) _smoothedAngle = _smoothedAngle! + 360;
    return _smoothedAngle!;
  }

  static Future<void> update(double angleDifference) async {
    final absDiff = angleDifference.abs();
    final lockIn = Platform.isAndroid ? 4.5 : 3.0;
    final lockOut = Platform.isAndroid ? 6.0 : 4.2;
    const approachZone = 18.0;

    final currentlyAligned = _isAligned ? (absDiff <= lockOut) : (absDiff <= lockIn);

    if (currentlyAligned && !_isAligned) {
      if (Platform.isAndroid) {
        try {
          await _channel.invokeMethod('qiblaLock');
        } catch (_) {
          await HapticFeedback.vibrate();
        }
      } else {
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.vibrate();
      }
      _lastTickStep = null;
    } else if (!currentlyAligned && absDiff <= approachZone) {
      final step = (absDiff / 3.5).floor();
      if (_lastTickStep != step) {
        if (Platform.isAndroid) {
          try {
            await _channel.invokeMethod('qiblaTick');
          } catch (_) {
            await HapticFeedback.mediumImpact();
          }
        } else {
          await HapticFeedback.selectionClick();
        }
        _lastTickStep = step;
      }
    } else if (absDiff > approachZone) {
      _lastTickStep = null;
    }
    _isAligned = currentlyAligned;
  }

  static bool get isCurrentlyAligned => _isAligned;

  static Future<void> tasbihTap() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('tasbihTap');
        return;
      } catch (_) {}
    }
    await HapticFeedback.mediumImpact();
  }

  static Future<void> tasbihMilestone() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('tasbihMilestone');
        return;
      } catch (_) {}
    }
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.vibrate();
  }
}
