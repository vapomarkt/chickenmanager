import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// German Poultry Compliance Hub:
/// - Legal Bestandsregister (§ 2 GeflPestSchV) with PDF Export
/// - Tierseuchenkasse (TSK) Stichtag 01.01. auto-count
/// - Biosecurity Lockdown (Aufstallungspflicht / Vogelgrippe) Checklist
/// - Shareable Vacation Care Guide PDF (Urlaubsvertretung)
class ComplianceScreen extends StatelessWidget {
  const ComplianceScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  final AppStore store;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final s = store.settings;

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // PDF & Export Action Cards
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Behörden-Exporte & Urlaubsplan (PDF / CSV)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Betriebs-Nr.: ${s.betriebsnummer.isEmpty ? "nicht hinterlegt" : s.betriebsnummer} • '
                  'TSK-Nr.: ${s.tskNumber.isEmpty ? "nicht hinterlegt" : s.tskNumber}\n'
                  'Aktueller Bestand für TSK-Meldung (Stichtag 01.01.): ${store.activeFlock.length} Tiere',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        final file = await PdfExportService.instance
                            .generateBestandsregisterPdf(store);
                        await PdfExportService.instance.shareFile(
                          file,
                          subject: 'Bestandsregister Geflügel (§ 2 GeflPestSchV)',
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Bestandsregister PDF'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final file = await PdfExportService.instance
                            .generateVacationGuidePdf(store);
                        await PdfExportService.instance.shareFile(
                          file,
                          subject: 'Urlaubsvertretung Hühner – Kurzplan',
                        );
                      },
                      icon: const Icon(Icons.flight_takeoff),
                      label: const Text('Urlaubsplan PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final csv = await PdfExportService.instance
                            .exportEggsAndFinanceCsv(store);
                        await PdfExportService.instance.shareFile(
                          csv,
                          subject: 'ChickenManager Export CSV',
                        );
                      },
                      icon: const Icon(Icons.table_view),
                      label: const Text('Eier & Finanzen CSV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Aufstallungspflicht (Vogelgrippe) Toggle & Biosecurity Checklist
        Card(
          color: s.biosecurityLockdown
              ? AppTheme.warningAmber.withValues(alpha: 0.12)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Aufstallungspflicht (Vogelgrippe) aktiv',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Zeigt Warnbanner auf dem Dashboard & Biosicherheits-Hinweise.',
                  ),
                  value: s.biosecurityLockdown,
                  onChanged: (v) => store.saveSettings(
                    s.copyWith(biosecurityLockdown: v),
                  ),
                ),
                if (s.biosecurityLockdown) ...[
                  const Divider(),
                  const Text(
                    'Biosicherheits-Checkliste:',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '• Stallschuhe / Schuhdesinfektion vor Betreten des Stalls\n'
                    '• Futter & Tränken unzugänglich für Wildvögel lagern/aufstellen\n'
                    '• Auslauf dicht überdacht & seitlich vogelsicher vernetzt\n'
                    '• Hände vor/nach Stallbesuch waschen & fremde Besucher fernhalten',
                  ),
                ],
              ],
            ),
          ),
        ),

        // Bestandsregister Table List
        SectionHeader(
          title: 'Bestandsregister (§ 2 GeflPestSchV)',
          subtitle:
              'Wird bei Tier-Zugängen, Schlupf & Abgängen automatisch befüllt',
          trailing: TextButton.icon(
            onPressed: () => _openManualRegisterDialog(context, store),
            icon: const Icon(Icons.add),
            label: const Text('Manuell'),
          ),
        ),
        if (store.stockRegister.isEmpty)
          const EmptyStateBox(
            icon: Icons.menu_book_outlined,
            title: 'Noch keine Einträge im Bestandsregister',
            subtitle:
                'Sobald du Hühner anlegst oder ausbuchst, wird jeder Zugang, Schlupf und Verlust hier rechtssicher dokumentiert.',
          )
        else
          ...store.stockRegister.map((e) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      (e.entryType.isAddition
                              ? AppTheme.primaryForest
                              : AppTheme.dangerRed)
                          .withValues(alpha: 0.14),
                  child: Text(
                    '${e.entryType.isAddition ? "+" : "-"}${e.quantity}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: e.entryType.isAddition
                          ? AppTheme.primaryForest
                          : AppTheme.dangerRed,
                    ),
                  ),
                ),
                title: Text(
                  '${formatDateDe(e.date)} • ${e.entryType.label}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if (e.breed.isNotEmpty) e.breed else e.species,
                    if (e.partnerNameAddress.isNotEmpty) e.partnerNameAddress,
                    if (e.reason.isNotEmpty) e.reason,
                  ].join(' • '),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => store.deleteStockRegisterEntry(e.id!),
                ),
              ),
            );
          }),
      ],
    );

    if (embedded) return Scaffold(body: body);
    return Scaffold(
      appBar: AppBar(title: const Text('Bestandsbuch & Recht (DE)')),
      body: body,
    );
  }
}

Future<void> _openManualRegisterDialog(
  BuildContext context,
  AppStore store,
) async {
  var type = StockRegisterEntryType.arrival;
  final qtyCtrl = TextEditingController(text: '1');
  final breedCtrl = TextEditingController();
  final partnerCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Bestandsregister-Eintrag'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<StockRegisterEntryType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Vorgang'),
                items: StockRegisterEntryType.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Anzahl Tiere *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: breedCtrl,
                decoration: const InputDecoration(labelText: 'Rasse'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: partnerCtrl,
                decoration: const InputDecoration(
                  labelText: 'Herkunft / Verbleib (Name & Adresse)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Grund / Notiz'),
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
              final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
              if (qty <= 0) return;
              await store.addStockRegisterEntry(
                StockRegisterEntry(
                  date: dateOnly(DateTime.now()),
                  entryType: type,
                  quantity: qty,
                  breed: breedCtrl.text.trim(),
                  partnerNameAddress: partnerCtrl.text.trim(),
                  reason: reasonCtrl.text.trim(),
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
