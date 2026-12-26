import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Finance, Accessories, Egg Cashbox & 2-Tier Egg Cost Economics.
class FinanceScreen extends StatelessWidget {
  const FinanceScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  final AppStore store;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final opCost = store.operationalCostPerEgg;
    final fullCost = store.fullCostPerEgg;
    final netCash = store.totalIncome - store.totalExpenses;
    final netWithOwnValue =
        (store.totalIncome + store.imputedOwnEggValue) - store.totalExpenses;

    // Group expenses by category
    final byCategory = <FinanceCategory, double>{};
    for (final e in store.financeEntries.where((f) => !f.isIncome)) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }
    final sortedCats = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // 2-Tier Egg Cost Economics Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.euro, color: AppTheme.amberAccent),
                    SizedBox(width: 8),
                    Text(
                      'Ehrlicher Preis pro Ei (2 Ebenen)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Laufende Kosten / Ei',
                        value: opCost == null ? '—' : formatEur(opCost),
                        caption: 'Futter, Einstreu, Tierarzt',
                      ),
                    ),
                    Expanded(
                      child: _MetricTile(
                        title: 'Vollkosten / Ei',
                        value: fullCost == null ? '—' : formatEur(fullCost),
                        caption: 'inkl. Stall, Zubehör & Tiere',
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Ausgaben gesamt',
                        value: formatEur(store.totalExpenses),
                        caption:
                            'Laufend: ${formatEur(store.recurringExpenses)}',
                      ),
                    ),
                    Expanded(
                      child: _MetricTile(
                        title: 'Einnahmen + Eigenwert',
                        value: formatEur(
                          store.totalIncome + store.imputedOwnEggValue,
                        ),
                        caption:
                            'Bar: ${formatEur(store.totalIncome)} • Eigenwert (${formatEur(store.settings.eggReferenceValue)}/Ei): ${formatEur(store.imputedOwnEggValue)}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (netWithOwnValue >= 0
                            ? AppTheme.primaryForest
                            : AppTheme.warningAmber)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Gesamtbilanz inkl. Eigenwert:',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        formatEur(netWithOwnValue),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: netWithOwnValue >= 0
                              ? AppTheme.primaryForest
                              : AppTheme.warningAmber,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Reine Kassen-Bilanz (ohne Eigenwert): ${formatEur(netCash)} • Basis: ${store.totalEggsAllTime} gelegte Eier',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),

        // Expense Breakdown by Category
        if (sortedCats.isNotEmpty) ...[
          const SectionHeader(title: 'Ausgaben nach Kategorie'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: sortedCats.map((entry) {
                  final ratio = store.totalExpenses > 0
                      ? entry.value / store.totalExpenses
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${formatEur(entry.value)} (${(ratio * 100).toStringAsFixed(0)} %)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],

        // Transactions List
        SectionHeader(
          title: 'Alle Buchungen (${store.financeEntries.length})',
          trailing: TextButton.icon(
            onPressed: () async {
              final csv = await PdfExportService.instance
                  .exportEggsAndFinanceCsv(store);
              await PdfExportService.instance.shareFile(
                csv,
                subject: 'ChickenManager Finanzen & Eier CSV',
              );
            },
            icon: const Icon(Icons.table_view, size: 18),
            label: const Text('CSV'),
          ),
        ),
        if (store.financeEntries.isEmpty)
          EmptyStateBox(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Noch keine Buchungen',
            subtitle:
                'Futter-, Einstreu-, Tierarzt- und Eierverkaufs-Einträge erscheinen hier automatisch. Zubehör & Stallbau kannst du direkt hinzufügen.',
            actionLabel: 'Ausgabe / Einnahme buchen',
            onAction: () => _openFinanceForm(context, store),
          )
        else
          ...store.financeEntries.take(60).map((f) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      (f.isIncome ? AppTheme.primaryForest : AppTheme.dangerRed)
                          .withValues(alpha: 0.14),
                  child: Icon(
                    f.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                    color: f.isIncome
                        ? AppTheme.primaryForest
                        : AppTheme.dangerRed,
                  ),
                ),
                title: Text(
                  f.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${formatDateDe(f.date)} • ${f.category.label}${!f.isIncome && !f.isRecurring ? " • Investition" : ""}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${f.isIncome ? "+" : "-"}${formatEur(f.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: f.isIncome
                            ? AppTheme.primaryForest
                            : AppTheme.dangerRed,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () => store.deleteFinanceEntry(f.id!),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );

    if (embedded) {
      return Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openFinanceForm(context, store),
          icon: const Icon(Icons.add),
          label: const Text('Buchung'),
        ),
        body: body,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Finanzen & Preis pro Ei')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFinanceForm(context, store),
        icon: const Icon(Icons.add),
        label: const Text('Buchung'),
      ),
      body: body,
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.caption,
  });

  final String title;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(caption, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

Future<void> _openFinanceForm(BuildContext context, AppStore store) async {
  var category = FinanceCategory.accessory;
  bool isRecurring = category.defaultRecurring;
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  DateTime date = dateOnly(DateTime.now());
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
                'Zubehör, Ausgabe oder Einnahme buchen',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<FinanceCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategorie'),
                items: FinanceCategory.values
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          '${e.isIncome ? "[Einnahme] " : ""}${e.label}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setModalState(() {
                      category = v;
                      isRecurring = v.defaultRecurring;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung * (z. B. Futterautomat, Hühnerklappe)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Betrag (€) *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2018),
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
              if (!category.isIncome)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Laufende Betriebskosten'),
                  subtitle: const Text(
                    'Aus = einmalige Investition (Stall, Zaun, Technik)',
                  ),
                  value: isRecurring,
                  onChanged: (v) => setModalState(() => isRecurring = v),
                ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notiz / Händler'),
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
                    final amount = parseDeDouble(amountCtrl.text);
                    if (titleCtrl.text.trim().isEmpty || amount <= 0) return;
                    await store.saveFinanceEntry(
                      FinanceEntry(
                        date: date,
                        isIncome: category.isIncome,
                        category: category,
                        isRecurring: isRecurring,
                        amount: amount,
                        title: titleCtrl.text.trim(),
                        photoPath: photoPath,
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
