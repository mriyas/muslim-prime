// Run only on a disposable Android emulator with alarms and notifications
// allowed. This fixture replaces the native schedule and closes its activity.
// flutter build apk --debug -t tool/qa/locked_adhan.dart --dart-define=ALARM_QA=true
// Before the printed time, close the background process with adb shell am kill
// app.muslimprime.study, lock the screen and check adb logcat -s AdhanPlayback.
// Post a competing notification with adb shell cmd notification post other Test.
// Expect a single playback through completion and no remaining foreground service.
import 'dart:convert';

import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:muslim_prime/prayers.dart';

Future<void> main() async {
  if (!kDebugMode || !const bool.fromEnvironment('ALARM_QA')) {
    throw StateError(
      'Use a disposable emulator and explicitly enable ALARM_QA.',
    );
  }
  WidgetsFlutterBinding.ensureInitialized();
  const bridge = MethodChannel('prime/daily');
  final status = await bridge.invokeMapMethod<String, dynamic>('alarmStatus');
  if (status?['exact'] != true ||
      status?['notifications'] != true ||
      status?['silentChannel'] == true) {
    throw StateError('Check exact alarms, notifications and sound. $status');
  }

  // Exercise a real calculated prayer and the production receiver. Choose a
  // test longitude that gives us time to close the app before the next prayer.
  final now = DateTime.now();
  final target = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute + (now.second < 40 ? 2 : 3),
  );
  for (var j = 0; j < 1440; j++) {
    final schedule = Schedule(
      Coordinates(23.5, 180 - j / 4),
      methods.keys.first,
      false,
    );
    final index = schedule.times(target).indexWhere(target.isAtSameMomentAs);
    if (!obligations.contains(index)) continue;
    final events = schedule.events(now, 0, 1 << index, 0);
    await bridge.invokeMethod<bool>('sync', {
      'events': jsonEncode(events),
      'sound': true,
      'openPrime': 'Open Muslim Prime',
      'adhanLabel': 'Adhan',
      'stopLabel': 'Stop audio',
      'remindersLabel': 'Prayer reminders',
    });
    final result = await bridge.invokeMapMethod<String, dynamic>('alarmStatus');
    if (result?['nextAt'] != target.millisecondsSinceEpoch) {
      throw StateError('Unexpected scheduled time: $result');
    }
    debugPrint('LOCKEDQA $result');
    await SystemNavigator.pop();
    return;
  }
  throw StateError('Could not find test coordinates for $target');
}
