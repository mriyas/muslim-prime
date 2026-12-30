# Muslim Prime

Flutter daily companion, study reader, offline search and voice app for Android ARM64. Other platforms have not been verified. Voice input uses a Pixel-compatible ARM64 native library. The interface supports eight languages. No account or inference service is required.

## Localization

Home and Ask AI share an interface language preference. English, Malayalam, Arabic, Urdu, Tamil, Hindi, Telugu and Indonesian use bundled Flutter catalogs. Arabic and Urdu use right-to-left layouts. The five newest translations are machine-assisted drafts. Have native speakers and qualified reviewers check them before distribution, especially worship instructions, fiqh and study material.

For the five new interfaces, general study text, indexed searches, voice and offline AI use the English content setting. Quran Topics and Hadith of the Prophet have separate offline editions for all five. The original Quran and Hadith study editions remain unchanged. Translated sample questions are mapped to the corresponding English search. Prayer reminders use the selected interface language. Citations, proper names, Arabic recitations, transliterations and licenses retain their source wording.

### Adding a language

1. Copy `lib/l10n/app_en.arb` to `lib/l10n/app_<code>.arb`, set `@@locale` to the language code and translate the values. Omit unfinished entries to inherit English. Keep keys and ICU placeholders stable.
2. Add the code and native label to `AppLanguage` in `lib/app_language.dart`. Flutter generates the supported locales and supplies text direction, dates and system labels for supported languages. Both menus use the same registry.
3. Run `flutter pub get` and `flutter gen-l10n`. Review `.dart_tool/untranslated.json`, then run `flutter analyze` and `flutter test`. Generated Dart files are ignored.
4. For new interface text, add a named message in the English ARB and use the generated getter via `AppLocalizations.of(context)!` or the existing `strings` getter. For static labels in the bundled lessons, quizzes, duas or example questions, map their source entries in `lib/localized_content.dart` and check `test/translated_screens_test.dart`. Use ICU placeholders and plurals for dynamic messages.

The saved preference `app.locale` uses a language code. Older `lang` values 0, 1 and 2 migrate to English, Malayalam and Arabic. Keep those content slots stable. Leave the optional content argument unset to use English content. Enabling a new study language separately requires verified source texts, search and voice support, prompt validation and migration of the remaining three-language lists. Never pass a picker index to study data.

## Illustrated worship guides

Open **Learn → Namaz & purification** for the five daily obligatory prayers, adult Janazah, Wudu, Ghusl and Tayammum. Use the numbered list to jump to a step. Al-Fatihah and Al-Ikhlas link to the existing reader and recitation practice. The guide text and illustrations are bundled. Recitation practice has separate download requirements.

The optional imam selector at the top saves locally under `worship.school` and leaves the Asr calculation unchanged. It adjusts selected prayer and purification steps. Overview shows a labeled Shafi‘i example for Fajr Qunoot. The Shafi‘i walkthrough places it after rising from the second bow, the Maliki walkthrough before that bow, and Hanafi and Hanbali walkthroughs omit routine Fajr Qunoot.

**More prayers & Qunoot** includes voluntary prayers, congregational worship, special occasions and concessions. **Fiqh & fasting** follows the saved school for Namaz, Wudu, Ghusl and Ramadan fasting. Each topic covers conditions, essentials, recommended acts and invalidators. With Overview selected, the four school chips switch the reference locally, starting with Shafi‘i. Comparing schools leaves the saved preference unchanged.

The instructional text, translations and generated illustrations await scholarly review before publication. Review the examples against the references shown in each lesson, including the [Kuwaiti Fiqh Encyclopedia entry on the wrist](https://www.fiqhpedia.org/articles/article%3Akwfe%3Av22%3Aa038?lang=en) for differences in Tayammum.

**Sujood, Masbooq & mistakes** opens illustrated examples for an omitted sitting, uncertainty about the rakʿah count, recitation prostrations inside and outside prayer, joining during Rukoo, completing all five daily prayers, a missed Fajr Qunoot, a skipped bow and rushing. Each step displays the school. Overview starts with Shafi‘i and allows temporary comparisons. The examples assume a single mistake and distinguish individual prayer from joining an imam.

**Masbooq · All five prayers** uses the full daily Fard prayer length. Choose the imam’s rakʿah and whether you joined standing, caught the bow or missed it. The count assumes that you joined before Salam, followed the rest of the prayer and the imam had no Sujood Sahw. The summary numbers rakʿahs by your own running total. The walkthrough separates the recitation order from the physical count. Review the [Hanafi recitation and seating guidance](https://seekersguidance.org/answers/hanafi-fiqh/latecomer-recitation-in-prayer/), [Maliki audible recitation](https://seekersguidance.org/answers/maliki-fiqh/on-arriving-late-to-audible-congregational-prayer-maliki/), [Hanbali latecomer passage](https://qurangallery.com/maktabah/book/622/p/1135), [Shafi‘i surah guidance](https://www.ihyaussunnah.co.uk/kutub/al-majmu/384) and [Fajr Qunoot differences](https://www.islamweb.org/ar/fatwa/print.php?id=487426).

### Fiqh review references

Review the specific cases against the [Hanafi instructions for doubt](https://seekersguidance.org/answers/hanafi-fiqh/what-should-i-do-if-i-forget-which-cycle-of-prayer-i-am-in/), [Maliki correction of an omitted bow](https://seekersguidance.org/answers/maliki-fiqh/how-does-one-correct-missing-an-obligatory-action-of-the-prayer-maliki/), [Shafi‘i guidance for latecomers](https://seekersguidance.org/answers/prayer-shafii-fiqh/what-is-the-ruling-related-to-latecomer-in-prayer/) and [Hanbali recitation prostration](https://islamqa.org/hanbali/hanbalidisciples/154029/takbir-for-sujud-tilawah/).

| School | Reading for reviewers |
| --- | --- |
| Shafi‘i | [Safinat al-Naja](https://data.nur.nu/Kutub/English/Shafi3i-fiqh_Safinat-al-naja_Ship-of-salvation_transl-Marbuqi-ar-eng.pdf) and [Ramadan fasting](https://seekersguidance.org/answers/shafii-fiqh/fiqh-fasting-ramadan-according-school-imam-shafii/) |
| Hanafi | [Wudu invalidators](https://seekersguidance.org/answers/hanafi-fiqh/could-you-please-list-all-the-nullifiers-of-ablution-according-to-the-hanafi-school/), [Ghusl intention](https://seekersguidance.org/answers/hanafi-fiqh/is-it-valid-to-make-a-conditional-intention-when-performing-a-ghusl/) and [fasting rules](https://seekersguidance.org/wp-content/uploads/2022/04/The-Fiqh-of-Fasting-According-to-Hanafi-School_Ver2022.pdf) |
| Maliki | [Al-Akhdari course packet](https://malikifiqhqa.com/wp-content/uploads/2016/03/Akhdari-packet-10-13-14.pdf) and [Ibn Abi Zayd’s Risala](https://lote.org.uk/wp-content/uploads/2023/09/Al-Risala-of-ibn-Abi-Zayd-al-Qayrawani-text.pdf) |
| Hanbali | [Introduction to Zad al-Mustaqniʿ](https://www.emaanlibrary.com/wp-content/uploads/2019/10/An-Introduction-to-Zad-al-Mustaqni-Imam-Ibn-Qudama-al-Mawdisi.pdf) and [differences on cupping during fasting](https://islamweb.net/en/article/154211/Hijaamah-Cupping-for-the-fasting-person) |

## Offline recitation practice

English:
This Quranic Teacher is an artificial-intelligence model that may make mistakes.
It is intended for assistance only and must not be relied upon. It is not a
replacement for a proficient, authorized teacher, because the Quran is only
received through oral transmission (mushafahah).

العربية:
هذا المعلّم القرآني نموذج ذكاء اصطناعي قد يخطئ؛ فهو للإعانة فقط ولا يُعتمد عليه، وليس بديلاً عن معلّمٍ مُتقِنٍ مُجاز؛ لأنّ القرآن لا يُؤخذ إلا بالمشافهة.

ഈ നിർമിതബുദ്ധി മാതൃകയ്ക്ക് തെറ്റാം. ഇത് പരിശീലന സഹായം മാത്രം. ഇതിനെ ആശ്രയിക്കരുത്. ഖുർആൻ വാമൊഴിയായി നേരിട്ട് പഠിക്കേണ്ടതിനാൽ പ്രാവീണ്യവും ഇജാസത്തുമുള്ള അധ്യാപകന് പകരമല്ല ഇത്.

Use **Tajweed & pronunciation** under an ayah in list mode, tap an ayah in Mushaf, or open **Study studio → Recitation check**. Tajweed is the default there. Choose Transcript for the original Whisper word check. The one-time 390 MB [Ebabil ONNX export](https://huggingface.co/Sojo-JustHuman/ebabil-tecvid-onnx) of [Quran Muaalem](https://huggingface.co/obadx/muaalem-model-v3_2) is verified before use. See assets/muaalem-LICENSE.txt and NOTICE for QML 1.0 conditions, including the advisory, free access and advertising restrictions. No microphone recording is saved or sent to a server. Download the relevant surah separately for offline listening.

**Listen as I recite** is the microphone in the Quran toolbar beside Auto-scroll. Tap it to begin at the current ayah in Mushaf or list mode. The meter responds to your voice. The blue marker follows an unscored word. On reaching the third visible line the reader glides up, keeping the preceding line in view. If the listener loses its place it compares recent sounds with the Arabic words visible on screen, including when you repeat an earlier line. When several words are visible, a jump after a gap requires two consecutive matching words. Similar passages keep the reader in place until further speech distinguishes them. Completed words use six colors. Above 95% is deep green, 85–95% light green, 60–84% orange, 45–59% light red, 20–44% red and below 20% bright red. Low scores keep listening. Use the pinned Previous chapter and Next chapter buttons to start at the first ayah of another surah. The stop icon ends listening and keeps the colors on screen. All words lists the passage in Quran order. AI missed marks words the listener passed without a grade and excludes them from mistake counts. Tap any list entry to hear and practice it. Practice records a single word with the same offline model and shows its result separately. Done dismisses the summary until new results arrive. The last detected word, grades and separate practice results are saved locally. The checklist beside Resume recitation opens saved results manually. Tap the microphone to continue at the saved word. Selecting a different ayah starts there and keeps earlier grades.

**Pause for spoken corrections** is optional in Recitation check. When enabled, two overlapping windows must agree on a match below 30% before the microphone pauses for an example. Repeat the word alone. A match above 95% resumes practice at the next word. For spoken examples download the Mishary Alafasy surah in the reader. The player clips a word from its downloaded EveryAyah recording using [cpfair/quran-align](https://github.com/cpfair/quran-align) timings from 2016-11-24 ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), filtered and reindexed by `tool/word_audio.py`. Word boundaries are estimates. When a clip is unavailable the app uses the installed offline Arabic voice, which may pronounce Quranic text imperfectly. Without either audio source, follow the highlighted word. The rolling buffer is held in memory. The alignment estimates word matches from phonetic symbols, can miss errors or flag correct words, and is sensitive to noise and recitation speed.

**Tajweed & pronunciation** opens Recitation check at the selected ayah. Continuous listening is on by default in hands-free mode. To see the full pronunciation and Tajweed report, turn off Continuous listening and pause after each group. The detailed exercise checks the complete recording, then requests individual word retries or moves to the next prompt. Disable Hands-free practice for manual controls.

The model recognizes phonetic symbols from 16 kHz audio. Practice the displayed group of up to eight words, starting fresh and stopping at its end. These groups are exercises, not recommendations about where to pause during worship. The app aligns the unprompted output to [quran-transcript](https://github.com/obadx/quran-transcript) 0.11.0 default Hafs murattal targets. Pronunciation is matched symbols divided by aligned symbols including insertions, excluding uncertain words. Tajweed is the number of matched supported rule spans out of those evaluated. Some pause-length alternatives are accepted. Low-confidence or unrelated recordings may receive no grade. The estimates are uncalibrated. The sound model does not measure tongue position, exact durations or every articulation quality. Different valid readings can receive mismatches. Practice cues include [nasal and merging rules](https://madrasahonline.org/wp-content/uploads/2021/06/Tajweed-Final-Nov-2020.pdf#page=98).

To rebuild assets/hafs.gz and assets/hafs_words.gz install quran-transcript==0.11.0, place the model's original vocab.json in .runtime/mua and run python3 tool/hafs.py. Keep the unmodified Tanzil text and source notices.

## Daily companion

On **Home**, tap **Set location** and choose a one-time location fix or enter latitude and longitude in decimal degrees. West and south are negative. Save the settings. The coordinates are kept in device preferences. **Prayers** → settings lets you change them or clear the location and alerts. Use the phone’s local time zone and update the saved position after travel. The default is Muslim World League with standard Asr. Select your local method and check against your mosque. At extreme latitudes some dates can have no calculable timetable.

**Show place name** displays the nearest named area in Prayer settings, Prayers and Qibla. It defaults to on for new and previously saved locations. If you turned it off and saved, it stays off. Use the pencil to edit coordinates or **Preview place name** to check a manual entry. With lookup enabled, the app sends the coordinates and selected language to the configured geocoder. Saving a place in the introduction stores its name locally for offline display in the selected language. Saving different coordinates, turning off place names and saving, or clearing the location removes that name. Turn the switch off to keep coordinates local. If a lookup fails, the coordinates remain visible and you can retry in Prayer settings. Prayer times and Qibla work offline either way.

- The next prayer skips sunrise. Times are in 24-hour format. Android uses the rotation vector sensor and magnetic declination for Qibla. Hold flat in portrait away from metal. Without a live heading, orient the top of the phone to true north.
- On Android, open **Prayers → Adhan alarm guide** to check permissions, choose prayers and see the next scheduled prayer alert. **Test Adhan now** sends a short notification to check sound without changing the schedule. See the [setup guide with Android screenshots](docs/adhan-alarms/README.md).
- Tap the bell beside each desired prayer and allow notifications. Tap the highlighted name under **Prayers → Adhan Sound** to preview recordings, download them for offline use or select a saved recording. The switch at the bottom of the sound page is on by default. Early reminders and alerts with Adhan switched off use the system notification tone. Android notification channel settings, volume and Do Not Disturb can limit or silence playback. Allow exact alarm access for timely delivery. Delayed alarms more than ten minutes late are skipped.
- At a scheduled prayer, a media playback foreground service plays the local Adhan with the screen locked, even after the app closes. Tap **Stop audio** on the notification to end it early. Playback uses notification volume. Android handles custom notification tones, restricted sound modes, boot catch-up and alerts where the system prevents the service from starting.
- On Android, open Home → Widgets in the app or long-press the launcher background and choose Widgets → Muslim Prime. Prayer times highlights the next prayer. In Play Quran, tap the surah name to pick and play directly on the launcher. Use the previous, play/pause and next controls without opening the app. The progress bar shows elapsed and remaining time for the full surah. Remaining time uses estimated verse lengths until the recordings load. Regenerate the timing index with `python3 tool/widget_times.py` when updating recitation clips. Today’s ayah opens the passage, and Share opens its video editor. The prayer widget and alarms use a rolling 35-calendar-day schedule refreshed on opening the app. Reopen after time zone changes, travel, force stop or changing alarm permissions.
- Calendar shows the Hijri equivalent and prayer timetable for a selected Gregorian day. Set a local moon-sighting correction of up to two days either way. Dates follow civil midnight.
- Open **Tasbeeh** to count a phrase or follow a guided sequence. Morning and evening Adhkar have separate daily counters. Tap a dua or the daily verse to view the original record with translations, source and reading controls.
- On Android, tap **Share** on **Verse of the day** or **Share verse video** under any ayah. In Mushaf, tap the ayah and choose **Share verse video**. Choose Moonrise, Sunset or Aurora, then use **Text → Arabic** for the Quran font, size and color. The editor starts with the reader’s font.
- Under **Advanced → Ayahs**, add the next ayah or enter a range such as `2:253–256`. Separate individual references with commas, for example `2:253, 2:256`. The video plays each selected ayah once in Quran order, at normal speed, and ends with the last recording. Only the background loops. The Arabic surah name and reference update with the current ayah.
- **Advanced → Translation** accepts one or two selections. English, Malayalam and Hilali & Khan are included offline. Choose **More translations** for [QuranEnc](https://quranenc.com/en/home/api/). This downloads a catalogue and requests the selected chapters for online editions. Text appears without footnotes. Short translations remain on screen while longer ones advance in phrases. The app uses quran-align timing estimates for Alafasy and Husary, interpolating missing word times. Husary timestamps come from the 64 kbps edition. The audio is the reader’s original 128 kbps recording, downloaded from EveryAyah when uncached.
- Every MP4 includes the reciter credit and Muslim Prime watermark. Tap **Generate video** to render once and follow progress. An optional native ad can appear while rendering. The preview opens as soon as generation finishes. When ready, play or scrub the exported MP4 on the same screen. **Save to Gallery** stores it under **Movies/Muslim Prime**. Tap **WhatsApp** to select My status or a chat, or **Facebook** or **Instagram** to choose an available destination. **Share video** opens the Android chooser, which also appears if the selected app is unavailable. The app never posts automatically.
- The [Assabile Adhan catalog](https://www.assabile.com/adhan-call-prayer) supplies the 259 entries in `assets/adhan-catalog.json`. [Ahmed Al-Haddad, Egypt](https://media.assabile.com/assabile/adhan_3435370/f30b7631d625.mp3) is bundled and is the fallback if the selected file is lost or damaged. Other previews and downloads contact Assabile only on request. Entries without a listed country remain unassigned. Source entry 228 has no listed duration and may fail audio validation.

## Tasbeeh

Open **Home → Tasbeeh**. In **Manual**, say the displayed phrase and tap anywhere on the bead ring once. Manual counting works offline without microphone access or an account. Green beads show completed repetitions and gold marks the next one. Each phrase and sequence resumes independently. Counts from earlier versions remain in **Free count** with their original target.

On Android, choose **Voice count** and allow microphone access. Repeat the displayed Arabic phrase continuously at a comfortable pace. Short repetitions can run together. The number may advance by several beads at once as each group is checked. The existing speech model (about 32 MB, downloaded once) runs on the device. Audio and transcripts stay in memory during processing. Only progress and counter settings are saved.

- The microphone stays on as the guided steps advance. **Free count** listens for the built-in phrases. Enter personal phrases in Arabic for voice matching.
- For a repeating short phrase the counter compares the sound of successive repetitions with the recognized words. A later match can confirm earlier repetitions in the same run. If the words are unclear, **Unverified** lets you add the proposed group once or dismiss it with ×. Confirm only if the number and phrase are right.
- Use **Stop listening** to turn off the microphone and finish checking the last group. **Manual** switches immediately and discards any unprocessed speech. Changing phrases, leaving the screen, backgrounding the app or completing a sequence also stops listening. The microphone stays off when you return.
- Noise, accents, changes in speed and long phrases can affect recognition. Check the displayed count and use **Undo** or **Manual** to correct it.

### Counter controls

- **All** opens the sequences and 16 individual phrases. Use **+** to add up to 20 personal phrases. Tap the goal below the ring to choose a preset or type a number. Zero means no limit. Individual counters keep counting through successive rounds.
- Guided sequences move to the next phrase automatically and stop at the end. Tap the highlighted step numbers to change sequences. **Undo** can step back to the previous phrase. **Reset** clears only the current position after confirmation. **Start again** starts a new sequence and keeps the completed one in the totals.
- Tap the daily progress card for a breakdown by phrase, the last seven days, 30-day activity and milestones. Tap **Daily goal** there to change the initial 100 repetitions to a personal target for one phrase or all phrases. A new local day resets today's tally while keeping unfinished counts. Older counts without dates contribute only to the all-time total.
- Sound and vibration can be toggled separately. Full screen expands the tap area and keeps Android awake. With a keyboard, Space or Enter counts, Backspace undoes, F toggles full screen and Escape exits full screen.

The interaction and morning/evening grouping follow the [Assabile tasbih counter](https://www.assabile.com/dua/tasbih-counter). Muslim Prime stores progress in its own device preferences. The after-salah choices follow [Muslim 597a](https://sunnah.com/muslim:597a), [Muslim 596a](https://sunnah.com/muslim:596a) and [Abu Dawud 5065](https://sunnah.com/abudawud:5065). The bedtime sequence follows [Bukhari 6318](https://sunnah.com/bukhari:6318).

## Daily Challenge

Open **Home → Daily Challenge** for ten untimed questions. Everyone on the same app version gets the same set until 00:00 UTC. The app saves each answer locally. Return to continue an unfinished round, or tap a completed round to see the score and review mistakes. Completing consecutive days builds a streak. Practice replays leave the first score and streak unchanged. **Copy score** copies a spoiler-free result to the clipboard.

Use **50/50** once per round to remove two incorrect options. Tap a source after answering to read the Quran passage or HadeethEnc report in the study library. For the listening question, **Listen** uses a saved recitation if available and otherwise requests the ayah from EveryAyah. Select **Use a text question instead** to finish entirely offline.

The format and some factual references draw on [Assabile’s daily quiz](https://www.assabile.com/quiz#jouer). Muslim Prime assembles its own localized questions on the device. It does not contact Assabile or send scores to a server. The short ayah pairs come from the bundled [Tanzil](https://tanzil.net/) text. Run `flutter test test/daily_challenge_test.dart` after updating the question pools or study database. New translations and religious study prompts should be reviewed before publication.

## Quran Topics

Open **Home → Quran Topics** and search by topic in any supported language or by a highlighted Arabic word. Swipe the group filters to narrow the list. Open a topic to read the Arabic and its meaning, play one ayah or choose **Listen to all**. The audio bar returns to the current verse. Both reciters use saved Quran recordings first and stream uncached verses from EveryAyah.

The [Assabile topic index](https://www.assabile.com/quran/topics) supplies the groupings, 228 topics and 10 reading occasions. The 12,722 links include complete surahs for the occasions. Gold marks the words highlighted in the source when available. Some passages relate to a topic without naming it. **Assabile** opens the original page for additional context, including subtopics and hadith references. Searching and reading work offline.

Arabic readers see Al-Muyassar. English and Malayalam use the existing study editions. The following [QuranEnc.com](https://quranenc.com/en/home) editions include the complete translation and footnotes for all 6,236 ayahs.

- [Urdu, Muhammad Junagarhi](https://quranenc.com/en/browse/urdu_junagarhi) 1.1.3
- [Tamil, Omar Sharif](https://quranenc.com/en/browse/tamil_omar) 1.0.4
- [Hindi, Azizul Haq Al-Omari](https://quranenc.com/en/browse/hindi_omari) 1.1.5
- [Telugu, Abdurrahim ibn Muhammad](https://quranenc.com/en/browse/telugu_muhammad) 1.0.9
- [Indonesian, Ministry of Religious Affairs](https://quranenc.com/en/browse/indonesian_affairs) 1.0.1

For updates, save the Assabile index in `.runtime/topics.html` and the public topic pages in `.runtime/topic-pages/<slug>.html`, with subsequent pages named `<slug>-2.html`, etc. Save the [QuranEnc catalogue](https://quranenc.com/api/v1/translations/list) in `.runtime/topics-editions.json` and its five SQLite ZIP exports in `.runtime/<edition_key>.zip`. Run `python tool/quran_topics.py` with Python 3.11+ from the project root. The importer checks verse counts, word positions and edition IDs against `assets/study.gz`. Maintain translated labels and search terms in `assets/topics/index.json` and run `flutter test test/quran_topics_test.dart`. Review labels with native speakers and check for publisher updates before release.

## Hadith of the Prophet ﷺ

Open **Home → Hadith of the Prophet ﷺ** or the **Hadith** tab. Browse popular topics, the seven main categories and their subtopics, or search by topic, text, explanation, grade or attribution. Enter a HadeethEnc ID such as `4560` or a reference such as `Bukhari 1` or `Muslim 1907`. Collection searches match explicit numbered citations in the Arabic bibliography. A plain number always refers to a HadeethEnc ID.

The offline library includes 3,582 reports and 493 topics from [HadeethEnc.com](https://hadeethenc.com/en/home). Parent topics count each linked report once. Eight reports have no assigned category and remain searchable. The daily selection uses reports graded صحيح with a translation and explanation in the selected language. Open a report to see its wording, published grade, attribution, explanation, available lessons, Arabic word meanings and references. A translation can use an earlier Arabic revision. The reader pairs it with the Arabic wording from the same export and displays the edition dates and revision numbers.

| HadeethEnc edition | Export date | Reports | Explanations |
| --- | --- | ---: | ---: |
| Arabic | 2026-12-25 | 3,582 | 3,582 |
| English | 2026-06-02 | 2,328 | 2,328 |
| Malayalam | 2026-06-02 | 920 | 854 |
| Urdu | 2026-06-02 | 2,220 | 2,215 |
| Tamil | 2026-06-19 | 737 | 737 |
| Hindi | 2026-08-28 | 2,314 | 1,325 |
| Telugu | 2026-06-02 | 854 | 854 |
| Indonesian | 2026-06-02 | 2,260 | 2,254 |

The translation and explanation each use the selected edition when available, then English, then Arabic. Section labels identify the displayed language. Grades and attributions retain their publisher wording, including Arabic in some translated editions. The previous 3,213-report study reader is still available from **Ask AI** and from the bottom of the topic directory when the study database is ready.

Choose **All hadith** to browse all 3,582 bundled reports, including those without a topic. Topic browsing, reading, references and search work entirely on the device. Publisher credits are plain text. Copied hadith answers retain the report ID without adding a URL. [Assabile’s index](https://www.assabile.com/hadith/topics) supplies topic search aliases and the popular topic order during preparation. The full 78,263-record Assabile collection is outside this offline edition.

To rebuild, place the [topic index](https://www.assabile.com/hadith/topics) in `.runtime/hadith/topics.html` and the eight publisher SQLite ZIPs in `.runtime/hadith/<code>.zip`. Run `python tool/hadith.py` with Python 3.11+ and `flutter test test/hadith_test.dart`. Review publisher updates, checksums and the app-supplied topic labels in `tool/hadith_labels.txt` before distribution. Follow the [publisher’s terms](https://hadeethenc.com/en/home) and report translation issues to HadeethEnc.com.

## 99 Names of Allah

Open **Home → 99 Names of Allah**. Search by number, Arabic name, transliteration or meaning. Tap a name for its offline pronunciation. Choose a reciter to hear a complete ayah using a saved Quran download or an internet connection. Gold highlights mark the relevant Arabic words. **Related verses** highlights a phrase illustrating the meaning when the name itself is absent.

Tap **Play All** to hear all 99 names offline in order. The list scrolls to keep the current name highlighted. Use **Pause** and **Resume** to continue from the same spot. Searching or opening a name pauses playback. Resuming clears the search and returns to the current name.

The catalog follows [Assabile’s list](https://www.assabile.com/asma-ul-husna), beginning with Allah and placing As-Samad after Al-Wahid. It uses selected references from the name pages, additional matches for Allah from the bundled Quran, and separately selected passages for the 27 names without direct references. Meanings in English, Malayalam and Arabic and the related passages await scholarly review. Each verse row in `assets/names/catalog.json` starts with a one-based Quran ID followed by zero-based word positions in the unchanged Arabic text of `assets/study.gz`, including any opening basmalah in the word count.

The [individual pronunciations](https://github.com/soachishti/Asma-ul-Husna) use source clips 0–66 and 68–99 in catalog order. The distribution includes the [recordings’ license](assets/names/LICENSE.txt). Run `python tool/name_stickers.py` to regenerate the four static packs and their tray icons after changing Arabic names. The **WhatsApp stickers** shortcut shows all four packs. **View sticker pack** opens the selected name’s pack with its sticker first in the preview. WhatsApp confirms each pack separately.

## Travel and pilgrimage

Open **Home → Travel & pilgrimage** in English, Malayalam or Arabic.

- **Nearby mosques** searches within 1, 3 or 5 km. Searching sends coordinates rounded to three decimal places to Overpass for [OpenStreetMap](https://www.openstreetmap.org/copyright) data. Results depend on map coverage and show straight-line distance. Save places for offline viewing. Directions open Google Maps.
- **Halal scanner** uses [bundled ML Kit text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) on Android to read Latin-script labels from a camera or image. Images open a report automatically. Check the extracted text or type ingredients, then tap **Check ingredients** or the keyboard’s Done key. The limited keyword list also recognizes some Arabic and Malayalam terms. The report separates common negative claims, E and INS codes, source questions and other recognized terms. It can still miss unfamiliar ingredients and misread wording. Check certification and ask the producer about sources, even when nothing is flagged. See the [IFANCA ingredient guide](https://ifanca.org/resources/halal-shoppers-guide-to-ingredients/).
- **Travel planner** previews prayer times and Qibla offline for a preset or custom location. Verify the UTC offset for the chosen date, including daylight saving. Saving a destination leaves your home location and alerts unchanged.
- **Umrah** and **Hajj** keep independent offline checklists and seven-count Tawaf and Sa’i counters. Hajj covers Tamattuʿ. Use these as reminders alongside your group's guidance for timing, exceptions and individual circumstances. See the [Saudi Ministry guide](https://media1.haj.gov.sa/storage/uploads/EN-117.pdf#page=10) and [Islamic Relief Hajj guide](https://www.islamic-relief.org.uk/resources/knowledge-base/five-pillars-of-islam/hajj/step-by-step-hajj-guide/).

## Learn

Open **Home → Learn**. The four paths each have six short lessons in English, Malayalam and Arabic. Choose a path or continue the most recent unfinished lesson. Answer the check correctly to mark a lesson complete. A missed answer can be retried. Scores and progress are shared on this device across the three languages.

- **Children** uses everyday situations to practise kindness, greeting, gratitude and patience.
- **Arabic** has a 28-letter board, letter recognition practice, short vowels and vocabulary.
- **Tajweed** introduces natural madd, ghunnah, qalqalah, izhar, ikhfa and idgham. Compare the example with the reciter and check pronunciation with a teacher. The app does not grade speech.
- **Seerah** presents six events from the Prophet’s life in chronological order. The linked ayat provide context for the lessons. Historical details also draw on the [PBS timeline](https://www.pbs.org/muhammad/timeline_html.shtml). The reading guides use [An Introduction to Tajweed](https://d1.islamhouse.com/data/en/ih_books/single2/en-tajweed-sahih-international.pdf) and the [Quranic Arabic Corpus phonetic guide](https://corpus.quran.com/documentation/phonetic.jsp).
- **Quizzes** offers a six-question quiz for each path, ten randomly selected letters, or twelve mixed questions. Repeat missed questions without changing the best full-quiz score.

Lessons and quizzes work offline. Tap a Quran reference for the full passage, translation, commentary and existing passage-specific assistant. Listen plays one ayah with the reader’s selected reciter. It uses a saved recitation if present and otherwise requires connectivity. Download the relevant surahs in Quran before going offline.

## Study studio

Open **Home → Learn → Study studio**. The personal tutor prioritizes unanswered mistakes in the selected subject, then unfinished lessons, then older practice. Subject, recent lesson IDs and missed questions are stored locally. Choose **Ask about ayah** for the existing offline assistant, which receives the selected passage and your question. Lesson history, transcripts and commentary stay outside the model prompt.

- **Recitation check → Transcript** accepts a reference such as 1:2. Listen to a whole ayah, then recite the displayed group of up to eight words. The Arabic Whisper model used by Ask AI needs its initial download. The microphone stops on a pause, manual finish or the 25-second limit. Word comparison tolerates some spelling variations. Gold indicates an unmatched reference word. Mistakes in speech recognition and spelling can change the results. A teacher should assess pronunciation, timing and Tajweed. The app remembers the most recent section needing review and the last ayah, without storing recordings or transcripts.
- **Scholarly library** compares [Arabic Al-Mukhtasar 1.0.0 from QuranEnc.com](https://quranenc.com/en/browse/arabic_mokhtasar) with Al-Muyassar, Malayalam Al-Mukhtasar and the annotated Hilali & Khan translation. Search commentary by keyword or enter a verse reference. Switch to Hadith for commentary search or HadeethEnc report IDs. Keyword search shows up to 40 matches. The books are available offline. To rebuild the added edition, place the publisher's Arabic SQLite export in `.runtime/arabic_mokhtasar.sqlite` and run `python3 tool/mukhtasar.py`. Check for publisher updates before redistribution.

## Duas by occasion

Open **Home → Duas**. Tap **All occasions** to jump to a group, or search by title or reference in English, Malayalam or Arabic. Use the Morning and Evening buttons for the existing daily counters. Each entry opens a full offline source with reading, saving and passage-specific questions. Several neighboring verses can form one prayer, so 68 references do not represent 68 separate prayers.

The categories draw on [Daily Essential Duas](https://duaandazkar.com/wp-content/uploads/Daily-Essential-Duas.pdf), [Alim daily duas](https://www.alim.org/duas/daily-duas/) and [Alim morning and evening](https://www.alim.org/duas/daily-duas/morning-evening/). The catalogue links to the app’s own Quran and HadeethEnc records. It includes related practices and does not reproduce the entire external collections.

## Fasting and giving

On **Home**, open **Fasting & giving**. With Ramadan mode active, the card moves under the prayer countdown and reads **Ramadan mode**. Auto follows the adjusted Hijri calendar. Choose On or Off to override it. The 30-day timetable uses the saved location, calculation method and device time zone. Check local times after traveling.

- Select a date and mark a fast, a make-up fast, a day to make up or an exemption. Tap the selected option again to clear it. The remaining count is the difference between logged days to make up and logged make-up fasts, floored at zero. It is a personal record.
- For the annual Zakat estimate, select one currency and enter the eligible asset values, allowable deductions and current local nisab in that currency. The app uses no live prices. Confirm the lunar year before calculating. The estimate uses 2.5% of net eligible wealth when it reaches nisab and rounds to the nearest hundredth. Consult a scholar for eligibility and differences in method. Reference: [Islamic Relief UK Zakat calculator](https://www.islamic-relief.org.uk/giving/islamic-giving/zakat/zakat-calculator/).
- Charity records are manual. Enter donations already made and review monthly and all-time totals by currency. Tap a record to edit it or use its delete icon to remove it. No payments are sent. Calculator fields are temporary. Saved donation details use the same local preferences as the journal and are excluded from AI prompts.

## Spiritual growth

Open **Spiritual growth** from Home or Prayers. Tap the five prayer icons to check or undo each prayer. A ring under each weekday shows that day's progress. Tap a date or use the calendar for earlier days. Check-ins are manual and independent of alarms.

- Add a daily habit with **+**. Tap its name to mark it done. The seven bars show the last week through the selected day. The menu lets you rename or remove a habit while keeping past check-ins.
- Select one feeling per day. Tap it again to clear it. Use the pencil to write or revise a reflection. Save an empty entry and confirm to delete it. **Journal** searches by date, mood or text. Tap a dated heading to revisit the day.
- Today's reading and remembrance card uses existing Adhkar counts and the Khatam plan.
- **My library** includes Quran bookmarks, ayah notes and saved Hadith. Expand a passage to save or unsave it. Removing a bookmark keeps any associated Quran note until you clear it in the reader.
- Tracking and journal entries use local app preferences. They are excluded from the model prompt. They are not separately encrypted. Device backups may include them. Clearing app data removes these records.

## Quran library

The Arabic typeface chosen in the Quran reader also applies to the daily verse, Duas, Adhkar, Hadith, Arabic tafsir, saved passages and Arabic source excerpts in Ask AI. Each screen keeps its own text size. Words that require unsupported diacritics use the reader’s fallback font.

Open Quran from Home or Ask AI. Search by surah, Arabic name, number or reference such as 2:255. Open a juz, continue from the last visible ayah or use the open-book icon for Mushaf mode. Each surah flows as continuous Arabic with inline ayah numbers. Line breaks adapt to screen width and font size. The header retains the Medina page and juz references.

- The text icon opens the font previews, size, list and Mushaf modes, reciter and translation choices. List mode can show English and Malayalam together. Expand translator notes or tap Study for the full existing translation and tafsir controls. Synthetic speech there is a reading aid.
- The down arrow starts hands-free scrolling. Adjust speed with the slider. Tap the text, pause or leave the app to stop. The reader holds the last screen briefly at each boundary, then advances automatically. Android keeps the display awake during auto-scroll. Recitation uses separate ayah following and takes over when playback starts.
- Tap the play button to stream the current surah from the selected ayah. Select a reciter under Downloads and download individual surahs for offline playback. Stay in the Quran library while downloading. A canceled transfer retains completed ayahs. Tap the checked icon to remove a completed download. Only the selected reciter's files play. The reader controls playback and leaving the reader stops it.
- Long-press Arabic for English word glosses. Tap for study, private notes, bookmarks and memorization. Reveal a hidden verse and choose Again or Recalled to schedule review in Plan. Review intervals are ten minutes on a miss, then 1, 3, 7, 14 and 30 days on successive recalls. Khatam divides the remaining ayahs by the days through the deadline. Open the suggested range and tap an ayah to mark progress through it, or use the button at the end of a surah. Listening and scrolling alone do not count.
- Arabic and translations remain in the existing local database. Page and juz boundaries from [Tanzil metadata v1.0](https://tanzil.net/docs/quran_metadata) (CC BY) are converted to verse IDs. English glosses from [QuranWBW](https://quranwbw.com/) via [tezcane/data-quran](https://github.com/tezcane/data-quran/tree/b17fc7745091497d394f509e6b1fc21bf946732c) are stored in verse order, using the four opening glosses where the text includes a prefixed Bismillah. Four two-token expressions are displayed as pairs. Word meanings are learning aids, not full translations. Recitation links use [EveryAyah](https://everyayah.com/) for Mishary Alafasy and Mahmoud Al-Husary. Confirm redistribution rights and review alignment, recitations and typography with qualified readers before public release. The fonts Amiri Quran, Noto Naskh Arabic, Lateef and Scheherazade New are distributed with their SIL OFL notices in assets.
- Three further faces come from [Quran Fonts](https://quranfonts.com/). The default [QPC Hafs V22](https://quranfonts.com/font/qpc-hafs/) is the unmodified King Fahd Complex font with its embedded license and a copy in assets. [Digital Khatt V2](https://quranfonts.com/font/digital-khatt-v2/) and [V1](https://quranfonts.com/font/digital-khatt-v1/) are New Madina and Old Madina, respectively (SIL OFL 1.1). These two files lack U+06EA and U+06EB. In 11:41 and 12:11 the reader uses Amiri Quran for affected words. QPC Hafs and KFGQPC Nastaleeq can display placeholder circles for certain Quran marks including U+06DF. The reader uses New Madina or Amiri Quran for these words. This leaves the original text unchanged. An existing font choice is retained.
- The personal-use APK also includes [KFGQPC Nastaleeq](https://quranfonts.com/font/kfgqpc-nastaleeq/), Me Quran (noncommercial use only), Digital Khatt IndoPak (SIL OFL), KFGQPC Basmala and Symbols, three Surah Name faces and Juz Name. Check redistribution permissions for the decorative fonts before publishing. The separate QuranWBW IndoPak Nastaleeq file requires written notice and is excluded. Text remains in Tanzil Uthmani orthography. Digital Khatt IndoPak falls back to Amiri Quran on whole words with unsupported marks.
- The reader uses the Basmala and Symbols artwork only for the standard opening. Al-Fatiha keeps its first ayah number, At-Tawbah has no opening, and 95 and 97 retain the shadda in text. The three Surah Name faces are used in the library, list and page views. Juz and quarter boundaries and sajda verses come from Tanzil metadata. QPC Hafs supplies the gold ayah numbers. All artwork is display-only.
- To regenerate the metadata after rebuilding the database, put Tanzil quran-data.xml in .runtime/pages.xml and the pinned repository's word/word.json and word-translation/en-word.json in .runtime under their basenames. Run `python3 tool/quran_pages.py`, format lib/quran_data.dart and run `flutter test test/quran_test.dart`.

## Study and voice

Open **Ask AI** for the study workspace including search, voice, language, filters, sources and the offline model controls. The Quran tab opens the reader and the Hadith tab opens the topic browser.

Choose a language. Browse 114 chapters or 3,213 hadith reports. Type a reference such as 2:255, ٢:٢٥٥ or HadeethEnc 1751. Try “What does the Quran say about debt?”, “പലിശ” or “حديث الصدقة”. The examples submit the same search as typed or transcribed text. They contain no preset answers or references. Quran passages include an optional Quran.com link. Hadith reports show their source in the app. Use the information button for edition details.

The first launch downloads a 23,203,878-byte English search model and vocabulary plus a 32,152,673-byte multilingual speech model. SHA-256 and lengths are checked before files enter the app cache. Once ready, the models work offline. Text search and reading also work without the downloads. Clearing app data removes cached files. The 12 MB compressed database expands to about 45 MB on first launch. Total installed storage exceeds 100 MB.

Tap the mic, grant microphone access and speak in the selected language. Pause to finish or tap stop. Each turn is capped at 25 seconds. The app displays the transcript and reads the generated explanation, computed count or a matching passage, depending on the selected mode. Try “next”, “explain” and “repeat” after a passage, or the corresponding commands “അടുത്തത്”, “വിശദീകരിക്കുക”, “വീണ്ടും” and “التالي”, “اشرح”, “كرر”. The last eight questions are held in memory. Microphone audio is processed in memory. The app uses local Android voices and can use the separate [eSpeak NG engine](https://f-droid.org/en/packages/com.reecedunn.espeak/) if the selected voice is missing. On a new phone install eSpeak, open it once to extract voice data and restart Muslim Prime. No default engine change is necessary. Synthetic speech is a reading aid, not a verified Quran recitation. Check transcripts and names before relying on results.

## Quran and Hadith study

Open **Ask AI** to search the two collections. Tap **Ask about ayah** in the Quran list or tap an ayah in Mushaf mode and choose that action. In a Hadith or devotional reading, expand the source and choose **Ask about this**. Each text or voice question in that view uses only the selected passage. Back returns to the reader. Up to eight questions and answers are kept while the passage view is open. The English answer includes an AI paraphrase. Arabic and Malayalam show the source wording selected by the model. Commentary remains available in the reader and is excluded from model evidence.

## Optional offline answers

On an Android ARM64 device, tap **Download offline AI** once (1.11 GB) and wait for **Offline AI answers** to appear. A preloaded verified model is detected automatically. The switch lets you compare answers with search alone. Disabling generation does not delete the weights. The model uses local CPU inference and can take tens of seconds per question. The app rechecks the model on launch.

The generator uses [Qwen3-1.7B Q4_K_M](https://huggingface.co/unsloth/Qwen3-1.7B-GGUF/tree/d7f544eead698dbd1f15126ef60b45a1e1933222) with [llama.cpp b7300](https://github.com/ggml-org/llama.cpp/releases/tag/b7300). It sees up to four retrieved excerpts and the current question. The app checks a phrase from its response against those excerpts, ignoring whitespace, Arabic vocalization and joiners, and displays the original matching source line. Excerpts may be shortened. The number beside the answer comes from the matched record. A quotation match does not verify the explanation. The app withholds unmatched generations. Questions that retrieve no relevant passage may go unanswered.

## Sources

- [Tanzil](https://tanzil.net/) Uthmani text v1.1. Original copyright notice is in the database and accessible in the source sheet. All 6,236 verse keys must match every edition.
- [QuranEnc](https://quranenc.com/) English Rowwad 1.0.22, Malayalam Kunhi 1.0.3, Arabic Al-Muyassar 1.0.1, Malayalam Al-Mukhtasar 1.0.0 and English Hilali & Khan 1.1.3. English has an annotated second translation and access to Arabic tafsir. The English edition is not a full English tafsir.
- [HadeethEnc](https://hadeethenc.com/en/home) publisher SQLite exports. The Arabic snapshot dated 2026-10-14 supplies all 3,213 current records marked exactly صحيح. This conservative filter excludes other grades, including good reports and variants of sahih. The English and Malayalam snapshots dated 2026-06-02 supply 2,098 and 840 matching translations respectively. 775 of the Malayalam translations have explanatory text. Browsing retains the original Arabic where translations are missing. Free searches prioritize entries with text in the selected language. IDs are HadeethEnc identifiers. This is a selected collection, not the complete Bukhari and Muslim books.
- [Quranic Arabic Corpus v0.4](https://corpus.quran.com/download/) by Kais Dukes supplies the proper-name annotations. The original file is bundled verbatim in gzip form. The information panel carries the copyright notice. The alignment tool infers language aliases from verse overlap. The app also generates common Latin spellings from the annotated Arabic lemmas and skips ambiguous generated spellings. It counts matching annotation positions at runtime, deduplicating verse references separately. Only recognized single-name requests for the whole Quran are supported. Aliases may be missing or ambiguous. This method counts named occurrences, excluding pronouns and indirect references.
- The full offline pack uses the publishers above. Read the [Quran Foundation terms](https://api-docs.quran.foundation/legal/developer-terms/) and [Sunnah.com developer policy](https://sunnah.com/developers) before any replacement.

## Search and limits

The local index combines multilingual term matching with 384-dimensional quantized English MiniLM passage vectors. Only the English corpus has semantic embeddings. Arabic and Malayalam use lexical retrieval with normalization and selected word variants. No new foundation model was trained. A search hit does not establish a ruling. Unsupported or hostile prompts may be declined, but filtering and relevance are imperfect. The system cannot answer every Islamic question, issue personal fatwas, reliably synthesize multi-source rulings or resolve disputed interpretations. Have qualified scholars and native speakers assess the content and retrieval before release. Update snapshots and notices in line with publisher conditions, report translation issues to the publisher and retain attribution. Do not add inappropriate advertising.

## Build and verify

### Google Maps place names

For Google results, [enable Geocoding API v4](https://developers.google.com/maps/documentation/geocoding/get-api-key-v4) and pass a dedicated key at build time. For example, put the following JSON in the ignored file `.runtime/maps.json`, replacing the placeholder locally.

```json
{"GOOGLE_GEOCODING_API_KEY":"YOUR_RESTRICTED_KEY"}
```

Run `flutter run --dart-define-from-file=.runtime/maps.json` or include the same flag on `flutter build apk`. Without a key, Android uses the device's geocoder, whose provider and availability vary. Other platforms need the key for place names.

Build-time values can be extracted from an app. Follow [Google's mobile key guidance](https://developers.google.com/maps/api-security-best-practices#secure-direct-mobile-web-service-calls). Restrict the key to the Geocoding API and the Android package `app.muslimprime.study` with the signing certificate SHA-1. The app supplies both Android headers automatically. Use separate keys for development and release, set quotas and verify requests with an incorrect app identity are rejected before distribution. Review [Google’s attribution and privacy requirements](https://developers.google.com/maps/documentation/geocoding/policies).

### Flutter checks

The checked-in assets and ARM64 library are ready to use. Set your own signing configuration before release. The local APK uses a development key.

```sh
flutter pub get
flutter analyze
flutter test
flutter test integration_test/offline_test.dart -d DEVICE_ID
flutter build apk --release --split-per-abi --target-platform android-arm64
```

The integration test requires a test device with all three speech voices initialized. It checks the real downloads, cache, search results, local synthesis to temporary files and Whisper inference on silence. It never captures a microphone. Use a test device since Flutter can reinstall an existing app if the version code decreases.

To rebuild the source assets, run bash tool/download.sh and install numpy and onnxruntime in a Python 3.13 virtual environment. Run python tool/build_library.py followed by python tool/verify.py to check all records against the source files. Hash mismatches mean the upstream snapshot changed. Review versions, translations and counts, update the manifest and bump the database filename in lib/corpus.dart when updating. For a native rebuild, extract [whisper.cpp v1.8.2](https://github.com/ggml-org/whisper.cpp/releases/tag/v1.8.2) into .runtime/whisper.cpp-1.8.2 and run bash tool/voice/build.sh with the Android SDK and NDK specified there.

The default downloads use [Xenova MiniLM](https://huggingface.co/Xenova/all-MiniLM-L6-v2) and [Whisper tiny Q5_1](https://huggingface.co/ggerganov/whisper.cpp). The local distribution/model folder can be hosted on HTTPS. Pass both --dart-define=MODEL_BASE=https://example.org/model and --dart-define=VOICE_BASE=https://example.org/model with no trailing slash. Retain licenses. No private server was deployed.


## Generator development

Run bash tool/qa/build.sh after unpacking llama.cpp b7300 into .runtime/llama.cpp-b7300 to rebuild the ARM64 JNI library. To run the local generation test on macOS, run bash tool/qa/host.sh, place the verified GGUF at .runtime/qa.gguf and run flutter test --dart-define=LOCAL_QA=true test/generation_test.dart test/mentions_test.dart. This uses the actual offline DB and generator with lexical retrieval. It checks citation matches and format, not the theological correctness of the generated text. To restore the annotation file for tool/align.py, run gzip -dc assets/morphology.gz > .runtime/morphology.txt from this directory. The annotation SHA-256 is a1d12923815341face765083805d2148ed2d9f5cc3f7d6665219d887675d8c46.

A custom HTTPS model mirror can use --dart-define=QA_BASE=https://example.org/model for the optional weights. The expected filename is Qwen3-1.7B-Q4_K_M.gguf. All downloads verify the pinned size and SHA-256. No inference requests leave the device.

## AdMob

Android and iOS always use the registered app IDs for consent messages. Ad unit selection and interruption limits live in `lib/ad_config.dart`. Debug and profile always use Google's demo units. Standard release builds use live units.

- Run `flutter run --release --dart-define=TEST_ADS=true` for release QA. Never click live ads.
- Add `--dart-define=ADS_ENABLED=false` to suppress all ad requests or `--dart-define=APP_OPEN_ADS=false` to suppress cold-start ads.
- A shared adaptive banner sits below the app and playback controls after setup. It hides on the Home dashboard, for dialogs, the keyboard and Quran reading, topics, tafsir and recitation. Live and the study library manage the banner per tab so the Quran player and tafsir stay clear. Live broadcasts, Live radio and active video exports use Google’s small native template. Failed requests leave the content available.
- App open is eligible from launch four, only during the existing splash and at least 24 hours after any full-screen ad. Quizzes can show an interstitial on Done after three full rounds from launch two onward, with a shared 20-minute cooldown. No ad is awaited for navigation.
- At the bottom of Ask AI, completing an optional rewarded ad pauses all ads locally for one hour. Configure the rewarded units to match that benefit. Required UMP privacy options also appear here.
- Before publishing, configure and test regional messages in AdMob Privacy & messaging, verify the target audience and appropriate category blocking, and update the privacy policy and store data disclosures. Requests use non-personalized ads with a G content rating. The app supplies no reading, worship, search or location data to ad requests.
- Test on both platforms using demo units. Check consent and revocation, airplane mode, narrow screens and rotation, backgrounding, dismissing a reward early, and restarting after earning a reward. Review ad reports and retention before adjusting limits.
