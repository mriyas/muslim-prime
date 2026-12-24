import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'model.dart';

const speech = MethodChannel('prime/voice');
const codes = ['en', 'ml', 'ar'];
Future<String> loadSpeech(
  void Function(double) progress, {
  http.Client? client,
}) async {
  final connection = client ?? http.Client();
  try {
    return (await ensureFile(
      await getApplicationSupportDirectory(),
      'ggml-tiny-q5_1.bin',
      progress,
      connection,
      origin: const String.fromEnvironment(
        'VOICE_BASE',
        defaultValue:
            'https://huggingface.co/ggerganov/whisper.cpp/resolve/main',
      ),
      expected: (
        32152673,
        '818710568da3ca15689e31a743197b520007872ff9576237bda97bd1b469c3d7',
      ),
    )).path;
  } finally {
    connection.close();
  }
}
