import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// "Heute im Stall" Dashboard:
/// Designed for one-handed outdoor coop use with large touch targets,
/// instant 1-tap egg logging with Undo, prominent withdrawal/health banners,
/// and today's due cleaning & maintenance checklist.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  final AppStore store;
  final ValueChanged<int> onNavigateTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _selectedCoopId;
  EggQualityTag _quickQuality = EggQualityTag.normal;

  Future<void> _quickAddEgg(EggColor color, {int count = 1}) async {
    final coopId =
        _selectedCoopId ??
        (widget.store.coops.isNotEmpty ? widget.store.coops.first.id : null);
    final logId = await widget.store.addEggLog(
      EggLog(
        date: dateOnly(DateTime.now()),
        coopId: coopId,
        count: count,
        eggColor: color,
        qualityTag: _quickQuality,
      ),
    );
    if (!mounted) return;
    final tagNote = _quickQuality == EggQualityTag.normal
        ? ''
        : ' (${_quickQuality.label})';
    if (_quickQuality != EggQualityTag.normal) {
      setState(() => _quickQuality = EggQualityTag.normal);
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1500),
        margin: const EdgeInsets.fromLTRB(32, 0, 32, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        content: Row(
          children: [
            Expanded(
              child: Text(
                '+$count ${color.label.split(' ').first}$tagNote',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            InkWell(
              onTap: () {
                messenger.clearSnackBars();
                widget.store.deleteEggLog(logId);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Rückgängig',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.inversePrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final alerts = store.smartAlerts;
    final dueTasks = store.dueMaintenanceTasks;
    final activeIncubations = store.incubations
        .where((i) => i.status == IncubationStatus.active)
        .toList();
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Heute im Stall'),
        actions: [
          if (store.settings.biosecurityLockdown)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: StatusBadge(
                label: 'Stallpflicht',
                color: AppTheme.warningAmber,
                icon: Icons.shield,
              ),
            ),
          IconButton(
            onPressed: () => widget.onNavigateTab(4),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Einstellungen & Backup',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: store.reloadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            // 1. Smart Alerts & Critical Withdrawal Blocker
            if (alerts.isNotEmpty) ...[
              ...alerts.map(
                (a) => AlertBannerCard(
                  alert: a,
                  onTap: a.targetTabIndex == null
                      ? null
                      : () => widget.onNavigateTab(a.targetTabIndex!),
                ),
              ),
              const SizedBox(height: 6),
            ],

            // 2. KPI Grid (Responsive 2 cols phone / 4 cols tablet, fixed min height)
            GridView(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isWide ? 4 : 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 148,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                KpiCard(
                  label: 'Eier heute',
                  value: '${store.eggsTodayCount}',
                  subtitle:
                      '7T-Quote: ${store.adjustedLayingRatePercent(days: 7).toStringAsFixed(0)} % (${store.activeLayers.length} Hennen)',
                  icon: Icons.egg,
                  accentColor: AppTheme.amberAccent,
                  onTap: () => widget.onNavigateTab(2),
                ),
                KpiCard(
                  label: 'Aktiver Bestand',
                  value: '${store.activeFlock.length} Tiere',
                  subtitle:
                      '${store.activeLayers.length} Leger • ${store.activeRoosterCount} Hähne',
                  icon: Icons.pets,
                  accentColor: AppTheme.primaryForest,
                  onTap: () => widget.onNavigateTab(1),
                ),
                KpiCard(
                  label: 'Futter-Reichweite',
                  value: store.feedRunwayDays == null
                      ? '—'
                      : '${store.feedRunwayDays!.toStringAsFixed(0)} Tage',
                  subtitle:
                      '${store.totalDailyFeedStockKg.toStringAsFixed(1)} kg • ~${store.estimatedDailyFeedKg.toStringAsFixed(2)} kg/Tag',
                  icon: Icons.inventory_2,
                  accentColor: (store.feedRunwayDays ?? 99) <= 5
                      ? AppTheme.warningAmber
                      : Colors.teal,
                  onTap: () => widget.onNavigateTab(3),
                ),
                KpiCard(
                  label: 'Fällige Aufgaben',
                  value: '${dueTasks.length}',
                  subtitle: dueTasks.isEmpty
                      ? 'Alles erledigt'
                      : dueTasks.first.title,
                  icon: Icons.cleaning_services,
                  accentColor: dueTasks.isEmpty
                      ? AppTheme.primaryForest
                      : AppTheme.warningAmber,
                  onTap: () => widget.onNavigateTab(3),
                ),
              ],
            ),

            // 3. 1-Tap Quick-Action Egg Counter (Coop Thumb Zone)
            SectionHeader(
              title: '1-Tap Eier-Zähler',
              subtitle: store.activeEggWithdrawals().isNotEmpty
                  ? 'ACHTUNG: Wartezeit aktiv – Eier werden automatisch gesperrt markiert!'
                  : 'Antippen für +1 Ei – Rückgängig per Snackbar',
              trailing: TextButton(
                onPressed: () => widget.onNavigateTab(2),
                child: const Text('Alle Eier'),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (store.coops.isNotEmpty) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: store.coops.map((c) {
                            final selected =
                                (_selectedCoopId ?? store.coops.first.id) ==
                                c.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${c.name} (${store.countInCoop(c.id!)})',
                                ),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _selectedCoopId = c.id),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Big 56dp+ Egg Color Quick Buttons
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        EggColor.brown,
                        EggColor.white,
                        EggColor.green,
                        EggColor.chocolate,
                        EggColor.cream,
                      ].map((color) {
                        return SizedBox(
                          height: 58,
                          child: ElevatedButton.icon(
                            onPressed: () => _quickAddEgg(color),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Container(
                              width: 22,
                              height: 26,
                              decoration: BoxDecoration(
                                color: color.swatch,
                                borderRadius: const BorderRadius.all(
                                  Radius.elliptical(22, 26),
                                ),
                                border: Border.all(
                                  color: Colors.black26,
                                  width: 1.2,
                                ),
                              ),
                            ),
                            label: Text(
                              '+1 ${color.label.split(' ').first}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    // Quick quality anomaly tag selector
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Text(
                            'Qualität: ',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(width: 4),
                          ...[
                            EggQualityTag.normal,
                            EggQualityTag.softShell,
                            EggQualityTag.thinShell,
                            EggQualityTag.doubleYolk,
                            EggQualityTag.broken,
                          ].map((tag) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(tag.label),
                                selected: _quickQuality == tag,
                                onSelected: (_) =>
                                    setState(() => _quickQuality = tag),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Today's Due Coop Cleaning & Maintenance Tasks
            SectionHeader(
              title: 'Heute fällige Stall-Aufgaben',
              subtitle: dueTasks.isEmpty
                  ? 'Alle Reinigungs- & Wartungsintervalle sind im grünen Bereich'
                  : 'Intervall startet automatisch ab Erledigungsdatum neu',
              trailing: TextButton(
                onPressed: () => widget.onNavigateTab(3),
                child: const Text('Stallplan'),
              ),
            ),
            if (dueTasks.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: AppTheme.primaryForest,
                    size: 30,
                  ),
                  title: const Text('Keine offenen Aufgaben für heute'),
                  subtitle: Text(
                    store.maintenanceTasks.isNotEmpty
                        ? 'Nächste Aufgabe: ${store.maintenanceTasks.first.title} am ${formatDateDe(store.maintenanceTasks.first.nextDueDate)}'
                        : 'Füge im Stallplan deine Routinen hinzu.',
                  ),
                ),
              )
            else
              ...dueTasks.take(5).map((task) {
                final overdueDays = -task.daysUntilDue();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${store.coopNameById(task.coopId)} • ${overdueDays > 0 ? "$overdueDays Tage überfällig" : "Heute fällig"} • alle ${task.effectiveIntervalDays()} Tage',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Auf morgen verschieben',
                          onPressed: () async {
                            await store.snoozeTaskToTomorrow(task);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '"${task.title}" auf morgen verschoben',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.snooze),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            await store.markTaskDone(task);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Erledigt! Nächster Termin in ${task.effectiveIntervalDays()} Tagen.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Erledigt'),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            // 5. Active Incubations Preview (if any)
            if (activeIncubations.isNotEmpty) ...[
              SectionHeader(
                title: 'Laufende Brut',
                trailing: TextButton(
                  onPressed: () => widget.onNavigateTab(4),
                  child: const Text('Brutkalender'),
                ),
              ),
              ...activeIncubations.map((inc) {
                final day = inc.currentDay().clamp(0, 21);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${inc.title} (${inc.mode.label})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            StatusBadge(
                              label: 'Tag $day / 21',
                              color: AppTheme.amberAccent,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (day / 21.0).clamp(0.0, 1.0),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          inc.currentPhaseHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],

            // 6. Quick Summary of Coops (Hauptstall & Nebenstall)
            if (store.coops.isNotEmpty) ...[
              const SectionHeader(
                title: 'Deine Ställe im Überblick',
                subtitle: 'Besatz & Nutzung',
              ),
              ...store.coops.map((c) {
                final count = store.countInCoop(c.id!);
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.primaryContainer,
                      child: Icon(
                        c.purpose == CoopPurpose.main
                            ? Icons.home_work
                            : Icons.house_siding,
                      ),
                    ),
                    title: Text(
                      c.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${c.purpose.label}${c.notes.isNotEmpty ? " • ${c.notes}" : ""}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      '$count / ${c.capacity}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    onTap: () => widget.onNavigateTab(1),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
