import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter state to the native Android Homescreen AppWidget.
/// Also checks if the user tapped "+1 Ei" directly on the homescreen widget
/// while the app was closed and returns the pending delta to persist into SQLite.
class WidgetSyncService {
  WidgetSyncService._();
  static final WidgetSyncService instance = WidgetSyncService._();

  static const MethodChannel _channel = MethodChannel(
    'com.vapomarkt.chickenmanager/widget',
  );

  Future<void> updateWidget({
    required int eggsToday,
    required int activeFlock,
    required int dueTasks,
    required bool withdrawalActive,
    required String dateIso,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('updateWidget', {
        'eggsToday': eggsToday,
        'activeFlock': activeFlock,
        'dueTasks': dueTasks,
        'withdrawalActive': withdrawalActive,
        'dateIso': dateIso,
      });
    } catch (e) {
      debugPrint('WidgetSync update skipped: $e');
    }
  }

  /// Consumes any "+1 Ei" increments tapped on the Android homescreen widget
  /// while Flutter was not active.
  Future<int> consumePendingWidgetEggs(String todayIso) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return 0;
    try {
      final result = await _channel.invokeMethod<int>(
        'consumePendingEggs',
        {'dateIso': todayIso},
      );
      return result ?? 0;
    } catch (e) {
      debugPrint('WidgetSync consume skipped: $e');
      return 0;
    }
  }
}
