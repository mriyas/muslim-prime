part of 'daily.dart';

extension _TasbeehOptions on _TasbeehScreenState {
  Future<bool> confirm(String question, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(question, style: titleStyle),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> choose() async {
    stopVoice();
    final c = counter;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        Widget tile(String id, String detail, IconData icon) {
          final active = c.selected == id;
          return ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            selected: active,
            selectedTileColor: ctx.colors.secondaryContainer,
            leading: Icon(active ? Icons.check_circle : icon),
            title: Text(
              name(id),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(detail),
            trailing: c.custom.containsKey(id)
                ? IconButton(
                    tooltip: MaterialLocalizations.of(ctx).deleteButtonTooltip,
                    onPressed: () => Navigator.pop(ctx, 'remove:$id'),
                    icon: const Icon(Icons.delete_outline_rounded),
                  )
                : c.countFor(id) == 0
                ? null
                : Text('${c.countFor(id)}', style: titleStyle),
            onTap: () => Navigator.pop(ctx, id),
          );
        }

        Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
          child: Text(
            text,
            style: TextStyle(
              color: ctx.colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        return FractionallySizedBox(
          heightFactor: .84,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: Text(s.tasChoose, style: titleStyle)),
                    IconButton(
                      tooltip: s.tasAdd,
                      onPressed: c.custom.length >= 20
                          ? null
                          : () => Navigator.pop(ctx, 'add'),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  children: [
                    heading(s.tasSequences),
                    for (final seq in TasbeehSequence.values)
                      tile(seq.name, seq.pattern, switch (seq) {
                        TasbeehSequence.sleep => Icons.bedtime_outlined,
                        TasbeehSequence.morning => Icons.wb_twilight_rounded,
                        _ => Icons.mosque_outlined,
                      }),
                    heading(s.tasSingle),
                    for (final id in c.singles)
                      tile(
                        id,
                        c.goalFor(id) == 0
                            ? s.tasUnlimited
                            : '${s.tasGoal} · ${c.goalFor(id)}',
                        Icons.blur_circular_rounded,
                      ),
                    if (c.custom.length < 20)
                      TextButton.icon(
                        onPressed: () => Navigator.pop(ctx, 'add'),
                        icon: const Icon(Icons.add),
                        label: Text(s.tasAdd),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    if (choice == 'add') {
      await editGoal(add: true);
    } else if (choice.startsWith('remove:')) {
      final id = choice.substring(7);
      if (await confirm(
            s.tasRemove,
            MaterialLocalizations.of(context).deleteButtonTooltip,
          ) &&
          mounted) {
        change(() => c.removePhrase(id));
      }
    } else {
      select(choice);
    }
  }

  Future<void> editGoal({bool daily = false, bool add = false}) async {
    stopVoice();
    final c = counter;
    var goal = daily
        ? c.dailyGoal
        : add
        ? 33
        : c.goal;
    var phrase = '';
    var presetRevision = 0;
    var filter = c.dailyPhrase;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text(
            add
                ? s.tasAdd
                : daily
                ? s.tasDaily
                : s.tasGoal,
            style: titleStyle,
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (add)
                TextField(
                  autofocus: true,
                  maxLength: 160,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(labelText: s.tasPhrase),
                  onChanged: (text) => refresh(() => phrase = text.trim()),
                ),
              if (daily)
                DropdownButton<String>(
                  value: filter ?? '',
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: '', child: Text(s.tasAll)),
                    for (final id in c.singles)
                      DropdownMenuItem(
                        value: id,
                        child: Text(
                          name(id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (key) =>
                      refresh(() => filter = key == '' ? null : key),
                ),
              Wrap(
                spacing: 6,
                children: [
                  for (final n in [10, 33, 99, 100, 1000, 0])
                    ChoiceChip(
                      label: Text(n == 0 ? s.tasUnlimited : '$n'),
                      selected: n == goal,
                      showCheckmark: false,
                      onSelected: (_) => refresh(() {
                        goal = n;
                        presetRevision++;
                      }),
                    ),
                ],
              ),
              gap,
              TextFormField(
                key: ValueKey(presetRevision),
                initialValue: goal < 0 ? '' : '$goal',
                decoration: InputDecoration(
                  labelText: s.tasGoal,
                  helperText: '0 · ${s.tasUnlimited}',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (text) =>
                    refresh(() => goal = int.tryParse(text) ?? -1),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: goal < 0 || add && phrase.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    if (!mounted || accepted != true) return;
    change(() {
      if (add) {
        c.addPhrase(phrase, goal);
        if (shortcuts.hasClients) shortcuts.jumpTo(0);
      } else if (daily) {
        c.dailyGoal = goal;
        c.dailyPhrase = filter;
      } else {
        c.setGoal(goal);
      }
    });
  }

  Widget summary() {
    final c = counter;
    final value = c.dailyProgress;
    final goal = c.dailyGoal;
    final met = goal > 0 && value >= goal;
    return Material(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(23),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: statistics,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(17, 14, 10, 14),
          child: Row(
            children: [
              Seal(
                child: Icon(
                  met ? Icons.check_rounded : Icons.track_changes_rounded,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 5,
                      children: [
                        Text(
                          met ? s.tasReached : s.tasDaily,
                          style: TextStyle(
                            fontSize: 15,
                            color: context.colors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            goal == 0 ? '$value' : '$value / $goal',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (goal > 0) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: math.min(1, value / goal),
                        color: context.colors.primary,
                        backgroundColor: context.colors.surfaceContainerHighest,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(8),
                        stopIndicatorRadius: 0,
                        trackGap: 0,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      '${s.today} · ${c.dayCount(c.today)}   /   ${c.dailyPhrase == null ? '${s.tasTotal} · ${c.lifetime}' : name(c.dailyPhrase!)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> statistics() async {
    stopVoice();
    final c = counter;
    final edit = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        final today = c.today;
        final month = [for (var i = 29; i >= 0; i--) c.dayCount(today - i)];
        final week = month.sublist(23);
        final active = month.where((n) => n > 0).length;
        final total = month.fold<int>(0, (sum, value) => sum + value);
        final peak = math.max(1, week.reduce(math.max));
        final local = MaterialLocalizations.of(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${s.today} · ${week.last}', style: titleStyle),
                  ),
                  Flexible(
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: Text(s.tasDaily),
                    ),
                  ),
                ],
              ),
              for (final id in c.singles)
                if (c.dayCount(today, id) > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(name(id))),
                        Text(
                          '${c.dayCount(today, id)}',
                          style: TextStyle(
                            color: ctx.colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              gap,
              Text(s.tasWeek, style: titleStyle),
              gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, value) in week.indexed)
                    Expanded(
                      child: Tooltip(
                        message: local.formatMediumDate(
                          dayPlus(clock.now(), i - 6),
                        ),
                        child: Column(
                          children: [
                            FittedBox(
                              child: Text(
                                '$value',
                                style: TextStyle(color: ctx.colors.onSurface),
                              ),
                            ),
                            Container(
                              width: 17,
                              height: 4 + value / peak * 60,
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color: value == 0
                                    ? ctx.colors.surfaceContainerHighest
                                    : i == 6
                                    ? ctx.colors.primary
                                    : const Color(0xff69ae93),
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            Text(
                              local.narrowWeekdays[dayPlus(
                                    clock.now(),
                                    i - 6,
                                  ).weekday %
                                  7],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              gap,
              Text(
                '${s.tasMonth} · $total      ${s.tasActive} · $active / 30',
                style: TextStyle(color: ctx.colors.onSurfaceVariant),
              ),
              const Divider(),
              gap,
              Text(s.tasMilestones, style: titleStyle),
              const SizedBox(height: 6),
              Text(
                '${s.tasTotal} · ${c.lifetime}      ${s.tasSequences} · ${c.completed}',
                style: TextStyle(color: ctx.colors.onSurfaceVariant),
              ),
              gap,
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final n in [33, 100, 1000, 10000, 100000])
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Seal(
                          child: Icon(
                            c.lifetime >= n
                                ? Icons.workspace_premium
                                : Icons.lock_outline_rounded,
                            color: c.lifetime >= n
                                ? ctx.colors.brass
                                : ctx.colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '$n',
                          style: TextStyle(
                            color: ctx.colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              gap,
              Text(
                saveFailed ? s.tasError : s.tasSaved,
                style: TextStyle(color: ctx.colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
    if (mounted && edit == true) await editGoal(daily: true);
  }
}
