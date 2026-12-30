import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/stickers.dart';

void main() {
  test('packs contain a tray icon and distinct WhatsApp stickers', () {
    const dir = 'assets/stickers';
    final packs =
        jsonDecode(File('$dir/packs.json').readAsStringSync()) as List;
    expect(packs.length, 14);
    final ids = <String>{};
    final labels = <String>{};
    for (final p in packs) {
      final id = p['id'];
      expect(ids.add(id), isTrue);
      expect(File('$dir/$id.png').lengthSync(), lessThan(50 * 1024));
      final size = id == 'mp_names_4'
          ? 24
          : id.startsWith('mp_names_')
          ? 25
          : 20;
      expect(p['labels'], hasLength(size));
      for (int i = 0; i < size; i++) {
        expect(labels.add(p['labels'][i]), isTrue);
        final bytes = File('$dir/${id}_$i.webp').readAsBytesSync();
        expect(bytes.length, lessThan((p['animated'] ? 500 : 100) * 1024));
        expect(ascii.decode(bytes.sublist(8, 12)), 'WEBP');
        expect(latin1.decode(bytes).contains('ANMF'), p['animated']);
      }
    }
    expect(labels, hasLength(299));
  });
  testWidgets('pack selection, cancellation and missing app', (tester) async {
    var calls = 0;
    const channel = MethodChannel('prime/stickers');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'add');
      expect(call.arguments, 'mp_daily');
      if (++calls == 1) return false;
      throw PlatformException(code: 'missing');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StickerLibrary())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Everyday faith'));
    await tester.pumpAndSettle();
    final add = find.text('Add to WhatsApp');
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Added to WhatsApp'), findsNothing);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.textContaining('Install or update'), findsOneWidget);
    expect(calls, 2);
  });
}
