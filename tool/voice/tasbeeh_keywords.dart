// Run with Dart, passing the folder of synthetic PCM reference clips and
// an output filename. See tasbeeh_keywords.md for the reference format.
import 'dart:io';
import 'dart:typed_data';

import 'package:muslim_prime/tasbeeh_audio.dart';
import 'package:muslim_prime/tasbeeh_keywords.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected a reference directory and output filename');
  }
  final packed = BytesBuilder();
  for (final word in ['sub', 'ham', 'tak']) {
    for (var form = 0; form < 2; form++) {
      for (var speed = 0; speed < 4; speed++) {
        final file = File('${args.first}/key-$word$form-$speed.pcm');
        final audio = TasbeehAudio();
        final clips = audio.add(file.readAsBytesSync(), long: false).toList();
        final tail = audio.finish(long: false);
        if (tail != null) clips.add(tail);
        // Also include a cycle from the middle of a continuous recitation.
        final clip = speed == 3 ? clips[1] : clips.first;
        final features = TasbeehKeywords.features(clip);
        if (features == null) throw FormatException('Unusable clip $file');
        for (final value in features) {
          packed.addByte((value * 127).round().clamp(-127, 127) & 255);
        }
      }
    }
  }
  final bytes = packed.takeBytes();
  TasbeehKeywords.fromBytes(ByteData.sublistView(bytes));
  File(args.last).writeAsBytesSync(bytes);
}
