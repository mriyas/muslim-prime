import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'app_theme.dart';
import 'ornament.dart';
import 'prayer_location.dart';

class Introduction extends StatefulWidget {
  const Introduction({
    super.key,
    required this.prefs,
    required this.language,
    required this.onLanguage,
    required this.onDone,
    this.locate = currentPrayerLocation,
    this.geocoder = const PrayerGeocoder(),
  });
  static const completionKey = 'intro.complete.v2';
  final PrayerGeocoder geocoder;
  final SharedPreferences prefs;
  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguage;
  final VoidCallback onDone;
  final Future<Coordinates> Function() locate;

  @override
  State<Introduction> createState() => _IntroductionState();
}

class _IntroductionState extends State<Introduction> {
  bool location = false, busy = false, failed = false;

  Coordinates? selected;
  String? name;
  late bool showName = widget.geocoder.available;
  bool saveFailed = false;

  Future<void> preview({bool retry = false}) async {
    setState(() {
      busy = true;
      failed = saveFailed = false;
    });
    try {
      final point = retry ? selected! : await widget.locate();
      if (!mounted) return;
      final label = showName
          ? await widget.geocoder.lookup(point, widget.language.contentIndex)
          : null;
      if (!mounted) return;
      setState(() {
        selected = point;
        name = label;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish({bool skip = false}) async {
    setState(() {
      busy = true;
      failed = saveFailed = false;
    });
    final prefs = widget.prefs;
    try {
      if (!skip) {
        final point = selected!;
        await prefs.remove('prayerPlace');
        await prefs.setDouble('lat', point.latitude);
        await prefs.setDouble('lon', point.longitude);
        await prefs.setBool('showPlaceName', showName);
        if (name != null) {
          await prefs.setStringList('prayerPlace', [
            widget.language.code,
            name!,
          ]);
        }
      }
      await prefs.setString(AppLanguage.preference, widget.language.code);
      await prefs.setBool(Introduction.completionKey, true);
      if (mounted) widget.onDone();
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          saveFailed = true;
        });
      }
    }
  }

  Widget locationDetails(AppLanguage lang) {
    final strings = lang.strings;
    final ml = lang == AppLanguage.malayalam;
    final point = selected;
    if (busy && !saveFailed) return Text(strings.findingPlace);
    if (point == null) {
      return Column(
        children: [
          Text(
            ml
                ? 'നമസ്കാര സമയങ്ങൾ കണക്കാക്കാൻ നിങ്ങളുടെ സ്ഥാനം ഒരിക്കൽ കണ്ടെത്തും. സ്ഥലം പരിശോധിച്ച് സേവ് ചെയ്യാം.'
                : 'We check your location once to calculate local prayer times. Review your location before saving it.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(height: 1.5, color: context.colors.onSurface),
          ),
          if (widget.geocoder.available)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.showPlaceName),
              subtitle: Text(
                widget.geocoder.usesGoogleMaps
                    ? strings.googlePlaceNotice
                    : strings.devicePlaceNotice,
              ),
              value: showName,
              onChanged: (value) => setState(() => showName = value),
            ),
        ],
      );
    }
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Card(
            elevation: 0,
            color: context.colors.surfaceContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  if (name != null) ...[
                    Text(
                      name!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.geocoder.usesGoogleMaps)
                      const Text('Google Maps'),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    '${point.latitude.toStringAsFixed(4)}°, ${point.longitude.toStringAsFixed(4)}°',
                    textDirection: TextDirection.ltr,
                  ),
                  if (showName && name == null)
                    TextButton(
                      onPressed: () => preview(retry: true),
                      child: Text(strings.retryPlaceLookup),
                    ),
                ],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => preview(),
            icon: const Icon(Icons.my_location),
            label: Text(ml ? 'വീണ്ടും കണ്ടെത്തുക' : 'Detect again'),
          ),
        ],
      ),
    );
  }

  void previous() => setState(() {
    selected = null;
    name = null;
    saveFailed = false;
    location = false;
    failed = false;
  });

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final ml = lang == AppLanguage.malayalam;
    final theme = Theme.of(context).textTheme;
    return PopScope(
      canPop: !location,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) previous();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (location)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: busy ? null : previous,
                                tooltip: MaterialLocalizations.of(context)
                                    .backButtonTooltip,
                                icon: const Icon(Icons.arrow_back),
                              ),
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final active in [!location, location])
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: active ? 32 : 12,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? context.colors.primary
                                        : const Color(0xffccd9d2),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          key: ValueKey(location),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            children: [
                              if (location)
                                CustomPaint(
                                  painter: const Rosette(Color(0xffc8ac70)),
                                  child: const SizedBox.square(
                                    dimension: 158,
                                    child: Center(
                                      child: CircleAvatar(
                                        radius: 46,
                                        backgroundColor: pine,
                                        child: Icon(
                                          Icons.location_on_outlined,
                                          color: Colors.white,
                                          size: 46,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.asset(
                                    'assets/prime_launcher.png',
                                    width: 64,
                                    height: 64,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              const SizedBox(height: 22),
                              Text(
                                location
                                    ? lang.strings.prayerTimes
                                    : ml
                                    ? 'ഭാഷ തിരഞ്ഞെടുക്കുക'
                                    : 'Choose your language',
                                textAlign: TextAlign.center,
                                style: theme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: context.colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (!location) ...[
                                for (final item in AppLanguage.values.where(
                                  (l) => l.available,
                                ))
                                  Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    clipBehavior: Clip.antiAlias,
                                    elevation: 0,
                                    color: item == lang
                                        ? context.colors.primaryContainer
                                        : context.colors.surfaceContainer,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: BorderSide(
                                        color: item == lang
                                            ? context.colors.primary
                                            : context.colors.outlineVariant,
                                      ),
                                    ),
                                    child: ListTile(
                                      selected: item == lang,
                                      title: Text(
                                        item.label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      trailing: Icon(
                                        item == lang
                                            ? Icons.check_circle
                                            : Icons.circle_outlined,
                                        color: item == lang
                                            ? context.colors.primary
                                            : context.colors.outline,
                                      ),
                                      onTap: () => widget.onLanguage(item),
                                    ),
                                  ),
                                const SizedBox(height: 14),
                                Text(
                                  lang.inProgress,
                                  style: theme.labelLarge?.copyWith(
                                    color: context.colors.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 16,
                                  runSpacing: 8,
                                  children: [
                                    for (final item in AppLanguage.values.where(
                                      (l) => !l.available,
                                    ))
                                      Text(
                                        item.label,
                                        style: TextStyle(
                                          color:
                                              context.colors.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ] else ...[
                                locationDetails(lang),
                                if (failed || saveFailed)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        saveFailed
                                            ? (ml
                                                  ? 'സേവ് ചെയ്യാനായില്ല. വീണ്ടും ശ്രമിക്കുക.'
                                                  : 'Couldn’t save. Try again.')
                                            : ml
                                            ? 'ലൊക്കേഷൻ സേവനവും അനുമതിയും പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.'
                                            : 'Check location services and permissions, then try again.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      onPressed: busy
                          ? null
                          : location
                          ? selected == null
                                ? () => preview()
                                : () => finish()
                          : () => setState(() => location = true),
                      child: busy
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              location
                                  ? selected != null
                                        ? lang.strings.save
                                        : (ml
                                              ? 'എന്റെ സ്ഥാനം ഉപയോഗിക്കുക'
                                              : lang.strings.useLocation)
                                  : lang.strings.coachNext,
                            ),
                    ),
                    if (location)
                      TextButton(
                        onPressed: busy ? null : () => finish(skip: true),
                        child: Text(ml ? 'പിന്നീട്' : 'Maybe later'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
