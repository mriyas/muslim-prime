import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'study.dart';

const base = String.fromEnvironment(
  'MODEL_BASE',
  defaultValue: 'https://huggingface.co/Xenova/all-MiniLM-L6-v2/resolve/751bff37182d3f1213fa05d7196b954e230abad9',
);
const files = {
  'vocab.txt': (
    231508,
    '07eced375cec144d27c900241f3e339478dec958f92fddbc551f295c992038a3',
  ),
  'onnx/model_quantized.onnx': (
    22972370,
    'afdb6f1a0e45b715d0bb9b11772f032c399babd23bfc31fed1c170afc848bdb1',
  ),
};

Future<File> ensureFile(
  Directory dir,
  String name,
  void Function(double) progress,
  http.Client client, {
  bool cacheOnly = false,
  String origin = base,
  (int, String)? expected,
}) async {
  final (size, digest) = expected ?? files[name]!;
  final file = File('${dir.path}/$digest');
  Future<bool> valid(File f) async =>
      await f.exists() &&
      await f.length() == size &&
      (await sha256.bind(f.openRead()).first).toString() == digest;
  if (await valid(file)) return file;
  if (cacheOnly) throw const FormatException('Invalid model cache');
  final uri = Uri.parse('$origin/$name');
  if (uri.scheme != 'https') throw const FormatException();
  final response = await client
      .send(http.Request('GET', uri))
      .timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw HttpException('Download failed ${response.statusCode}');
  }
  final temp = File('${file.path}.part');
  try {
    final sink = temp.openWrite();
    var count = 0;
    try {
      await for (final data in response.stream.timeout(
        const Duration(seconds: 40),
      )) {
        count += data.length;
        if (count > size) throw const FormatException();
        sink.add(data);
        if (count % 4194304 < data.length) await sink.flush();
        if (!name.endsWith('txt')) progress(count / size);
      }
    } finally {
      await sink.close();
    }
    if (!await valid(temp)) throw const FormatException('Checksum mismatch');
    return await temp.rename(file.path);
  } finally {
    if (await temp.exists()) await temp.delete();
  }
}

class Encoder {
  final OrtSession session;
  final Map<String, int> vocab;
  Encoder(this.session, this.vocab);
  static Future<Encoder> load(
    void Function(double) progress, {
    http.Client? client,
  }) async {
    final dir = await getApplicationSupportDirectory();
    final httpClient = client ?? http.Client();
    try {
      final words = await (await ensureFile(
        dir,
        files.keys.first,
        progress,
        httpClient,
      )).readAsLines();
      final model = await ensureFile(
        dir,
        files.keys.last,
        progress,
        httpClient,
      );
      return Encoder(await OnnxRuntime().createSession(model.path), {
        for (var i = 0; i < words.length; i++) words[i]: i,
      });
    } finally {
      httpClient.close();
    }
  }

  List<int> tokens(String sentence) {
    final ids = [101];
    for (final word in sentence.split(' ')) {
      final pieces = <int>[];
      var start = 0;
      while (start < word.length) {
        var end = word.length;
        int? id;
        while (end > start) {
          id = vocab[(start == 0 ? '' : '##') + word.substring(start, end)];
          if (id != null) break;
          end--;
        }
        if (id == null) {
          pieces
            ..clear()
            ..add(100);
          break;
        }
        pieces.add(id);
        start = end;
      }
      ids.addAll(pieces);
    }
    return [...ids, 102];
  }

  Future<List<double>> embed(String sentence) async {
    final ids = tokens(sentence);
    final n = ids.length;
    final inputs = <String, OrtValue>{};
    var outputs = <String, OrtValue>{};
    try {
      for (final entry in {
        'input_ids': ids,
        'attention_mask': List.filled(n, 1),
        'token_type_ids': List.filled(n, 0),
      }.entries) {
        inputs[entry.key] = await OrtValue.fromList(
          Int64List.fromList(entry.value),
          [1, n],
        );
      }
      outputs = await session.run(inputs);
      return pool(await outputs['last_hidden_state']!.asFlattenedList(), n);
    } finally {
      for (final tensor in [...inputs.values, ...outputs.values]) {
        await tensor.dispose();
      }
    }
  }
}
