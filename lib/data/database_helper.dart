import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

class DatabaseHelper {
  DatabaseHelper({this.customPath, this.seedDefaults = true});

  final String? customPath;
  final bool seedDefaults;

  static const String dbFileName = 'chickenmanager.db';
  static const int dbVersion = 1;

  Database? _db;

  Future<String> resolveDbPath() async {
    if (customPath != null) return customPath!;
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, dbFileName);
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final path = await resolveDbPath();
    _db = await openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE coops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        purpose TEXT NOT NULL DEFAULT 'main',
        capacity INTEGER NOT NULL DEFAULT 15,
        area_sqm REAL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE chickens (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        breed TEXT NOT NULL DEFAULT '',
        sex TEXT NOT NULL DEFAULT 'hen',
        size_class TEXT NOT NULL DEFAULT 'standard',
        ring_color TEXT NOT NULL DEFAULT '',
        ring_number TEXT NOT NULL DEFAULT '',
        egg_color TEXT NOT NULL DEFAULT 'brown',
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        hatch_date TEXT,
        purchase_date TEXT,
        purchase_price REAL NOT NULL DEFAULT 0,
        origin TEXT NOT NULL DEFAULT '',
        photo_path TEXT,
        status TEXT NOT NULL DEFAULT 'laying',
        quarantine_until TEXT,
        exit_date TEXT,
        exit_reason TEXT NOT NULL DEFAULT '',
        exit_recipient TEXT NOT NULL DEFAULT '',
        exit_revenue REAL NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE chicken_weights (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chicken_id INTEGER NOT NULL REFERENCES chickens(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        weight_grams INTEGER NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE health_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chicken_id INTEGER REFERENCES chickens(id) ON DELETE CASCADE,
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        record_type TEXT NOT NULL DEFAULT 'illness',
        title TEXT NOT NULL,
        symptoms TEXT NOT NULL DEFAULT '',
        medication TEXT NOT NULL DEFAULT '',
        dosage TEXT NOT NULL DEFAULT '',
        batch_number TEXT NOT NULL DEFAULT '',
        vet_name TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        next_due_date TEXT,
        egg_withdrawal_days INTEGER NOT NULL DEFAULT 0,
        meat_withdrawal_days INTEGER NOT NULL DEFAULT 0,
        egg_withdrawal_until TEXT,
        meat_withdrawal_until TEXT,
        cost REAL NOT NULL DEFAULT 0,
        photo_path TEXT,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE egg_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        chicken_id INTEGER REFERENCES chickens(id) ON DELETE SET NULL,
        count INTEGER NOT NULL DEFAULT 1,
        egg_color TEXT NOT NULL DEFAULT 'brown',
        avg_weight_grams INTEGER,
        quality_tag TEXT NOT NULL DEFAULT 'normal',
        is_withdrawal INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE egg_disposals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        count INTEGER NOT NULL,
        usage_type TEXT NOT NULL DEFAULT 'personal',
        price_total REAL NOT NULL DEFAULT 0,
        customer_name TEXT NOT NULL DEFAULT '',
        is_paid INTEGER NOT NULL DEFAULT 1,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE inventory_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'complete_feed',
        unit TEXT NOT NULL DEFAULT 'kg',
        current_stock REAL NOT NULL DEFAULT 0,
        min_stock REAL NOT NULL DEFAULT 5,
        default_package_size REAL NOT NULL DEFAULT 25,
        default_price REAL NOT NULL DEFAULT 0,
        expiry_date TEXT,
        is_daily_feed INTEGER NOT NULL DEFAULT 1,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE inventory_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL REFERENCES inventory_items(id) ON DELETE CASCADE,
        tx_type TEXT NOT NULL DEFAULT 'purchase',
        quantity REAL NOT NULL,
        cost REAL NOT NULL DEFAULT 0,
        date TEXT NOT NULL,
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        expiry_date TEXT,
        photo_path TEXT,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE maintenance_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        category TEXT NOT NULL DEFAULT 'cleaning',
        interval_days INTEGER NOT NULL DEFAULT 7,
        summer_interval_days INTEGER,
        last_done_date TEXT,
        next_due_date TEXT,
        reminder_enabled INTEGER NOT NULL DEFAULT 1,
        reminder_hour INTEGER NOT NULL DEFAULT 9,
        notes TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE maintenance_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL REFERENCES maintenance_tasks(id) ON DELETE CASCADE,
        done_date TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses_income (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        is_income INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT 'other',
        is_recurring INTEGER NOT NULL DEFAULT 1,
        amount REAL NOT NULL DEFAULT 0,
        title TEXT NOT NULL,
        photo_path TEXT,
        linked_ref_type TEXT,
        linked_ref_id INTEGER,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE incubations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        mode TEXT NOT NULL DEFAULT 'broody_hen',
        coop_id INTEGER REFERENCES coops(id) ON DELETE SET NULL,
        broody_chicken_id INTEGER REFERENCES chickens(id) ON DELETE SET NULL,
        start_date TEXT NOT NULL,
        expected_hatch_date TEXT NOT NULL,
        eggs_set INTEGER NOT NULL DEFAULT 0,
        eggs_fertile_day7 INTEGER,
        eggs_viable_day14 INTEGER,
        chicks_hatched INTEGER,
        status TEXT NOT NULL DEFAULT 'active',
        chicks_imported INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE stock_register (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        entry_type TEXT NOT NULL DEFAULT 'arrival',
        quantity INTEGER NOT NULL DEFAULT 1,
        species TEXT NOT NULL DEFAULT 'Haushuhn',
        breed TEXT NOT NULL DEFAULT '',
        partner_name_address TEXT NOT NULL DEFAULT '',
        reason TEXT NOT NULL DEFAULT '',
        chicken_id INTEGER REFERENCES chickens(id) ON DELETE SET NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE farm_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_egg_logs_date ON egg_logs(date)');
    await db.execute('CREATE INDEX idx_health_date ON health_records(date)');
    await db.execute('CREATE INDEX idx_finance_date ON expenses_income(date)');
    await db.execute(
      'CREATE INDEX idx_inv_tx_item ON inventory_transactions(item_id, date)',
    );

    if (seedDefaults) {
      await _seedDefaults(db);
    }
  }

  Future<void> _seedDefaults(Database db) async {
    final today = dateOnly(DateTime.now());

    // Pre-seed Hauptstall & Nebenstall tailored to the user's setup
    final mainCoopId = await db.insert(
      'coops',
      const Coop(
        name: 'Hauptstall',
        purpose: CoopPurpose.main,
        capacity: 22,
        notes: 'Hauptstall für die Legegruppe & Hähne',
      ).toMap(),
    );
    await db.insert(
      'coops',
      const Coop(
        name: 'Nebenstall',
        purpose: CoopPurpose.secondary,
        capacity: 6,
        notes: 'Alter kleiner Hauptstall – ideal für Glucke, Küken oder Quarantäne',
      ).toMap(),
    );

    // Pre-seed practical German poultry coop cleaning & maintenance routines
    final defaultTasks = [
      MaintenanceTask(
        title: 'Kotbrett reinigen',
        coopId: mainCoopId,
        category: MaintenanceCategory.cleaning,
        intervalDays: 2,
        nextDueDate: today,
        notes: 'Täglich oder alle 2 Tage abkratzen & leicht einstreuen',
      ),
      MaintenanceTask(
        title: 'Tränken reinigen & desinfizieren',
        category: MaintenanceCategory.hygiene,
        intervalDays: 4,
        summerIntervalDays: 2,
        nextDueDate: today.add(const Duration(days: 1)),
        notes: 'Algen/Biofilm entfernen, im Sommer häufiger reinigen',
      ),
      MaintenanceTask(
        title: 'Milbenkontrolle & Kieselgur',
        category: MaintenanceCategory.parasites,
        intervalDays: 30,
        summerIntervalDays: 7,
        nextDueDate: today.add(const Duration(days: 3)),
        notes: 'Sitzstangen-Unterseite & Ritzen prüfen (im Sommer wöchentlich!)',
      ),
      MaintenanceTask(
        title: 'Stall-Grundreinigung & Einstreu wechseln',
        coopId: mainCoopId,
        category: MaintenanceCategory.cleaning,
        intervalDays: 21,
        nextDueDate: today.add(const Duration(days: 7)),
        notes: 'Alte Einstreu ausmisten, Legenester frisch polstern',
      ),
      MaintenanceTask(
        title: 'Sandbad prüfen & auffüllen',
        category: MaintenanceCategory.hygiene,
        intervalDays: 14,
        nextDueDate: today.add(const Duration(days: 5)),
        notes: 'Trockene Erde/Sand + Holzasche/Kieselgur ergänzen',
      ),
      MaintenanceTask(
        title: 'Hühnerklappe: Batterie & Sensor prüfen',
        coopId: mainCoopId,
        category: MaintenanceCategory.equipment,
        intervalDays: 60,
        nextDueDate: today.add(const Duration(days: 14)),
        notes: 'Schließzeit, Batteriestand & Führungsschienen kontrollieren',
      ),
      MaintenanceTask(
        title: 'Zaun & Raubtierschutz kontrollieren',
        category: MaintenanceCategory.equipment,
        intervalDays: 30,
        nextDueDate: today.add(const Duration(days: 10)),
        notes: 'Untergrabungsschutz (Fuchs/Marder) und Netz prüfen',
      ),
    ];

    for (final task in defaultTasks) {
      await db.insert('maintenance_tasks', task.toMap());
    }

    // Pre-seed typical feed & supply items so stock tracking works out-of-the-box
    final defaultItems = [
      const InventoryItem(
        name: 'Alleinfutter / Legemehl',
        category: InventoryCategory.completeFeed,
        unit: 'kg',
        currentStock: 0,
        minStock: 10,
        defaultPackageSize: 25,
        defaultPrice: 22.0,
        isDailyFeed: true,
        notes: 'Hauptfutter für Legehennen (ca. 70–80 % der Tagesration)',
      ),
      const InventoryItem(
        name: 'Körnermix',
        category: InventoryCategory.grainMix,
        unit: 'kg',
        currentStock: 0,
        minStock: 5,
        defaultPackageSize: 25,
        defaultPrice: 18.0,
        isDailyFeed: true,
        notes: 'Als Beschäftigung/Abendfutter max. 25–30 % der Gesamtration',
      ),
      const InventoryItem(
        name: 'Muschelgrit & Magensteinchen',
        category: InventoryCategory.gritCalcium,
        unit: 'kg',
        currentStock: 0,
        minStock: 2,
        defaultPackageSize: 5,
        defaultPrice: 7.5,
        isDailyFeed: false,
        notes: 'Zur freien Verfügung für stabile Eierschalen',
      ),
      const InventoryItem(
        name: 'Einstreu (Hanf / Hobelspäne)',
        category: InventoryCategory.bedding,
        unit: 'Ballen',
        currentStock: 0,
        minStock: 1,
        defaultPackageSize: 1,
        defaultPrice: 14.0,
        isDailyFeed: false,
        notes: 'Staubarme Einstreu für Haupt- und Nebenstall',
      ),
      const InventoryItem(
        name: 'Kieselgur (Milbenschutz)',
        category: InventoryCategory.hygiene,
        unit: 'kg',
        currentStock: 0,
        minStock: 0.5,
        defaultPackageSize: 2,
        defaultPrice: 16.0,
        isDailyFeed: false,
        notes: 'Für Sitzstangen, Legenester und Sandbad',
      ),
    ];

    for (final item in defaultItems) {
      await db.insert('inventory_items', item.toMap());
    }
  }
}
