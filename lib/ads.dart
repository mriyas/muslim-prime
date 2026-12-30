import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_config.dart';
import 'l10n/generated/app_localizations.dart';

final ads = AdController();

class AdController extends ChangeNotifier {
  static const request = AdRequest(nonPersonalizedAds: true);
  static const _last = 'ads.lastFullScreen',
      _until = 'ads.quietUntil',
      _visits = 'ads.visits',
      _completed = 'ads.quizzes';
  late final SharedPreferences _prefs;
  final _consent = ConsentInformation.instance;
  bool _started = false, _ready = false, _busy = false, _launch = true;
  bool privacyRequired = false;
  bool get quiet =>
      _started && _hasPrefs && _read(_until).isAfter(DateTime.now());
  bool _hasPrefs = false;
  bool get allowed => _ready && !quiet;
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  int _epoch = 0;
  DateTime _read(String key) =>
      DateTime.fromMillisecondsSinceEpoch(_prefs.getInt(key) ?? 0);
  int _number(String key) => _prefs.getInt(key) ?? 0;
  bool _eligible(bool opening) =>
      allowed &&
      !_busy &&
      AdPolicy.canInterrupt(
        launches: _number(_visits),
        quizzes: _number(_completed),
        sinceFullScreen: DateTime.now().difference(_read(_last)),
        opening: opening,
      );

  void closeLaunchWindow() {
    if (!_launch) return;
    _launch = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }

  bool get displaySlots => allowed && !_launch && !_busy;

  Future<void> start() async {
    if (_started ||
        !AdPolicy.enabled ||
        !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    _started = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      _hasPrefs = true;
      await _prefs.setInt(_visits, _number(_visits) + 1);
      if (quiet) _scheduleReturn();
      _consent.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        _collect,
        (_) => _refresh(false),
      );
    } catch (e) {
      debugPrint('Ads unavailable: $e');
    }
  }

  Future<void> _collect() async {
    try {
      final status = await _consent.getConsentStatus();
      if (status != ConsentStatus.notRequired &&
          status != ConsentStatus.obtained) {
        closeLaunchWindow();
      }
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) closeLaunchWindow();
      });
      await _refresh(_launch);
    } catch (_) {
      await _refresh(false);
    }
  }

  Future<void> _refresh(bool opening) async {
    try {
      privacyRequired =
          await _consent.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (!await _consent.canRequestAds()) return;
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
      );
      await MobileAds.instance.initialize();
      _ready = true;
      if (opening && _launch && _eligible(true)) {
        await AppOpenAd.load(
          adUnitId: AdFormat.appOpen.id,
          request: request,
          adLoadCallback: AppOpenAdLoadCallback(
            onAdFailedToLoad: (_) {},
            onAdLoaded: (ad) {
              if (!_launch || !_eligible(true) || !_foreground) {
                ad.dispose();
                return;
              }
              closeLaunchWindow();
              ad.fullScreenContentCallback = _callbacks<AppOpenAd>();
              _show(ad, ad.show);
            },
          ),
        );
      }
    } catch (e) {
      debugPrint('Ad setup unavailable: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> privacy() async {
    if (_busy) return;
    _busy = true;
    _ready = false;
    _clear();
    notifyListeners();
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
    } catch (e) {
      debugPrint('Privacy form unavailable: $e');
    } finally {
      _busy = false;
      await _refresh(false);
    }
  }

  InterstitialAd? _quiz;
  RewardedAd? _reward;
  bool _loadingQuiz = false, _loadingReward = false;
  Timer? _quizExpiry, _rewardExpiry, _resume;
  bool get rewardReady => allowed && !_busy && _reward != null;

  void _clear() {
    _epoch++;
    _quizExpiry?.cancel();
    _rewardExpiry?.cancel();
    _quiz?.dispose();
    _reward?.dispose();
    _quiz = null;
    _reward = null;
  }

  void _scheduleReturn() {
    _resume?.cancel();
    _resume = Timer(_read(_until).difference(DateTime.now()), notifyListeners);
  }

  Future<void> prepareReward() async {
    if (!allowed || _loadingReward || _reward != null || _busy) return;
    final epoch = _epoch;
    _loadingReward = true;
    try {
      await RewardedAd.load(
        adUnitId: AdFormat.rewarded.id,
        request: request,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdFailedToLoad: (_) => _loadingReward = false,
          onAdLoaded: (ad) {
            _loadingReward = false;
            if (epoch != _epoch || !allowed) {
              ad.dispose();
              return;
            }
            _reward = ad;
            _rewardExpiry = Timer(AdPolicy.cacheLifetime, () {
              _reward?.dispose();
              _reward = null;
              notifyListeners();
            });
            notifyListeners();
          },
        ),
      );
    } catch (_) {
      _loadingReward = false;
    }
  }

  void watch() {
    if (!rewardReady || !_foreground) return;
    final ad = _reward!;
    _reward = null;
    _rewardExpiry?.cancel();
    ad.fullScreenContentCallback = _callbacks<RewardedAd>();
    _show(
      ad,
      () => ad.show(
        onUserEarnedReward: (_, _) {
          _prefs.setInt(
            _until,
            DateTime.now().add(AdPolicy.reward).millisecondsSinceEpoch,
          );
          _clear();
          _scheduleReturn();
          notifyListeners();
        },
      ),
    );
  }

  // Only count full rounds. Never delay navigation to wait for inventory.
  Future<void> completedQuiz() async {
    if (!allowed) return;
    await _prefs.setInt(_completed, _number(_completed) + 1);
    if (!_eligible(false) || _loadingQuiz || _quiz != null) return;
    final epoch = _epoch;
    _loadingQuiz = true;
    try {
      await InterstitialAd.load(
        adUnitId: AdFormat.interstitial.id,
        request: request,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdFailedToLoad: (_) => _loadingQuiz = false,
          onAdLoaded: (ad) {
            _loadingQuiz = false;
            if (epoch != _epoch || !_eligible(false)) {
              ad.dispose();
              return;
            }
            _quiz = ad;
            _quizExpiry = Timer(AdPolicy.cacheLifetime, () {
              _quiz?.dispose();
              _quiz = null;
            });
          },
        ),
      );
    } catch (_) {
      _loadingQuiz = false;
    }
  }

  void leaveResults() {
    final ad = _quiz;
    if (ad == null || !_eligible(false) || !_foreground) return;
    _quiz = null;
    _quizExpiry?.cancel();
    ad.fullScreenContentCallback = _callbacks<InterstitialAd>();
    _show(ad, ad.show);
  }

  FullScreenContentCallback<T> _callbacks<T extends AdWithoutView>() =>
      FullScreenContentCallback<T>(
        onAdShowedFullScreenContent: (ad) {
          _prefs.setInt(_last, DateTime.now().millisecondsSinceEpoch);
          if (ad is InterstitialAd) _prefs.setInt(_completed, 0);
        },
        onAdDismissedFullScreenContent: _finish,
        onAdFailedToShowFullScreenContent: (ad, _) => _finish(ad),
      );

  Future<void> _show(AdWithoutView ad, Future<void> Function() show) async {
    _busy = true;
    notifyListeners();
    try {
      await show();
    } catch (_) {
      _finish(ad);
    }
  }

  void _finish(AdWithoutView ad) {
    ad.dispose();
    _busy = false;
    notifyListeners();
  }
}

/// Quran routes opt out. Mixed pages manage ads per tab.
class WithoutAppBanner extends RouteSettings {
  const WithoutAppBanner();
}

/// Keep one banner across ordinary route changes. Popup routes must not
/// leave an interactive ad outside the modal barrier.
class BannerNavigation extends NavigatorObserver {
  final visible = ValueNotifier(false);
  bool _disposed = false;
  bool _dashboard = true;
  bool _root = true;
  bool _eligible = false;

  // Home, Prayers and Ask AI share a single route.
  void dashboardChanged(bool dashboard) {
    _dashboard = dashboard;
    _update();
  }

  void _update() {
    if (!_disposed) visible.value = _eligible && !(_root && _dashboard);
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    _root = topRoute.isFirst;
    _eligible = topRoute is PageRoute && topRoute.settings is! WithoutAppBanner;
    // Navigation may be updating during the build of the initial route.
    scheduleMicrotask(_update);
  }

  void dispose() {
    _disposed = true;
    visible.dispose();
  }
}

class AdSlot extends StatelessWidget {
  const AdSlot.native({super.key}) : native = true;
  const AdSlot.banner({super.key}) : native = false;
  final bool native;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!native && media.viewInsets.bottom > 0) {
      return const SizedBox.shrink();
    }
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    return ListenableBuilder(
      listenable: ads,
      builder: (_, _) {
        if (!ads.displaySlots || !visible) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (_, constraints) {
            final width =
                (constraints.maxWidth - (native ? 0 : media.padding.horizontal))
                    .floor();
            if (width < 320) {
              return const SizedBox.shrink();
            }
            return _AdView(
              key: ValueKey((
                width,
                media.orientation,
                native,
                media.size.height,
              )),
              width: width,
              native: native,
            );
          },
        );
      },
    );
  }
}

class _AdView extends StatefulWidget {
  const _AdView({
    required super.key,
    required this.width,
    required this.native,
  });
  final int width;
  final bool native;
  @override
  State<_AdView> createState() => _AdViewState();
}

class _AdViewState extends State<_AdView> {
  AdWithView? _ad;
  bool loaded = false;
  double height = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _loaded(Ad ad) {
    if (mounted && ad == _ad) setState(() => loaded = true);
  }

  void _failed(Ad ad, LoadAdError error) {
    if (ad != _ad) return;
    _ad = null;
    ad.dispose();
    if (mounted) setState(() => height = 0);
  }

  Future<void> _load() async {
    try {
      if (widget.native) {
        height = 110;
        _ad = NativeAd(
          adUnitId: AdFormat.native.id,
          request: AdController.request,
          nativeTemplateStyle: NativeTemplateStyle(
            templateType: TemplateType.small,
            mainBackgroundColor: Colors.white,
            callToActionTextStyle: NativeTemplateTextStyle(
              textColor: Colors.white,
              backgroundColor: const Color(0xff104e43),
            ),
          ),
          listener: NativeAdListener(
            onAdLoaded: _loaded,
            onAdFailedToLoad: _failed,
          ),
        );
      } else {
        final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
          widget.width,
        );
        if (!mounted ||
            size == null ||
            size.height <= 0 ||
            size.height > 0.25 * MediaQuery.sizeOf(context).height) {
          return;
        }
        height = size.height.toDouble();
        _ad = BannerAd(
          adUnitId: AdFormat.banner.id,
          size: size,
          request: AdController.request,
          listener: BannerAdListener(
            onAdLoaded: _loaded,
            onAdFailedToLoad: _failed,
          ),
        );
      }
      await _ad!.load();
    } catch (_) {
      _ad?.dispose();
      _ad = null;
      if (mounted) setState(() => height = 0);
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (height == 0 || (!widget.native && !loaded)) {
      return const SizedBox.shrink();
    }
    final view = SizedBox(
      width: widget.width.toDouble(),
      height: height,
      child: loaded && _ad != null ? AdWidget(ad: _ad!) : null,
    );
    if (widget.native) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: view,
      );
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(top: false, child: view),
    );
  }
}

class AdOptions extends StatefulWidget {
  const AdOptions({super.key});
  @override
  State<AdOptions> createState() => _AdOptionsState();
}

class _AdOptionsState extends State<AdOptions> {
  @override
  void initState() {
    super.initState();
    ads.addListener(_prepare);
    _prepare();
  }

  bool attempted = false;
  void _prepare() {
    if (!ads.allowed) attempted = false;
    if (attempted || !ads.displaySlots) return;
    attempted = true;
    ads.prepareReward();
  }

  @override
  void dispose() {
    ads.removeListener(_prepare);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: ads,
      builder: (_, _) => Column(
        children: [
          if (ads.rewardReady)
            TextButton.icon(
              onPressed: ads.watch,
              icon: const Icon(Icons.ondemand_video),
              label: Text(s.adsWatch),
            )
          else if (ads.quiet)
            Text(s.adsPaused),
          if (ads.privacyRequired)
            TextButton.icon(
              onPressed: ads.privacy,
              icon: const Icon(Icons.privacy_tip_outlined),
              label: Text(s.adsPrivacy),
            ),
        ],
      ),
    );
  }
}
