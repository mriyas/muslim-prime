part of 'daily.dart';

typedef _Rite = ({String id, String title, String body, bool count});

class _Pilgrimage extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences store;
  final bool hajj;
  const _Pilgrimage(this.home, this.store, this.hajj);
  @override
  State<_Pilgrimage> createState() => _PilgrimageState();
}

class _PilgrimageState extends State<_Pilgrimage> {
  _DailyState get h => widget.home;
  AppLocalizations get strings => h.strings;
  String get prefix => widget.hajj ? 'rites.hajj.' : 'rites.umrah.';
  int value(_Rite r) => widget.store.getInt('$prefix${r.id}') ?? 0;
  int target(_Rite r) => r.count ? 7 : 1;
  void change(_Rite r, int n) {
    if (n < 0 || n > target(r)) return;
    HapticFeedback.selectionClick();
    setState(() {
      widget.store.setInt('$prefix${r.id}', n);
    });
  }

  List<_Rite> get steps {
    _Rite step(String id, String name, String body, {bool count = false}) =>
        (id: id, title: name, body: body, count: count);
    final tawaf = strings.pilgrimageBeginInLineWithTheBlackStone;
    final sai = strings.pilgrimageStartAtSafaReachingMarwahIsOne;
    return [
      step(
        'miqat',
        strings.pilgrimageIhramForUmrah,
        strings.pilgrimagePrepareBeforeTheMiqatEnterIhramWith,
      ),
      step('tawaf', strings.pilgrimageTawaf, tawaf, count: true),
      step(
        'prayer',
        strings.pilgrimageAfterTawaf,
        strings.pilgrimagePrayTwoRakAhsWhereSpaceAllows,
      ),
      step('sai', strings.pilgrimageSaI, sai, count: true),
      step(
        'hair',
        strings.pilgrimageCompleteUmrah,
        strings.pilgrimageMenShaveOrShortenTheirHairWomen,
      ),
      if (widget.hajj) ...[
        step(
          'mina',
          strings.pilgrimage8DhulHijjahMina,
          strings.pilgrimageEnterIhramAgainThisTimeForHajj,
        ),
        step(
          'arafat',
          strings.pilgrimage9Arafat,
          strings.pilgrimageStayWithinTheBoundariesOfArafatFor,
        ),
        step(
          'muzdalifah',
          strings.pilgrimageNightMuzdalifah,
          strings.pilgrimagePrayMaghribAndIshaAndRestAt,
        ),
        step(
          'eid',
          strings.pilgrimage10JamratAlAqabah,
          strings.pilgrimageAtTheAssignedTimeCastSevenPebbles,
        ),
        step('ifadah', strings.pilgrimageTawafAlIfadah, tawaf, count: true),
        step('hajjsai', strings.pilgrimageSaIOfHajj, sai, count: true),
        for (final d in [11, 12, 13])
          step(
            'day$d',
            '$d · ${strings.pilgrimageMina}${d == 13 ? strings.pilgrimageIfStaying : ""}',
            strings.pilgrimageFollowTheMinaOvernightAndDeparturePlan,
          ),
        step(
          'farewell',
          strings.pilgrimageFarewellTawaf,
          strings.pilgrimageBeforeDepartureCheckWhetherFarewellTawafApplies,
        ),
      ],
    ];
  }

  Future<void> reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(strings.pilgrimageClearThisChecklistAndItsCounters),
        actions: [
          const CloseButton(),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(strings.pilgrimageReset),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      setState(() {
        for (final r in steps) {
          widget.store.remove('$prefix${r.id}');
        }
        widget.store.remove('${prefix}short');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final short = widget.store.getBool('${prefix}short') ?? false;
    final list = steps.where((s) => s.id != 'day13' || !short).toList();
    final n = list.where((s) => value(s) == target(s)).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        h._banner(
          widget.hajj ? strings.pilgrimageHajjTamattu : h.umrah,
          '$n / ${list.length}  ·  ${strings.pilgrimageChecklist}',
          strings.pilgrimageAPlanningAidFollowYourGuideFor,
          button: LinearProgressIndicator(
            value: n / list.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            color: gold,
            backgroundColor: Colors.white24,
          ),
        ),
        if (widget.hajj)
          SwitchListTile(
            title: Text(strings.pilgrimageLeavingMinaOnThe12Th),
            value: short,
            onChanged: (v) => setState(() {
              widget.store.setBool('${prefix}short', v);
            }),
          ),
        gap,
        for (final (index, r) in list.indexed) ...[
          h._box([
            Row(
              children: [
                Seal(
                  child: Text(
                    two(index + 1),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: context.colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(r.title, style: titleStyle)),
                if (!r.count)
                  Checkbox(
                    value: value(r) == 1,
                    onChanged: (v) => change(r, v! ? 1 : 0),
                  )
                else if (value(r) == 7)
                  Icon(Icons.check_circle, color: context.colors.primary),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              r.body,
              style: TextStyle(
                height: 1.5,
                color: context.colors.onSurface,
                fontSize: 15,
              ),
            ),
            if (r.count) ...[
              gap,
              Row(
                children: [
                  IconButton(
                    tooltip: strings.devotionsUndo,
                    onPressed: value(r) == 0
                        ? null
                        : () => change(r, value(r) - 1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Expanded(
                    child: h._button(
                      '${value(r)} / 7',
                      value(r) == 7 ? Icons.done : Icons.add,
                      value(r) == 7 ? null : () => change(r, value(r) + 1),
                    ),
                  ),
                ],
              ),
            ],
          ]),
          gap,
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: () => h.detail(
                widget.hajj ? h.hajj : h.umrah,
                widget.hajj ? (2, 196) : (2, 158),
                0,
                '',
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(widget.hajj ? '2:196' : '2:158'),
            ),
            TextButton.icon(
              onPressed: () => h.external(Uri.parse('https://www.nusuk.sa/')),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Nusuk'),
            ),
            IconButton(
              tooltip: strings.pilgrimageReset2,
              onPressed: reset,
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
      ],
    );
  }
}
