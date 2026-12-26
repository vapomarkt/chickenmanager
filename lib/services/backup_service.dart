import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_store.dart';
import '../models/models.dart';

/// Offline-first full ZIP backup & restore service (SQLite DB + app photos).
/// On Android, the share sheet and system file picker natively support
/// saving to and restoring directly from Google Drive without fragile OAuth keys.
class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  Future<Directory> getPhotosDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies a picked image into the app's persistent photos directory so it is
  /// included automatically in ZIP backups.
  Future<String> persistPhoto(String sourcePath) async {
    final photosDir = await getPhotosDir();
    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : '.jpg';
    final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}$ext';
    final dest = p.join(photosDir.path, fileName);
    await File(sourcePath).copy(dest);
    return dest;
  }

  Future<File> createBackupZip(AppStore store) async {
    final dbPath = await store.dbHelper.resolveDbPath();
    final dbFile = File(dbPath);
    final archive = Archive();

    if (await dbFile.exists()) {
      final bytes = await dbFile.readAsBytes();
      archive.addFile(ArchiveFile('chickenmanager.db', bytes.length, bytes));
    }

    final photosDir = await getPhotosDir();
    if (await photosDir.exists()) {
      await for (final entity in photosDir.list()) {
        if (entity is File) {
          final bytes = await entity.readAsBytes();
          final relName = 'photos/${p.basename(entity.path)}';
          archive.addFile(ArchiveFile(relName, bytes.length, bytes));
        }
      }
    }

    final zipData = ZipEncoder().encode(archive);
    final tmp = await getTemporaryDirectory();
    final outFile = File(
      p.join(tmp.path, 'ChickenManager_Backup_${toIsoDate(DateTime.now())}.zip'),
    );
    await outFile.writeAsBytes(zipData);

    await store.saveSettings(
      store.settings.copyWith(lastBackupDate: dateOnly(DateTime.now())),
    );
    return outFile;
  }

  Future<void> exportAndShareBackup(AppStore store) async {
    final zip = await createBackupZip(store);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(zip.path)],
        subject: 'ChickenManager Backup (${toIsoDate(DateTime.now())})',
        text:
            'Vollständiges ChickenManager-Backup (Datenbank + Fotos). Kann direkt in Google Drive gespeichert werden.',
      ),
    );
  }

  /// Lets the user pick a `.zip` backup from local storage or Google Drive
  /// (via Android Storage Access Framework) and restores database + photos.
  Future<bool> pickAndRestoreBackup(AppStore store) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'ChickenManager Backup (.zip) auswählen',
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (picked.isEmpty) return false;
    final path = picked.first.path;
    if (path == null) return false;

    final bytes = await File(path).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    ArchiveFile? dbEntry;
    for (final file in archive) {
      if (file.isFile && file.name == 'chickenmanager.db') {
        dbEntry = file;
        break;
      }
    }
    if (dbEntry == null) {
      throw const FormatException(
        'Die ausgewählte ZIP-Datei enthält keine gültige ChickenManager-Datenbank.',
      );
    }

    await store.dbHelper.close();
    final dbPath = await store.dbHelper.resolveDbPath();
    await File(dbPath).writeAsBytes(dbEntry.content as List<int>, flush: true);

    final photosDir = await getPhotosDir();
    for (final file in archive) {
      if (file.isFile && file.name.startsWith('photos/')) {
        final name = p.basename(file.name);
        if (name.isEmpty) continue;
        final out = File(p.join(photosDir.path, name));
        await out.writeAsBytes(file.content as List<int>, flush: true);
      }
    }

    await store.reloadAll();
    return true;
  }
}
