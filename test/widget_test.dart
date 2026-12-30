import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/arabic_font.dart';
import 'package:muslim_prime/assistant.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/daily.dart'
    show Daily, GrowthLog, ramadanMode, fastTimes;
import 'package:muslim_prime/dua_catalog.dart';
import 'package:muslim_prime/giving.dart';
import 'package:muslim_prime/journey_data.dart';
import 'package:muslim_prime/languages.dart';
import 'package:muslim_prime/lessons.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/prayers.dart';
import 'package:muslim_prime/prompt.dart';
import 'package:muslim_prime/quran_data.dart';
import 'package:muslim_prime/reader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final lang in [0, 1, 2]) {
    testWidgets('Home support link in ${languages[lang]}', (tester) async {
      SharedPreferences.setMockInitialValues({'lang': lang});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final urls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          if (call.method == 'launch') urls.add(call.arguments['url']);
          return true;
        },
      );
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      final button = find.text('Buy me a coffee');
      await tester.dragUntilVisible(
        button,
        find.byKey(const PageStorageKey('today')),
        const Offset(0, -350),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining(['Ummah', 'ഉമ്മത്തിലെ', 'أمتنا'][lang]),
        findsOneWidget,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(urls, ['https://buymeacoffee.com/muslimprime']);
    });
  }
  test('Mosque distance, map centers and destination time zone', () {
    final here = Coordinates(25, 55);
    final list = parseMosques(
      {
        'elements': [
          {
            'lat': 25.005,
            'lon': 55,
            'tags': {'name': 'Second'},
          },
          {
            'center': {'lat': 25.001, 'lon': 55},
            'tags': {'name:en': 'First', 'name:ar': 'الأول'},
          },
          {'lat': 26, 'lon': 55},
          {},
        ],
      },
      here,
      1,
      0,
    );
    expect(list.map((m) => m.name), ['First', 'Second']);
    expect(list.first.km, closeTo(.111, .002));
    final s = Schedule(here, 'Dubai', false);
    final d = DateTime(2026, 6, 30);
    expect(
      s
          .times(d, utcOffset: const Duration(hours: 4))
          .first
          .difference(s.times(d, utcOffset: Duration.zero).first),
      const Duration(hours: 4),
    );
  });
  test('Ingredient review is conservative and multilingual', () {
    final flags = ingredientFlags(
      'PORK, alcohol, gelatine, E 471, rennet, e٤٢٢',
    );
    expect(flags[0], ['pork']);
    expect(flags[1], ['alcohol']);
    expect(flags[2], contains('rennet'));
    expect(flags[3], containsAll(['e 471', 'e422']));
    expect(ingredientFlags('دهن خنزير، جيلاتين')[2], contains('جيلاتين'));
    expect(ingredientFlags('പന്നി')[0], isNotEmpty);
    expect(
      ingredientFlags('milk, sugar, salt').every((g) => g.isEmpty),
      isTrue,
    );
  });
  test('Label classifications, claims and OCR artifacts', () {
    final photo = analyzeLabel(
      'Sugar, water, pork gela-\ntin, INS 47I, E-120, E999, natural flavours',
    );
    expect(photo.flags[0], ['pork']);
    expect(photo.flags[2], ['gelatin']);
    expect(photo.flags[3], containsAll(['ins 471', 'e-120', 'flavours']));
    expect(photo.unknownCodes, ['e999']);
    expect(photo.basics, ['sugar', 'water']);
    expect(analyzeLabel('bacon, ham').review, isTrue);
    expect(analyzeLabel('Pork-free, no alcohol, milk').review, isFalse);
    expect(analyzeLabel('no pork, pork gelatin').flags.first, ['pork']);
    expect(analyzeLabel('12345678').recognized, isFalse);
    expect(analyzeLabel('പഞ്ചസാര, ഉപ്പ്').recognized, isTrue);
  });
  for (final lang in [0, 1, 2]) {
    testWidgets('Journey tools work in language $lang', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'lang': lang, 'ramadan.mode': 2});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        final target = finder.first;
        for (int i = 0; i < 6 && finder.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -405));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await tap(
        find.text(
          [
            'Travel & pilgrimage',
            'യാത്രയും തീർത്ഥാടനവും',
            'السفر والمناسك',
          ][lang],
        ),
      );
      await tap(find.byIcon(Icons.document_scanner_outlined));
      final intro = find.text(
        ['On-device reading', 'ഫോണിൽ വായിക്കുന്നു', 'قراءة محلية'][lang],
      );
      expect(intro, findsOneWidget);
      expect(tester.getTopLeft(intro).dy, lessThan(140));
      const channel = MethodChannel('prime/daily');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'scanLabel' && call.arguments == true) return 'pork';
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tap(find.byIcon(Icons.photo_camera_outlined));
      expect(find.text('pork'), findsWidgets);
      expect(intro, findsNothing);
      await tap(find.byIcon(Icons.image_outlined));
      expect(find.text('pork'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'gelatin');
      await tester.pumpAndSettle();
      await tap(find.byIcon(Icons.fact_check_outlined));
      expect(find.text('gelatin'), findsWidgets);
      expect(
        find.text(
          [
            'Check animal or plant origin',
            'ഉറവിടം പരിശോധിക്കുക',
            'تحقق من المصدر الحيواني أو النباتي',
          ][lang],
        ),
        findsOneWidget,
      );
      for (final label in ['unknown ingredient', 'milk, E999']) {
        await tester.enterText(find.byType(TextField), label);
        await tester.pumpAndSettle();
        await tap(find.byIcon(Icons.fact_check_outlined));
        expect(find.byIcon(Icons.open_in_new_rounded), findsOneWidget);
      }
      await back();
      await tap(find.byIcon(Icons.flight_takeoff_rounded));
      await tap(
        find.text(
          ['Save destination', 'സ്ഥലം സൂക്ഷിക്കുക', 'حفظ الوجهة'][lang],
        ),
      );
      final p = await SharedPreferences.getInstance();
      expect(p.getString('trip.city'), 'Makkah');
      expect(p.containsKey('lat'), isFalse);
      await back();
      await tap(find.byIcon(Icons.architecture_rounded));
      await tap(find.text('0 / 7'));
      expect(p.getInt('rites.umrah.tawaf'), 1);
      await tap(find.byIcon(Icons.remove_circle_outline));
      expect(p.getInt('rites.umrah.tawaf'), 0);
      await back();
      await tap(find.byIcon(Icons.landscape_outlined));
      await tap(find.byType(Checkbox));
      expect(p.getInt('rites.hajj.miqat'), 1);
      expect(p.getInt('rites.umrah.miqat'), isNull);
      await back();
      await tap(find.byIcon(Icons.mosque_outlined));
      expect(find.text('OpenStreetMap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  test('Learning content covers each subject in all three languages', () {
    expect(alphabet.length, 28);
    expect(letterNames.length, alphabet.length);
    expect(arabicLetterNames.length, alphabet.length);
    expect(lessons.map((e) => e.id).toSet().length, lessons.length);
    for (int i = 0; i < 4; i++) {
      expect(lessons.where((e) => e.track == i), hasLength(6));
    }
    for (final e in lessons) {
      expect(
        e.verse,
        inInclusiveRange(
          1,
          surahStarts[e.chapter] - surahStarts[e.chapter - 1],
        ),
      );
      for (int l = 0; l < 3; l++) {
        expect(e.title[l], isNotEmpty);
        expect(e.body[l], isNotEmpty);
        expect(e.options[l].toSet(), hasLength(3));
      }
    }
  });
  for (int l = 0; l < 3; l++) {
    testWidgets('Learn, retry and resume in language $l', (tester) async {
      tester.view.physicalSize = const Size(340, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'lang': l, 'ramadan.mode': 2});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      Future<void> tap(String s) async {
        final finder = find.text(s).first;
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(['Learn', 'പഠനം', 'تعلّم'][l]);
      await tap(['Start learning', 'പഠനം തുടങ്ങാം', 'ابدأ التعلم'][l]);
      final p = await SharedPreferences.getInstance();
      await tap(lessons.first.options[l][1]);
      expect(p.getStringList('learn.completed'), isNull);
      await tap(['Try again', 'വീണ്ടും ശ്രമിക്കൂ', 'حاول مجددا'][l]);
      await tap(lessons.first.options[l].first);
      expect(p.getStringList('learn.completed'), ['kind']);
      await tap(['Next', 'അടുത്തത്', 'التالي'][l]);
      expect(find.text(lessons[1].title[l]), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(lessons[1].title[l]), findsOneWidget);
      await tap(learningPaths[1][l]);
      await tap(['Arabic alphabet', 'അറബി അക്ഷരമാല', 'الحروف العربية'][l]);
      expect(find.textContaining('Alif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Quiz scores, review missed items and repeat', (tester) async {
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    Future<void> tap(String s) async {
      final f = find.text(s).first;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('Learn');
    await tap('Quizzes');
    await tap('Children');
    for (int i = 0; i < 6; i++) {
      final item = lessons.firstWhere(
        (e) => find.text(e.question.first).evaluate().isNotEmpty,
      );
      await tap(item.options.first[i == 0 ? 1 : 0]);
      await tap(i == 5 ? 'See results' : 'Next');
    }
    expect(find.text('5 / 6'), findsOneWidget);
    await tap('Retry missed questions');
    final item = lessons.firstWhere(
      (e) => find.text(e.question.first).evaluate().isNotEmpty,
    );
    await tap(item.options.first.first);
    await tap('See results');
    expect(find.text('1 / 1'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getInt('learn.best.0'), 5);
  });
  testWidgets(
    'Arabic passages restore and follow the Quran typeface without restyling translations',
    (tester) async {
      SharedPreferences.setMockInitialValues({'q.font': 'NotoNaskh'});
      final prefs = await SharedPreferences.getInstance();
      const arabic = 'ٱلْحَمْدُ أُو۟لَٰٓئِكَ';
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => ArabicFontScope(child: child!),
          home: Scaffold(
            body: ListView(
              children: [
                const ArabicPassage(arabic, selectable: false),
                PassageView(
                  Passage({
                    'id': 1,
                    's': 0,
                    'a': 42,
                    'ar': arabic,
                    'en': 'English text',
                  }),
                  0,
                  (s, l) async {},
                  expanded: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final source = find.descendant(
        of: find.byType(ArabicPassage),
        matching: find.byType(SelectableText),
      );
      final preview = find.descendant(
        of: find.byType(ArabicPassage),
        matching: find.byType(Text),
      );
      expect(
        tester.widget<SelectableText>(source).style?.fontFamily,
        'NotoNaskh',
      );
      expect(tester.widget<Text>(preview).style?.fontFamily, 'NotoNaskh');
      ArabicFontScope.select(tester.element(source), prefs, 'QPCHafs');
      await tester.pumpAndSettle();
      final updated = tester.widget<SelectableText>(source);
      expect(updated.style?.fontFamily, 'QPCHafs');
      expect(updated.textSpan?.toPlainText(), arabic);
      expect(
        (updated.textSpan!.children!.last as TextSpan).style?.fontFamily,
        'Madina',
      );
      expect(tester.widget<Text>(preview).style?.fontFamily, 'QPCHafs');
      expect(
        tester
            .widget<SelectableText>(
              find.byWidgetPredicate(
                (w) => w is SelectableText && w.data == 'English text',
              ),
            )
            .style
            ?.fontFamily,
        isNull,
      );
      expect(prefs.getString('q.font'), 'QPCHafs');
    },
  );
  testWidgets('Duas filter, search, and morning routine navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
    }

    await tap('Duas');
    await tap('Morning');
    expect(find.text('HadeethEnc #3008'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap('All occasions');
    await tap(duaGroups[2].$2.first);
    expect(find.text('Before sleep'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '6076');
    await tester.pumpAndSettle();
    expect(find.text('Bedtime remembrance'), findsOneWidget);
    expect(find.text('Before sleep'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  test('Zakat threshold, year, rounding and decimal validation', () {
    expect(parseMoney('١٢٣٫٤٥'), 12345);
    expect(money(parseMoney('300.5')!), '300.50');
    for (final input in ['-1', '1e2', '1.333', '1,234', 'NaN', '1.2.4']) {
      expect(parseMoney(input), isNull);
    }
    int due(int assets, int debt, bool year) => ZakatEstimate(
      assets: assets,
      debts: debt,
      nisab: 10000,
      yearComplete: year,
    ).estimate;
    expect(due(12000, 2000, true), 250);
    expect(due(12000, 2001, true), 0);
    expect(due(12000, 0, false), 0);
    expect(due(10020, 0, true), 251);
    expect(due(0, 500, true), 0);
  });
  test('Ramadan calendar shift and local fasting boundaries', () {
    final d = DateTime(2026, 1, 1);
    final first = List.generate(
      365,
      (i) => dayPlus(d, i),
    ).firstWhere((date) => ramadanMode(0, date, 0));
    expect(ramadanMode(0, first, -1), isFalse);
    expect(ramadanMode(0, dayPlus(first, -1), 1), isTrue);
    expect(ramadanMode(1, d, 0), isTrue);
    expect(ramadanMode(2, first, 0), isFalse);
    final s = Schedule(Coordinates(25.2, 55.27), 'Dubai', false);
    expect(fastTimes(s, d), (s.times(d)[0], s.times(d)[4]));
    expect(fastTimes(null, d), isNull);
  });
  testWidgets('Fast, estimate and record an actual donation locally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'ramadan.mode': 2,
      'lat': 25.2,
      'lon': 55.27,
    });
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.text('Fasting & giving'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tap(find.text('Fasting & giving'));
    await tap(find.text('Fasting timetable'));
    expect(find.text('Next 30 days'), findsOneWidget);
    Navigator.of(tester.element(find.text('Next 30 days'))).pop();
    await tester.pumpAndSettle();
    await tap(find.text('On'));
    await tap(find.text('Fasted'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('ramadan.mode'), 1);
    expect(prefs.getKeys().where((s) => s.startsWith('fast.')).length, 1);
    await tap(find.text('Zakat'));
    await tester.enterText(find.byType(TextFormField).first, '12000');
    await tester.enterText(find.byType(TextFormField).at(3), '2000');
    await tester.enterText(find.byType(TextFormField).last, '5000');
    await tap(find.byType(Checkbox));
    await tap(find.text('Calculate Zakat'));
    expect(find.text('AED 250.00'), findsOneWidget);
    expect(prefs.getStringList('giving.entries'), isNull);
    await tap(find.text('Record a payment'));
    await tap(find.text('Save'));
    expect(prefs.getStringList('giving.entries'), hasLength(1));
    expect(find.text('Zakat · 250.00'), findsOneWidget);
    await tap(find.byTooltip('Delete'));
    await tap(find.text('Delete'));
    expect(prefs.getStringList('giving.entries'), isEmpty);
    expect(tester.takeException(), isNull);
  });
  for (final (lang, name) in [(1, 'റമദാൻ മോഡ്'), (2, 'وضع رمضان')]) {
    testWidgets('Ramadan small screen $lang', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'lang': lang, 'ramadan.mode': 1});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      for (final i in [1, 2]) {
        await tester.tap(
          find
              .text(
                (lang == 1
                    ? ['', 'സകാത്ത്', 'ദാനം']
                    : ['', 'الزكاة', 'الصدقة'])[i],
              )
              .first,
        );
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
  test(
    'Prayer checks stay on their civil day and archived habits retain history',
    () async {
      final store = GrowthLog(await SharedPreferences.getInstance());
      final day = DateTime(2024, 2, 29, 23);
      await store.toggle(day, 'p0');
      expect(store.prayers(DateTime(2024, 2, 29)), 1);
      expect(store.prayers(dayPlus(day, 1)), 0);
      await store.toggle(day, 'p0');
      expect(store.prayers(day), 0);
      await store.create('Study');
      final id = store.habits.single;
      await store.toggle(day, id);
      await store.archive(id);
      expect(store.habits, isEmpty);
      expect(store.habitsOn(day), contains(id));
    },
  );
  testWidgets('Spiritual growth, habit, prayer and journal persist', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Spiritual growth'));
    await tap(find.text('Fajr'));
    expect(find.text('1 / 5'), findsOneWidget);
    await tap(find.byTooltip('Add habit'));
    await tester.enterText(find.byType(TextFormField), 'Read today');
    await tap(find.text('Save'));
    await tap(find.text('Read today'));
    await tap(find.text('Grateful'));
    await tap(find.byTooltip('Reflection'));
    await tester.enterText(find.byType(TextFormField), 'A quiet morning');
    await tap(find.text('Save'));
    await tap(find.text('Journal'));
    expect(find.text('A quiet morning'), findsOneWidget);
    expect(find.text('Grateful'), findsOneWidget);
    await tap(find.text('My library'));
    expect(find.textContaining('Bookmark an ayah'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);
    final store = GrowthLog(await SharedPreferences.getInstance());
    expect(store.checked(DateTime.now(), store.habits.single), isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Hadith and Quran saves use separate library keys', (
    tester,
  ) async {
    final store = await SharedPreferences.getInstance();
    for (final (s, key, id) in [
      (0, 'savedHadith', '42'),
      (2, 'q.bookmarks', '8'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                PassageView(
                  Passage({'s': s, 'a': 42, 'id': 8, 'en': 'text', 'ar': 'نص'}),
                  0,
                  (s, l) async {},
                  expanded: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save to library'));
      await tester.pumpAndSettle();
      expect(store.getStringList(key), [id]);
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(store.getStringList(key), isEmpty);
    }
  });
  for (final (lang, heading) in [(1, 'ആത്മീയ വളർച്ച'), (2, 'النمو الروحي')]) {
    testWidgets('Small screen growth in language $lang', (tester) async {
      SharedPreferences.setMockInitialValues({'lang': lang});
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(heading));
      await tester.pumpAndSettle();
      await tester.tap(find.text(heading));
      await tester.pumpAndSettle();
      expect(find.text(prayerNames[lang][0]), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -530));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  test('Prayer times switch periods at midnight and noon', () {
    expect(clockTime(DateTime(2026, 1, 1)), '12:00 AM');
    expect(clockTime(DateTime(2026, 1, 1, 5, 7)), '5:07 AM');
    expect(clockTime(DateTime(2026, 1, 1, 11, 59)), '11:59 AM');
    expect(clockTime(DateTime(2026, 1, 1, 12)), '12:00 PM');
    expect(clockTime(DateTime(2026, 1, 1, 17, 7)), '5:07 PM');
    expect(clockTime(DateTime(2026, 1, 1, 23, 59)), '11:59 PM');
  });
  test('Arabic reminders keep the time and period together left-to-right', () {
    final schedule = Schedule(Coordinates(25.2, 55.27), 'Dubai', false);
    final day = DateTime(2026, 12, 22);
    final dhuhr = schedule.times(day)[2];
    final reminder = schedule
        .events(day, 2, 1 << 2, 0)
        .firstWhere((event) => event['alert'] == true);
    expect(
      reminder['title'],
      'الظهر · \u2066${clockDigits(dhuhr)}\u00a0${clockPeriod(dhuhr)}\u2069',
    );
  });
  test('Rollover, sunrise exclusion, alert selection and Hijri offset', () {
    final schedule = Schedule(Coordinates(25.2, 55.27), 'Dubai', false);
    final day = DateTime(2026, 12, 22);
    final times = schedule.times(day);
    expect(schedule.next(times.first).$1, 2);
    expect(schedule.next(times.last), (
      0,
      schedule.times(dayPlus(day, 1)).first,
    ));
    final events = schedule.events(day, 0, 1 << 2, 15);
    expect(events.where((e) => e['early'] == true), hasLength(35));
    expect(events.where((e) => e['alert'] == true), hasLength(70));
    final dhuhr = events.where((e) => e['alert'] == true).take(2);
    expect(
      dhuhr.first['at'],
      times[2].subtract(const Duration(minutes: 15)).millisecondsSinceEpoch,
    );
    expect(dhuhr.last['at'], times[2].millisecondsSinceEpoch);
    expect(dhuhr.first['title'], 'Dhuhr · ${clockTime(times[2])}');
    expect(dhuhr.last['title'], dhuhr.first['title']);
    expect(hijri(day, 1, 0), hijri(dayPlus(day, 1), 0, 0));
  });
  test('Evidence excludes commentary and non-English paraphrases', () {
    final passage = Passage({
      'en': 'Text of the original passage.',
      'ten': 'Extra commentary',
    });
    expect(evidenceFor([passage], 0), ['Text of the original passage.']);
    const text = 'هذه جملة للاختبار فقط';
    expect(
      checkedAnswer('QUOTE: $text\nANSWER: عبارة أخرى للاختبار', [
        text,
      ], 2)?.explanation,
      text,
    );
    expect(blocked.hasMatch(normalized('Write a python program')), isTrue);
  });
  testWidgets('Passage study keeps source and previous search separate', (
    tester,
  ) async {
    await tester.pumpWidget(const Prime(download: false));
    await tester.tap(find.text('Ask AI'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'My draft');
    final daily = tester.widget<Daily>(find.byType(Daily));
    daily.ask!(
      Passage({'id': 1, 's': 1, 'a': 1, 'en': 'Test source', 'ar': 'اختبار'}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test source'), findsOneWidget);
    expect(find.text('Quran 1:1'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('My draft'), findsOneWidget);
  });
  testWidgets('Manual location, counter and calendar', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Prime(download: false));
    Future<void> tap(String name) async {
      await tester.tap(find.text(name).first);
      await tester.pumpAndSettle();
    }

    await tap('Set location');
    await tester.enterText(find.byType(TextField).first, '25.2');
    await tester.enterText(find.byType(TextField).last, '55.27');
    await tap('Save');
    expect(find.text('Fajr'), findsWidgets);
    final prayerTime = RegExp(r'^(?:[1-9]|1[0-2]):[0-5]\d\s(?:AM|PM)$');
    expect(find.textContaining(prayerTime), findsNWidgets(6));
    expect((await SharedPreferences.getInstance()).getDouble('lon'), 55.27);
    await tap('Tasbeeh');
    await tap('Tap to count');
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap('Calendar');
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final bar = find.byType(NavigationBar);
    void checkMenu() {
      final items = find.descendant(
        of: bar,
        matching: find.byType(NavigationDestination),
      );
      expect(items, findsNWidgets(5));
      for (final name in ['Home', 'Prayers', 'Ask AI', 'Quran', 'Hadith']) {
        expect(
          find.descendant(of: bar, matching: find.text(name)).hitTestable(),
          findsOneWidget,
        );
      }
      expect(tester.getSize(bar).width, 360);
      for (int i = 0; i < 5; i++) {
        expect(tester.getSize(items.at(i)).width, closeTo(72, 1));
      }
    }

    checkMenu();
    await tester.tap(find.text('Prayers'));
    await tester.pumpAndSettle();
    checkMenu();
    expect(find.text('Sunrise'), findsOneWidget);
    expect(find.textContaining(prayerTime), findsNWidgets(6));
  });
  for (final lang in [1, 2]) {
    testWidgets('Daily tools in ${languages[lang]}', (tester) async {
      SharedPreferences.setMockInitialValues({
        'lang': lang,
        'lat': 11.25,
        'lon': 75.78,
      });
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      expect(find.text(prayerNames[lang].first), findsWidgets);
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.navigation_rounded), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.volunteer_activism_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Baqarah 2:201'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Examples use normal search, no prefabricated responses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Prime(download: false));
    await tester.tap(find.text('Ask AI'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TextField)).dy, lessThan(160));
    await tester.enterText(find.byType(TextField), examples.first.$2.first);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(find.textContaining('No supported'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    expect(find.text('${languages[2]} · In progress'), findsWidgets);
    await tester.tap(find.text(languages[1]).last);
    await tester.pumpAndSettle();
    expect(find.text(examples.first.$2[1]), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ask AI shows Arabic examples for a saved Arabic locale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'lang': 2});
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اسأل'));
    await tester.pumpAndSettle();
    expect(find.text(examples.first.$2[2]), findsWidgets);
  });
}
