import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _hash =
    'dea4a43ea8dac2b5642d05520610eb8d112551c2051f0f2d6f9816bc3be0fa77';
const _url =
    'https://huggingface.co/Sojo-JustHuman/ebabil-tecvid-onnx/resolve/af50a6e3bf27ea460afbd9c093862876593ffc60';
const _bytes = 390038270;
Future<bool> _valid(File f) async =>
    await f.exists() &&
    await f.length() == _bytes &&
    (await sha256.bind(f.openRead()).first).toString() == _hash;

Future<File?> phoneModel({
  http.Client? download,
  void Function(double)? progress,
}) async {
  final dir = await getApplicationSupportDirectory();
  final model = File('${dir.path}/$_hash');
  if (await _valid(model)) return model;
  final external = await getExternalStorageDirectory();
  if (external != null) {
    final staged = File('${external.path}/$_hash');
    if (await _valid(staged)) return staged;
  }
  if (download == null) return null;
  final temp = File('${model.path}.partial');
  var length = await temp.exists() ? await temp.length() : 0;
  const chunk = 33554432;
  if (length >= _bytes) {
    length = 0;
  }
  length -= length % chunk;
  if (await temp.exists()) {
    await temp.truncateTo(length);
  }
  for (int i = length ~/ chunk; i < 12; i++) {
    final name = 'tecvid.part${i.toString().padLeft(2, '0')}';
    final response = await download
        .send(http.Request('GET', Uri.parse('$_url/$name')))
        .timeout(const Duration(seconds: 40));
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final expected = i == 11 ? _bytes : (i + 1) * chunk;
    final sink = temp.openWrite(mode: FileMode.append);
    try {
      await for (final data in response.stream.timeout(
        const Duration(seconds: 45),
      )) {
        length += data.length;
        if (length > expected) throw const FormatException();
        sink.add(data);
        progress?.call(length / _bytes);
      }
    } finally {
      await sink.close();
    }
    if (length != expected) throw const FormatException();
  }
  if (!await _valid(temp)) throw const FormatException();
  return temp.rename(model.path);
}

extension on File {
  Future<void> truncateTo(int bytes) async {
    final f = await open(mode: FileMode.append);
    try {
      await f.truncate(bytes);
    } finally {
      await f.close();
    }
  }
}
