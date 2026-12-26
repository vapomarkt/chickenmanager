import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Herd & Health Hub:
/// - Segment 0: Flock management (Hauptstall/Nebenstall filter, individual profiles,
///   photo, ring color/number, age, weight log, status, exit/Bestandsregister flow)
/// - Segment 1: Health, Parasites, ND Vaccination Calendar & Withdrawal Blockers
/// Supports Adaptive Two-Pane Master-Detail layout on tablets (>= 760dp).
class HerdScreen extends StatefulWidget {
  const HerdScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<HerdScreen> createState() => _HerdScreenState();
}

class _HerdScreenState extends State<HerdScreen> {
  int _segment = 0; // 0 = Herde, 1 = Gesundheit & Impfungen
  int? _coopFilter; // null = Alle
  bool _showExited = false;
  int? _selectedChickenId;

  List<Chicken> _filteredChickens() {
    final base = _showExited
        ? widget.store.exitedFlock
        : widget.store.activeFlock;
    if (_coopFilter == null) return base;
    return base.where((c) => c.coopId == _coopFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Herde & Gesundheit'),
        actions: [
          if (_segment == 0)
            IconButton(
              icon: Icon(
                _showExited ? Icons.visibility : Icons.history,
              ),
              tooltip: _showExited ? 'Aktive Herde zeigen' : 'Abgänge anzeigen',
              onPressed: () => setState(() => _showExited = !_showExited),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_segment == 0) {
            _openChickenForm(context, store);
          } else {
            _openHealthForm(context, store);
          }
        },
        icon: const Icon(Icons.add),
        label: Text(_segment == 0 ? 'Huhn anlegen' : 'Eintrag / Impfung'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.pets),
                  label: Text('Herde (${store.activeFlock.length})'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.medical_services),
                  label: Text('Gesundheit (${store.healthRecords.length})'),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          Expanded(
            child: _segment == 0
                ? _buildHerdBody(context, store, isWide)
                : _buildHealthBody(context, store),
          ),
        ],
      ),
    );
  }

  Widget _buildHerdBody(BuildContext context, AppStore store, bool isWide) {
    final list = _filteredChickens();
    Chicken? selected;
    if (isWide && list.isNotEmpty) {
      selected = list.firstWhere(
        (c) => c.id == _selectedChickenId,
        orElse: () => list.first,
      );
    }

    final listColumn = Column(
      children: [
        // Coop Filter Bar
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              FilterChip(
                label: Text(
                  _showExited
                      ? 'Abgänge (${store.exitedFlock.length})'
                      : 'Alle (${store.activeFlock.length})',
                ),
                selected: _coopFilter == null,
                onSelected: (_) => setState(() => _coopFilter = null),
              ),
              const SizedBox(width: 8),
              ...store.coops.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('${c.name} (${store.countInCoop(c.id!)})'),
                    selected: _coopFilter == c.id,
                    onSelected: (_) => setState(() => _coopFilter = c.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyStateBox(
                  icon: Icons.pets,
                  title: _showExited
                      ? 'Keine Abgänge protokolliert'
                      : 'Noch keine Hühner erfasst',
                  subtitle: _showExited
                      ? 'Verkaufte, verstorbene oder geschlachtete Tiere erscheinen hier und automatisch im Bestandsregister.'
                      : 'Lege deine Hennen, Hähne und Küken an – inkl. Rasse, Fußring, Foto, Kaufpreis und Stall.',
                  actionLabel: _showExited ? null : 'Erstes Huhn anlegen',
                  onAction: _showExited
                      ? null
                      : () => _openChickenForm(context, store),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: list.length,
                  itemBuilder: (ctx, idx) {
                    final ch = list[idx];
                    final isSelected = isWide && selected?.id == ch.id;
                    return _ChickenListTile(
                      chicken: ch,
                      coopName: store.coopNameById(ch.coopId),
                      selected: isSelected,
                      onTap: () {
                        if (isWide) {
                          setState(() => _selectedChickenId = ch.id);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => _ChickenDetailPage(
                                store: store,
                                chickenId: ch.id!,
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );

    if (!isWide) return listColumn;

    return Row(
      children: [
        SizedBox(width: 380, child: listColumn),
        const VerticalDivider(width: 1),
        Expanded(
          child: selected == null
              ? const EmptyStateBox(
                  icon: Icons.touch_app,
                  title: 'Tier auswählen',
                  subtitle: 'Wähle links ein Huhn aus, um Profil, Gewicht & Gesundheit anzusehen.',
                )
              : _ChickenDetailView(
                  store: store,
                  chickenId: selected.id!,
                ),
        ),
      ],
    );
  }

  Widget _buildHealthBody(BuildContext context, AppStore store) {
    final activeEggW = store.activeEggWithdrawals();
    final activeMeatW = store.activeMeatWithdrawals();
    final ndList = store.healthRecords
        .where((r) => r.recordType == HealthRecordType.vaccination)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Active Withdrawal Status Card
        if (activeEggW.isNotEmpty || activeMeatW.isNotEmpty)
          Card(
            color: AppTheme.dangerRed.withValues(alpha: 0.12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppTheme.dangerRed.withValues(alpha: 0.5)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.block, color: AppTheme.dangerRed),
                      SizedBox(width: 8),
                      Text(
                        'Aktive Wartezeiten',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppTheme.dangerRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...activeEggW.map(
                    (r) => Text(
                      '• Eier gesperrt bis ${formatDateDe(r.eggWithdrawalUntil)} (${r.title} – ${r.chickenId != null ? store.chickenNameById(r.chickenId) : store.coopNameById(r.coopId)})',
                    ),
                  ),
                  ...activeMeatW.map(
                    (r) => Text(
                      '• Fleisch gesperrt bis ${formatDateDe(r.meatWithdrawalUntil)} (${r.title})',
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Quick ND Vaccination Card (DE legal requirement)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.vaccines, color: AppTheme.primaryForest),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'ND-Impfpflicht (Newcastle Disease)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _openHealthForm(
                        context,
                        store,
                        presetType: HealthRecordType.vaccination,
                        presetTitle: 'ND-Impfung (Trinkwasser)',
                        presetNextDueDays: store.settings.ndIntervalDays,
                      ),
                      child: const Text('+ ND impfen'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  ndList.isEmpty
                      ? 'In Deutschland ab dem 1. Huhn gesetzlich vorgeschrieben (alle 6–12 Wochen Trinkwasser oder jährlich Injektion). Impfbescheinigung als Foto ablegen!'
                      : 'Letzte Impfung: ${formatDateDe(ndList.first.date)} • Nächster Termin: ${formatDateDe(ndList.first.nextDueDate)} • Charge: ${ndList.first.batchNumber.isEmpty ? "—" : ndList.first.batchNumber}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),

        // Quick Presets Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.bug_report, size: 18),
                label: const Text('+ Entwurmung'),
                onPressed: () => _openHealthForm(
                  context,
                  store,
                  presetType: HealthRecordType.deworming,
                  presetTitle: 'Entwurmung (Flubenol / Kotprobe)',
                ),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.pest_control, size: 18),
                label: const Text('+ Rote Vogelmilbe'),
                onPressed: () => _openHealthForm(
                  context,
                  store,
                  presetType: HealthRecordType.parasite,
                  presetTitle: 'Milbenbehandlung / Kieselgur',
                ),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.healing, size: 18),
                label: const Text('+ Krankheit / Tierarzt'),
                onPressed: () => _openHealthForm(
                  context,
                  store,
                  presetType: HealthRecordType.illness,
                ),
              ),
            ],
          ),
        ),

        const SectionHeader(title: 'Gesundheits-, Impf- & Behandlungslog'),
        if (store.healthRecords.isEmpty)
          const EmptyStateBox(
            icon: Icons.medical_information_outlined,
            title: 'Noch keine Gesundheitseinträge',
            subtitle:
                'Dokumentiere Krankheiten, ND-Impfungen, Entwurmungen und Milbenkontrollen inkl. automatischer Eier-Wartezeiten.',
          )
        else
          ...store.healthRecords.map((rec) {
            final targetLabel = rec.chickenId != null
                ? store.chickenNameById(rec.chickenId)
                : store.coopNameById(rec.coopId);
            final eggActive = rec.isEggWithdrawalActive(DateTime.now());
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: eggActive
                      ? AppTheme.dangerRed.withValues(alpha: 0.16)
                      : Theme.of(context).colorScheme.primaryContainer,
                  child: Icon(
                    switch (rec.recordType) {
                      HealthRecordType.vaccination => Icons.vaccines,
                      HealthRecordType.deworming => Icons.medication,
                      HealthRecordType.parasite => Icons.pest_control,
                      HealthRecordType.vetVisit => Icons.local_hospital,
                      _ => Icons.healing,
                    },
                    color: eggActive ? AppTheme.dangerRed : null,
                  ),
                ),
                title: Text(
                  rec.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatDateDe(rec.date)} • $targetLabel • ${rec.recordType.label}',
                    ),
                    if (rec.medication.isNotEmpty || rec.batchNumber.isNotEmpty)
                      Text(
                        'Mittel: ${rec.medication.isEmpty ? "—" : rec.medication}${rec.batchNumber.isNotEmpty ? " • Charge: ${rec.batchNumber}" : ""}',
                      ),
                    if (rec.eggWithdrawalUntil != null)
                      Text(
                        'Eier-Wartezeit bis ${formatDateDe(rec.eggWithdrawalUntil)}',
                        style: TextStyle(
                          color: eggActive ? AppTheme.dangerRed : null,
                          fontWeight: eggActive ? FontWeight.w700 : null,
                        ),
                      ),
                    if (rec.nextDueDate != null)
                      Text('Nächster Termin: ${formatDateDe(rec.nextDueDate)}'),
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (rec.cost > 0)
                      Text(
                        formatEur(rec.cost),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    if (rec.photoPath != null)
                      const Icon(Icons.photo, size: 16),
                  ],
                ),
                onLongPress: () async {
                  final ok = await confirmDeleteDialog(
                    context,
                    title: 'Eintrag löschen?',
                    message: 'Möchtest du "${rec.title}" wirklich entfernen?',
                  );
                  if (ok) await store.deleteHealthRecord(rec.id!);
                },
              ),
            );
          }),
      ],
    );
  }
}

class _ChickenListTile extends StatelessWidget {
  const _ChickenListTile({
    required this.chicken,
    required this.coopName,
    required this.selected,
    required this.onTap,
  });

  final Chicken chicken;
  final String coopName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        chicken.photoPath != null && File(chicken.photoPath!).existsSync();
    return Card(
      color: selected
          ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5)
          : null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: CircleAvatar(
          radius: 26,
          backgroundImage: hasPhoto ? FileImage(File(chicken.photoPath!)) : null,
          backgroundColor: chicken.eggColor.swatch.withValues(alpha: 0.4),
          child: hasPhoto
              ? null
              : Text(
                  chicken.name.isNotEmpty
                      ? chicken.name.substring(0, 1).toUpperCase()
                      : 'H',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                chicken.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            StatusBadge(
              label: chicken.status.label,
              color: statusColorForChicken(chicken.status),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${chicken.breed.isEmpty ? "Rasse unbekannt" : chicken.breed} • ${chicken.sex.label} • ${chicken.ageLabel}\n$coopName${chicken.ringLabel.isNotEmpty ? " • Ring: ${chicken.ringLabel}" : ""}',
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _ChickenDetailPage extends StatelessWidget {
  const _ChickenDetailPage({
    required this.store,
    required this.chickenId,
  });

  final AppStore store;
  final int chickenId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (ctx, _) => Scaffold(
        appBar: AppBar(title: const Text('Tierprofil')),
        body: _ChickenDetailView(store: store, chickenId: chickenId),
      ),
    );
  }
}

class _ChickenDetailView extends StatelessWidget {
  const _ChickenDetailView({
    required this.store,
    required this.chickenId,
  });

  final AppStore store;
  final int chickenId;

  @override
  Widget build(BuildContext context) {
    final idx = store.chickens.indexWhere((c) => c.id == chickenId);
    if (idx == -1) {
      return const EmptyStateBox(
        icon: Icons.pets,
        title: 'Tier nicht gefunden',
        subtitle: 'Das Tier wurde möglicherweise gelöscht.',
      );
    }
    final ch = store.chickens[idx];
    final chWeights = store.weights
        .where((w) => w.chickenId == ch.id)
        .toList();
    final chHealth = store.healthRecords
        .where((r) => r.chickenId == ch.id)
        .toList();
    final hasPhoto = ch.photoPath != null && File(ch.photoPath!).existsSync();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasPhoto) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(ch.photoPath!),
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ch.name,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${ch.breed.isEmpty ? "Rasse unbekannt" : ch.breed} • ${ch.sex.label} • ${ch.ageLabel}',
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: ch.status.label,
                      color: statusColorForChicken(ch.status),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _InfoPill(
                      icon: Icons.home_work,
                      label: store.coopNameById(ch.coopId),
                    ),
                    _InfoPill(
                      icon: Icons.egg,
                      label: 'Eifarbe: ${ch.eggColor.label}',
                    ),
                    _InfoPill(
                      icon: Icons.straighten,
                      label: ch.sizeClass.label,
                    ),
                    if (ch.ringLabel.isNotEmpty)
                      _InfoPill(
                        icon: Icons.radio_button_checked,
                        label: 'Ring: ${ch.ringLabel}',
                      ),
                    if (ch.purchasePrice > 0)
                      _InfoPill(
                        icon: Icons.euro,
                        label: 'Kauf: ${formatEur(ch.purchasePrice)}',
                      ),
                    if (ch.hatchDate != null)
                      _InfoPill(
                        icon: Icons.cake,
                        label: 'Schlupf: ${formatDateDe(ch.hatchDate)}',
                      ),
                    if (ch.purchaseDate != null)
                      _InfoPill(
                        icon: Icons.shopping_bag,
                        label: 'Kauf: ${formatDateDe(ch.purchaseDate)}',
                      ),
                  ],
                ),
                if (ch.origin.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Herkunft / Züchter: ${ch.origin}'),
                ],
                if (ch.quarantineUntil != null &&
                    ch.status == ChickenStatus.quarantine) ...[
                  const SizedBox(height: 8),
                  StatusBadge(
                    label: 'Quarantäne bis ${formatDateDe(ch.quarantineUntil)}',
                    color: AppTheme.warningAmber,
                    icon: Icons.health_and_safety,
                  ),
                ],
                if (ch.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Notizen: ${ch.notes}'),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          _openChickenForm(context, store, existing: ch),
                      icon: const Icon(Icons.edit),
                      label: const Text('Bearbeiten'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _openHealthForm(
                        context,
                        store,
                        presetChickenId: ch.id,
                      ),
                      icon: const Icon(Icons.medical_services),
                      label: const Text('+ Behandlung'),
                    ),
                    if (ch.isInFlock)
                      OutlinedButton.icon(
                        onPressed: () => _openExitDialog(context, store, ch),
                        icon: const Icon(Icons.exit_to_app),
                        label: const Text('Abgang / Verkauf'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Weight History
        SectionHeader(
          title: 'Gewichtskontrolle',
          trailing: TextButton.icon(
            onPressed: () => _openWeightDialog(context, store, ch.id!),
            icon: const Icon(Icons.add),
            label: const Text('Wiegen'),
          ),
        ),
        if (chWeights.isEmpty)
          const Card(
            child: ListTile(
              title: Text('Noch kein Gewicht erfasst'),
              subtitle: Text('Regelmäßige Brustbein- & Gewichtskontrolle hilft Krankheiten früh zu erkennen.'),
            ),
          )
        else
          ...chWeights.map(
            (w) => Card(
              child: ListTile(
                leading: const Icon(Icons.monitor_weight_outlined),
                title: Text(
                  '${w.weightGrams} g (${(w.weightGrams / 1000).toStringAsFixed(2)} kg)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${formatDateDe(w.date)}${w.notes.isNotEmpty ? " • ${w.notes}" : ""}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => store.deleteWeight(w.id!),
                ),
              ),
            ),
          ),

        // Individual Health History
        const SectionHeader(title: 'Gesundheitsverlauf dieses Tieres'),
        if (chHealth.isEmpty)
          const Card(
            child: ListTile(
              title: Text('Keine Einzeltier-Behandlungen'),
              subtitle: Text('Herden-Impfungen findest du im Reiter "Gesundheit".'),
            ),
          )
        else
          ...chHealth.map(
            (r) => Card(
              child: ListTile(
                leading: const Icon(Icons.healing),
                title: Text(r.title),
                subtitle: Text(
                  '${formatDateDe(r.date)} • ${r.medication.isEmpty ? r.recordType.label : r.medication}',
                ),
                trailing: r.eggWithdrawalUntil != null
                    ? StatusBadge(
                        label: 'WZ ${formatDateDe(r.eggWithdrawalUntil)}',
                        color: AppTheme.dangerRed,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialogs & Forms for Chickens, Weights, Exit & Health
// ---------------------------------------------------------------------------

Future<void> _openChickenForm(
  BuildContext context,
  AppStore store, {
  Chicken? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final breedCtrl = TextEditingController(text: existing?.breed ?? '');
  final ringColorCtrl = TextEditingController(text: existing?.ringColor ?? '');
  final ringNumCtrl = TextEditingController(text: existing?.ringNumber ?? '');
  final priceCtrl = TextEditingController(
    text: existing != null && existing.purchasePrice > 0
        ? existing.purchasePrice.toStringAsFixed(2)
        : '',
  );
  final originCtrl = TextEditingController(text: existing?.origin ?? '');
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');

  var sex = existing?.sex ?? ChickenSex.hen;
  var sizeClass = existing?.sizeClass ?? ChickenSizeClass.standard;
  var eggColor = existing?.eggColor ?? EggColor.brown;
  var status = existing?.status ?? ChickenStatus.laying;
  int? coopId =
      existing?.coopId ??
      (store.coops.isNotEmpty ? store.coops.first.id : null);
  DateTime? hatchDate = existing?.hatchDate;
  DateTime? purchaseDate = existing?.purchaseDate ?? dateOnly(DateTime.now());
  DateTime? quarantineUntil = existing?.quarantineUntil;
  String? photoPath = existing?.photoPath;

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
                existing == null ? 'Neues Huhn anlegen' : 'Huhn bearbeiten',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              PhotoPickerField(
                photoPath: photoPath,
                onChanged: (p) => setModalState(() => photoPath = p),
                label: 'Foto zur einfachen Erkennung im Stall',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name * (z. B. Berta, Hahn Fridolin)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: breedCtrl,
                decoration: const InputDecoration(
                  labelText: 'Rasse (z. B. Vorwerk, Marans, Grünleger)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ChickenSex>(
                      initialValue: sex,
                      decoration: const InputDecoration(labelText: 'Geschlecht'),
                      items: ChickenSex.values
                          .map(
                            (e) =>
                                DropdownMenuItem(value: e, child: Text(e.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setModalState(() {
                          sex = v;
                          if (v == ChickenSex.rooster &&
                              status == ChickenStatus.laying) {
                            status = ChickenStatus.active;
                          } else if (v == ChickenSex.chick) {
                            sizeClass = ChickenSizeClass.chick;
                            status = ChickenStatus.pullet;
                          }
                        });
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ChickenStatus>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: ChickenStatus.values
                          .where((s) => s.isInFlock || s == existing?.status)
                          .map(
                            (s) =>
                                DropdownMenuItem(value: s, child: Text(s.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setModalState(() {
                          status = v;
                          if (v == ChickenStatus.quarantine &&
                              quarantineUntil == null) {
                            quarantineUntil = dateOnly(
                              DateTime.now(),
                            ).add(const Duration(days: 14));
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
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
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ChickenSizeClass>(
                initialValue: sizeClass,
                decoration: const InputDecoration(
                  labelText: 'Größe (für Futterverbrauchs-Prognose)',
                ),
                items: ChickenSizeClass.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => sizeClass = v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ringColorCtrl,
                      decoration: const InputDecoration(labelText: 'Ringfarbe'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: ringNumCtrl,
                      decoration: const InputDecoration(labelText: 'Ring-Nr.'),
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
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: hatchDate ?? DateTime.now(),
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now().add(
                            const Duration(days: 30),
                          ),
                        );
                        if (picked != null) {
                          setModalState(() => hatchDate = picked);
                        }
                      },
                      icon: const Icon(Icons.cake, size: 18),
                      label: Text(
                        hatchDate == null
                            ? 'Schlupfdatum'
                            : 'Schlupf: ${formatDateDe(hatchDate)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: purchaseDate ?? DateTime.now(),
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setModalState(() => purchaseDate = picked);
                        }
                      },
                      icon: const Icon(Icons.shopping_bag, size: 18),
                      label: Text(
                        purchaseDate == null
                            ? 'Kaufdatum'
                            : 'Kauf: ${formatDateDe(purchaseDate)}',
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
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Kaufpreis (€)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: originCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Herkunft / Züchter',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notizen'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final model = Chicken(
                      id: existing?.id,
                      name: nameCtrl.text.trim(),
                      breed: breedCtrl.text.trim(),
                      sex: sex,
                      sizeClass: sizeClass,
                      ringColor: ringColorCtrl.text.trim(),
                      ringNumber: ringNumCtrl.text.trim(),
                      eggColor: eggColor,
                      coopId: coopId,
                      hatchDate: hatchDate,
                      purchaseDate: purchaseDate,
                      purchasePrice: parseDeDouble(priceCtrl.text),
                      origin: originCtrl.text.trim(),
                      photoPath: photoPath,
                      status: status,
                      quarantineUntil: quarantineUntil,
                      notes: notesCtrl.text.trim(),
                    );
                    await store.saveChicken(model);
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

Future<void> _openWeightDialog(
  BuildContext context,
  AppStore store,
  int chickenId,
) async {
  final weightCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Gewicht erfassen'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: weightCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Gewicht in Gramm *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: notesCtrl,
            decoration: const InputDecoration(
              labelText: 'Notiz (z. B. Brustbein gut bemuskelt)',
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
            final g = int.tryParse(weightCtrl.text.trim()) ?? 0;
            if (g <= 0) return;
            await store.addWeight(
              ChickenWeight(
                chickenId: chickenId,
                date: dateOnly(DateTime.now()),
                weightGrams: g,
                notes: notesCtrl.text.trim(),
              ),
            );
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Speichern'),
        ),
      ],
    ),
  );
}

Future<void> _openExitDialog(
  BuildContext context,
  AppStore store,
  Chicken chicken,
) async {
  var exitStatus = ChickenStatus.sold;
  final reasonCtrl = TextEditingController();
  final recipientCtrl = TextEditingController();
  final revenueCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text('Abgang: ${chicken.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Wird automatisch im Bestandsregister (§ 2 GeflPestSchV) eingetragen.',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ChickenStatus>(
                initialValue: exitStatus,
                decoration: const InputDecoration(labelText: 'Art des Abgangs'),
                items: const [
                  DropdownMenuItem(
                    value: ChickenStatus.sold,
                    child: Text('Verkauft / Abgegeben'),
                  ),
                  DropdownMenuItem(
                    value: ChickenStatus.deceased,
                    child: Text('Verstorben / Raubtierverlust'),
                  ),
                  DropdownMenuItem(
                    value: ChickenStatus.slaughtered,
                    child: Text('Geschlachtet'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => exitStatus = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ursache / Grund (z. B. Alter, Habicht, Verkauf)',
                ),
              ),
              const SizedBox(height: 10),
              if (exitStatus == ChickenStatus.sold) ...[
                TextField(
                  controller: recipientCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Empfänger (Name, Adresse fürs Bestandsbuch)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: revenueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Erlös (€)'),
                ),
              ],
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
              await store.recordChickenExit(
                chicken: chicken,
                exitStatus: exitStatus,
                exitDate: dateOnly(DateTime.now()),
                reason: reasonCtrl.text.trim(),
                recipient: recipientCtrl.text.trim(),
                revenue: parseDeDouble(revenueCtrl.text),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ausbuchen'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _openHealthForm(
  BuildContext context,
  AppStore store, {
  HealthRecordType presetType = HealthRecordType.illness,
  String presetTitle = '',
  int? presetChickenId,
  int? presetNextDueDays,
}) async {
  var type = presetType;
  int? chickenId = presetChickenId;
  int? coopId;
  final titleCtrl = TextEditingController(text: presetTitle);
  final symptomsCtrl = TextEditingController();
  final medCtrl = TextEditingController();
  final dosageCtrl = TextEditingController();
  final batchCtrl = TextEditingController();
  final vetCtrl = TextEditingController(text: store.settings.vetName);
  final eggWCtrl = TextEditingController(text: '0');
  final meatWCtrl = TextEditingController(text: '0');
  final costCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  DateTime date = dateOnly(DateTime.now());
  DateTime? nextDueDate = presetNextDueDays != null
      ? date.add(Duration(days: presetNextDueDays))
      : null;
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
                'Gesundheit / Impfung / Behandlung',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<HealthRecordType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Art des Eintrags'),
                items: HealthRecordType.values
                    .map(
                      (e) => DropdownMenuItem(value: e, child: Text(e.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Titel * (z. B. ND-Impfung, Schnupfen, Entwurmung)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: chickenId,
                      decoration: const InputDecoration(
                        labelText: 'Betroffenes Tier',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Ganze Herde / Stall'),
                        ),
                        ...store.activeFlock.map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModalState(() => chickenId = v),
                    ),
                  ),
                  if (chickenId == null) ...[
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
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: medCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Medikament / Impfstoff',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: batchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Charge / Dosierung',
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
                      controller: eggWCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Wartezeit Eier (Tage)',
                        helperText: 'Blockiert Eier im Zähler',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: meatWCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Wartezeit Fleisch (Tage)',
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
                      controller: vetCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tierarzt / Verein',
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
                      decoration: const InputDecoration(labelText: 'Kosten (€)'),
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
                          lastDate: DateTime.now().add(
                            const Duration(days: 30),
                          ),
                        );
                        if (p != null) setModalState(() => date = p);
                      },
                      icon: const Icon(Icons.event, size: 18),
                      label: Text('Datum: ${formatDateDe(date)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          initialDate:
                              nextDueDate ??
                              date.add(const Duration(days: 84)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 730),
                          ),
                        );
                        if (p != null) setModalState(() => nextDueDate = p);
                      },
                      icon: const Icon(Icons.notifications_active, size: 18),
                      label: Text(
                        nextDueDate == null
                            ? 'Folgetermin'
                            : 'Nächster: ${formatDateDe(nextDueDate)}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: symptomsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Symptome / Beobachtungen',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notizen'),
              ),
              const SizedBox(height: 10),
              PhotoPickerField(
                photoPath: photoPath,
                onChanged: (p) => setModalState(() => photoPath = p),
                label: 'Impfbescheinigung, Symptomfoto oder Tierarzt-Beleg',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    await store.saveHealthRecord(
                      HealthRecord(
                        chickenId: chickenId,
                        coopId: coopId,
                        recordType: type,
                        title: titleCtrl.text.trim(),
                        symptoms: symptomsCtrl.text.trim(),
                        medication: medCtrl.text.trim(),
                        dosage: dosageCtrl.text.trim(),
                        batchNumber: batchCtrl.text.trim(),
                        vetName: vetCtrl.text.trim(),
                        date: date,
                        nextDueDate: nextDueDate,
                        eggWithdrawalDays:
                            int.tryParse(eggWCtrl.text.trim()) ?? 0,
                        meatWithdrawalDays:
                            int.tryParse(meatWCtrl.text.trim()) ?? 0,
                        cost: parseDeDouble(costCtrl.text),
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
