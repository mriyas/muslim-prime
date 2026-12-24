import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/assistant.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/prompt.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Match citations to actual text, reject unsupported quotes', () {
    const records = ['Long ago in another land', 'Only what is written here.'];
    const answer =
        'QUOTE: Only what is written here.\nANSWER: What is written here.';
    expect(checkedAnswer(answer, records, 0)?.index, 1);
    expect(checkedAnswer(answer, records, 1), isNull);
    for (final bad in [
      'UNKNOWN',
      'Unsupported',
      'QUOTE: Invented words not in the source\nANSWER: Unsourced.',
      '$answer [4]',
      '$answer 4:76',
    ]) {
      expect(checkedAnswer(bad, records, 0), isNull);
    }
  });
  test('Offline retrieval and optional native generation', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('prime-test');
    final file = File('${dir.path}/library.db');
    await file.writeAsBytes(
      gzip.decode(
        Uint8List.sublistView(await rootBundle.load('assets/study.gz')),
      ),
    );
    final database = await databaseFactoryFfi.openDatabase(
      file.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    addTearDown(() async {
      await database.close();
      await dir.delete(recursive: true);
    });
    final c = Corpus(
      database,
      Int8List.sublistView(await rootBundle.load('assets/vectors.bin')),
    );
    for (final (l, q) in [
      (0, 'What does the Quran say about orphans?'),
      (2, 'ماذا يقول القرآن عن الصيام؟'),
      (1, 'പലിശ'),
      (0, 'What does the hadith say about neighbors?'),
    ]) {
      final hits = await c.search(q, l, null);
      expect(hits, isNotEmpty, reason: q);
      debugPrint('$q ${hits.take(4).map((e) => e.label)}');
      if (!const bool.fromEnvironment('LOCAL_QA')) continue;
      final evidence = evidenceFor(hits, l);
      final process = await Process.start('.runtime/qa-host/answers', [
        '.runtime/qa.gguf',
      ]);
      process.stderr.drain<void>();
      process.stdin.write(makePrompt(q, evidence, l));
      await process.stdin.close();
      final reply = await utf8.decodeStream(process.stdout);
      debugPrint('Generated: $reply');
      expect(await process.exitCode, 0);
      debugPrint('Verified match: ${checkedAnswer(reply, evidence, l)?.index}');
      expect(checkedAnswer(reply, evidence, l), isNotNull, reason: q);
    }
  }, timeout: const Timeout(Duration(minutes: 6)));
}
