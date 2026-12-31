import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:muslim_prime/tasbeeh_phrases.dart';

/// Pack synthetic speech into quantized features using the mobile frontend.
void main(List<String> args) {
  final dir = Directory(args.first);
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.pcm'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final model = BytesBuilder();
  for (final file in files) {
    final name = file.uri.pathSegments.last.split('-').first;
    final pcm = Int16List.sublistView(file.readAsBytesSync());
    final padded = Int16List(pcm.length + 8000)..setAll(4000, pcm);
    final features = PhraseFeatures();
    final rms = <double>[];
    final frames = <Int8List>[];
    for (int i = 0; i + 400 <= padded.length; i += 400) {
      final frame = Int16List.sublistView(padded, i, i + 400);
      rms.add(math.sqrt(frame.fold<double>(0, (sum, x) => sum + x * x) / 400));
      if (features.add(frame)) {
        frames.add(
          Int8List.fromList(
            features.vector.map((x) => (x * 127).round()).toList(),
          ),
        );
      }
    }
    final threshold = rms.reduce(math.max) * .042;
    final start = rms.indexWhere((x) => x > threshold) - 4;
    final end = rms.lastIndexWhere((x) => x > threshold) - 3;
    final length = end - start;
    if (length < 15 || length > 640) throw FormatException(file.path);
    model.add([name.length, ...name.codeUnits, length & 255, length >> 8]);
    for (final frame in frames.getRange(start, end)) {
      model.add(frame.buffer.asUint8List());
    }
  }
  File(args.last).writeAsBytesSync(model.takeBytes());
}
