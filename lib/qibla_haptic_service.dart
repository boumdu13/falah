import 'package:flutter/services.dart';

class QiblaHapticService {
  static const _channel = MethodChannel('falah/haptics');
  static bool _isAligned = false;
  static int? _lastTickStep;

  static Future<void> update(double angleDifference) async {
    final absDiff = angleDifference.abs();
    const lockTolerance = 2.0;
    const approachZone = 15.0;
    final currentlyAligned = absDiff <= lockTolerance;

    if (currentlyAligned && !_isAligned) {
      await _channel.invokeMethod('qiblaLock');
      _lastTickStep = null;
    } else if (!currentlyAligned && absDiff <= approachZone) {
      final step = (absDiff / 3.0).floor();
      if (_lastTickStep != step) {
        await _channel.invokeMethod('qiblaTick');
        _lastTickStep = step;
      }
    } else if (absDiff > approachZone) {
      _lastTickStep = null;
    }
    _isAligned = currentlyAligned;
  }

  static Future<void> tasbihTap() async {
    await _channel.invokeMethod('tasbihTap');
  }

  static Future<void> tasbihMilestone() async {
    await _channel.invokeMethod('tasbihMilestone');
  }
}
