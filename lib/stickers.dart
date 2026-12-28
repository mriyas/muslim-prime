import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:line_icons/line_icons.dart';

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
  const StickerLibrary({super.key});
  @override
  State<StickerLibrary> createState() => _StickerLibraryState();
}

class _StickerLibraryState extends State<StickerLibrary> {
  final packs = rootBundle
      .loadString('${_root}packs.json')
      .then(
        (data) =>
            (jsonDecode(data) as List).map((item) => _Pack(item)).toList(),
      );
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: packs,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(child: Text('Unable to load sticker packs.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: snapshot.data!.length,
        itemBuilder: (context, index) {
          final pack = snapshot.data![index];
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
                            pack.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(pack.animated ? '20 animated' : '20 stickers'),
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
  const _PackPage(this.pack);
  final _Pack pack;
  @override
  State<_PackPage> createState() => _PackPageState();
}

class _PackPageState extends State<_PackPage> {
  bool busy = false;
  Future<void> add() async {
    setState(() => busy = true);
    String? message;
    try {
      if (await widget.pack.add() == true) message = 'Added to WhatsApp';
    } on PlatformException catch (e) {
      message = e.code == 'missing'
          ? 'Install or update WhatsApp to add this pack.'
          : 'WhatsApp couldn’t import this pack. Please try again.';
    } catch (_) {
      message = 'Unable to open WhatsApp on this device.';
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
    return Scaffold(
      appBar: AppBar(title: Text(pack.name)),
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
                    itemBuilder: (context, i) => InkWell(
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
                    ),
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
                    label: Text(busy ? 'Opening WhatsApp…' : 'Add to WhatsApp'),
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
