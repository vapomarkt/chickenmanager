import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'backup_settings_screen.dart';
import 'compliance_screen.dart';
import 'finance_screen.dart';
import 'incubation_screen.dart';

/// Adaptive Hub for Finance, Incubation, DE Compliance & Backup/Settings.
/// Renders as a clean menu on phones and a Two-Pane Master-Detail view on tablets.
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  int _selectedSection = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final activeInc = store.incubations
        .where((i) => i.status == IncubationStatus.active)
        .length;

    final entries = [
      (
        icon: Icons.euro,
        color: AppTheme.amberAccent,
        title: 'Finanzen & Preis pro Ei',
        subtitle:
            'Ausgaben: ${formatEur(store.totalExpenses)} • Eierkasse: ${formatEur(store.eggSalesRevenue)}',
        pageBuilder: (bool embedded) =>
            FinanceScreen(store: store, embedded: embedded),
      ),
      (
        icon: Icons.wb_sunny,
        color: Colors.deepOrange,
        title: 'Brut, Glucken & Küken',
        subtitle: activeInc > 0
            ? '$activeInc aktive Brut(en) • 21-Tage-Kalender'
            : '21-Tage-Brutkalender, Schieren & Aufzucht',
        pageBuilder: (bool embedded) =>
            IncubationScreen(store: store, embedded: embedded),
      ),
      (
        icon: Icons.menu_book,
        color: AppTheme.primaryForest,
        title: 'Bestandsbuch & Recht (DE)',
        subtitle:
            '§ 2 GeflPestSchV (${store.stockRegister.length} Einträge), TSK, Urlaubsplan PDF',
        pageBuilder: (bool embedded) =>
            ComplianceScreen(store: store, embedded: embedded),
      ),
      (
        icon: Icons.cloud_upload,
        color: AppTheme.infoBlue,
        title: 'Backup (Google Drive) & Einstellungen',
        subtitle:
            'ZIP-Backup & Restore, Design-Theme, Betriebs-/Tierarzt-Daten',
        pageBuilder: (bool embedded) =>
            BackupSettingsScreen(store: store, embedded: embedded),
      ),
    ];

    final menuList = ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (ctx, idx) {
        final item = entries[idx];
        final selected = isWide && _selectedSection == idx;
        return Card(
          color: selected
              ? Theme.of(
                  context,
                ).colorScheme.primaryContainer.withValues(alpha: 0.5)
              : null,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: item.color.withValues(alpha: 0.16),
              child: Icon(item.icon, color: item.color),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(item.subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              if (isWide) {
                setState(() => _selectedSection = idx);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AnimatedBuilder(
                      animation: store,
                      builder: (ctx, _) => item.pageBuilder(false),
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Mehr & Verwaltung')),
      body: isWide
          ? Row(
              children: [
                SizedBox(width: 360, child: menuList),
                const VerticalDivider(width: 1),
                Expanded(
                  child: entries[_selectedSection].pageBuilder(true),
                ),
              ],
            )
          : menuList,
    );
  }
}
