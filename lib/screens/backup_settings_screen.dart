import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Backup (ZIP -> Google Drive via Android SAF/Share + Restore), Theme,
/// Farm/Authority Master Data & Notification Controls.
class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  final AppStore store;
  final bool embedded;

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  late final TextEditingController _ownerNameCtrl;
  late final TextEditingController _ownerAddrCtrl;
  late final TextEditingController _betriebsNrCtrl;
  late final TextEditingController _tskNrCtrl;
  late final TextEditingController _vetNameCtrl;
  late final TextEditingController _vetPhoneCtrl;
  late final TextEditingController _emergencyCtrl;
  late final TextEditingController _eggValueCtrl;
  late final TextEditingController _vacationCtrl;
  late int _ndIntervalDays;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final s = widget.store.settings;
    _ownerNameCtrl = TextEditingController(text: s.ownerName);
    _ownerAddrCtrl = TextEditingController(text: s.ownerAddress);
    _betriebsNrCtrl = TextEditingController(text: s.betriebsnummer);
    _tskNrCtrl = TextEditingController(text: s.tskNumber);
    _vetNameCtrl = TextEditingController(text: s.vetName);
    _vetPhoneCtrl = TextEditingController(text: s.vetPhone);
    _emergencyCtrl = TextEditingController(text: s.emergencyContact);
    _eggValueCtrl = TextEditingController(
      text: s.eggReferenceValue.toStringAsFixed(2),
    );
    _vacationCtrl = TextEditingController(text: s.vacationNotes);
    _ndIntervalDays = s.ndIntervalDays;
  }

  @override
  void dispose() {
    _ownerNameCtrl.dispose();
    _ownerAddrCtrl.dispose();
    _betriebsNrCtrl.dispose();
    _tskNrCtrl.dispose();
    _vetNameCtrl.dispose();
    _vetPhoneCtrl.dispose();
    _emergencyCtrl.dispose();
    _eggValueCtrl.dispose();
    _vacationCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveForm() async {
    final s = widget.store.settings;
    await widget.store.saveSettings(
      s.copyWith(
        ownerName: _ownerNameCtrl.text.trim(),
        ownerAddress: _ownerAddrCtrl.text.trim(),
        betriebsnummer: _betriebsNrCtrl.text.trim(),
        tskNumber: _tskNrCtrl.text.trim(),
        vetName: _vetNameCtrl.text.trim(),
        vetPhone: _vetPhoneCtrl.text.trim(),
        emergencyContact: _emergencyCtrl.text.trim(),
        eggReferenceValue: parseDeDouble(_eggValueCtrl.text).clamp(0.05, 5.0),
        ndIntervalDays: _ndIntervalDays,
        vacationNotes: _vacationCtrl.text.trim(),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Einstellungen gespeichert')),
      );
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      await BackupService.instance.exportAndShareBackup(widget.store);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup-Fehler: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    setState(() => _busy = true);
    try {
      final restored = await BackupService.instance.pickAndRestoreBackup(
        widget.store,
      );
      if (mounted && restored) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup erfolgreich wiederhergestellt!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wiederherstellung fehlgeschlagen: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.settings;

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // 1. Offline + Google Drive Backup Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.cloud_upload, color: AppTheme.primaryForest),
                    SizedBox(width: 8),
                    Text(
                      'Backup & Google Drive Sicherung',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Alle Daten liegen 100 % offline auf deinem Gerät. '
                  'Beim Backup entsteht eine vollständige ZIP-Datei (Datenbank + alle Fotos), die du über das Android-Teilen-Menü direkt in deinem Google Drive speichern und jederzeit wieder einspielen kannst.\n'
                  'Letztes Backup: ${formatDateDe(s.lastBackupDate)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _exportBackup,
                      icon: const Icon(Icons.backup),
                      label: const Text('Backup erstellen / Google Drive'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _restoreBackup,
                      icon: const Icon(Icons.restore),
                      label: const Text('Backup wiederherstellen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 2. Appearance & Notifications
        const SectionHeader(title: 'Darstellung & Erinnerungen'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Farbschema (Outdoor-Hell / Stall-Dunkel)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Outdoor-Hell'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dunkel'),
                    ),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) =>
                      store.saveSettings(s.copyWith(themeMode: v.first)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await NotificationService.instance.showTestNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test-Erinnerung gesendet'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Test-Benachrichtigung senden'),
                ),
              ],
            ),
          ),
        ),

        // 3. Stammdaten, Behörden & Tierarzt
        const SectionHeader(
          title: 'Stammdaten (Bestandsbuch, TSK & Urlaubsplan)',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  controller: _ownerNameCtrl,
                  decoration: const InputDecoration(labelText: 'Halter / Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ownerAddrCtrl,
                  decoration: const InputDecoration(labelText: 'Anschrift'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _betriebsNrCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Betriebs-/Reg.-Nr.',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _tskNrCtrl,
                        decoration: const InputDecoration(
                          labelText: 'TSK-Nummer',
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
                        controller: _vetNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Geflügel-Tierarzt',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _vetPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Tierarzt Telefon',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notfallkontakt (für Urlaubsplan)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _eggValueCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Richtpreis / Eigenwert (€/Ei)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _ndIntervalDays,
                        decoration: const InputDecoration(
                          labelText: 'ND-Impfintervall',
                        ),
                        items: const [
                          DropdownMenuItem(value: 42, child: Text('Alle 6 Wo.')),
                          DropdownMenuItem(
                            value: 84,
                            child: Text('Alle 12 Wo.'),
                          ),
                          DropdownMenuItem(
                            value: 365,
                            child: Text('Jährlich (Inj.)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _ndIntervalDays = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _vacationCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Hinweise für Urlaubsvertretung (Fütterung, Klappe usw.)',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saveForm,
                    icon: const Icon(Icons.save),
                    label: const Text('Stammdaten speichern'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return Scaffold(body: body);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Einstellungen')),
      body: body,
    );
  }
}
