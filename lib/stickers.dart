import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:line_icons/line_icons.dart';

import 'localized_content.dart';

const _root = 'assets/stickers/';
const _channel = MethodChannel('prime/stickers');

class _Pack {
  _Pack(Map<String, dynamic> data)
    : id = data['id'],
      name = data['name'],
      emoji = data['emoji'],
      animated = data['animated'],
      labels = List<String>.from(data['labels']);
  final String id, name, emoji;
  final bool animated;
  final List<String> labels;
  bool get isNames => id.startsWith('mp_names_');
  String title(BuildContext context) => isNames
      ? '${interfaceStrings(context, 0).namesOfAllah} · ${name.split(' · ').last}'
      : name;
  String file(int i) => '$_root${id}_$i.webp';
  Widget image(int i, {int size = 256}) => Image.asset(
    file(i),
    semanticLabel: labels[i],
    cacheWidth: size,
    fit: BoxFit.contain,
  );

  Future<bool?> add() async {
    if (!Platform.isIOS) return _channel.invokeMethod<bool>('add', id);
    Future<String> encoded(String path) async {
      final bytes = await rootBundle.load(path);
      return base64Encode(Uint8List.sublistView(bytes));
    }

    final payload = {
      'identifier': id,
      'name': name,
      'publisher': 'Muslim Prime',
      'tray_image': await encoded('$_root$id.png'),
      'animated_sticker_pack': animated,
      'stickers': [
        for (int i = 0; i < labels.length; i++)
          {
            'image_data': await encoded(file(i)),
            'emojis': [emoji],
            'accessibility_text': labels[i],
          },
      ],
    };
    return _channel.invokeMethod<bool>(
      'add',
      Uint8List.fromList(utf8.encode(jsonEncode(payload))),
    );
  }
}

class StickerLibrary extends StatefulWidget {
  const StickerLibrary({super.key, this.namesOnly = false});
  final bool namesOnly;

  static Future<void> openForName(BuildContext context, String arabic) async {
    final strings = interfaceStrings(context, 0);
    try {
      final pack = (await _loadPacks()).singleWhere(
        (p) => p.isNames && p.labels.contains(arabic),
      );
      if (context.mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => _PackPage(pack, selected: arabic),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.shelvesLibraryUnavailableTryAgain)),
        );
      }
    }
  }

  @override
  State<StickerLibrary> createState() => _StickerLibraryState();
}

Future<List<_Pack>> _loadPacks() async {
  final data = await rootBundle.loadString('${_root}packs.json');
  return (jsonDecode(data) as List).map((item) => _Pack(item)).toList();
}

class _StickerLibraryState extends State<StickerLibrary> {
  final packs = _loadPacks();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: packs,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text(
            interfaceStrings(context, 0).shelvesLibraryUnavailableTryAgain,
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final visible = snapshot.requireData
          .where((p) => !widget.namesOnly || p.isNames)
          .toList();
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final pack = visible[index];
          return Card(
            color: Colors.white,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => _PackPage(pack)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pack.title(context),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (!pack.isNames)
                          Text(
                            '${pack.labels.length} ${pack.animated ? 'animated' : 'stickers'}',
                          ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final i in [0, 1, 11, 16])
                          Expanded(child: pack.image(i)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _PackPage extends StatefulWidget {
  const _PackPage(this.pack, {this.selected});
  final _Pack pack;
  final String? selected;
  @override
  State<_PackPage> createState() => _PackPageState();
}

class _PackPageState extends State<_PackPage> {
  bool busy = false;
  Future<void> add() async {
    final strings = interfaceStrings(context, 0);
    setState(() => busy = true);
    String? message;
    try {
      if (await widget.pack.add() == true) message = strings.stickersAdded;
    } on PlatformException catch (e) {
      message = e.code == 'missing'
          ? strings.stickersMissing
          : strings.stickersFailed;
    } catch (_) {
      message = strings.stickersUnavailable;
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (message != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final strings = interfaceStrings(context, 0);
    final indices = List.generate(pack.labels.length, (i) => i);
    if (widget.selected != null) {
      final selected = pack.labels.indexOf(widget.selected!);
      indices.remove(selected);
      indices.insert(0, selected);
    }
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(pack.title(context)),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(14),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                        ),
                    itemCount: pack.labels.length,
                    itemBuilder: (context, index) {
                      final i = indices[index];
                      return InkWell(
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (c) => Dialog(
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            child: GestureDetector(
                              onTap: () => Navigator.pop(c),
                              child: pack.image(i, size: 512),
                            ),
                          ),
                        ),
                        child: pack.image(i, size: 384),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: busy ? null : add,
                    icon: const Icon(LineIcons.whatSApp),
                    label: Text(
                      busy ? strings.stickersOpening : strings.stickersAdd,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
