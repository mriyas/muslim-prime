import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/generated/app_localizations.dart';

/// Only these slots exist in the bundled study data and voice pipeline.
enum ContentLanguage { en, ml, ar }

enum AppLanguage {
  english('en', 'English', ContentLanguage.en),
  malayalam('ml', 'മലയാളം', ContentLanguage.ml),
  arabic('ar', 'العربية', ContentLanguage.ar),
  urdu('ur', 'اردو'),
  tamil('ta', 'தமிழ்'),
  hindi('hi', 'हिन्दी'),
  telugu('te', 'తెలుగు'),
  indonesian('id', 'Bahasa Indonesia');

  const AppLanguage(this.code, this.label, [this.content]);
  final String code, label;
  final ContentLanguage? content;
  bool get available => this == english || this == malayalam;
  String get inProgress =>
      this == malayalam ? 'തയ്യാറാക്കുന്നു' : 'In progress';
  int get contentIndex => (content ?? ContentLanguage.en).index;
  Locale get locale => Locale(code);
  AppLocalizations get strings =>
      _catalogs.putIfAbsent(this, () => lookupAppLocalizations(locale));
  static final _catalogs = <AppLanguage, AppLocalizations>{};

  static const preference = 'app.locale';
  static AppLanguage forContent(Object? slot) =>
      values
          .where((l) => l.content != null && l.content!.index == slot)
          .firstOrNull ??
      english;

  static AppLanguage restore(SharedPreferences prefs) {
    final code = prefs.get(preference);
    if (code != null) {
      return values.where((l) => l.code == code).firstOrNull ?? english;
    }
    return forContent(prefs.get('lang'));
  }
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker(this.language, this.onChanged, {super.key, this.style});
  final AppLanguage language;
  final ValueChanged<AppLanguage>? onChanged;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => DropdownButtonHideUnderline(
    child: DropdownButton<int>(
      value: language.index,
      style: style,
      menuWidth: 225,
      selectedItemBuilder: (_) => [
        for (final item in AppLanguage.values)
          Center(
            child: Text(
              item == AppLanguage.indonesian ? 'Indonesia' : item.label,
            ),
          ),
      ],
      items: [
        for (final item in AppLanguage.values)
          DropdownMenuItem(
            value: item.index,
            enabled: item.available,
            child: Text(
              item.available
                  ? item.label
                  : '${item.label} · ${language.inProgress}',
              style: TextStyle(
                fontSize: 14,
                color: item.available ? null : Theme.of(context).disabledColor,
              ),
            ),
          ),
      ],
      onChanged: onChanged == null
          ? null
          : (v) => onChanged!(AppLanguage.values[v!]),
    ),
  );
}
