import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Eggs, FIFO Freshness Inventory, Egg Cashbox (Eierkasse) & Laying Analytics.
class EggsScreen extends StatefulWidget {
  const EggsScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<EggsScreen> createState() => _EggsScreenState();
}

class _EggsScreenState extends State<EggsScreen> {
  int _segment = 0; // 0 = Erfassung & Kurve, 1 = Bestand (FIFO) & Eierkasse

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final withdrawalActive = store.activeEggWithdrawals().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Eier & Eierkasse')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_segment == 0) {
            _openEggLogForm(context, store);
          } else {
            _openEggDisposalForm(context, store);
          }
        },
        icon: const Icon(Icons.add),
        label: Text(_segment == 0 ? 'Eier eintragen' : 'Abgang / Verkauf'),
      ),
      body: Column(
        children: [
          if (withdrawalActive)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: AlertBannerCard(
                alert: SmartAlert(
                  id: 'egg_tab_w',
                  title:
                      'Eier-Wartezeit bis ${formatDateDe(store.latestEggWithdrawalEnd)}',
                  subtitle:
                      'Neu erfasste Eier werden automatisch als Wartezeit-Eier markiert.',
                  severity: AlertSeverity.critical,
                  icon: Icons.block,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.egg),
                  label: Text('Legen (${store.eggsTodayCount} heute)'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.point_of_sale),
                  label: Text('Bestand (${store.eggsInStockCount}) & Kasse'),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          Expanded(
            child: _segment == 0
                ? _buildLayingView(context, store)
                : _buildCashboxAndFifoView(context, store),
          ),
        ],
      ),
    );
  }

  Widget _buildLayingView(BuildContext context, AppStore store) {
    final today = dateOnly(DateTime.now());
    final spots = <FlSpot>[];
    var maxY = 5.0;
    for (var i = 13; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final cnt = store.eggsForDate(d).toDouble();
      if (cnt > maxY) maxY = cnt;
      spots.add(FlSpot((13 - i).toDouble(), cnt));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Summary KPI Row
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Letzte 7 Tage',
                value: '${store.eggsInLastDays(7)} Eier',
                subtitle:
                    'Quote: ${store.adjustedLayingRatePercent(days: 7).toStringAsFixed(0)} %',
                icon: Icons.calendar_view_week,
                accentColor: AppTheme.amberAccent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Letzte 30 Tage',
                value: '${store.eggsInLastDays(30)} Eier',
                subtitle:
                    'Quote: ${store.adjustedLayingRatePercent(days: 30).toStringAsFixed(0)} %',
                icon: Icons.calendar_month,
                accentColor: AppTheme.primaryForest,
              ),
            ),
          ],
        ),

        // 14-day Trend Chart
        const SectionHeader(
          title: 'Legeverlauf (14 Tage)',
          subtitle: 'Bereinigte Legequote bezieht nur aktive Legehennen ein',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 18, 16, 12),
            child: SizedBox(
              height: 170,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: (maxY + 2).ceilToDouble(),
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: (maxY / 3).ceilToDouble().clamp(1, 50),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 3,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx < 0 || idx > 13) return const SizedBox();
                          final d = today.subtract(Duration(days: 13 - idx));
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              deShortDateFmt.format(d),
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: AppTheme.amberAccent,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.amberAccent.withValues(alpha: 0.16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Recent Egg Logs
        const SectionHeader(title: 'Letzte Einträge'),
        if (store.eggLogs.isEmpty)
          EmptyStateBox(
            icon: Icons.egg_outlined,
            title: 'Noch keine Eier eingetragen',
            subtitle:
                'Nutze den 1-Tap-Zähler auf dem Dashboard oder trage hier Eier inkl. Gewicht & Qualität ein.',
            actionLabel: 'Eier eintragen',
            onAction: () => _openEggLogForm(context, store),
          )
        else
          ...store.eggLogs.take(40).map((log) {
            final sizeLabel = log.sizeClassLabel;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: log.eggColor.swatch,
                  child: Text(
                    '+${log.count}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: log.eggColor == EggColor.white ||
                              log.eggColor == EggColor.cream
                          ? Colors.black87
                          : Colors.white,
                    ),
                  ),
                ),
                title: Row(
                  children: [
                    Text(
                      '${formatDateDe(log.date)} • ${log.eggColor.label}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    if (log.isWithdrawal)
                      const StatusBadge(
                        label: 'Wartezeit',
                        color: AppTheme.dangerRed,
                      ),
                  ],
                ),
                subtitle: Text(
                  [
                    store.coopNameById(log.coopId),
                    if (log.chickenId != null)
                      store.chickenNameById(log.chickenId),
                    if (log.qualityTag != EggQualityTag.normal)
                      log.qualityTag.label,
                    if (log.avgWeightGrams != null)
                      '${log.avgWeightGrams} g ($sizeLabel)',
                    if (log.notes.isNotEmpty) log.notes,
                  ].join(' • '),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => store.deleteEggLog(log.id!),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCashboxAndFifoView(BuildContext context, AppStore store) {
    final batches = store.eggFreshnessBatches;
    final soldEggs = store.eggDisposals
        .where((d) => d.usageType == EggUsageType.sold)
        .fold(0, (s, d) => s + d.count);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Eier-Lagerbestand',
                value: '${store.eggsInStockCount} Stk.',
                subtitle: 'FIFO nach Legedatum (ohne Wartezeit/Bruch)',
                icon: Icons.kitchen,
                accentColor: AppTheme.primaryForest,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Eierkasse (Einnahmen)',
                value: formatEur(store.eggSalesRevenue),
                subtitle: '$soldEggs Eier verkauft',
                icon: Icons.savings,
                accentColor: AppTheme.amberAccent,
              ),
            ),
          ],
        ),

        const SectionHeader(
          title: 'Frische-Bestand (FIFO)',
          subtitle: '≤18 Tage ungekühlt optimal • 19–28 Tage kühlen • >28 Tage abgelaufen',
        ),
        if (batches.isEmpty)
          const Card(
            child: ListTile(
              title: Text('Kein offener Eier-Lagerbestand'),
              subtitle: Text('Neu gelegte Eier erscheinen hier automatisch mit Frische-Anzeige.'),
            ),
          )
        else
          ...batches.map((b) {
            final (label, color) = b.isExpired
                ? ('MHD >28 T (${b.ageDays} T)', AppTheme.dangerRed)
                : b.shouldRefrigerate
                ? ('Kühlen (${b.ageDays} T)', AppTheme.warningAmber)
                : ('Frisch (${b.ageDays} T)', AppTheme.primaryForest);
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.16),
                  child: Text(
                    '${b.remainingCount}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                title: Text('Gelegt am ${formatDateDe(b.laidDate)}'),
                subtitle: Text(
                  'MHD (28 Tage): ${formatDateDe(b.laidDate.add(const Duration(days: 28)))}',
                ),
                trailing: StatusBadge(label: label, color: color),
              ),
            );
          }),

        SectionHeader(
          title: 'Eier-Verwendung & Verkäufe',
          trailing: TextButton.icon(
            onPressed: () => _openEggDisposalForm(context, store),
            icon: const Icon(Icons.add),
            label: const Text('Abgang'),
          ),
        ),
        if (store.eggDisposals.isEmpty)
          const Card(
            child: ListTile(
              title: Text('Noch keine Eier-Abgänge gebucht'),
              subtitle: Text('Buche Eigenverbrauch, Verschenkt, Verkauf (Eierkasse) oder Bruteier.'),
            ),
          )
        else
          ...store.eggDisposals.take(30).map((d) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('-${d.count}'),
                ),
                title: Text(
                  '${d.usageType.label}${d.customerName.isNotEmpty ? " – ${d.customerName}" : ""}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${formatDateDe(d.date)}${d.notes.isNotEmpty ? " • ${d.notes}" : ""}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (d.priceTotal > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          formatEur(d.priceTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryForest,
                          ),
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => store.deleteEggDisposal(d.id!),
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

Future<void> _openEggLogForm(BuildContext context, AppStore store) async {
  int count = 1;
  var eggColor = EggColor.brown;
  var quality = EggQualityTag.normal;
  int? coopId = store.coops.isNotEmpty ? store.coops.first.id : null;
  int? chickenId;
  DateTime date = dateOnly(DateTime.now());
  final weightCtrl = TextEditingController();
  final notesCtrl = TextEditingController();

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
                'Eier detailliert erfassen',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: count > 1
                        ? () => setModalState(() => count--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      '$count Eier',
                      style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () => setModalState(() => count++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<EggColor>(
                      initialValue: eggColor,
                      decoration: const InputDecoration(labelText: 'Eifarbe'),
                      items: EggColor.values
                          .map(
                            (e) =>
                                DropdownMenuItem(value: e, child: Text(e.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => eggColor = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<EggQualityTag>(
                      initialValue: quality,
                      decoration: const InputDecoration(labelText: 'Qualität'),
                      items: EggQualityTag.values
                          .map(
                            (e) =>
                                DropdownMenuItem(value: e, child: Text(e.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => quality = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: chickenId,
                      decoration: const InputDecoration(
                        labelText: 'Henne (optional)',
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
                      onChanged: (v) => setModalState(() => chickenId = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: weightCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ø Gewicht (g, opt.)',
                        hintText: 'z. B. 62',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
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
                      label: Text(formatDateDe(date)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notiz'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    await store.addEggLog(
                      EggLog(
                        date: date,
                        coopId: coopId,
                        chickenId: chickenId,
                        count: count,
                        eggColor: eggColor,
                        avgWeightGrams: int.tryParse(weightCtrl.text.trim()),
                        qualityTag: quality,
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
        ),
      ),
    ),
  );
}

Future<void> _openEggDisposalForm(BuildContext context, AppStore store) async {
  var usage = EggUsageType.sold;
  final countCtrl = TextEditingController(text: '10');
  final priceCtrl = TextEditingController(
    text: (10 * store.settings.eggReferenceValue).toStringAsFixed(2),
  );
  final customerCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  DateTime date = dateOnly(DateTime.now());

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
                'Eier-Abgang / Eierkasse buchen',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<EggUsageType>(
                initialValue: usage,
                decoration: const InputDecoration(labelText: 'Verwendung'),
                items: EggUsageType.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => usage = v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: countCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Anzahl Eier *'),
                      onChanged: (v) {
                        final n = int.tryParse(v) ?? 0;
                        if (usage == EggUsageType.sold && n > 0) {
                          priceCtrl.text = (n * store.settings.eggReferenceValue)
                              .toStringAsFixed(2);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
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
                      label: Text(formatDateDe(date)),
                    ),
                  ),
                ],
              ),
              if (usage == EggUsageType.sold) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Einnahme (€)',
                          helperText: 'Wird automatisch in Finanzen verbucht',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: customerCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nachbar / Kunde',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notiz'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final n = int.tryParse(countCtrl.text.trim()) ?? 0;
                    if (n <= 0) return;
                    await store.addEggDisposal(
                      EggDisposal(
                        date: date,
                        count: n,
                        usageType: usage,
                        priceTotal: usage == EggUsageType.sold
                            ? parseDeDouble(priceCtrl.text)
                            : 0,
                        customerName: customerCtrl.text.trim(),
                        notes: notesCtrl.text.trim(),
                      ),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Buchen'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
