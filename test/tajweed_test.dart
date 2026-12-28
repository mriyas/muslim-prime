import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/fbank.dart';
import 'package:muslim_prime/tajweed.dart';

void main() {
  final data = jsonDecode(
    utf8.decode(gzip.decode(File('assets/hafs.gz').readAsBytesSync())),
  );
  final rows = data[1] as List;
  List<Phone> phones(String s) =>
      s.split('').map((c) => Phone(c, .99)).toList();
  final first = rows.first.first as List;
  final line = first.first as String;
  test('Hafs chunks cover each ayah with valid phoneme boundaries', () {
    expect(rows.length, 6236);
    for (final parts in rows) {
      for (final section in parts) {
        final String ref = section[0];
        final ends = (section[1] as List).cast<int>();
        if (ends.isEmpty ||
            ends.length > 8 ||
            ends.last != ref.length ||
            ends.first <= 0) {
          fail('bad boundary');
        }
        for (int i = 1; i < ends.length; i++) {
          if (ends[i] <= ends[i - 1]) fail('word order');
        }
        for (final r in section[2]) {
          if (r[1] > ref.length || r[0] < 0 || r[1] <= r[0]) {
            fail('rule offsets');
          }
        }
      }
    }
  });
  test('Live tracking resists silence, repeated audio and weak phones', () {
    final cursor = LiveCursor(first);
    final ends = (first[1] as List).cast<int>();
    expect(cursor.follow([], sliding: false), 0);
    expect(
      cursor.follow(phones(line.substring(0, ends[1])), sliding: false),
      1,
    );
    expect(
      cursor.follow(phones(line.substring(0, ends[0])), sliding: false),
      1,
    );
    expect(
      cursor.follow(
        phones(line).map((p) => Phone(p.sound, .2)).toList(),
        sliding: true,
      ),
      1,
    );
    expect(
      cursor.follow(phones(line.substring(ends[0], ends[2])), sliding: true),
      2,
    );
    expect(cursor.follow(phones(line.substring(ends[1])), sliding: true), 3);
  });
  final flow = jsonDecode(
    utf8.decode(gzip.decode(File('assets/hafs_flow.gz').readAsBytesSync())),
  ) as List;
  test('Connected targets cover every word and never force a phrase break', () {
    expect(flow.length, 6236);
    for (int i = 0; i < flow.length; i++) {
      final ends = (flow[i][1] as List).cast<int>();
      expect(ends.length, (rows[i] as List).expand((p) => p[1] as List).length);
      expect(ends.last, flow[i][0].length);
      for (int w = 1; w < ends.length; w++) {
        if (ends[w] <= ends[w - 1]) fail('Bad word at ${i + 1}');
      }
    }
  });
  test(
    'Rolling windows follow multiple ayahs through word eight without stopping',
    () {
      for (final first in [1, 8, 288, 289, 6232]) {
        final cursor = RecitationFlow(flow, (first, 0));
        final text = flow.skip(first - 1).take(5).map((row) => row[0]).join();
        for (int end = 4; end < text.length; end += 4) {
          final slice = text.substring(end > 24 ? end - 24 : 0, end);
          cursor.accept(phones(slice), sliding: end > 24);
          expect(
            cursor.mistake,
            false,
            reason: '$first $end ${cursor.current}',
          );
          cursor.accept([], sliding: true);
        }
        cursor.accept(phones(text.substring(text.length - 24)), sliding: true);
        expect(cursor.current, (
          first + 4,
          (flow[first + 3][1] as List).length - 1,
        ));
        expect(cursor.finished, first == 6232);
      }
    },
  );
  test('Two strong mismatches stop at the wrong word, one unstable result does not', () {
    final cursor = RecitationFlow(flow, (1, 0));
    final bounds = flow[0][1] as List;
    final wrong = line.replaceRange(bounds[0], bounds[1], 'ببببب');
    cursor.accept(phones(wrong), sliding: false);
    expect(cursor.mistake, false);
    cursor.accept(phones(line), sliding: false);
    expect(cursor.current, (1, 3));
    expect(cursor.mistake, false);
    final retry = RecitationFlow(flow, (1, 0), stopOnMistake: true);
    retry.accept(phones(wrong.substring(0, wrong.length - 2)), sliding: false);
    retry.accept(phones(wrong), sliding: false);
    expect(retry.mistake, true);
    expect(retry.current, (1, 1));
  });
  test(
    'A sustained word retains matched sounds across overlapping windows',
    () {
      final cursor = RecitationFlow(
        [
          [
            'abcdefghij',
            [10],
          ],
        ],
        (1, 0),
      );
      cursor.accept(phones('abcdefg'), sliding: false);
      cursor.accept(phones('efghij'), sliding: true);
      expect(cursor.scores[(1, 0)], 100);
      expect(cursor.finished, true);
    },
  );
  test(
    'Unrecognized audio holds the last reliable word without adding mistakes',
    () {
      final cursor = RecitationFlow(flow, (1, 0));
      final noise = phones('XXXXXXXXXXXX');
      for (int i = 0; i < 4; i++) {
        cursor.accept(noise, sliding: false);
      }
      expect(cursor.current, (1, 0));
      expect(cursor.scores, isEmpty);
      final end = flow[0][1][1] as int;
      cursor.accept(phones(line.substring(0, end)), sliding: false);
      final before = Map.of(cursor.scores);
      expect(cursor.current, (1, 1));
      for (int i = 0; i < 4; i++) {
        cursor.accept(noise, sliding: true);
      }
      expect(cursor.current, (1, 1));
      expect(cursor.scores, before);
      cursor.accept(phones(line), sliding: true);
      expect(cursor.current, (1, 3));
    },
  );
  test('Listening colors the mismatch and follows the next ayah', () {
    final cursor = RecitationFlow(flow, (1, 0));
    final bounds = flow[0][1] as List;
    final wrong = line.replaceRange(bounds[0], bounds[1], 'ببببب');
    cursor.accept(phones(wrong), sliding: false);
    expect(cursor.mistake, false);
    expect(cursor.scores[(1, 1)], lessThan(20));
    expect(cursor.current, (1, 3));
    cursor.accept(phones(wrong + flow[1][0]), sliding: false);
    expect(cursor.current.$1, 2);
    expect(cursor.mistake, false);
  });
  test(
    'Visible words recover across skipped ayahs, stale audio and a restart',
    () {
      final cursor = RecitationFlow(flow, (1, 0));
      List<FlowPoint> visible() => [
        for (int i = 1; i <= 7; i++)
          for (int w = 0; w < flow[i - 1][1].length; w++) (i, w),
      ];
      cursor.accept(phones(flow[0][0]), sliding: false, visibleWords: visible);
      final phrase = flow[4][0] as String;
      cursor.accept(
        phones('XXXXXXXX${phrase.substring(0, 16)}'),
        sliding: true,
        visibleWords: visible,
      );
      expect(cursor.current, (5, 1));
      expect(cursor.scores[(5, 1)], 100);
      expect(cursor.scores.containsKey((2, 0)), false);
      cursor.accept(phones(phrase), sliding: true, visibleWords: visible);
      expect(cursor.current, (5, 3));
      cursor.accept(phones(flow[1][0]), sliding: true, visibleWords: visible);
      expect(cursor.current, (2, 3));
      expect(cursor.scores[(5, 1)], 100);
    },
  );
  test('Visible long ayah can re-anchor beyond the normal window with a noisy phone', () {
    final cursor = RecitationFlow(flow, (289, 0));
    final ends = flow[288][1] as List;
    final phrase = (flow[288][0] as String).substring(ends[43], ends[46]);
    cursor.accept(
      phones(phrase.replaceRange(4, 5, 'X')),
      sliding: false,
      visibleWords: () => [for (int w = 39; w < 51; w++) (289, w)],
    );
    expect(cursor.current, (289, 46));
    expect(cursor.scores.keys.every((p) => p.$2 >= 44), true);
  });
  test(
    'Repeated visible phrases need context and guided checks stay anchored',
    () {
      final targets = [
        [
          'XXXXXXXXXXXXabcdefghiabcdefghi',
          [12, 21, 30],
        ],
      ];
      final cursor = RecitationFlow(targets, (1, 0));
      cursor.accept(
        phones('abcdefghi'),
        sliding: true,
        visibleWords: () => [(1, 0), (1, 1), (1, 2)],
      );
      expect(cursor.current, (1, 0));
      cursor.accept(
        phones('abcdefghi'),
        sliding: true,
        visibleWords: () => [(1, 2)],
      );
      expect(cursor.current, (1, 2));
      final guided = RecitationFlow(targets, (1, 0), stopOnMistake: true);
      guided.accept(
        phones('abcdefghi'),
        sliding: true,
        visibleWords: () => [(1, 2)],
      );
      expect(guided.current, (1, 0));
    },
  );
  test(
    'Near-identical words wait for consecutive context before scrolling',
    () {
      final cursor = RecitationFlow(
        [
          [
            'XXXXXXXXXXXX',
            [12],
          ],
          [
            'abcdefghijKLMNOPQR',
            [10, 18],
          ],
          [
            'abcdefghiZKLMNOPQRstuvwxyz',
            [10, 18, 26],
          ],
        ],
        (1, 0),
      );
      List<FlowPoint> visible() => [
        (1, 0),
        (2, 0),
        (2, 1),
        (3, 0),
        (3, 1),
        (3, 2),
      ];
      for (final fragment in ['abcdefghiZ', 'abcdefghiZKLMNOPQR']) {
        cursor.accept(phones(fragment), sliding: true, visibleWords: visible);
        expect(cursor.changed, false);
        expect(cursor.current, (1, 0));
        expect(cursor.scores, isEmpty);
      }
      cursor.accept(
        phones('abcdefghiZKLMNOPQRstuvwxyz'),
        sliding: true,
        visibleWords: visible,
      );
      expect(cursor.current, (3, 2));
      expect(cursor.scores.keys, [(3, 0), (3, 1), (3, 2)]);
    },
  );
  test('A shared first word waits for a distinguishing second word', () {
    final cursor = RecitationFlow(
      [
        [
          'XXXXXXXXXXXXabcdefghijKLMNOPQRabcdefghijstuvwxyz',
          [12, 22, 30, 40, 48],
        ],
      ],
      (1, 0),
    );
    List<FlowPoint> visible() => [for (int w = 0; w < 5; w++) (1, w)];
    cursor.accept(phones('abcdefghij'), sliding: true, visibleWords: visible);
    expect(cursor.current, (1, 0));
    cursor.accept(
      phones('abcdefghijstuvwxyz'),
      sliding: true,
      visibleWords: visible,
    );
    expect(cursor.current, (1, 4));
    expect(cursor.scores.keys, [(1, 3), (1, 4)]);
  });
  test('All six score bands include the intended endpoints', () {
    for (final band in MatchBand.values.indexed) {
      final first = [96, 85, 60, 45, 20, 0][band.$1];
      final last = [100, 95, 84, 59, 44, 19][band.$1];
      for (int i = first; i <= last; i++) {
        expect(matchBand(i), band.$2);
      }
    }
  });
  test('Isolated retry targets line up with every phrase', () {
    final singles = jsonDecode(
      utf8.decode(gzip.decode(File('assets/hafs_words.gz').readAsBytesSync())),
    );
    expect(singles[0].length, rows.length);
    for (int i = 0; i < rows.length; i++) {
      final parts = rows[i] as List;
      final indices = singles[0][i] as List;
      final count = parts.expand((part) => part[1] as List).length;
      if (count != indices.length) fail('Word count at ayah ${i + 1}');
      for (final index in indices) {
        final target = singles[1][index];
        if (target[0].isEmpty || target[1].single != target[0].length) {
          fail('Invalid word target at ayah ${i + 1}');
        }
      }
    }
    final isolated = singles[1][singles[0][0][0]];
    expect(gradeSounds(isolated, phones(isolated[0]))!.firstRetry, isNull);
  });
  test('Word alignment and Tajweed grade react independently', () {
    final ok = gradeSounds(first, phones(line))!;
    expect(ok.pronunciation, 100);
    expect(ok.judged.every((x) => x), isTrue);
    final wrong = gradeSounds(first, phones(line.replaceFirst('س', 'ص')))!;
    expect(wrong.words.first.changes, [('س', 'ص')]);
    expect(wrong.words.last.score, 100);
    expect(wrong.judged.every((x) => x), isTrue);
    final short = gradeSounds(first, phones(line.replaceFirst('اا', 'ا')))!;
    expect(short.judged, contains(false));
    for (final count in [2, 4, 6]) {
      expect(
        gradeSounds(
          first,
          phones(line.replaceFirst('ۦۦۦۦ', 'ۦ' * count)),
        )!.pronunciation,
        100,
      );
    }
    expect(gradeSounds(first, []), isNull);
    expect(gradeSounds(first, phones('س' * line.length)), isNull);
    expect(
      gradeSounds(
        first,
        phones(line)..first = const Phone('ب', .1),
      )!.words.first.score,
      isNull,
    );
  });
  test(
    'PCM from an unaligned platform envelope survives feature extraction',
    () {
      final bytes = Uint8List(32007);
      final floats = featuresFromChannel(Uint8List.sublistView(bytes, 7));
      expect(floats.length, 49 * 160);
    },
  );
  test('Filterbank handles silence without NaN', () {
    final f = recitationFeatures(Int16List(16000));
    expect(f.length, 49 * 160);
    expect(f.every((v) => v.isFinite), isTrue);
  });
  for (final name in ['Alafasy', 'Husary']) {
    final file = File('.runtime/${name}_128kbps.mp3.pcm.f.out');
    if (file.existsSync()) {
      test('Local reference $name', () {
        final heard = decodePhones(
          Float32List.sublistView(file.readAsBytesSync()),
          data[0],
        );
        expect(gradeSounds(first, heard)!.pronunciation, 100);
      });
    }
  }
}
