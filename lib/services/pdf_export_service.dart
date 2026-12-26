import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/app_store.dart';
import '../models/models.dart';

class PdfExportService {
  PdfExportService._();
  static final PdfExportService instance = PdfExportService._();

  static final _dateFmt = DateFormat('dd.MM.yyyy');

  Future<File> generateBestandsregisterPdf(AppStore store) async {
    final doc = pw.Document();
    final s = store.settings;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Bestandsregister für Geflügel (§ 2 GeflPestSchV)',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Halter: ${s.ownerName.isEmpty ? "—" : s.ownerName} • ${s.ownerAddress.isEmpty ? "—" : s.ownerAddress}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Betriebs-Nr.: ${s.betriebsnummer.isEmpty ? "—" : s.betriebsnummer}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'TSK-Nr.: ${s.tskNumber.isEmpty ? "—" : s.tskNumber}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Stand: ${_dateFmt.format(DateTime.now())} • Aktiver Bestand: ${store.activeFlock.length} Tiere',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
            ),
            headers: const [
              'Datum',
              'Vorgang',
              'Anzahl',
              'Tierart / Rasse',
              'Herkunft / Verbleib (Name, Anschrift)',
              'Grund / Bemerkung',
            ],
            data: store.stockRegister
                .map(
                  (e) => [
                    _dateFmt.format(e.date),
                    e.entryType.label,
                    '${e.entryType.isAddition ? "+" : "-"}${e.quantity}',
                    '${e.species}${e.breed.isNotEmpty ? " (${e.breed})" : ""}',
                    e.partnerNameAddress.isEmpty ? '—' : e.partnerNameAddress,
                    e.reason.isNotEmpty ? e.reason : e.notes,
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'ND-Impfnachweise (Newcastle Disease) & Behandlungen mit Wartezeit',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
            ),
            headers: const [
              'Datum',
              'Typ',
              'Titel / Impfstoff',
              'Charge',
              'Tierarzt / Verein',
              'Nächster Termin',
              'Eier-Wartezeit bis',
            ],
            data: store.healthRecords
                .where(
                  (r) =>
                      r.recordType == HealthRecordType.vaccination ||
                      r.eggWithdrawalDays > 0,
                )
                .map(
                  (r) => [
                    _dateFmt.format(r.date),
                    r.recordType.label,
                    '${r.title}${r.medication.isNotEmpty ? " (${r.medication})" : ""}',
                    r.batchNumber.isEmpty ? '—' : r.batchNumber,
                    r.vetName.isEmpty ? '—' : r.vetName,
                    r.nextDueDate == null ? '—' : _dateFmt.format(r.nextDueDate!),
                    r.eggWithdrawalUntil == null
                        ? 'keine'
                        : _dateFmt.format(r.eggWithdrawalUntil!),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(
        dir.path,
        'Bestandsregister_${toIsoDate(DateTime.now())}.pdf',
      ),
    );
    await file.writeAsBytes(await doc.save());
    return file;
  }

  Future<File> generateVacationGuidePdf(AppStore store) async {
    final doc = pw.Document();
    final s = store.settings;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          pw.Text(
            'Hühner-Urlaubsvertretung – Kurzplan',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Erstellt am ${_dateFmt.format(DateTime.now())} • Bestand: ${store.activeFlock.length} Tiere (${store.activeLayers.length} Legehennen, ${store.activeRoosterCount} Hähne)',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Divider(),
          pw.Text(
            '1. Kontakte & Notfall',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Bullet(
            text:
                'Halter: ${s.ownerName.isEmpty ? "—" : s.ownerName} (${s.ownerAddress.isEmpty ? "—" : s.ownerAddress})',
          ),
          pw.Bullet(
            text:
                'Tierarzt: ${s.vetName.isEmpty ? "—" : s.vetName} • Tel: ${s.vetPhone.isEmpty ? "—" : s.vetPhone}',
          ),
          pw.Bullet(
            text:
                'Notfallkontakt: ${s.emergencyContact.isEmpty ? "—" : s.emergencyContact}',
          ),
          if (store.activeEggWithdrawals().isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.red),
                color: PdfColors.red50,
              ),
              child: pw.Text(
                'ACHTUNG EIER-WARTEZEIT aktiv bis ${_dateFmt.format(store.latestEggWithdrawalEnd!)} – Eier bitte NICHT essen/abgeben!',
                style: pw.TextStyle(
                  color: PdfColors.red900,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
          pw.SizedBox(height: 12),
          pw.Text(
            '2. Ställe & Besatz',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...store.coops.map(
            (c) => pw.Bullet(
              text:
                  '${c.name} (${c.purpose.label}): ${store.countInCoop(c.id!)} Tiere${c.notes.isNotEmpty ? " – ${c.notes}" : ""}',
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            '3. Fütterung (~${store.estimatedDailyFeedKg.toStringAsFixed(2)} kg/Tag gesamt)',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...store.inventoryItems
              .where((i) => i.category.isFeedCategory || i.category == InventoryCategory.gritCalcium)
              .map(
                (i) => pw.Bullet(
                  text:
                      '${i.name}: Bestand ${i.currentStock.toStringAsFixed(1)} ${i.unit}${i.notes.isNotEmpty ? " – ${i.notes}" : ""}',
                ),
              ),
          if (s.vacationNotes.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text('Besondere Hinweise: ${s.vacationNotes}'),
          ],
          pw.SizedBox(height: 12),
          pw.Text(
            '4. Stall-Routinen & Reinigung',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...store.maintenanceTasks
              .where((t) => t.isActive)
              .map(
                (t) => pw.Bullet(
                  text:
                      '${t.title} (alle ${t.effectiveIntervalDays()} Tage)${t.notes.isNotEmpty ? " – ${t.notes}" : ""}',
                ),
              ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(dir.path, 'Urlaubsplan_Huehner_${toIsoDate(DateTime.now())}.pdf'),
    );
    await file.writeAsBytes(await doc.save());
    return file;
  }

  Future<File> exportEggsAndFinanceCsv(AppStore store) async {
    final buf = StringBuffer();
    buf.writeln('=== EIER-LOG ===');
    buf.writeln('Datum;Stall;Anzahl;Farbe;Qualitaet;Gewicht_g;Wartezeit;Notiz');
    for (final e in store.eggLogs) {
      buf.writeln(
        '${toIsoDate(e.date)};${store.coopNameById(e.coopId)};${e.count};${e.eggColor.label};${e.qualityTag.label};${e.avgWeightGrams ?? ""};${e.isWithdrawal ? "Ja" : "Nein"};${e.notes.replaceAll(";", ",")}',
      );
    }
    buf.writeln();
    buf.writeln('=== FINANZEN ===');
    buf.writeln('Datum;Typ;Kategorie;Laufend;Betrag_EUR;Titel;Notiz');
    for (final f in store.financeEntries) {
      buf.writeln(
        '${toIsoDate(f.date)};${f.isIncome ? "Einnahme" : "Ausgabe"};${f.category.label};${f.isRecurring ? "Ja" : "Investition"};${f.amount.toStringAsFixed(2)};${f.title.replaceAll(";", ",")};${f.notes.replaceAll(";", ",")}',
      );
    }
    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(dir.path, 'ChickenManager_Export_${toIsoDate(DateTime.now())}.csv'),
    );
    await file.writeAsString(buf.toString());
    return file;
  }

  Future<void> shareFile(File file, {String? subject, String? text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: subject,
        text: text,
      ),
    );
  }
}
