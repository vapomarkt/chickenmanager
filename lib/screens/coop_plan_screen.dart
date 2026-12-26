import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Coop Cleaning Plan, Maintenance Routines, Coops Editor & Feed/Supply Inventory.
class CoopPlanScreen extends StatefulWidget {
  const CoopPlanScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<CoopPlanScreen> createState() => _CoopPlanScreenState();
}

class _CoopPlanScreenState extends State<CoopPlanScreen> {
  int _segment = 0; // 0 = Stall- & Reinigungsplan, 1 = Futter & Vorrat

  @override
  Widget build(BuildContext context) {
    final store = widget.store;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stallplan & Vorrat'),
        actions: [
          if (_segment == 0)
            IconButton(
              icon: const Icon(Icons.home_work_outlined),
              tooltip: 'Ställe verwalten (Haupt-/Nebenstall)',
              onPressed: () => _openCoopsManager(context, store),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_segment == 0) {
            _openTaskForm(context, store);
          } else {
            _openInventoryItemForm(context, store);
          }
        },
        icon: const Icon(Icons.add),
        label: Text(_segment == 0 ? 'Neue Routine' : 'Neuer Artikel'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.cleaning_services),
                  label: Text('Stallplan (${store.dueMaintenanceTasks.length})'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.inventory_2),
                  label: Text('Futter & Vorrat (${store.inventoryItems.length})'),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          Expanded(
            child: _segment == 0
                ? _buildPlanView(context, store)
                : _buildInventoryView(context, store),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanView(BuildContext context, AppStore store) {
    final tasks = store.maintenanceTasks.where((t) => t.isActive).toList();
    final summer = isSummerSeason(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: ListTile(
            leading: Icon(
              summer ? Icons.wb_sunny : Icons.ac_unit,
              color: summer ? AppTheme.amberAccent : AppTheme.infoBlue,
            ),
            title: Text(
              summer
                  ? 'Sommer-Modus aktiv (Apr–Sep)'
                  : 'Winter-Modus aktiv (Okt–Mär)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              summer
                  ? 'Engere Intervalle für Milbenkontrolle & Tränken-Hygiene sind aktiv.'
                  : 'Tipp: Tränkenwärmer & frostfreie Wasserversorgung regelmäßig prüfen.',
            ),
            trailing: TextButton(
              onPressed: () => _openCoopsManager(context, store),
              child: const Text('Ställe'),
            ),
          ),
        ),
        const SectionHeader(
          title: 'Reinigungs- & Wartungsroutinen',
          subtitle: 'Intervall zählt automatisch ab dem tatsächlichen Erledigungsdatum neu',
        ),
        if (tasks.isEmpty)
          EmptyStateBox(
            icon: Icons.cleaning_services,
            title: 'Keine Routinen aktiv',
            subtitle: 'Erstelle Reinigungs- und Wartungspläne mit Erinnerungen.',
            actionLabel: 'Routine anlegen',
            onAction: () => _openTaskForm(context, store),
          )
        else
          ...tasks.map((task) {
            final daysLeft = task.daysUntilDue();
            final statusColor = daysLeft < 0
                ? AppTheme.dangerRed
                : daysLeft == 0
                ? AppTheme.warningAmber
                : AppTheme.primaryForest;
            final dueLabel = daysLeft < 0
                ? '${-daysLeft} T überfällig'
                : daysLeft == 0
                ? 'Heute fällig'
                : 'In $daysLeft T (${formatDateDe(task.nextDueDate)})';

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        StatusBadge(label: dueLabel, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${task.category.label} • ${store.coopNameById(task.coopId)} • alle ${task.effectiveIntervalDays()} Tage'
                      '${task.summerIntervalDays != null ? " (Sommer: ${task.summerIntervalDays} T / Winter: ${task.intervalDays} T)" : ""}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (task.lastDoneDate != null)
                      Text(
                        'Zuletzt erledigt: ${formatDateDe(task.lastDoneDate)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (task.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(task.notes, style: const TextStyle(fontSize: 13)),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            await store.markTaskDone(task);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '"${task.title}" erledigt – nächster Termin in ${task.effectiveIntervalDays()} Tagen.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Heute erledigt'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => store.snoozeTaskToTomorrow(task),
                          child: const Text('Morgen'),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _openTaskForm(context, store, existing: task),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

        if (store.maintenanceLogs.isNotEmpty) ...[
          const SectionHeader(title: 'Letzte erledigte Arbeiten'),
          ...store.maintenanceLogs.take(10).map((log) {
            final taskTitle = store.maintenanceTasks
                .where((t) => t.id == log.taskId)
                .map((t) => t.title)
                .firstOrNull;
            return Card(
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.check_circle_outline,
                  color: AppTheme.primaryForest,
                ),
                title: Text(taskTitle ?? 'Aufgabe #${log.taskId}'),
                subtitle: Text(formatDateDe(log.doneDate)),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildInventoryView(BuildContext context, AppStore store) {
    final runway = store.feedRunwayDays;
    final grainPct = store.grainSharePercentLast30Days;
    final shopping = store.shoppingListItems;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Feed Runway & Consumption KPI Row
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Futter-Reichweite',
                value: runway == null
                    ? '—'
                    : '${runway.toStringAsFixed(0)} Tage',
                subtitle:
                    '${store.totalDailyFeedStockKg.toStringAsFixed(1)} kg auf Lager',
                icon: Icons.hourglass_bottom,
                accentColor: (runway ?? 99) <= 5
                    ? AppTheme.warningAmber
                    : AppTheme.primaryForest,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Gesch. Tagesbedarf',
                value: '${store.estimatedDailyFeedKg.toStringAsFixed(2)} kg',
                subtitle: grainPct == null
                    ? 'Für ${store.activeFlock.length} aktive Tiere'
                    : 'Körneranteil (30T): ${grainPct.toStringAsFixed(0)} %',
                icon: Icons.scale,
                accentColor: (grainPct ?? 0) > 30
                    ? AppTheme.warningAmber
                    : Colors.teal,
              ),
            ),
          ],
        ),

        // Automatic Shopping List for low stock items
        if (shopping.isNotEmpty) ...[
          SectionHeader(
            title: 'Automatische Einkaufsliste (${shopping.length})',
            subtitle: 'Artikel unterhalb des Meldebestands',
          ),
          Card(
            color: AppTheme.warningAmber.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: shopping
                    .map(
                      (i) => ActionChip(
                        avatar: const Icon(Icons.shopping_cart, size: 17),
                        label: Text(
                          '${i.name} (${i.currentStock.toStringAsFixed(1)}/${i.minStock.toStringAsFixed(0)} ${i.unit})',
                        ),
                        onPressed: () =>
                            _openPurchaseDialog(context, store, i),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],

        const SectionHeader(
          title: 'Futter, Grit, Einstreu & Hygiene',
          subtitle: 'Einkauf bucht automatisch Bestand + Ausgaben (inkl. Kassenbon-Foto)',
        ),
        ...store.inventoryItems.map((item) {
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
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                            Text(
                              '${item.category.label} • Meldebestand: ${item.minStock} ${item.unit}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label:
                            '${item.currentStock.toStringAsFixed(item.currentStock % 1 == 0 ? 0 : 1)} ${item.unit}',
                        color: item.isLowStock
                            ? AppTheme.warningAmber
                            : AppTheme.primaryForest,
                      ),
                    ],
                  ),
                  if (item.expiryDate != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'MHD: ${formatDateDe(item.expiryDate)}${item.isExpiringSoon ? " (bald abgelaufen!)" : ""}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: item.isExpiringSoon ? AppTheme.dangerRed : null,
                        fontWeight: item.isExpiringSoon
                            ? FontWeight.w700
                            : null,
                      ),
                    ),
                  ],
                  if (item.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(item.notes, style: const TextStyle(fontSize: 12.5)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            _openPurchaseDialog(context, store, item),
                        icon: const Icon(Icons.add_shopping_cart, size: 18),
                        label: const Text('Einkauf'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _openConsumeDialog(context, store, item),
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                        label: const Text('Verbrauch'),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openInventoryItemForm(
                          context,
                          store,
                          existing: item,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Dialogs: Coops Manager, Maintenance Task Form, Inventory Purchase/Consume
// ---------------------------------------------------------------------------

Future<void> _openCoopsManager(BuildContext context, AppStore store) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => AnimatedBuilder(
      animation: store,
      builder: (ctx, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ställe & Bereiche',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _openCoopEditDialog(ctx, store),
                  icon: const Icon(Icons.add),
                  label: const Text('Neuer Stall'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...store.coops.map(
              (c) => Card(
                child: ListTile(
                  title: Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${c.purpose.label} • Kapazität: ${c.capacity} • Besatz: ${store.countInCoop(c.id!)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _openCoopEditDialog(ctx, store, existing: c),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

Future<void> _openCoopEditDialog(
  BuildContext context,
  AppStore store, {
  Coop? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final capCtrl = TextEditingController(
    text: (existing?.capacity ?? 15).toString(),
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  var purpose = existing?.purpose ?? CoopPurpose.secondary;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Neuen Stall anlegen' : 'Stall bearbeiten'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Stallname *'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<CoopPurpose>(
                initialValue: purpose,
                decoration: const InputDecoration(labelText: 'Zweck'),
                items: CoopPurpose.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => purpose = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Kapazität (Tiere)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notizen'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await store.saveCoop(
                Coop(
                  id: existing?.id,
                  name: nameCtrl.text.trim(),
                  purpose: purpose,
                  capacity: int.tryParse(capCtrl.text.trim()) ?? 15,
                  notes: notesCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Speichern'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _openTaskForm(
  BuildContext context,
  AppStore store, {
  MaintenanceTask? existing,
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final intervalCtrl = TextEditingController(
    text: (existing?.intervalDays ?? 7).toString(),
  );
  final summerCtrl = TextEditingController(
    text: existing?.summerIntervalDays?.toString() ?? '',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  var category = existing?.category ?? MaintenanceCategory.cleaning;
  int? coopId = existing?.coopId;
  bool reminder = existing?.reminderEnabled ?? true;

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
                existing == null ? 'Neue Stall-Routine' : 'Routine bearbeiten',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Aufgabe * (z. B. Kotbrett reinigen)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<MaintenanceCategory>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Kategorie'),
                      items: MaintenanceCategory.values
                          .map(
                            (e) =>
                                DropdownMenuItem(value: e, child: Text(e.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => category = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: coopId,
                      decoration: const InputDecoration(labelText: 'Stall'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Alle Ställe'),
                        ),
                        ...store.coops.map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModalState(() => coopId = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: intervalCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Intervall (Tage) *',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: summerCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Sommer-Intervall (opt.)',
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Push-Erinnerung aktivieren'),
                value: reminder,
                onChanged: (v) => setModalState(() => reminder = v),
              ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notizen'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (existing != null)
                    OutlinedButton(
                      onPressed: () async {
                        await store.deleteMaintenanceTask(existing.id!);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Löschen'),
                    ),
                  if (existing != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        final days = int.tryParse(intervalCtrl.text.trim()) ?? 7;
                        final summerDays = int.tryParse(summerCtrl.text.trim());
                        await store.saveMaintenanceTask(
                          MaintenanceTask(
                            id: existing?.id,
                            title: titleCtrl.text.trim(),
                            coopId: coopId,
                            category: category,
                            intervalDays: days.clamp(1, 365),
                            summerIntervalDays: summerDays,
                            lastDoneDate: existing?.lastDoneDate,
                            nextDueDate:
                                existing?.nextDueDate ?? dateOnly(DateTime.now()),
                            reminderEnabled: reminder,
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

Future<void> _openInventoryItemForm(
  BuildContext context,
  AppStore store, {
  InventoryItem? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final unitCtrl = TextEditingController(text: existing?.unit ?? 'kg');
  final stockCtrl = TextEditingController(
    text: (existing?.currentStock ?? 0).toString(),
  );
  final minCtrl = TextEditingController(
    text: (existing?.minStock ?? 5).toString(),
  );
  final pkgCtrl = TextEditingController(
    text: (existing?.defaultPackageSize ?? 25).toString(),
  );
  final priceCtrl = TextEditingController(
    text: (existing?.defaultPrice ?? 0).toStringAsFixed(2),
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
  var category = existing?.category ?? InventoryCategory.completeFeed;
  bool isDailyFeed = existing?.isDailyFeed ?? true;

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
                existing == null ? 'Neuer Vorrats-Artikel' : 'Artikel bearbeiten',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bezeichnung * (z. B. Bio Legemehl, Hanfeinstreu)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<InventoryCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategorie'),
                items: InventoryCategory.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setModalState(() {
                      category = v;
                      isDailyFeed = v.isFeedCategory;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Aktueller Bestand',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Einheit (kg, Ballen, Stk)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: minCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Meldebestand',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: pkgCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Standard-Sack/Packung',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Richtpreis (€)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Zählt als Tagesfutter (Reichweiten-Prognose)'),
                value: isDailyFeed,
                onChanged: (v) => setModalState(() => isDailyFeed = v),
              ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notizen'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (existing != null)
                    OutlinedButton(
                      onPressed: () async {
                        await store.deleteInventoryItem(existing.id!);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Löschen'),
                    ),
                  if (existing != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        await store.saveInventoryItem(
                          InventoryItem(
                            id: existing?.id,
                            name: nameCtrl.text.trim(),
                            category: category,
                            unit: unitCtrl.text.trim().isEmpty
                                ? 'kg'
                                : unitCtrl.text.trim(),
                            currentStock: parseDeDouble(stockCtrl.text),
                            minStock: parseDeDouble(minCtrl.text),
                            defaultPackageSize: parseDeDouble(pkgCtrl.text),
                            defaultPrice: parseDeDouble(priceCtrl.text),
                            expiryDate: existing?.expiryDate,
                            isDailyFeed: isDailyFeed,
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

Future<void> _openPurchaseDialog(
  BuildContext context,
  AppStore store,
  InventoryItem item,
) async {
  final qtyCtrl = TextEditingController(
    text: item.defaultPackageSize.toString(),
  );
  final costCtrl = TextEditingController(
    text: item.defaultPrice > 0 ? item.defaultPrice.toStringAsFixed(2) : '',
  );
  final notesCtrl = TextEditingController();
  DateTime date = dateOnly(DateTime.now());
  DateTime? expiry;
  String? photoPath;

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
                'Einkauf: ${item.name}',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Menge (${item.unit}) *',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: costCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Gesamtpreis (€)',
                        helperText: 'Fließt in Finanzen ein',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (p != null) setModalState(() => date = p);
                      },
                      icon: const Icon(Icons.event, size: 18),
                      label: Text('Kauf: ${formatDateDe(date)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          initialDate:
                              expiry ??
                              DateTime.now().add(const Duration(days: 180)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 1500),
                          ),
                        );
                        if (p != null) setModalState(() => expiry = p);
                      },
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(
                        expiry == null ? 'MHD (opt.)' : 'MHD: ${formatDateDe(expiry)}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lieferant / Notiz',
                ),
              ),
              const SizedBox(height: 10),
              PhotoPickerField(
                photoPath: photoPath,
                onChanged: (p) => setModalState(() => photoPath = p),
                label: 'Optional: Kassenbon / Rechnung abfotografieren',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final qty = parseDeDouble(qtyCtrl.text);
                    if (qty <= 0) return;
                    await store.recordInventoryPurchase(
                      item: item,
                      quantity: qty,
                      cost: parseDeDouble(costCtrl.text),
                      date: date,
                      expiryDate: expiry,
                      photoPath: photoPath,
                      notes: notesCtrl.text.trim(),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Einkauf einbuchen'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _openConsumeDialog(
  BuildContext context,
  AppStore store,
  InventoryItem item,
) async {
  final qtyCtrl = TextEditingController(
    text: item.isDailyFeed
        ? store.estimatedDailyFeedKg.clamp(0.5, 25).toStringAsFixed(1)
        : '1',
  );
  final notesCtrl = TextEditingController();
  int? coopId = store.coops.isNotEmpty ? store.coops.first.id : null;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text('Verbrauch / Fütterung: ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Entnommene Menge (${item.unit})',
                helperText:
                    'Aktuell auf Lager: ${item.currentStock.toStringAsFixed(1)} ${item.unit}',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: coopId,
              decoration: const InputDecoration(labelText: 'Stall'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Alle Ställe'),
                ),
                ...store.coops.map(
                  (c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                ),
              ],
              onChanged: (v) => setDialogState(() => coopId = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notiz (z. B. Sack geöffnet)',
              ),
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
              final qty = parseDeDouble(qtyCtrl.text);
              if (qty <= 0) return;
              await store.recordInventoryConsumption(
                item: item,
                quantity: qty,
                date: dateOnly(DateTime.now()),
                coopId: coopId,
                notes: notesCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Abbuchen'),
          ),
        ],
      ),
    ),
  );
}
