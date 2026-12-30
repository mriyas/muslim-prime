part of 'daily.dart';

class _AlarmGuide extends StatefulWidget {
  const _AlarmGuide(this.home);
  final _DailyState home;

  @override
  State<_AlarmGuide> createState() => _AlarmGuideState();
}

class _AlarmGuideState extends State<_AlarmGuide> {
  _DailyState get home => widget.home;
  AppLocalizations get s => home.strings;
  late final AppLifecycleListener lifecycle;
  Map<String, dynamic>? status;
  bool unavailable = false, testing = false;
  Timer? testTimeout, nextAlert;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
    refresh();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    nextAlert?.cancel();
    testTimeout?.cancel();
    if (testing) action('stopTestAdhan');
    super.dispose();
  }

  Future<void> refresh() async {
    if (!mounted) return;
    Map<String, dynamic>? result;
    try {
      result = await bridge.invokeMapMethod<String, dynamic>('alarmStatus');
    } on PlatformException {
      // Keep the manual instructions available if Android cannot report status.
    } on MissingPluginException {
      // The Android bridge is unavailable.
    }
    if (!mounted) return;
    nextAlert?.cancel();
    final at = result?['nextAt'] as int?;
    if (at != null) {
      final delay = DateTime.fromMillisecondsSinceEpoch(at)
          .difference(DateTime.now());
      if (!delay.isNegative) {
        nextAlert = Timer(delay + const Duration(seconds: 1), refresh);
      }
    }
    setState(() {
      unavailable = result == null;
      status = result;
    });
  }

  Future<bool> action(String method, [String? argument]) async {
    try {
      if (await bridge.invokeMethod<bool>(method, argument) == true) {
        return true;
      }
    } on PlatformException {
      // Show the same message for a failed or unavailable native action.
    } on MissingPluginException {
      // See above.
    }
    if (mounted) home.message(s.androidRemindersUnavailable);
    return false;
  }

  Future<void> toggleTest() async {
    testTimeout?.cancel();
    if (testing) {
      setState(() => testing = false);
      await action('stopTestAdhan');
      return;
    }
    setState(() => testing = true);
    final started = await action('testAdhan', s.alarmTestTitle);
    if (!mounted || !testing) return;
    if (started) {
      testTimeout = Timer(const Duration(seconds: 8), () {
        setState(() => testing = false);
      });
    } else {
      setState(() => testing = false);
      await refresh();
    }
  }

  static const bodyStyle = TextStyle(height: 1.45);
  static const space = SizedBox(height: 10);

  Widget step(
    int number,
    String title,
    String description, [
    List<Widget> children = const [],
  ]) {
    final intro = number == 1;
    final content = Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: intro ? gold : pine,
                  foregroundColor: intro ? pine : Colors.white,
                  child: Text(
                    '$number',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: titleStyle.copyWith(
                      fontSize: 17,
                      color: intro ? Colors.white : context.colors.onSurface,
                    ),
                  ),
                ),
                if (intro) const Icon(Icons.alarm_rounded, color: gold),
              ],
            ),
          ),
          space,
          Text(
            description,
            style: intro ? bodyStyle.copyWith(color: Colors.white) : bodyStyle,
          ),
          ...children,
        ],
      ),
    );
    return home.panel(intro ? PatternBanner(child: content) : content);
  }

  // A live illustration of the system option. Only Android can change it.
  Widget permission(String label, String method, bool? enabled) {
    final color = enabled == true
        ? context.colors.primary
        : context.colors.brass;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: context.colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => action(method),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Muslim Prime',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: Text(label, style: bodyStyle)),
                    if (enabled != null) ...[
                      const SizedBox(width: 10),
                      Column(
                        children: [
                          Icon(
                            enabled
                                ? Icons.toggle_on
                                : Icons.toggle_off_outlined,
                            size: 40,
                            color: color,
                          ),
                          Text(
                            enabled ? s.ramadanOn : s.ramadanOff,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                space,
                Row(
                  children: [
                    Icon(
                      Icons.open_in_new,
                      size: 18,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.alarmOpen,
                        style: TextStyle(
                          color: context.colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget bells() {
    final times = home.prayerTimes;
    return step(4, s.alarmBells, s.alarmBellsHelp, [
      gap,
      Wrap(
        spacing: 18,
        runSpacing: 8,
        children: [
          for (final on in [false, true])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  on ? Icons.notifications_active : Icons.notifications_none,
                  color: context.colors.primary,
                ),
                const SizedBox(width: 6),
                Text(on ? s.ramadanOn : s.ramadanOff, style: bodyStyle),
              ],
            ),
        ],
      ),
      space,
      if (times == null)
        OutlinedButton.icon(
          icon: const Icon(Icons.location_on_outlined),
          label: Text(
            home.point == null ? s.setLocation : s.dailyTimesUnavailableHere,
          ),
          onPressed: () async {
            await home.configure();
            await refresh();
          },
        )
      else
        for (final i in obligations)
          Row(
            children: [
              Expanded(child: Text(s.prayerLabels[i], style: bodyStyle)),
              _prayerTime(
                context,
                times[i],
                style: titleStyle.copyWith(fontSize: 16),
              ),
              home.prayerBell(context, i, changed: refresh),
            ],
          ),
      const Divider(),
      home.adhanSoundTile(context, changed: refresh),
      space,
      Text(s.alarmSoundHelp, style: bodyStyle),
    ]);
  }

  Widget check(String label, bool enabled) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(
          enabled ? Icons.check_circle_outline : Icons.error_outline,
          size: 20,
          color: enabled ? context.colors.primary : context.colors.brass,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label · ${enabled ? s.ramadanOn : s.ramadanOff}',
            style: bodyStyle,
          ),
        ),
      ],
    ),
  );

  Widget verification() {
    final at = status?['nextAt'] as int?;
    final canTest =
        status?['notifications'] == true &&
        status?['silentChannel'] != true &&
        home.sound;
    return step(5, s.alarmVerify, s.alarmTestHelp, [
      if (status != null) ...[
        gap,
        check(s.alarmExact, status!['exact'] == true),
        check(s.alarmNotifications, status!['notifications'] == true),
        check(s.adhanSound, home.sound),
        if (status!['silentChannel'] == true)
          Text(s.alarmChannel, style: TextStyle(color: context.colors.brass)),
        const Divider(),
        if (at == null)
          Text(
            s.alarmMissing,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          )
        else
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.event_available, color: context.colors.primary),
            title: Text(s.alarmUpcoming),
            subtitle: Text(
              '${status!['nextTitle']}\n${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(at))}',
              style: titleStyle.copyWith(fontSize: 16),
            ),
          ),
      ],
      if (unavailable) Text(s.androidRemindersUnavailable),
      space,
      FilledButton.icon(
        onPressed: testing || canTest ? toggleTest : null,
        icon: Icon(testing ? Icons.stop_rounded : Icons.volume_up_outlined),
        label: Text(testing ? s.stopAudio : s.alarmTest),
      ),
      TextButton.icon(
        onPressed: refresh,
        icon: const Icon(Icons.refresh),
        label: Text(s.alarmCheck),
      ),
      space,
      Text(
        s.alarmTrouble,
        style: bodyStyle.copyWith(color: context.colors.onSurfaceVariant),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final older = status?['needsExactAccess'] == false;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          step(1, s.alarmWhy, s.alarmExplain),
          gap,
          step(2, s.alarmExact, older ? s.alarmOlder : s.alarmExactPath, [
            if (!older)
              permission(
                s.alarmExactAction,
                'exact',
                status?['exact'] as bool?,
              ),
            if (unavailable) Text(s.androidRemindersUnavailable),
          ]),
          gap,
          step(3, s.alarmNotifications, s.alarmNotifyPath, [
            permission(
              s.alarmNotifyAction,
              'notificationSettings',
              status?['notifications'] as bool?,
            ),
            if (status?['silentChannel'] == true) ...[
              space,
              Text(
                s.alarmChannel,
                style: TextStyle(color: context.colors.brass),
              ),
            ],
          ]),
          gap,
          bells(),
          gap,
          verification(),
        ],
      ),
    );
  }
}
