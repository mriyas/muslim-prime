import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'corpus.dart';
import 'model.dart';
import 'prompt.dart';
import 'voice.dart';

const qaBytes = 1107409472;
const qaHash =
    'b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897';
const qaOrigin = String.fromEnvironment(
  'QA_BASE',
  defaultValue: 'https://huggingface.co/unsloth/Qwen3-1.7B-GGUF/resolve/d7f544eead698dbd1f15126ef60b45a1e1933222',
);
Future<String?> prepareQA(
  void Function(double) progress, {
  bool download = false,
}) async {
  final dir = await getApplicationSupportDirectory();
  // An optional preloaded model stays in app-specific storage. Never open
  // native weights unless their length and SHA-256 match the pinned copy.
  if (Platform.isAndroid && !download) {
    final external = await getExternalStorageDirectory();
    if (external != null && await File('${external.path}/$qaHash').exists()) {
      final client = http.Client();
      try {
        return (await ensureFile(
          external,
          'Qwen3-1.7B-Q4_K_M.gguf',
          progress,
          client,
          expected: (qaBytes, qaHash),
          cacheOnly: true,
        )).path;
      } on FormatException {
        // Ignore an interrupted staging copy and check the internal cache.
      } finally {
        client.close();
      }
    }
  }
  final file = File('${dir.path}/$qaHash');
  if (!download && (!await file.exists() || await file.length() != qaBytes)) {
    return null;
  }
  final client = http.Client();
  try {
    return (await ensureFile(
      dir,
      'Qwen3-1.7B-Q4_K_M.gguf',
      progress,
      client,
      origin: qaOrigin,
      expected: (qaBytes, qaHash),
      cacheOnly: !download,
    )).path;
  } finally {
    client.close();
  }
}

String _clip(String text, int limit) {
  final chars = text.runes.take(limit + 1).toList();
  return chars.length <= limit
      ? text
      : '${String.fromCharCodes(chars.take(limit))}…';
}

List<String> evidenceFor(List<Passage> hits, int lang) {
  final limit = lang == 1 ? 300 : 590;
  return [
    for (final p in hits.take(4))
      _clip(p.text(lang).isEmpty ? p.text(2) : p.text(lang), limit),
  ];
}

Future<Grounded?> generate(
  String path,
  String question,
  List<Passage> hits,
  int lang,
) async {
  if (hits.isEmpty ||
      question.length > 300 ||
      blocked.hasMatch(normalized(question))) {
    return null;
  }
  final evidence = evidenceFor(hits, lang);
  final raw = await speech.invokeMethod<String>('generate', {
    'path': path,
    'prompt': makePrompt(question, evidence, lang),
  });
  return checkedAnswer(raw, evidence, lang);
}
