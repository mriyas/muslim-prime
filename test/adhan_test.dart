import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:muslim_prime/adhan_library.dart';
import 'package:muslim_prime/adhan_sound.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('prime/daily');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final en = AppLanguage.english.strings;
  late Directory dir;
  late AdhanLibrary library;
  late bool valid;
  String? selection;
  late http.Client Function() client;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('adhan_test');
    selection = null;
    valid = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'adhanLibrary':
          return {'directory': dir.path, 'selected': selection};
        case 'inspectAdhan':
          final file = File('${dir.path}/${call.arguments['id']}.part');
          return valid
              ? sha256.convert(await file.readAsBytes()).toString()
              : null;
        case 'verifyAdhan':
          return valid;
        case 'selectAdhan':
          if (!valid && call.arguments != null) return false;
          selection = call.arguments;
          return true;
        default:
          fail('Unexpected call ${call.method}');
      }
    });
    client = () => MockClient(
      (_) async => http.Response.bytes(List.filled(20000, 1), 200),
    );
    library = AdhanLibrary(client: () => client());
    await library.load();
  });
  tearDown(() async {
    library.dispose();
    messenger.setMockMethodCallHandler(channel, null);
    await dir.delete(recursive: true);
  });

  test('259 unique recordings, one offline adhan and no Ogg asset', () async {
    final catalog = library.catalog;
    expect(catalog, hasLength(259));
    expect(catalog.map((r) => r.id).toSet(), hasLength(259));
    expect(catalog.map((r) => r.url).toSet(), hasLength(259));
    expect(
      catalog.every(
        (r) => r.url.scheme == 'https' && r.url.host == 'media.assabile.com',
      ),
      isTrue,
    );
    final asset = catalog.singleWhere((r) => r.builtIn);
    expect(asset.name, 'Ahmed Al-Haddad');
    expect(asset.arabic, 'أحمد الحداد');
    expect(asset.country, 'EG');
    expect(asset.flag, '🇪🇬');
    expect(asset.duration, '02:34');
    expect(asset.url.pathSegments.last, 'f30b7631d625.mp3');
    expect(
      sha256.convert(await File(AdhanRecording.asset).readAsBytes()).toString(),
      'b9e1ebb1b42fec687fc7cfcc59138fcc79192734045ea1c6807c4bffe6a766a8',
    );
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      manifest.listAssets().where(
        (p) => p.endsWith('.mp3') || p.endsWith('.ogg'),
      ),
      unorderedEquals([
        AdhanRecording.asset,
        for (int i = 1; i <= 99; i++) 'assets/names/$i.mp3',
      ]),
    );
    expect(library.selected, asset);
    expect((await AdhanLibrary.currentRecording()).id, asset.id);
    expect(library.bytes, 0);
  });

  test(
    'localized groups, aliases, Arabic normalization and recording numbers',
    () {
      List<AdhanRecording> findAll(String query) => library
          .groups(en, query, AdhanFilter.all)
          .values
          .expand((r) => r)
          .toList();
      final groups = library.groups(en, '', AdhanFilter.all);
      expect(groups.keys.first, 'DZ');
      expect(groups.keys.last, '');
      expect(groups[''], hasLength(146));
      expect(groups['EG'], hasLength(28));
      expect(findAll('AHMED al haddad').single, library.selected);
      expect(findAll('اَحْمَد الحداد').single, library.selected);
      expect(findAll('مصر'), contains(library.selected));
      expect(findAll('Egypt'), contains(library.selected));
      expect(findAll('al aqsa'), hasLength(3));
      expect(findAll('المسجد الأقصى'), hasLength(3));
      expect(findAll('Makkah'), hasLength(12));
      final repeated = findAll('Ali Ibn Ahmad Mala');
      expect(repeated.map((r) => r.number), [1, 2, 3, 4, 5, 6, 7]);
      expect(library.groups(en, '', AdhanFilter.builtIn)['EG'], [
        library.selected,
      ]);
      expect(library.groups(en, '', AdhanFilter.downloaded), isEmpty);
      for (final language in AppLanguage.values) {
        for (final code in groups.keys.where((c) => c.isNotEmpty)) {
          expect(
            language.strings.adhanCountry(code),
            isNot(language.strings.adhanCountry('')),
          );
        }
      }
    },
  );

  test(
    'cancel mid-transfer, retry, select, reopen and remove only unused files',
    () async {
      final item = library.catalog.first;
      final other = library.catalog[1];
      final original = library.selected;
      final chunks = StreamController<List<int>>();
      final progress = Completer<void>();
      final normal = client;
      client = () => MockClient.streaming((request, _) async {
        (request as http.AbortableRequest).abortTrigger!.then((_) {
          chunks.addError(http.RequestAbortedException(request.url));
          chunks.close();
        });
        return http.StreamedResponse(chunks.stream, 200, contentLength: 20000);
      });
      library.addListener(() {
        if (library.progress(item) == .5 && !progress.isCompleted) {
          progress.complete();
        }
      });
      final transfer = library.download(item);
      chunks.add(List.filled(10000, 1));
      await progress.future;
      expect(library.available(item), isFalse);
      await library.select(item);
      expect(library.selected, original);
      expect(selection, isNull);
      library.cancel(item);
      await transfer;
      expect(library.downloading(item), isFalse);
      expect(dir.listSync(), isEmpty);
      client = () => MockClient((_) async => http.Response('', 503));
      await expectLater(library.download(item), throwsA(AdhanError.network));
      expect(library.failed(item), isTrue);
      client = normal;
      await library.download(item);
      expect(library.failed(item), isFalse);
      expect(library.available(item), isTrue);
      expect(library.groups(en, '', AdhanFilter.downloaded)['DZ'], [item]);
      expect(await library.previewPath(item), isNotNull);
      await library.select(item);
      expect((await AdhanLibrary.currentRecording()).id, item.id);
      await library.download(other);
      expect(library.bytes, 40000);
      await library.removeUnused(item);
      await library.removeUnused(original);
      expect(library.bytes, 40000);
      final reopened = AdhanLibrary();
      await reopened.load();
      expect(reopened.selected.id, item.id);
      await reopened.removeUnused();
      expect(reopened.bytes, 20000);
      expect(reopened.canClean, isFalse);
      await reopened.select(reopened.catalog.singleWhere((r) => r.builtIn));
      expect(selection, isNull);
      await reopened.removeUnused(reopened.catalog.first);
      expect(dir.listSync(), isEmpty);
      reopened.dispose();
    },
  );

  test('a truncated response or full storage never publishes a file', () async {
    final item = library.catalog.first;
    client = () => MockClient.streaming(
      (_, _) async => http.StreamedResponse(
        Stream.value(List.filled(12000, 1)),
        200,
        contentLength: 20000,
      ),
    );
    await expectLater(library.download(item), throwsA(AdhanError.invalid));
    client = () => MockClient.streaming(
      (_, _) async => http.StreamedResponse(
        Stream.error(
          const FileSystemException('write', '', OSError('ENOSPC', 28)),
        ),
        200,
      ),
    );
    await expectLater(library.download(item), throwsA(AdhanError.space));
    expect(library.available(item), isFalse);
    expect(dir.listSync(), isEmpty);
  });

  test('handle interrupted, invalid, damaged and missing files', () async {
    final item = library.catalog.first;
    await File('${dir.path}/3.part').writeAsString('interrupted');
    final restored = AdhanLibrary();
    await restored.load();
    expect(dir.listSync(), isEmpty);
    restored.dispose();
    valid = false;
    await expectLater(library.download(item), throwsA(AdhanError.invalid));
    expect(dir.listSync(), isEmpty);
    valid = true;
    await library.download(item);
    await library.select(item);
    valid = false;
    await expectLater(library.previewPath(item), throwsA(AdhanError.invalid));
    expect(library.selected.builtIn, isTrue);
    expect(library.available(item), isFalse);
    expect(selection, isNull);
    valid = true;
    await library.download(item);
    await library.select(item);
    await dir.listSync().single.delete();
    final fresh = AdhanLibrary();
    await fresh.load();
    expect(fresh.selected.builtIn, isTrue);
    fresh.dispose();
  });

  for (final language in AppLanguage.values) {
    testWidgets('compact library, search and filters in ${language.code}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final strings = language.strings;
      await tester.pumpWidget(
        MaterialApp(
          theme: language == AppLanguage.arabic
              ? ThemeData.dark()
              : ThemeData.light(),
          locale: language.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const AdhanSound(),
        ),
      );
      for (
        int i = 0;
        i < 60 && find.byType(TextField).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(find.text(strings.adhanSelected), findsOneWidget);
      final toggle = find.widgetWithText(SwitchListTile, strings.adhanSound);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(tester.getBottomLeft(toggle).dy, 700);
      final algeria = find.text(strings.adhanCountry('DZ')).first;
      await tester.ensureVisible(algeria);
      await tester.pumpAndSettle();
      await tester.tap(algeria);
      await tester.pumpAndSettle();
      expect(find.text('Rabeh Ibn Darah Al Jazairi'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'الحداد');
      await tester.pumpAndSettle();
      expect(find.text('Ahmed Al-Haddad'), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.adhanDownloaded).first);
      await tester.pumpAndSettle();
      expect(find.text(strings.adhanEmpty), findsOneWidget);
      expect(tester.getBottomLeft(toggle).dy, 700);
      expect(tester.takeException(), isNull);
    });
  }
}
