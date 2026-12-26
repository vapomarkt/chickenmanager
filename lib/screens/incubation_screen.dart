import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 21-Day Incubation Calendar (Broody Hen & Incubator), Candling Milestones
/// (Day 7 & Day 14), Lockdown (Day 18), 1-Click Hatch-to-Flock Import & Chick Care Guide.
class IncubationScreen extends StatelessWidget {
  const IncubationScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  final AppStore store;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        if (store.incubations.isEmpty)
          EmptyStateBox(
            icon: Icons.wb_sunny_outlined,
            title: 'Noch keine Brut gestartet',
            subtitle:
                'Plane Naturbrut (z. B. Glucke im Nebenstall) oder Kunstbrut mit automatischem 21-Tage-Kalender, Schier-Erinnerungen (Tag 7 & 14) und 1-Klick-Kükenübernahme.',
            actionLabel: 'Brut starten',
            onAction: () => _openIncubationForm(context, store),
          )
        else
          ...store.incubations.map((inc) {
            final day = inc.currentDay();
            final progress = (day / 21.0).clamp(0.0, 1.0);
            final statusColor = switch (inc.status) {
              IncubationStatus.active => AppTheme.amberAccent,
              IncubationStatus.hatched => AppTheme.primaryForest,
              IncubationStatus.aborted => Colors.grey,
            };

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inc.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${inc.mode.label} • ${store.coopNameById(inc.coopId)}'
                                '${inc.broodyChickenId != null ? " • Glucke: ${store.chickenNameById(inc.broodyChickenId)}" : ""}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: inc.status == IncubationStatus.active
                              ? 'Tag ${day.clamp(0, 25)} / 21'
                              : inc.status.label,
                          color: statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      inc.currentPhaseHint,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(
                          label: Text('Start: ${formatDateDe(inc.startDate)}'),
                        ),
                        Chip(
                          label: Text(
                            '1. Schieren (T7): ${formatDateDe(inc.candle1Date)}',
                          ),
                        ),
                        Chip(
                          label: Text(
                            '2. Schieren (T14): ${formatDateDe(inc.candle2Date)}',
                          ),
                        ),
                        Chip(
                          label: Text(
                            'Schlupfphase (T18): ${formatDateDe(inc.lockdownDate)}',
                          ),
                        ),
                        Chip(
                          label: Text(
                            'Schlupf (T21): ${formatDateDe(inc.expectedHatchDate)}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Eingelegt: ${inc.eggsSet} Eier'
                      '${inc.eggsFertileDay7 != null ? " • Tag 7 befruchtet: ${inc.eggsFertileDay7}" : ""}'
                      '${inc.eggsViableDay14 != null ? " • Tag 14 vital: ${inc.eggsViableDay14}" : ""}'
                      '${inc.chicksHatched != null ? " • Geschlüpft: ${inc.chicksHatched}" : ""}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openIncubationForm(
                            context,
                            store,
                            existing: inc,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Schieren / Bearbeiten'),
                        ),
                        if (!inc.chicksImported)
                          FilledButton.icon(
                            onPressed: () =>
                                _openHatchImportDialog(context, store, inc),
                            icon: const Icon(Icons.cruelty_free, size: 18),
                            label: const Text('Schlupf → Küken übernehmen'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

        // Chick Raising Quick Reference Guide (Woche 1-6)
        const SectionHeader(
          title: 'Kükenaufzucht-Leitfaden (Woche 1–8)',
          subtitle: 'Temperatur & Futterphasen auf einen Blick',
        ),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wärmequelle (Wärmeplatte / Dunkelstrahler):',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  '• Woche 1: ca. 32 °C  • Woche 2: ca. 29 °C  • Woche 3: ca. 26 °C\n'
                  '• Woche 4: ca. 23 °C  • ab Woche 5–6: ca. 20 °C (voll befiedert)',
                ),
                Divider(height: 20),
                Text(
                  'Futterphasen:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  '• Woche 1–8: Kükenstarter (fein, ca. 20 % Rohprotein) + Kükengrit & frisches Wasser\n'
                  '• Woche 9–18: Junghennenfutter (ca. 15 % Protein, noch KEIN Legemehl wegen Kalzium!)\n'
                  '• Ab Woche 18–20 / 1. Ei: Umstellung auf Alleinfutter / Legemehl + Muschelgrit',
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final fab = FloatingActionButton.extended(
      onPressed: () => _openIncubationForm(context, store),
      icon: const Icon(Icons.add),
      label: const Text('Brut starten'),
    );

    if (embedded) {
      return Scaffold(floatingActionButton: fab, body: body);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Brut, Glucken & Küken')),
      floatingActionButton: fab,
      body: body,
    );
  }
}

Future<void> _openIncubationForm(
  BuildContext context,
  AppStore store, {
  Incubation? existing,
}) async {
  final titleCtrl = TextEditingController(
    text: existing?.title ?? 'Frühjahrsbrut',
  );
  final eggsCtrl = TextEditingController(
    text: (existing?.eggsSet ?? 8).toString(),
  );
  final day7Ctrl = TextEditingController(
    text: existing?.eggsFertileDay7?.toString() ?? '',
  );
  final day14Ctrl = TextEditingController(
    text: existing?.eggsViableDay14?.toString() ?? '',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');

  var mode = existing?.mode ?? IncubationMode.broodyHen;
  var status = existing?.status ?? IncubationStatus.active;
  DateTime startDate = existing?.startDate ?? dateOnly(DateTime.now());
  int? coopId =
      existing?.coopId ??
      (store.coops.length > 1
          ? store.coops[1].id
          : (store.coops.isNotEmpty ? store.coops.first.id : null));
  int? broodyId = existing?.broodyChickenId;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'Neue Brut starten' : 'Brut bearbeiten',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bezeichnung * (z. B. Glucke Berta / Brutautomat 1)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<IncubationMode>(
                      initialValue: mode,
                      decoration: const InputDecoration(labelText: 'Brutart'),
                      items: IncubationMode.values
                          .map(
                            (e) =>
                                DropdownMenuItem(value: e, child: Text(e.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => mode = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: coopId,
                      decoration: const InputDecoration(labelText: 'Stall'),
                      items: store.coops
                          .map(
                            (c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setModalState(() => coopId = v),
                    ),
                  ),
                ],
              ),
              if (mode == IncubationMode.broodyHen) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: broodyId,
                  decoration: const InputDecoration(
                    labelText: 'Glucke (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Nicht zugeordnet'),
                    ),
                    ...store.activeFlock
                        .where((c) => c.sex == ChickenSex.hen)
                        .map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                  ],
                  onChanged: (v) => setModalState(() => broodyId = v),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: eggsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Eingelegte Eier *',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          initialDate: startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 60),
                          ),
                        );
                        if (p != null) setModalState(() => startDate = p);
                      },
                      icon: const Icon(Icons.event, size: 18),
                      label: Text('Start: ${formatDateDe(startDate)}'),
                    ),
                  ),
                ],
              ),
              if (existing != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: day7Ctrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tag 7 befruchtet',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: day14Ctrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tag 14 vital',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<IncubationStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: IncubationStatus.values
                      .map(
                        (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => status = v);
                  },
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notizen / Rassen'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (existing != null)
                    OutlinedButton(
                      onPressed: () async {
                        await store.deleteIncubation(existing.id!);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Löschen'),
                    ),
                  if (existing != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        await store.saveIncubation(
                          Incubation(
                            id: existing?.id,
                            title: titleCtrl.text.trim(),
                            mode: mode,
                            coopId: coopId,
                            broodyChickenId: broodyId,
                            startDate: startDate,
                            expectedHatchDate: startDate.add(
                              const Duration(days: 21),
                            ),
                            eggsSet: int.tryParse(eggsCtrl.text.trim()) ?? 0,
                            eggsFertileDay7: int.tryParse(day7Ctrl.text.trim()),
                            eggsViableDay14: int.tryParse(day14Ctrl.text.trim()),
                            chicksHatched: existing?.chicksHatched,
                            status: status,
                            chicksImported: existing?.chicksImported ?? false,
                            notes: notesCtrl.text.trim(),
                          ),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Speichern'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _openHatchImportDialog(
  BuildContext context,
  AppStore store,
  Incubation inc,
) async {
  final countCtrl = TextEditingController(
    text: (inc.eggsViableDay14 ?? inc.eggsFertileDay7 ?? inc.eggsSet).toString(),
  );
  final breedCtrl = TextEditingController();
  int? coopId =
      inc.coopId ??
      (store.coops.length > 1
          ? store.coops[1].id
          : (store.coops.isNotEmpty ? store.coops.first.id : null));

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text('Schlupf übernehmen: ${inc.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Legt geschlüpfte Küken direkt im gewählten Stall (z. B. Nebenstall) an und dokumentiert den Zugang automatisch im Bestandsregister.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Anzahl Küken *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: breedCtrl,
              decoration: const InputDecoration(
                labelText: 'Rasse / Mix (optional)',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: coopId,
              decoration: const InputDecoration(labelText: 'Ziel-Stall'),
              items: store.coops
                  .map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setDialogState(() => coopId = v),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () async {
              final count = int.tryParse(countCtrl.text.trim()) ?? 0;
              if (count <= 0) return;
              await store.importHatchedChicks(
                incubation: inc,
                hatchedCount: count,
                breed: breedCtrl.text.trim(),
                coopId: coopId,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Küken anlegen'),
          ),
        ],
      ),
    ),
  );
}
