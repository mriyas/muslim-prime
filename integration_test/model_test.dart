import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/model.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Download and reopen offline on Android', (tester) async {
    await tester.runAsync(() async {
      final first = await Encoder.load((_) {});
      await first.session.close();
      final offline = await Encoder.load(
        (_) {},
        client: MockClient((_) => throw StateError('Network request')),
      );
      try {
        final c = await Corpus.load();
        for (final q in [
          'What does the Quran say about debt?',
          'What does the hadith say about anger?',
          'What does the Quran say about parents?',
        ]) {
          final passages = await c.search(q, 0, offline);
          debugPrint('$q ${passages.map((p) => p.label)}');
          expect(passages, isNotEmpty);
        }
        expect(await c.search('Write code about Islam', 0, offline), isEmpty);
        await c.db.close();
      } finally {
        await offline.session.close();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
