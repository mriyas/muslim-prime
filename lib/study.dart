import 'dart:math';

String normalize(String s) => s
    .toLowerCase()
    .replaceAll(RegExp("['’]"), '')
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();
List<double> pool(List<dynamic> values, int count) {
  if (values.length != count * 384) {
    throw const FormatException('Unexpected model output');
  }
  final v = List.filled(384, 0.0);
  for (var i = 0; i < values.length; i++) {
    v[i % 384] += (values[i] as num).toDouble();
  }
  final length = sqrt(v.fold<double>(0, (s, x) => s + x * x));
  if (!length.isFinite || length == 0) {
    throw const FormatException('Invalid embedding');
  }
  return v.map((x) => x / length).toList();
}
