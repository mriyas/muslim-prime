import 'dart:math' as math;
import 'dart:typed_data';

// A StandardMessageCodec byte payload can start at an odd envelope offset.
Float32List featuresFromChannel(Uint8List bytes) {
  final aligned = Uint8List.fromList(bytes);
  return recitationFeatures(Int16List.sublistView(aligned));
}

// SeamlessM4T frontend. Signed 16 kHz PCM, 25 ms frames every 10 ms,
// 512-point FFT, 80 Kaldi mel bins, sample variance normalization and stride 2.
Float32List recitationFeatures(Int16List pcm) {
  final features = melFrames(pcm, hop: 160);
  return Float32List.sublistView(features, 0, features.length ~/ 160 * 160);
}

/// 80 log-mel values per frame. Streaming consumers normalize over the
/// complete candidate phrase, not over individual microphone buffers.
Float32List melFrames(
  Int16List pcm, {
  required int hop,
  bool normalize = true,
}) {
  final frames = 1 + (pcm.length - 400) ~/ hop;
  if (frames < (normalize ? 4 : 1)) {
    throw const FormatException('Short recording');
  }
  final window = List.generate(
    400,
    (i) => math.pow(.5 - .5 * math.cos(2 * math.pi * i / 399), .85).toDouble(),
  );
  final rev = List.generate(512, (i) {
    int k = 0;
    for (int n = 0; n < 9; n++) {
      k = (k << 1) | (i & 1);
      i >>= 1;
    }
    return k;
  });
  final cw = List.generate(256, (i) => math.cos(math.pi * i / 256));
  final sw = List.generate(256, (i) => -math.sin(math.pi * i / 256));
  double mel(double hz) => math.log(1 + hz / 700);
  final scale = List.generate(
    256,
    (i) => (mel(31.25 * i) - mel(20)) * 81 / (mel(8000) - mel(20)),
  );
  final re = Float64List(512), im = Float64List(512);
  final sum = Float64List(80),
      square = Float64List(80),
      bands = Float64List(80);
  final data = Float32List(frames * 80);
  for (int f = 0; f < frames; f++) {
    final base = f * hop;
    double mean = 0;
    for (int i = 0; i < 400; i++) {
      mean += pcm[base + i];
    }
    mean /= 400;
    im.fillRange(0, 512, 0);
    re.fillRange(0, 512, 0);
    double prev = pcm[base] - mean;
    for (int i = 0; i < 400; i++) {
      final x = pcm[base + i] - mean;
      re[rev[i]] = (x - .97 * prev) * window[i];
      prev = x;
    }
    for (int half = 1; half < 512; half *= 2) {
      for (int block = 0; block < 512; block += half * 2) {
        for (int j = 0; j < half; j++) {
          final a = block + j, b = a + half, k = j * 256 ~/ half;
          final x = cw[k] * re[b] - sw[k] * im[b],
              y = sw[k] * re[b] + cw[k] * im[b];
          re[b] = re[a] - x;
          im[b] = im[a] - y;
          re[a] += x;
          im[a] += y;
        }
      }
    }
    bands.fillRange(0, 80, 0);
    for (int i = 1; i < 256; i++) {
      final power = re[i] * re[i] + im[i] * im[i], bin = scale[i].floor();
      final fraction = scale[i] - bin;
      if (bin > 0) bands[bin - 1] += power * (1 - fraction);
      if (bin < 80) bands[bin] += power * fraction;
    }
    for (int j = 0; j < 80; j++) {
      final x = math.log(math.max(bands[j], 1.192092955078125e-7));
      sum[j] += x;
      square[j] += x * x;
      data[f * 80 + j] = x;
    }
  }
  if (!normalize) return data;
  for (int j = 0; j < 80; j++) {
    final mean = sum[j] / frames;
    final sd = math.sqrt(
      math.max(0, (square[j] - sum[j] * mean) / (frames - 1)) + 1e-7,
    );
    for (int f = 0; f < frames; f++) {
      data[f * 80 + j] = (data[f * 80 + j] - mean) / sd;
    }
  }
  return data;
}
