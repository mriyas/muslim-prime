import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/daily.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/tasbeeh.dart';
import 'package:muslim_prime/tasbeeh_audio.dart';
import 'package:muslim_prime/tasbeeh_keywords.dart';
import 'package:muslim_prime/tasbeeh_pattern.dart';
import 'package:muslim_prime/tasbeeh_voice.dart';
import 'package:muslim_prime/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A deterministic, non-silent test signal whose spectrum changes within
// each 400 ms cycle. The mock recognizer supplies the phrase separately.
Uint8List continuousInput(int repetitions) {
  final pcm = Int16List(6400 * repetitions);
  final random = math.Random(913);
  for (int i = 0; i < pcm.length; i++) {
    final t = (i % 6400) / 16000;
    final angle = 2 * math.pi * (275 * t + 2500 * t * t);
    pcm[i] = (2300 * math.sin(angle) + 60 * random.nextDouble()).round();
  }
  return pcm.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late Tasbeeh counter;
  late DhikrMatcher matcher;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    counter = Tasbeeh(prefs);
    matcher = DhikrMatcher();
  });

  int say(String text, {int max = 10, bool continuation = true}) =>
      matcher.accept(
        counter,
        text,
        count: counter.increment,
        maxMatches: max,
        continuation: continuation,
      );

  test(
    'matches every built-in Arabic phrase including vowels and punctuation',
    () {
      for (final d in Dhikr.values) {
        counter.selected = d.name;
        expect(say('${d.arabic}، ${d.arabic}.'), 2, reason: d.name);
        expect(counter.count, 2);
      }
    },
  );

  test('counts only complete phrases, continues adjacent segments and rejects long gaps', () {
    expect(say('الله أكبر الحمد لله سبحانك الله'), 0);
    expect(say('سبحان'), 0);
    expect(say('الله', continuation: false), 0);
    expect(say('سبحان'), 0);
    expect(say('الله! وسبحانالله'), 2);
    expect(say('سبحان الله سبحان الله', max: 1), 1);
    expect(counter.dailyProgress, 3);
  });

  test('re-checks guided target within a clip, stops at completion', () {
    counter.selected = TasbeehSequence.salah10.name;
    for (var i = 0; i < 9; i++) {
      counter.increment();
    }
    expect(say('سبحان الله، سبحان الله، الحمد لله'), 2);
    expect(counter.phrase, Dhikr.hamd);
    expect(counter.progress, 1);
    for (var i = 0; i < 18; i++) {
      counter.increment();
    }
    expect(say('الله اكبر الله أكبر'), 1);
    expect(counter.finished, isTrue);
    expect(counter.count, 30);
  });

  test('personal Arabic phrases and free count use whole phrases', () {
    counter.selected = Tasbeeh.free;
    expect(say(Dhikr.beloved.arabic), 1);
    expect(say('سبحان الله الحمد لله الله أكبر'), 3);
    expect(say('SubhanAllah, Alhamdulillah, Allahu Akbar'), 3);
    counter.addPhrase('يا رحيم', 20);
    expect(say('يا رحيم يا كريم'), 1);
    counter.addPhrase('My own phrase', 10);
    expect(DhikrMatcher.supports(counter), isFalse);
    expect(say('سبحان الله'), 0);
  });

  test(
    'small pronunciation differences count once for a selected short phrase',
    () {
      counter.selected = Dhikr.subhan.name;
      expect(say('سبهان الله'), 1);
      expect(say('سبحن الله'), 1);
      expect(say('Subhaan Allah'), 1);
      expect(say('سبحانك الله'), 0);
      expect(say('سبحان'), 0);
      counter.selected = Dhikr.hamd.name;
      expect(say('الهمد لله'), 1);
      counter.selected = Dhikr.takbir.name;
      expect(say('الله أخبر'), 1);
      expect(say('الله'), 0);
      expect(say('الله أكبر جدًا'), 1);
      expect(matcher.pending, 0);
      expect(say('الحمد لله'), 0);
      expect(matcher.pending, 0);
    },
  );

  test('a short unpatterned clip cannot double count a looping transcript', () {
    final audio = TasbeehAudio();
    audio.add(continuousInput(1), long: false).toList();
    final clip = audio.finish(long: false)!;
    expect(say('سبحان الله سبحان الله', max: clip.maxMatches), 1);
  });

  test('selected longer phrases tolerate omissions and consonant changes', () {
    for (final entry in {
      Dhikr.istighfar: 'استغفر الله',
      Dhikr.salawat: 'اللهم صلي على محمد',
      Dhikr.praise: 'سبهان الله وبهمده',
      Dhikr.tahlil: 'لا اله الا الاه',
      Dhikr.oneness: 'لا اله الا الله وحده لا شريك له',
      Dhikr.hawqala: 'لا هول ولا كوة الا بالله',
      Dhikr.beloved: 'سبهان الله وبحمده سبحان الله الازيم',
      Dhikr.four: 'سبحان الله الحمد لله ولا اله الا الله',
      Dhikr.repentance: 'رب اغفر لي وتب علي',
      Dhikr.yunus: 'لا اله الا انت سبحانك',
      Dhikr.trust: 'حسبي الله لا اله الا هو عليه',
      Dhikr.creation: 'عدد خلقه ورضا نفسه وزنة عرشه',
      Dhikr.pardon: 'اللهم انك عفو',
    }.entries) {
      counter.selected = entry.key.name;
      expect(say(entry.value), 1, reason: entry.key.name);
      expect(matcher.pending, 0);
    }
  });

  test('partial matches cannot count a tail twice or credit another dhikr', () {
    counter.selected = Dhikr.istighfar.name;
    expect(say('استغفر الله استغفر الله'), 2);
    expect(say('واتوب اليه'), 0);
    expect(say('استغفر الله واتوب اليه'), 1);
    counter.selected = Dhikr.praise.name;
    expect(say('سبحان الله'), 0);
    expect(say('وبحمده'), 1);
    counter.selected = Dhikr.beloved.name;
    expect(say(Dhikr.praise.arabic), 0);
    expect(say('كيف الحال اليوم', continuation: false), 0);
    counter.selected = Dhikr.oneness.name;
    expect(say(Dhikr.tahlil.arabic), 0);
    expect(say('الله', continuation: false), 0);
  });

  test('imperfect fragments carry across a breath, but not a long gap', () {
    counter.selected = Dhikr.salawat.name;
    expect(say('اللهم صلي'), 0);
    expect(say('على محمد'), 1);
    expect(say('اللهم صلي'), 0);
    expect(say('على محمد', continuation: false), 0);
    expect(counter.count, 1);
    counter.selected = Dhikr.trust.name;
    expect(say('هسبي الله لا'), 0);
    expect(say('اله الا هو'), 1);
    expect(matcher.pending, 0);
  });

  test('a repeated word at a clause boundary cannot start another count', () {
    counter.selected = Dhikr.oneness.name;
    expect(say('لا اله الا الله وحده لا شريك له'), 1);
    expect(say('له الملك وله الحمد وهو على كل شيء قدير'), 0);
    expect(say(Dhikr.oneness.arabic), 1);
  });

  test('steady room noise is ignored without losing the start of speech', () {
    final audio = TasbeehAudio();
    final room = (Int16List(
      32000,
    )..fillRange(0, 32000, 460)).buffer.asUint8List();
    expect(audio.add(room, long: false), isEmpty);
    expect(audio.finish(long: false), isNull);
    expect(audio.add(continuousInput(4), long: false), isEmpty);
    final clip = audio.add(room, long: false).single;
    expect(clip.start, 2000);
    expect(clip.end, 3600);
    expect(clip.pattern?.count, 4);
    expect(audio.finish(long: false), isNull);
  });

  test('bundled keyword model rejects a repeated non-speech signal', () async {
    expect(await TasbeehRecognizer.spotter(), isNotNull);
    final recognizer = await TasbeehRecognizer.load('unused');
    expect(recognizer.keywords, isNotNull);
    final audio = TasbeehAudio();
    audio.add(continuousInput(4), long: false).toList();
    final clip = audio.finish(long: false)!;
    expect(clip.pattern?.count, 4);
    expect(recognizer.keywords!.identify(clip), isNull);
  });

  test('continuation needs acoustic evidence in every cycle', () async {
    final audio = TasbeehAudio();
    audio.add(continuousInput(4), long: false).toList();
    final clip = audio.finish(long: false)!;
    // Use this test signal as a stand-in for the first class only.
    final features = TasbeehKeywords.features(clip)!;
    final bytes = ByteData(24 * TasbeehKeywords.size);
    for (var i = 0; i < features.length; i++) {
      bytes.setInt8(i, (features[i] * 127).round());
    }
    final keywords = TasbeehKeywords.fromBytes(bytes);
    final engine = TasbeehRecognizer('unused', keywords);
    final initial = await engine.recognize(counter, clip);
    expect(initial.keyword, Dhikr.subhan);
    expect(initial.pattern!.count, 4);
    final tail = (
      start: clip.end,
      end: clip.end * 2,
      pcm: clip.pcm,
      maxMatches: 2,
      pattern: null,
    );
    final recovered = await engine.recognize(counter, tail);
    expect(recovered.keyword, Dhikr.subhan);
    expect(recovered.pattern!.count, 4);
    expect(keywords.resolveCycles(tail), isNull);
    final cycle = clip.pattern!.cycle;
    final paired = (
      start: tail.start,
      end: tail.end,
      pcm: tail.pcm,
      maxMatches: 2,
      pattern: RepetitionPattern(
        2,
        25600,
        .68,
        Float32List.fromList([...cycle, ...cycle]),
      ),
    );
    expect(keywords.resolveCycles(paired)?.pattern.count, 4);
    expect(keywords.continuation(tail, 'subhan', clip.pattern!)?.count, 4);
    // A silent middle section with identical overall duration must fail.
    TasbeehAudio.speechSamples(tail).fillRange(6400, 12800, 0);
    expect(keywords.resolveCycles(paired), isNull);
    expect(keywords.continuation(tail, 'subhan', clip.pattern!), isNull);
  });

  test('identified repetitions count once without a transcript or review', () {
    final audio = TasbeehAudio();
    audio.add(continuousInput(4), long: false).toList();
    final clip = audio.finish(long: false)!;
    int identify(Dhikr word, String text) => matcher.accept(
      counter,
      text,
      count: counter.increment,
      keyword: word,
      maxMatches: clip.maxMatches,
      pattern: clip.pattern,
    );
    for (final word in [Dhikr.subhan, Dhikr.hamd, Dhikr.takbir]) {
      counter.selected = word.name;
      expect(identify(word, ''), 4);
      expect(identify(word, List.filled(12, word.arabic).join(' ')), 4);
      expect(
        identify(word == Dhikr.hamd ? Dhikr.takbir : Dhikr.hamd, word.arabic),
        0,
      );
      expect(counter.count, 8);
      expect(matcher.pending, 0);
    }
    expect(counter.dailyProgress, 24);
  });

  test('handles joined words at the boundary and preserves an unfinished phrase at the cap', () {
    expect(say('سبحاناللهسبحاناللهسبحان الله'), 3);
    expect(say('سبحان الله سبحان', max: 1), 1);
    expect(say('الله'), 1);
    expect(say('سبحانك الله'), 0);
  });

  test(
    '33 consecutive cycles are disjoint even with irregular microphone frames',
    () {
      final audio = TasbeehAudio();
      final signal = continuousInput(33);
      final clips = <TasbeehClip>[];
      for (int i = 0; i < signal.length; i += 1418) {
        clips.addAll(
          audio.add(
            Uint8List.sublistView(signal, i, math.min(i + 1418, signal.length)),
            long: false,
          ),
        );
      }
      expect(clips, isNotEmpty, reason: 'counting must start before any pause');
      final last = audio.finish(long: false);
      if (last != null) clips.add(last);
      expect(audio.finish(long: false), isNull);
      int previous = 0;
      for (final clip in clips) {
        expect(clip.start, previous);
        previous = clip.end;
        matcher.accept(
          counter,
          'سبحان الله',
          count: counter.increment,
          maxMatches: clip.maxMatches,
          pattern: clip.pattern,
        );
      }
      expect(previous, 13200);
      expect(counter.count, 33);
      expect(counter.phrase, Dhikr.hamd);
    },
  );

  test('rejects a different dhikr, confirms a pending run once and ignores repeated transcript tokens', () {
    final audio = TasbeehAudio();
    audio.add(continuousInput(4), long: false).toList();
    final clip = audio.finish(long: false)!;
    int hear(String text) => matcher.accept(
      counter,
      text,
      count: counter.increment,
      maxMatches: clip.maxMatches,
      pattern: clip.pattern,
    );
    expect(hear('الله أكبر'), 0);
    expect(matcher.pending, 0);
    expect(hear(''), 0);
    expect(matcher.pending, 4);
    expect(hear('سبحان الله'), 8);
    expect(matcher.pending, 0);
    expect(hear(List.filled(15, 'سبحان الله').join(' ')), 4);
    expect(hear(''), 4);
    expect(counter.count, 16);
    expect(hear('الحمد لله'), 0);
    expect(hear(''), 0);
  });

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for (final (phrase, file, expected) in [
    for (final d in Dhikr.values.skip(3)) (d, 'variant', 1),
    (Dhikr.istighfar, 'short', 1),
    (Dhikr.hawqala, 'pause', 1),
    (Dhikr.tahlil, 'accent', 1),
    (Dhikr.oneness, 'connected', 2),
    (Dhikr.pardon, 'skip', 1),
    (Dhikr.tahlil, 'three', 3),
    (Dhikr.takbir, 'three', 3),
  ]) {
    test(
      'live ${phrase.name} $file counts before Stop with no transcript',
      () async {
        counter.selected = phrase.name;
        final bytes = File('test/fixtures/tasbeeh/${phrase.name}-$file.pcm')
            .readAsBytesSync();
        final input = StreamController<Uint8List>(sync: true);
        final done = Completer<void>();
        final updates = <int>[];
        int clock = 0;
        final voice = TasbeehVoice(
          counter,
          audioSource: input.stream,
          onCounts: (_) => updates.add(clock),
          onLevel: (_) {},
          onStatus: (s) => expect(s, isNot(VoiceStatus.decoding)),
          onFailure: (failure) => done.completeError(failure),
          onFinished: done.complete,
        );
        addTearDown(voice.stop);
        await voice.start(() async => 'unused');
        final padded = Uint8List(bytes.length + 32000)..setAll(0, bytes);
        for (int i = 0; i < padded.length; i += 1600) {
          clock += 50;
          input.add(
            Uint8List.sublistView(padded, i, math.min(padded.length, i + 1600)),
          );
        }
        expect(updates, hasLength(expected));
        expect(
          updates.last,
          inInclusiveRange(
            bytes.length ~/ 32 - 850,
            bytes.length ~/ 32 + (file == 'short' ? 800 : 500),
          ),
        );
        await input.close();
        await done.future;
        expect(counter.count, expected);
        expect(counter.dailyProgress, expected);
        expect(voice.pending, 0);
      },
    );
  }

  test('a breath between clauses does not submit a partial transcript', () {
    final audio = TasbeehAudio();
    final utterance = BytesBuilder()
      ..add(Uint8List(16000))
      ..add(continuousInput(3))
      ..add(Uint8List(32000))
      ..add(continuousInput(3));
    expect(
      audio.add(utterance.takeBytes(), long: true, allowPauses: true),
      isEmpty,
    );
    final clip = audio.finish(long: true)!;
    expect(clip.end - clip.start, 3400);
    expect(audio.finish(long: true), isNull);
  });

  test('connected Takbir keeps the next onset in a noisy window', () async {
    final spotter = (await TasbeehRecognizer.phrases())!;
    final speech = Int16List.sublistView(
      File('test/fixtures/tasbeeh/takbir-three.pcm').readAsBytesSync(),
    );
    final samples = Int16List(speech.length + 24000)..setAll(8000, speech);
    final random = math.Random(413);
    for (int i = 0; i < samples.length; i++) {
      samples[i] = (samples[i] + 1384 * (random.nextDouble() - .5))
          .round()
          .clamp(-32768, 32767);
    }
    final hits = <int>[];
    int elapsed = 0;
    TasbeehAudio()
        .add(
          samples.buffer.asUint8List(),
          long: false,
          onFrame: (pcm, rms) {
            elapsed += 25;
            if (spotter.observe(pcm, rms, Dhikr.takbir.name) != null) {
              hits.add(elapsed);
            }
          },
        )
        .toList();
    expect(hits, hasLength(3));
    for (int i = 1; i < hits.length; i++) {
      expect(hits[i] - hits[i - 1], inInclusiveRange(600, 1300));
    }
  });

  Future<List<int>> quietHits(Dhikr word, String file) async {
    final spotter = (await TasbeehRecognizer.phrases())!;
    final speech = Int16List.sublistView(
      File('test/fixtures/tasbeeh/${word.name}-$file.pcm').readAsBytesSync(),
    );
    final samples = Int16List(speech.length + 24000)..setAll(8000, speech);
    final random = math.Random(413);
    for (int i = 0; i < samples.length; i++) {
      samples[i] = (samples[i] * .16 + 1384 * (random.nextDouble() - .5))
          .round();
    }
    final hits = <int>[];
    int elapsed = 0;
    TasbeehAudio()
        .add(
          samples.buffer.asUint8List(),
          long: true,
          onFrame: (pcm, rms) {
            elapsed += 25;
            if (spotter.observe(pcm, rms, word.name, gate: 780) != null) {
              hits.add(elapsed);
            }
          },
        )
        .toList();
    return hits;
  }

  test('a quiet Hawqala with a breath is never counted twice', () async {
    expect(await quietHits(Dhikr.hawqala, 'pause'), hasLength(1));
  });

  test(
    'quiet connected Oneness survives noise without counting the room',
    () async {
      final hits = await quietHits(Dhikr.oneness, 'connected');
      expect(hits, hasLength(2));
      expect(hits.first, inInclusiveRange(5200, 6900));
      expect(hits.last, inInclusiveRange(10900, 12400));
    },
  );

  test('shared openings do not finish a different selected phrase', () async {
    for (final (word, file) in [
      (Dhikr.praise, 'subhan-variant'),
      (Dhikr.beloved, 'praise-variant'),
      (Dhikr.oneness, 'tahlil-variant'),
      (Dhikr.creation, 'praise-variant'),
      (Dhikr.pardon, 'salawat-variant'),
    ]) {
      final spotter = (await TasbeehRecognizer.phrases())!;
      final raw = File('test/fixtures/tasbeeh/$file.pcm').readAsBytesSync();
      final bytes = Uint8List(raw.length + 48000)..setAll(16000, raw);
      int clock = 0;
      for (final clip in TasbeehAudio().add(
        bytes,
        long: true,
        onFrame: (pcm, rms) {
          clock += 25;
          expect(
            spotter.observe(pcm, rms, word.name),
            isNull,
            reason: word.name,
          );
        },
      )) {
        expect(
          spotter.confirmsEnd(
            word.name,
            clock - clip.end,
            clip.end - clip.start,
          ),
          isFalse,
          reason: word.name,
        );
      }
    }
  });

  test('a partial Subhan alone does not complete a recitation', () async {
    final raw = File('test/fixtures/tasbeeh/subhan-incomplete.pcm')
        .readAsBytesSync();
    final bytes = Uint8List(raw.length + 32000)..setAll(16000, raw);
    final spotter = (await TasbeehRecognizer.spotter())!;
    final engine = await TasbeehRecognizer.load('unused');
    final clip = TasbeehAudio()
        .add(
          bytes,
          long: false,
          onFrame: (pcm, rms) {
            expect(spotter.observe(pcm, rms, 'subhan'), isNull);
          },
        )
        .single;
    expect(
      engine.keywords!.identify(
        clip,
        selected: 'subhan',
        endingMatch: spotter.confirmsEnd('subhan', clip.start, clip.end),
      ),
      isNull,
    );
    expect(say('سبحان'), 0);
    expect(counter.count, 0);
  });

  // Independent synthetic Arabic speech, 16 kHz mono s16le. Deliver the
  // same 50 ms buffers as Android. Time is measured on the audio clock.
  for (final (file, expected) in [('variant', 1), ('four', 4)]) {
    test(
      'live SubhanAllah $file updates during speech and drains once',
      () async {
        final bytes = File('test/fixtures/tasbeeh/subhan-$file.pcm')
            .readAsBytesSync();
        final input = StreamController<Uint8List>(sync: true);
        final times = <int>[];
        final done = Completer<void>();
        int clock = 0;
        final voice = TasbeehVoice(
          counter,
          audioSource: input.stream,
          onCounts: (_) => times.add(clock),
          onStatus: (_) {},
          onLevel: (_) {},
          onFailure: (failure) => done.completeError(failure),
          onFinished: done.complete,
        );
        addTearDown(voice.stop);
        await voice.start(() async => 'unused');
        for (int i = 0; i < bytes.length; i += 1600) {
          clock += 50;
          input.add(
            Uint8List.sublistView(bytes, i, math.min(bytes.length, i + 1600)),
          );
        }
        expect(times, hasLength(expected));
        expect(times.first, lessThanOrEqualTo(1750));
        for (int i = 1; i < times.length; i++) {
          expect(times[i] - times[i - 1], inInclusiveRange(800, 1700));
        }
        await input.close();
        await done.future;
        expect(voice.pending, 0);
        expect(counter.count, expected);
        expect(counter.dailyProgress, expected);
      },
    );
  }
  final silence = Uint8List(1600);
  final voiced = (Int16List(800)..fillRange(0, 800, 1200)).buffer.asUint8List();
  const voice = Key('tasbeeh.voice');
  const manual = Key('tasbeeh.manual');
  const tap = Key('tasbeeh.tap');
  late MockStreamHandlerEventSink mic;
  int starts = 0, stops = 0, decodes = 0;

  Future<void> show(
    WidgetTester t, {
    Locale? locale,
    bool permission = true,
    String? model = 'model',
    Future<String> Function()? decode,
  }) async {
    starts = stops = decodes = 0;
    messenger.setMockStreamHandler(
      TasbeehVoice.microphone,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          starts++;
          mic = sink;
          sink.success(silence);
        },
        onCancel: (_) => stops++,
      ),
    );
    messenger.setMockMethodCallHandler(speech, (call) async {
      if (call.method == 'permission') return permission;
      expect(call.method, 'transcribeTasbeeh');
      expect(call.arguments['path'], model);
      expect(call.arguments['pcm'], isA<Uint8List>());
      decodes++;
      return decode == null ? 'سبحان الله' : await decode();
    });
    await t.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TasbeehScreen(prefs, voiceModel: () async => model),
      ),
    );
    await t.pumpAndSettle();
    expect(starts, 0);
  }

  Future<void> press(WidgetTester t, Key key) async {
    await t.tap(find.byKey(key));
    await t.pumpAndSettle();
  }

  Future<void> clip(WidgetTester t, {int frames = 16}) async {
    for (var i = 0; i < frames; i++) {
      mic.success(voiced);
    }
    for (var i = 0; i < 10; i++) {
      mic.success(silence);
    }
    await t.pumpAndSettle();
  }

  testWidgets(
    'manual and hands-free share saved totals, silence and short noises are ignored',
    (t) async {
      await show(t);
      await press(t, tap);
      expect(Tasbeeh(prefs).count, 1);
      await press(t, voice);
      expect(starts, 1);
      await clip(t, frames: 0);
      await clip(t, frames: 2);
      expect(decodes, 0);
      await clip(t);
      await clip(t);
      expect(Tasbeeh(prefs).count, 3);
      expect(find.text('Stop listening'), findsOneWidget);
      await press(t, manual);
      expect(stops, 1);
      await press(t, tap);
      expect(Tasbeeh(prefs).dailyProgress, 4);
    },
  );

  testWidgets(
    'a clear recitation updates while an older clip is still decoding',
    (t) async {
      final slow = Completer<String>();
      await show(t, decode: () => slow.future);
      await press(t, voice);
      await clip(t);
      expect(decodes, 1);
      final bytes = File('test/fixtures/tasbeeh/subhan-variant.pcm')
          .readAsBytesSync();
      mic.success(bytes);
      await t.pumpAndSettle();
      expect(Tasbeeh(prefs).count, 1);
      slow.complete('');
      await t.pumpAndSettle();
      await press(t, voice);
      expect(Tasbeeh(prefs).count, 1);
      expect(decodes, 1);
    },
  );

  testWidgets(
    'keeps recording during recognition and ignores stale results after stopping',
    (t) async {
      final first = Completer<String>(), second = Completer<String>();
      await show(t, decode: () => decodes == 1 ? first.future : second.future);
      await press(t, voice);
      await clip(t);
      await clip(t);
      expect(decodes, 1);
      first.complete('سبحان الله');
      await t.pumpAndSettle();
      expect(decodes, 2);
      expect(Tasbeeh(prefs).count, 1);
      await press(t, manual);
      second.complete('سبحان الله');
      await t.pumpAndSettle();
      expect(Tasbeeh(prefs).count, 1);
      expect(stops, 1);
    },
  );

  testWidgets('permission denial and unavailable model leave tapping usable', (
    t,
  ) async {
    await show(t, permission: false);
    await press(t, voice);
    expect(find.text('Microphone permission needed'), findsOneWidget);
    await press(t, tap);
    await show(t, model: null);
    await press(t, voice);
    expect(starts, 0);
    await press(t, tap);
    expect(Tasbeeh(prefs).count, 2);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('narrow display switches both ways in $locale', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await show(t, locale: locale);
      await press(t, voice);
      await clip(t);
      expect(Tasbeeh(prefs).count, 1);
      await press(t, manual);
      expect(stops, 1);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('wrong phrase is ignored and backgrounding closes recording', (
    t,
  ) async {
    await show(t, decode: () async => 'الله أكبر');
    await press(t, voice);
    await clip(t);
    expect(Tasbeeh(prefs).count, 0);
    expect(find.textContaining('No match yet'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pumpAndSettle();
    expect(stops, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(starts, 1);
    await press(t, tap);
    expect(Tasbeeh(prefs).count, 1);
  });

  testWidgets(
    'stopping by ring and changing dhikr both release the microphone',
    (t) async {
      await show(t);
      await press(t, voice);
      await press(t, tap);
      expect(stops, 1);
      expect(Tasbeeh(prefs).count, 0);
      await press(t, voice);
      await press(t, const ValueKey('tasbeeh.choice.subhan'));
      expect(stops, 2);
      expect(Tasbeeh(prefs).selected, Dhikr.subhan.name);
      await press(t, tap);
      expect(Tasbeeh(prefs).count, 1);
    },
  );

  testWidgets('an interrupted microphone returns to manual counting', (
    t,
  ) async {
    await show(t);
    await press(t, voice);
    mic.error(code: 'mic', message: 'Recording failed');
    await t.pumpAndSettle();
    expect(stops, 1);
    expect(find.text('Voice count'), findsOneWidget);
    await press(t, tap);
    expect(Tasbeeh(prefs).count, 1);
  });

  testWidgets(
    'Stop drains a run without waiting for a pause and saves each repetition once',
    (t) async {
      final response = Completer<String>();
      await show(t, decode: () => response.future);
      await press(t, voice);
      mic.success(continuousInput(4));
      await t.pump();
      expect(decodes, 0);
      await press(t, voice);
      expect(stops, 1);
      expect(decodes, 1);
      expect(find.textContaining('Checking the last'), findsOneWidget);
      response.complete('سبحان الله');
      await t.pumpAndSettle();
      expect(Tasbeeh(prefs).count, 4);
      expect(Tasbeeh(prefs).dailyProgress, 4);
      expect(find.text('Voice count'), findsOneWidget);
      await press(t, tap);
      expect(Tasbeeh(prefs).count, 5);
    },
  );

  testWidgets(
    'unidentified repetitions require confirmation and cannot be applied twice',
    (t) async {
      await show(t, decode: () async => '');
      await press(t, voice);
      mic.success(continuousInput(4));
      for (var i = 0; i < 10; i++) {
        mic.success(silence);
      }
      await t.pumpAndSettle();
      const confirm = Key('tasbeeh.confirm');
      expect(find.byKey(confirm), findsNothing);
      await press(t, voice);
      expect(Tasbeeh(prefs).count, 0);
      expect(find.text('Unverified · Add 4?'), findsOneWidget);
      await press(t, confirm);
      expect(Tasbeeh(prefs).count, 4);
      expect(find.byKey(confirm), findsNothing);
    },
  );

  testWidgets('final guided count automatically releases microphone', (
    t,
  ) async {
    counter.selected = TasbeehSequence.salah10.name;
    for (var i = 0; i < 29; i++) {
      counter.increment();
    }
    await counter.save();
    await show(t, decode: () async => 'الله أكبر الله أكبر');
    await press(t, voice);
    await clip(t);
    expect(Tasbeeh(prefs).finished, isTrue);
    expect(Tasbeeh(prefs).count, 30);
    expect(stops, 1);
    expect(find.byKey(voice), findsNothing);
  });
}
