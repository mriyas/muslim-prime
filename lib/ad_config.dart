import 'dart:io';

import 'package:flutter/foundation.dart';

enum AdFormat {
  banner('9214589741', '2435281174', '2479891191', '5569088964'),
  interstitial('1033173712', '4411468910', '1901306693', '1785544599'),
  rewarded('5224354917', '1712485313', '8576873171', '6690598946'),
  native('2247696110', '3986624511', '9855606309', '2771323204'),
  appOpen('9257395921', '5575463023', '3290197957', '9562651783');

  const AdFormat(
    this.androidDemo,
    this.iosDemo,
    this.androidLive,
    this.iosLive,
  );
  final String androidDemo, iosDemo, androidLive, iosLive;

  String unit({required bool ios, required bool test}) => test
      ? 'ca-app-pub-3940256099942544/${ios ? iosDemo : androidDemo}'
      : 'ca-app-pub-1796311180989613/${ios ? iosLive : androidLive}';

  String get id => unit(ios: Platform.isIOS, test: AdPolicy.test);
}

abstract final class AdPolicy {
  static const test = !kReleaseMode || bool.fromEnvironment('TEST_ADS');
  static const enabled = bool.fromEnvironment(
    'ADS_ENABLED',
    defaultValue: true,
  );
  static const appOpen = bool.fromEnvironment(
    'APP_OPEN_ADS',
    defaultValue: true,
  );
  static const reward = Duration(hours: 1);
  static const cacheLifetime = Duration(minutes: 50);

  static bool canInterrupt({
    required int launches,
    required int quizzes,
    required Duration sinceFullScreen,
    required bool opening,
  }) =>
      launches >= (opening ? 4 : 2) &&
      (opening ? appOpen : quizzes >= 3) &&
      sinceFullScreen >=
          (opening ? const Duration(hours: 24) : const Duration(minutes: 20));
}
