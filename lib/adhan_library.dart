import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'app_language.dart';
import 'l10n/generated/app_localizations.dart';

enum AdhanFilter { all, downloaded, builtIn }

enum AdhanError { network, space, invalid, storage, preview }

String _normalize(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[ً-ٰٟـ]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r"[\s’'.,،\-]+"), ' ')
    .trim();

String adhanTime(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

class AdhanRecording {
  static const defaultId = 23;
  static const asset = 'assets/ahmed_al_haddad.mp3';

  final int id, seconds;
  final String name, arabic, country, place, aliases;
  final Uri url;
  final int? number;

  AdhanRecording._(Map<String, dynamic> json, this.number)
    : id = json['id'],
      name = json['name'],
      arabic = json['arabic'],
      country = json['country'],
      place = json['place'],
      aliases = json['aliases'] ?? '',
      seconds = json['seconds'],
      url = Uri.parse(json['url']);

  bool get builtIn => id == defaultId;
  String get flag =>
      String.fromCharCodes(country.codeUnits.map((n) => n + 127397));
  String get duration => seconds > 0 ? adhanTime(seconds) : '–:––';
  String title(AppLocalizations strings) {
    final label = name.isEmpty ? strings.adhanUnknown : name;
    return number == null ? label : '$label · #$number';
  }

  late final _index = _normalize(
    '$name $arabic $place $aliases '
    '${AppLanguage.english.strings.adhanCountry(country)} '
    '${AppLanguage.arabic.strings.adhanCountry(country)} $duration ${number == null ? '' : '#$number'}',
  );

  static List<AdhanRecording> parse(String data) {
    final rows = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
    final totals = <String, int>{}, seen = <String, int>{};
    for (final row in rows) {
      totals.update(row['name'], (n) => n + 1, ifAbsent: () => 1);
    }
    return rows.map((row) {
      final name = row['name'] as String;
      return AdhanRecording._(
        row,
        totals[name]! > 1
            ? seen.update(name, (n) => n + 1, ifAbsent: () => 1)
            : null,
      );
    }).toList();
  }
}

class _Transfer {
  final abort = Completer<void>();
  double? progress;
  void cancel() {
    if (!abort.isCompleted) abort.complete();
  }
}

class AdhanLibrary extends ChangeNotifier {
  AdhanLibrary({http.Client Function()? client})
    : _client = client ?? http.Client.new;
  static const _bridge = MethodChannel('prime/daily');
  static const _timeout = Duration(seconds: 25);
  static const _limit = 32 * 1024 * 1024;
  static final _file = RegExp(r'^(\d+)-(\d+)-[a-f0-9]{64}\.mp3$');
  final http.Client Function() _client;
  final _saved = <int, ({String name, int bytes})>{};
  final _transfers = <int, _Transfer>{};
  final _failed = <int>{};
  late Directory _directory;
  late List<AdhanRecording> catalog;
  late AdhanRecording selected;
  bool busy = false;
  bool _disposed = false;

  int get bytes => _saved.values.fold(0, (sum, file) => sum + file.bytes);
  bool get canClean => _saved.keys.any((id) => id != selected.id);
  bool available(AdhanRecording item) =>
      item.builtIn || _saved.containsKey(item.id);
  bool downloading(AdhanRecording item) => _transfers.containsKey(item.id);
  double? progress(AdhanRecording item) => _transfers[item.id]?.progress;
  bool failed(AdhanRecording item) => _failed.contains(item.id);
  void cancel(AdhanRecording item) => _transfers[item.id]?.cancel();
  File _path(String name) => File('${_directory.path}/$name');

  static Future<List<AdhanRecording>> _catalog() async => AdhanRecording.parse(
    await rootBundle.loadString('assets/adhan-catalog.json'),
  );

  static Future<Map<String, String?>> _settings() async =>
      (await _bridge.invokeMapMethod<String, String?>('adhanLibrary'))!;

  // Android verifies the current file. Showing its name doesn't require
  // scanning downloads or cleaning up unfinished transfers.
  static Future<AdhanRecording> currentRecording() async {
    final settings = await _settings();
    final match = _file.firstMatch(settings['selected'] ?? '');
    final id = match == null ? AdhanRecording.defaultId : int.parse(match[1]!);
    final items = await _catalog();
    return items.firstWhere(
      (item) => item.id == id,
      orElse: () => items.firstWhere((item) => item.builtIn),
    );
  }

  Future<void> load() async {
    _saved.clear();
    catalog = await _catalog();
    final settings = await _settings();
    _directory = Directory(settings['directory']!);
    selected = catalog.firstWhere((r) => r.builtIn);
    if (!await _directory.exists()) return;
    await for (final file in _directory.list(followLinks: false)) {
      if (file is! File) continue;
      final name = file.uri.pathSegments.last;
      final match = _file.firstMatch(name);
      if (match == null) {
        if (RegExp(r'^\d+\.part$').hasMatch(name)) await file.delete();
        continue;
      }
      final id = int.parse(match[1]!);
      final item = catalog.where((r) => r.id == id && !r.builtIn).firstOrNull;
      if (item == null) continue;
      final size = await file.length();
      if (name == settings['damaged'] || size != int.parse(match[2]!)) {
        await file.delete();
        _failed.add(id);
        continue;
      }
      _saved[id] = (name: name, bytes: size);
      if (name == settings['selected']) selected = item;
    }
  }

  Map<String, List<AdhanRecording>> groups(
    AppLocalizations strings,
    String query,
    AdhanFilter filter,
  ) {
    final words = _normalize(query).split(' ');
    final result = <String, List<AdhanRecording>>{};
    for (final item in catalog) {
      if (filter == AdhanFilter.downloaded && !_saved.containsKey(item.id) ||
          filter == AdhanFilter.builtIn && !item.builtIn) {
        continue;
      }
      if (words.first.isNotEmpty) {
        final text =
            '${item._index} ${_normalize(strings.adhanCountry(item.country))} '
            '${item.name.isEmpty ? _normalize(strings.adhanUnknown) : ''}';
        if (!words.every(text.contains)) continue;
      }
      (result[item.country] ??= []).add(item);
    }
    final keys = result.keys.toList()
      ..sort((a, b) {
        if (a.isEmpty || b.isEmpty) return b.length.compareTo(a.length);
        return strings.adhanCountry(a).compareTo(strings.adhanCountry(b));
      });
    return {for (final code in keys) code: result[code]!};
  }

  Future<void> download(AdhanRecording item) async {
    if (available(item) || downloading(item)) return;
    final transfer = _Transfer();
    _transfers[item.id] = transfer;
    _failed.remove(item.id);
    _changed();
    final temp = _path('${item.id}.part');
    final client = _client();
    try {
      await _directory.create(recursive: true);
      final request = http.AbortableRequest(
        'GET',
        item.url,
        abortTrigger: transfer.abort.future,
      );
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode != 200) throw AdhanError.network;
      final length = response.contentLength;
      if (length != null && (length < 8192 || length > _limit)) {
        throw AdhanError.invalid;
      }
      var count = 0;
      final output = await temp.open(mode: FileMode.write);
      try {
        await for (final chunk in response.stream.timeout(_timeout)) {
          if (transfer.abort.isCompleted) return;
          count += chunk.length;
          if (count > _limit || length != null && count > length) {
            throw AdhanError.invalid;
          }
          await output.writeFrom(chunk);
          if (length != null &&
              count / length >= (transfer.progress ?? 0) + .01) {
            transfer.progress = count / length;
            _changed();
          }
        }
        await output.flush();
      } finally {
        await output.close();
      }
      if (transfer.abort.isCompleted) return;
      if (count < 8192 || (length != null && count != length)) {
        throw AdhanError.invalid;
      }
      final digest = await _bridge.invokeMethod<String>('inspectAdhan', {
        'id': item.id,
        'seconds': item.seconds,
      });
      if (transfer.abort.isCompleted) return;
      if (digest == null) throw AdhanError.invalid;
      // Only this rename publishes the file. A crash leaves at most a .part.
      final name = '${item.id}-$count-$digest.mp3';
      await temp.rename(_path(name).path);
      _saved[item.id] = (name: name, bytes: count);
    } catch (error) {
      if (!transfer.abort.isCompleted) {
        _failed.add(item.id);
        throw switch (error) {
          AdhanError e => e,
          FileSystemException e when e.osError?.errorCode == 28 =>
            AdhanError.space,
          FileSystemException() || PlatformException() => AdhanError.storage,
          _ => AdhanError.network,
        };
      }
    } finally {
      client.close();
      try {
        if (await temp.exists()) await temp.delete();
      } on FileSystemException {
        /* Retried at the next library open. */
      }
      _transfers.remove(item.id);
      _changed();
    }
  }

  Future<String?> previewPath(AdhanRecording item) async {
    final file = _saved[item.id];
    if (file == null) return null;
    if (await _bridge.invokeMethod<bool>('verifyAdhan', file.name) == true) {
      return _path(file.name).path;
    }
    await _invalidate(item);
    throw AdhanError.invalid;
  }

  Future<void> _invalidate(AdhanRecording item) async {
    if (item == selected) {
      await _bridge.invokeMethod<bool>('selectAdhan');
      selected = catalog.firstWhere((r) => r.builtIn);
    }
    _failed.add(item.id);
    final file = _saved.remove(item.id);
    _changed();
    if (file != null && await _path(file.name).exists()) {
      await _path(file.name).delete();
    }
  }

  Future<void> select(AdhanRecording item) async {
    if (busy || item == selected || !available(item)) return;
    busy = true;
    _changed();
    try {
      if (await _bridge.invokeMethod<bool>(
            'selectAdhan',
            _saved[item.id]?.name,
          ) !=
          true) {
        await _invalidate(item);
        throw AdhanError.invalid;
      }
      selected = item;
    } finally {
      busy = false;
      _changed();
    }
  }

  Future<void> removeUnused([AdhanRecording? only]) async {
    if (busy) return;
    busy = true;
    _changed();
    try {
      for (final id in _saved.keys.toList()) {
        if (selected.id == id || only != null && only.id != id) continue;
        final file = _path(_saved[id]!.name);
        if (await file.exists()) await file.delete();
        _saved.remove(id);
      }
    } finally {
      busy = false;
      _changed();
    }
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final transfer in _transfers.values) {
      transfer.cancel();
    }
    super.dispose();
  }
}
