import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'quran_data.dart';

int khatamRead(SharedPreferences prefs) =>
    prefs.getInt('q.ayahs') ??
    pageStarts[(prefs.getInt('q.pages') ?? 0).clamp(0, pageStarts.length - 1)] -
        1;

Future<List> _timings(String name) async {
  final data = await rootBundle.load('assets/${name}_clips.gz');
  return jsonDecode(utf8.decode(gzip.decode(Uint8List.sublistView(data))))
      as List;
}

final alafasyClipTimes = _timings('alafasy');
final husaryClipTimes = _timings('husary');

const reciters = {
  'Mishary Alafasy': 'Alafasy_128kbps',
  'Mahmoud Al-Husary': 'Husary_128kbps',
};
int section(List<int> starts, int id) {
  int low = 0, high = starts.length - 1;
  while (low + 1 < high) {
    final mid = (low + high) ~/ 2;
    if (starts[mid] <= id) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low + 1;
}

int surah(int id) => section(surahStarts, id);
int ayah(int id) => id - surahStarts[surah(id) - 1] + 1;
int pageOf(int id) => section(pageStarts, id);
int juzOf(int id) => section(juzStarts, id);
String reference(int id) => '${surah(id)}:${ayah(id)}';
String mp3(int id) =>
    '${surah(id).toString().padLeft(3, "0")}${ayah(id).toString().padLeft(3, "0")}.mp3';
Uri recording(int voice, int id) => Uri.https(
  'everyayah.com',
  '/data/${reciters.values.elementAt(voice)}/${mp3(id)}',
);

Future<List<int>> downloadRecitation(
  http.Client client,
  int voice,
  int id,
) async {
  final r = await client
      .get(recording(voice, id))
      .timeout(const Duration(seconds: 45));
  final b = r.bodyBytes;
  if (r.statusCode != 200 ||
      b.length < 1024 ||
      !(b[0] == 255 && b[1] & 224 == 224 ||
          b[0] == 73 && b[1] == 68 && b[2] == 51)) {
    throw const FormatException('Invalid MP3');
  }
  return b;
}

class Recitations extends ChangeNotifier {
  Directory? root;
  final stored = <String>{};
  int? active;
  int? downloadingVoice;
  String? error;
  http.Client? _client;
  bool closed = false;
  Future<void> init() async {
    final base = await getApplicationSupportDirectory();
    root = Directory('${base.path}/recitations');
    for (var i = 0; i < reciters.length; i++) {
      final folder = directory(i);
      if (await folder.exists()) {
        await for (final f in folder.list()) {
          if (f.path.endsWith('.mp3')) stored.add(f.path);
        }
      }
    }
    if (!closed) notifyListeners();
  }

  Directory directory(int v) =>
      Directory('${root!.path}/${reciters.values.elementAt(v)}');
  String path(int v, int id) => '${directory(v).path}/${mp3(id)}';
  bool has(int v, int id) => root != null && stored.contains(path(v, id));
  Uri source(int v, int id) =>
      has(v, id) ? Uri.file(path(v, id)) : recording(v, id);
  int saved(int voice, int chapter) {
    var count = 0;
    for (var id = surahStarts[chapter - 1]; id < surahStarts[chapter]; id++) {
      if (has(voice, id)) count++;
    }
    return count;
  }

  void cancel() {
    _client?.close();
    _client = null;
  }

  Future<void> fetch(int voice, int chapter) async {
    if (active != null || root == null) return;
    final client = _client = http.Client();
    active = chapter;
    downloadingVoice = voice;
    error = null;
    notifyListeners();
    try {
      await directory(voice).create(recursive: true);
      for (
        var id = surahStarts[chapter - 1];
        id < surahStarts[chapter] && _client == client;
        id++
      ) {
        if (has(voice, id)) continue;
        final b = await downloadRecitation(client, voice, id);
        final name = path(voice, id);
        final temp = await File('$name.part').writeAsBytes(b, flush: true);
        await temp.rename(name);
        stored.add(name);
        if (!closed) notifyListeners();
      }
    } catch (_) {
      if (_client == client) error = 'download';
    } finally {
      client.close();
      _client = null;
      active = null;
      downloadingVoice = null;
      if (!closed) notifyListeners();
    }
  }

  Future<void> remove(int v, int s) async {
    if (active != null) return;
    for (var i = surahStarts[s - 1]; i < surahStarts[s]; i++) {
      if (!has(v, i)) continue;
      final name = path(v, i);
      await File(name).delete();
      stored.remove(name);
    }
    if (!closed) notifyListeners();
  }

  @override
  void dispose() {
    closed = true;
    cancel();
    super.dispose();
  }
}
