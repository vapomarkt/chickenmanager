import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../services/notification_service.dart';
import '../services/widget_sync_service.dart';
import 'database_helper.dart';

class AppStore extends ChangeNotifier {
  AppStore({
    DatabaseHelper? dbHelper,
    this.enablePlatformSideEffects = true,
  }) : dbHelper = dbHelper ?? DatabaseHelper();

  final DatabaseHelper dbHelper;
  final bool enablePlatformSideEffects;

  bool isLoaded = false;

  List<Coop> coops = [];
  List<Chicken> chickens = [];
  List<ChickenWeight> weights = [];
  List<HealthRecord> healthRecords = [];
  List<EggLog> eggLogs = [];
  List<EggDisposal> eggDisposals = [];
  List<InventoryItem> inventoryItems = [];
  List<InventoryTransaction> inventoryTransactions = [];
  List<MaintenanceTask> maintenanceTasks = [];
  List<MaintenanceLog> maintenanceLogs = [];
  List<FinanceEntry> financeEntries = [];
  List<Incubation> incubations = [];
  List<StockRegisterEntry> stockRegister = [];
  FarmSettings settings = const FarmSettings();

  // -------------------------------------------------------------------------
  // Lifecycle & Loading
  // -------------------------------------------------------------------------

  Future<void> init() async {
    if (enablePlatformSideEffects) {
      await NotificationService.instance.init();
    }
    await reloadAll();

    // Sync any "+1 Ei" tapped on the Android homescreen widget while app was closed
    if (enablePlatformSideEffects) {
      final today = dateOnly(DateTime.now());
      final pendingEggs = await WidgetSyncService.instance
          .consumePendingWidgetEggs(toIsoDate(today));
      if (pendingEggs > 0) {
        final defaultCoopId = coops.isNotEmpty ? coops.first.id : null;
        await addEggLog(
          EggLog(
            date: today,
            coopId: defaultCoopId,
            count: pendingEggs,
            eggColor: EggColor.brown,
            notes: 'Über Homescreen-Widget erfasst',
          ),
        );
      } else {
        await _syncPlatformState();
      }
    }
  }

  Future<void> reloadAll() async {
    final db = await dbHelper.database;

    final coopRows = await db.query('coops', orderBy: 'id ASC');
    coops = coopRows.map(Coop.fromMap).toList();

    final chickenRows = await db.query('chickens', orderBy: 'name ASC');
    chickens = chickenRows.map(Chicken.fromMap).toList();

    final weightRows = await db.query(
      'chicken_weights',
      orderBy: 'date DESC, id DESC',
    );
    weights = weightRows.map(ChickenWeight.fromMap).toList();

    final healthRows = await db.query(
      'health_records',
      orderBy: 'date DESC, id DESC',
    );
    healthRecords = healthRows.map(HealthRecord.fromMap).toList();

    final eggRows = await db.query('egg_logs', orderBy: 'date DESC, id DESC');
    eggLogs = eggRows.map(EggLog.fromMap).toList();

    final disposalRows = await db.query(
      'egg_disposals',
      orderBy: 'date DESC, id DESC',
    );
    eggDisposals = disposalRows.map(EggDisposal.fromMap).toList();

    final itemRows = await db.query(
      'inventory_items',
      orderBy: 'category ASC, name ASC',
    );
    inventoryItems = itemRows.map(InventoryItem.fromMap).toList();

    final txRows = await db.query(
      'inventory_transactions',
      orderBy: 'date DESC, id DESC',
    );
    inventoryTransactions = txRows.map(InventoryTransaction.fromMap).toList();

    final taskRows = await db.query(
      'maintenance_tasks',
      orderBy: 'next_due_date ASC, id ASC',
    );
    maintenanceTasks = taskRows.map(MaintenanceTask.fromMap).toList();

    final logRows = await db.query(
      'maintenance_logs',
      orderBy: 'done_date DESC, id DESC',
    );
    maintenanceLogs = logRows.map(MaintenanceLog.fromMap).toList();

    final financeRows = await db.query(
      'expenses_income',
      orderBy: 'date DESC, id DESC',
    );
    financeEntries = financeRows.map(FinanceEntry.fromMap).toList();

    final incRows = await db.query(
      'incubations',
      orderBy: 'start_date DESC, id DESC',
    );
    incubations = incRows.map(Incubation.fromMap).toList();

    final regRows = await db.query(
      'stock_register',
      orderBy: 'date DESC, id DESC',
    );
    stockRegister = regRows.map(StockRegisterEntry.fromMap).toList();

    final settingRows = await db.query('farm_settings');
    final map = <String, String>{
      for (final r in settingRows) r['key'] as String: r['value'] as String,
    };
    settings = FarmSettings(
      ownerName: map['owner_name'] ?? '',
      ownerAddress: map['owner_address'] ?? '',
      betriebsnummer: map['betriebsnummer'] ?? '',
      tskNumber: map['tsk_number'] ?? '',
      vetName: map['vet_name'] ?? '',
      vetPhone: map['vet_phone'] ?? '',
      vetAddress: map['vet_address'] ?? '',
      emergencyContact: map['emergency_contact'] ?? '',
      biosecurityLockdown: map['biosecurity_lockdown'] == '1',
      eggReferenceValue:
          double.tryParse(map['egg_reference_value'] ?? '') ?? 0.45,
      ndIntervalDays: int.tryParse(map['nd_interval_days'] ?? '') ?? 84,
      themeMode: _parseThemeMode(map['theme_mode']),
      lastBackupDate: parseIsoDate(map['last_backup_date']),
      vacationNotes: map['vacation_notes'] ?? '',
    );

    isLoaded = true;
    notifyListeners();
  }

  ThemeMode _parseThemeMode(String? v) {
    return switch (v) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> _syncPlatformState() async {
    if (!enablePlatformSideEffects) return;
    await NotificationService.instance.syncAllReminders(
      tasks: maintenanceTasks,
      healthRecords: healthRecords,
      incubations: incubations,
      chickens: chickens,
    );
    await WidgetSyncService.instance.updateWidget(
      eggsToday: eggsTodayCount,
      activeFlock: activeFlock.length,
      dueTasks: dueMaintenanceTasks.length,
      withdrawalActive: activeEggWithdrawals().isNotEmpty,
      dateIso: toIsoDate(dateOnly(DateTime.now())),
    );
  }

  // -------------------------------------------------------------------------
  // Derived Helpers & Domain Analytics
  // -------------------------------------------------------------------------

  String coopNameById(int? id) {
    if (id == null) return 'Alle Ställe';
    for (final c in coops) {
      if (c.id == id) return c.name;
    }
    return 'Unbekannt';
  }

  String chickenNameById(int? id) {
    if (id == null) return 'Gesamter Bestand';
    for (final c in chickens) {
      if (c.id == id) return c.name;
    }
    return 'Tier #$id';
  }

  List<Chicken> get activeFlock =>
      chickens.where((c) => c.isInFlock).toList(growable: false);

  List<Chicken> get exitedFlock =>
      chickens.where((c) => !c.isInFlock).toList(growable: false);

  /// Only active laying hens count in the denominator of the adjusted laying rate!
  List<Chicken> get activeLayers =>
      chickens.where((c) => c.isActiveLayer).toList(growable: false);

  int get activeRoosterCount =>
      activeFlock.where((c) => c.sex == ChickenSex.rooster).length;

  int get activeChickCount => activeFlock
      .where(
        (c) => c.sex == ChickenSex.chick || c.status == ChickenStatus.pullet,
      )
      .length;

  int countInCoop(int coopId) =>
      activeFlock.where((c) => c.coopId == coopId).length;

  List<HealthRecord> activeEggWithdrawals([DateTime? ref]) {
    final day = dateOnly(ref ?? DateTime.now());
    return healthRecords.where((r) => r.isEggWithdrawalActive(day)).toList();
  }

  List<HealthRecord> activeMeatWithdrawals([DateTime? ref]) {
    final day = dateOnly(ref ?? DateTime.now());
    return healthRecords.where((r) => r.isMeatWithdrawalActive(day)).toList();
  }

  bool hasActiveEggWithdrawal({
    DateTime? date,
    int? coopId,
    int? chickenId,
  }) {
    final active = activeEggWithdrawals(date);
    if (active.isEmpty) return false;
    for (final rec in active) {
      // Whole-flock treatment
      if (rec.chickenId == null && rec.coopId == null) return true;
      // Same coop treatment
      if (rec.coopId != null && (coopId == null || rec.coopId == coopId)) {
        return true;
      }
      // Specific hen treatment
      if (rec.chickenId != null &&
          (chickenId == null || rec.chickenId == chickenId)) {
        return true;
      }
    }
    return false;
  }

  DateTime? get latestEggWithdrawalEnd {
    final active = activeEggWithdrawals();
    if (active.isEmpty) return null;
    return active
        .map((e) => e.eggWithdrawalUntil!)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  int eggsForDate(DateTime day) {
    final iso = toIsoDate(day);
    return eggLogs
        .where((e) => toIsoDate(e.date) == iso)
        .fold(0, (sum, e) => sum + e.count);
  }

  int get eggsTodayCount => eggsForDate(dateOnly(DateTime.now()));

  int eggsInLastDays(int days) {
    final cutoff = dateOnly(DateTime.now()).subtract(Duration(days: days - 1));
    return eggLogs
        .where((e) => !dateOnly(e.date).isBefore(cutoff))
        .fold(0, (sum, e) => sum + e.count);
  }

  int get totalEggsAllTime => eggLogs.fold(0, (sum, e) => sum + e.count);

  /// Adjusted laying rate (%) based solely on active laying hens.
  double adjustedLayingRatePercent({int days = 7}) {
    final layers = activeLayers.length;
    if (layers <= 0 || days <= 0) return 0;
    final total = eggsInLastDays(days);
    return (total / (layers * days)) * 100.0;
  }

  /// FIFO freshness inventory of remaining usable eggs.
  List<EggFreshnessBatch> get eggFreshnessBatches {
    final today = dateOnly(DateTime.now());
    final usableByDate = <DateTime, int>{};
    for (final log in eggLogs) {
      if (log.isWithdrawal || log.qualityTag == EggQualityTag.broken) continue;
      final d = dateOnly(log.date);
      usableByDate[d] = (usableByDate[d] ?? 0) + log.count;
    }
    var totalDisposed = eggDisposals.fold(0, (sum, d) => sum + d.count);
    final sortedDates = usableByDate.keys.toList()..sort();
    final batches = <EggFreshnessBatch>[];

    for (final d in sortedDates) {
      final count = usableByDate[d] ?? 0;
      if (totalDisposed >= count) {
        totalDisposed -= count;
        continue;
      }
      final remaining = count - totalDisposed;
      totalDisposed = 0;
      batches.add(
        EggFreshnessBatch(
          laidDate: d,
          remainingCount: remaining,
          ageDays: today.difference(d).inDays,
        ),
      );
    }
    return batches.reversed.toList();
  }

  int get eggsInStockCount =>
      eggFreshnessBatches.fold(0, (sum, b) => sum + b.remainingCount);

  /// Estimated daily feed demand across active flock (kg/day).
  double get estimatedDailyFeedKg {
    final grams = activeFlock.fold(0, (sum, c) => sum + c.dailyFeedGrams);
    return grams / 1000.0;
  }

  /// Total current stock (kg) of items marked as daily feed.
  double get totalDailyFeedStockKg {
    return inventoryItems
        .where((i) => i.isDailyFeed && i.unit.toLowerCase() == 'kg')
        .fold(0.0, (sum, i) => sum + i.currentStock);
  }

  /// Estimated days until daily feed runs out. Null if no flock or no feed stock tracked.
  double? get feedRunwayDays {
    final daily = estimatedDailyFeedKg;
    if (daily <= 0) return null;
    if (totalDailyFeedStockKg <= 0) return 0;
    return totalDailyFeedStockKg / daily;
  }

  /// Grain share (%) among feed consumption/purchases over the last 30 days.
  double? get grainSharePercentLast30Days {
    final cutoff = dateOnly(DateTime.now()).subtract(const Duration(days: 30));
    final itemMap = {for (final i in inventoryItems) i.id: i};
    double grainKg = 0;
    double totalFeedKg = 0;
    for (final tx in inventoryTransactions) {
      if (dateOnly(tx.date).isBefore(cutoff)) continue;
      final item = itemMap[tx.itemId];
      if (item == null || !item.category.isFeedCategory) continue;
      if (item.unit.toLowerCase() != 'kg') continue;
      final qty = tx.quantity.abs();
      totalFeedKg += qty;
      if (item.category == InventoryCategory.grainMix) {
        grainKg += qty;
      }
    }
    if (totalFeedKg <= 0) return null;
    return (grainKg / totalFeedKg) * 100.0;
  }

  List<InventoryItem> get shoppingListItems =>
      inventoryItems.where((i) => i.isLowStock).toList();

  List<MaintenanceTask> get dueMaintenanceTasks => maintenanceTasks
      .where((t) => t.isActive && t.isDueOrOverdue())
      .toList();

  // --- Finance & 2-Tier Egg Cost Analytics ---

  double get totalIncome => financeEntries
      .where((e) => e.isIncome)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get totalExpenses => financeEntries
      .where((e) => !e.isIncome)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get recurringExpenses => financeEntries
      .where((e) => !e.isIncome && e.isRecurring)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get investmentExpenses => financeEntries
      .where((e) => !e.isIncome && !e.isRecurring)
      .fold(0.0, (sum, e) => sum + e.amount);

  double get eggSalesRevenue => financeEntries
      .where((e) => e.isIncome && e.category == FinanceCategory.eggSale)
      .fold(0.0, (sum, e) => sum + e.amount);

  /// Imputed value of own/gifted eggs using the configured reference egg price.
  double get imputedOwnEggValue {
    final ownAndGifted = eggDisposals
        .where(
          (d) =>
              d.usageType == EggUsageType.personal ||
              d.usageType == EggUsageType.gifted,
        )
        .fold(0, (sum, d) => sum + d.count);
    // If disposals aren't tracked yet, approximate with usable eggs minus sold/discarded
    final effectiveCount = ownAndGifted > 0
        ? ownAndGifted
        : (totalEggsAllTime -
                  eggDisposals
                      .where(
                        (d) =>
                            d.usageType == EggUsageType.sold ||
                            d.usageType == EggUsageType.discarded,
                      )
                      .fold(0, (s, d) => s + d.count))
              .clamp(0, totalEggsAllTime);
    return effectiveCount * settings.eggReferenceValue;
  }

  /// Operational cost per egg (feed, bedding, vet).
  double? get operationalCostPerEgg =>
      totalEggsAllTime > 0 ? recurringExpenses / totalEggsAllTime : null;

  /// Full cost per egg (operational + coop/accessories/animals).
  double? get fullCostPerEgg =>
      totalEggsAllTime > 0 ? totalExpenses / totalEggsAllTime : null;

  // --- Smart Poultry & Vet Early-Warning Alerts ---

  List<SmartAlert> get smartAlerts {
    final alerts = <SmartAlert>[];
    final today = dateOnly(DateTime.now());

    // 1. Critical: Active Egg Withdrawal Blocker
    final activeEggW = activeEggWithdrawals(today);
    if (activeEggW.isNotEmpty) {
      final until = latestEggWithdrawalEnd!;
      alerts.add(
        SmartAlert(
          id: 'withdrawal_egg',
          title:
              'Eier-Wartezeit aktiv bis ${until.day}.${until.month}.${until.year}!',
          subtitle:
              'Eier nach "${activeEggW.first.title}" nicht verzehren oder verkaufen.',
          severity: AlertSeverity.critical,
          icon: Icons.block,
          targetTabIndex: 1,
        ),
      );
    }

    // 2. Biosecurity Lockdown (Aufstallungspflicht)
    if (settings.biosecurityLockdown) {
      alerts.add(
        const SmartAlert(
          id: 'biosecurity',
          title: 'Aufstallungspflicht aktiv (Vogelgrippe)',
          subtitle:
              'Biosicherheits-Checkliste beachten: Schuhwechsel, wildvogelsichere Fütterung.',
          severity: AlertSeverity.warning,
          icon: Icons.shield,
          targetTabIndex: 4,
        ),
      );
    }

    // 3. ND Vaccination Due / Overdue
    final ndRecords = healthRecords
        .where(
          (r) =>
              r.recordType == HealthRecordType.vaccination &&
              r.nextDueDate != null,
        )
        .toList();
    if (ndRecords.isNotEmpty) {
      final nextNd = ndRecords.first.nextDueDate!;
      final diff = dateOnly(nextNd).difference(today).inDays;
      if (diff <= 7) {
        alerts.add(
          SmartAlert(
            id: 'nd_due',
            title: diff < 0
                ? 'ND-Impfung überfällig (${-diff} Tage)!'
                : 'ND-Impfung fällig in $diff Tagen',
            subtitle:
                'Gesetzliche Pflichtimpfung (Newcastle Disease) rechtzeitig einplanen.',
            severity: diff < 0 ? AlertSeverity.critical : AlertSeverity.warning,
            icon: Icons.vaccines,
            targetTabIndex: 1,
          ),
        );
      }
    }

    // 4. Shell Anomaly Early Warning (>= 2 soft/thin shell eggs in last 7 days)
    final cutoff7 = today.subtract(const Duration(days: 6));
    final shellAnomalies = eggLogs
        .where(
          (e) =>
              !dateOnly(e.date).isBefore(cutoff7) &&
              e.qualityTag.isShellAnomaly,
        )
        .fold(0, (s, e) => s + e.count);
    if (shellAnomalies >= 2) {
      alerts.add(
        SmartAlert(
          id: 'shell_warning',
          title: 'Häufung von Schalenmängeln ($shellAnomalies× in 7 Tagen)',
          subtitle:
              'Muschelgrit/Kalzium, Vitamin D3, Milbenbefall oder Stress prüfen.',
          severity: AlertSeverity.warning,
          icon: Icons.egg_outlined,
          targetTabIndex: 2,
        ),
      );
    }

    // 5. Feed Runway Warning
    final runway = feedRunwayDays;
    if (runway != null && activeFlock.isNotEmpty && runway <= 5) {
      alerts.add(
        SmartAlert(
          id: 'feed_low',
          title: runway <= 0
              ? 'Futtervorrat leer (0 kg im Lager)!'
              : 'Futter reicht nur noch ca. ${runway.toStringAsFixed(0)} Tage',
          subtitle:
              'Geschätzter Bedarf: ${estimatedDailyFeedKg.toStringAsFixed(2)} kg/Tag für ${activeFlock.length} Tiere.',
          severity: AlertSeverity.warning,
          icon: Icons.inventory_2,
          targetTabIndex: 3,
        ),
      );
    }

    // 6. Grain Share Warning (> 30%)
    final grainPct = grainSharePercentLast30Days;
    if (grainPct != null && grainPct > 30) {
      alerts.add(
        SmartAlert(
          id: 'grain_high',
          title: 'Hoher Körneranteil (${grainPct.toStringAsFixed(0)} %)',
          subtitle:
              'Empfehlung: Körnermix unter 25–30 % halten, um Verfettung & Legeabfall zu vermeiden.',
          severity: AlertSeverity.info,
          icon: Icons.grain,
          targetTabIndex: 3,
        ),
      );
    }

    // 7. Active Incubation Milestones
    for (final inc in incubations.where(
      (i) => i.status == IncubationStatus.active,
    )) {
      final day = inc.currentDay(today);
      if (day == 7 || day == 14 || day == 18 || day >= 21) {
        alerts.add(
          SmartAlert(
            id: 'inc_${inc.id}',
            title: 'Brut "${inc.title}" – Tag $day/21',
            subtitle: inc.currentPhaseHint,
            severity: day >= 18 ? AlertSeverity.warning : AlertSeverity.info,
            icon: Icons.wb_sunny,
            targetTabIndex: 4,
          ),
        );
      }
    }

    // 8. Quarantine Countdown
    for (final ch in activeFlock.where(
      (c) => c.status == ChickenStatus.quarantine && c.quarantineUntil != null,
    )) {
      final left = dateOnly(ch.quarantineUntil!).difference(today).inDays;
      alerts.add(
        SmartAlert(
          id: 'quar_${ch.id}',
          title: left <= 0
              ? 'Quarantäne für ${ch.name} abgeschlossen'
              : 'Quarantäne ${ch.name}: noch $left Tage',
          subtitle: 'Vor Integration in den Hauptstall auf Parasiten & Vitalität prüfen.',
          severity: AlertSeverity.info,
          icon: Icons.health_and_safety,
          targetTabIndex: 1,
        ),
      );
    }

    return alerts;
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Coops
  // -------------------------------------------------------------------------

  Future<int> saveCoop(Coop coop) async {
    final db = await dbHelper.database;
    int id;
    if (coop.id == null) {
      id = await db.insert('coops', coop.toMap());
    } else {
      await db.update(
        'coops',
        coop.toMap(),
        where: 'id = ?',
        whereArgs: [coop.id],
      );
      id = coop.id!;
    }
    await reloadAll();
    return id;
  }

  Future<void> deleteCoop(int id) async {
    final db = await dbHelper.database;
    await db.delete('coops', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Chickens & Weights
  // -------------------------------------------------------------------------

  Future<int> saveChicken(
    Chicken chicken, {
    bool logToRegisterAndFinance = true,
  }) async {
    final db = await dbHelper.database;
    final isNew = chicken.id == null;
    int id;
    if (isNew) {
      id = await db.insert('chickens', chicken.toMap());
      if (logToRegisterAndFinance) {
        await db.insert(
          'stock_register',
          StockRegisterEntry(
            date: chicken.purchaseDate ?? chicken.hatchDate ?? dateOnly(DateTime.now()),
            entryType: chicken.origin.toLowerCase().contains('eigene brut')
                ? StockRegisterEntryType.hatch
                : StockRegisterEntryType.arrival,
            quantity: 1,
            breed: chicken.breed,
            partnerNameAddress: chicken.origin,
            reason: 'Zugang ${chicken.name}',
            chickenId: id,
          ).toMap(),
        );
        if (chicken.purchasePrice > 0) {
          await db.insert(
            'expenses_income',
            FinanceEntry(
              date: chicken.purchaseDate ?? dateOnly(DateTime.now()),
              isIncome: false,
              category: FinanceCategory.animalPurchase,
              isRecurring: false,
              amount: chicken.purchasePrice,
              title: 'Tierkauf: ${chicken.name} (${chicken.breed})',
              linkedRefType: 'chicken',
              linkedRefId: id,
            ).toMap(),
          );
        }
      }
    } else {
      await db.update(
        'chickens',
        chicken.toMap(),
        where: 'id = ?',
        whereArgs: [chicken.id],
      );
      id = chicken.id!;
    }
    await reloadAll();
    await _syncPlatformState();
    return id;
  }

  Future<void> recordChickenExit({
    required Chicken chicken,
    required ChickenStatus exitStatus,
    required DateTime exitDate,
    String reason = '',
    String recipient = '',
    double revenue = 0,
  }) async {
    final db = await dbHelper.database;
    final updated = chicken.copyWith(
      status: exitStatus,
      exitDate: exitDate,
      exitReason: reason,
      exitRecipient: recipient,
      exitRevenue: revenue,
    );
    await db.update(
      'chickens',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [chicken.id],
    );

    final regType = switch (exitStatus) {
      ChickenStatus.sold => StockRegisterEntryType.departure,
      ChickenStatus.slaughtered => StockRegisterEntryType.slaughter,
      _ => StockRegisterEntryType.death,
    };

    await db.insert(
      'stock_register',
      StockRegisterEntry(
        date: exitDate,
        entryType: regType,
        quantity: 1,
        breed: chicken.breed,
        partnerNameAddress: recipient,
        reason: reason.isNotEmpty ? reason : exitStatus.label,
        chickenId: chicken.id,
      ).toMap(),
    );

    if (revenue > 0) {
      await db.insert(
        'expenses_income',
        FinanceEntry(
          date: exitDate,
          isIncome: true,
          category: FinanceCategory.animalSale,
          isRecurring: true,
          amount: revenue,
          title: 'Abgabe/Verkauf: ${chicken.name}',
          linkedRefType: 'chicken_exit',
          linkedRefId: chicken.id,
        ).toMap(),
      );
    }

    await reloadAll();
    await _syncPlatformState();
  }

  Future<void> deleteChicken(int id) async {
    final db = await dbHelper.database;
    await db.delete('chickens', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
    await _syncPlatformState();
  }

  Future<void> addWeight(ChickenWeight weight) async {
    final db = await dbHelper.database;
    await db.insert('chicken_weights', weight.toMap());
    await reloadAll();
  }

  Future<void> deleteWeight(int id) async {
    final db = await dbHelper.database;
    await db.delete('chicken_weights', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Health, Vaccinations & Withdrawal
  // -------------------------------------------------------------------------

  Future<int> saveHealthRecord(HealthRecord record) async {
    final db = await dbHelper.database;
    final eggUntil = record.eggWithdrawalDays > 0
        ? dateOnly(record.date).add(Duration(days: record.eggWithdrawalDays))
        : null;
    final meatUntil = record.meatWithdrawalDays > 0
        ? dateOnly(record.date).add(Duration(days: record.meatWithdrawalDays))
        : null;

    final normalized = HealthRecord(
      id: record.id,
      chickenId: record.chickenId,
      coopId: record.coopId,
      recordType: record.recordType,
      title: record.title,
      symptoms: record.symptoms,
      medication: record.medication,
      dosage: record.dosage,
      batchNumber: record.batchNumber,
      vetName: record.vetName,
      date: record.date,
      nextDueDate: record.nextDueDate,
      eggWithdrawalDays: record.eggWithdrawalDays,
      meatWithdrawalDays: record.meatWithdrawalDays,
      eggWithdrawalUntil: eggUntil,
      meatWithdrawalUntil: meatUntil,
      cost: record.cost,
      photoPath: record.photoPath,
      notes: record.notes,
    );

    int id;
    if (normalized.id == null) {
      id = await db.insert('health_records', normalized.toMap());
      if (normalized.cost > 0) {
        await db.insert(
          'expenses_income',
          FinanceEntry(
            date: normalized.date,
            isIncome: false,
            category: FinanceCategory.vetMeds,
            isRecurring: true,
            amount: normalized.cost,
            title: '${normalized.recordType.label}: ${normalized.title}',
            photoPath: normalized.photoPath,
            linkedRefType: 'health',
            linkedRefId: id,
          ).toMap(),
        );
      }
    } else {
      await db.update(
        'health_records',
        normalized.toMap(),
        where: 'id = ?',
        whereArgs: [normalized.id],
      );
      id = normalized.id!;
    }
    await reloadAll();
    await _syncPlatformState();
    return id;
  }

  Future<void> deleteHealthRecord(int id) async {
    final db = await dbHelper.database;
    await db.delete('health_records', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
    await _syncPlatformState();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Eggs & Egg Cashbox
  // -------------------------------------------------------------------------

  Future<int> addEggLog(EggLog log) async {
    final db = await dbHelper.database;
    final withdrawal =
        log.isWithdrawal ||
        hasActiveEggWithdrawal(
          date: log.date,
          coopId: log.coopId,
          chickenId: log.chickenId,
        );
    final toInsert = EggLog(
      date: log.date,
      coopId: log.coopId,
      chickenId: log.chickenId,
      count: log.count,
      eggColor: log.eggColor,
      avgWeightGrams: log.avgWeightGrams,
      qualityTag: log.qualityTag,
      isWithdrawal: withdrawal,
      notes: log.notes,
    );
    final id = await db.insert('egg_logs', toInsert.toMap());
    await reloadAll();
    await _syncPlatformState();
    return id;
  }

  Future<void> deleteEggLog(int id) async {
    final db = await dbHelper.database;
    await db.delete('egg_logs', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
    await _syncPlatformState();
  }

  Future<int> addEggDisposal(EggDisposal disposal) async {
    final db = await dbHelper.database;
    final id = await db.insert('egg_disposals', disposal.toMap());
    if (disposal.usageType == EggUsageType.sold && disposal.priceTotal > 0) {
      await db.insert(
        'expenses_income',
        FinanceEntry(
          date: disposal.date,
          isIncome: true,
          category: FinanceCategory.eggSale,
          isRecurring: true,
          amount: disposal.priceTotal,
          title: disposal.customerName.isNotEmpty
              ? 'Eierverkauf (${disposal.count} Stk.) – ${disposal.customerName}'
              : 'Eierverkauf (${disposal.count} Stk.)',
          linkedRefType: 'egg_disposal',
          linkedRefId: id,
        ).toMap(),
      );
    }
    await reloadAll();
    return id;
  }

  Future<void> deleteEggDisposal(int id) async {
    final db = await dbHelper.database;
    await db.delete('egg_disposals', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Inventory (Feed, Bedding, Grit, Supplies)
  // -------------------------------------------------------------------------

  Future<int> saveInventoryItem(InventoryItem item) async {
    final db = await dbHelper.database;
    int id;
    if (item.id == null) {
      id = await db.insert('inventory_items', item.toMap());
    } else {
      await db.update(
        'inventory_items',
        item.toMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
      id = item.id!;
    }
    await reloadAll();
    return id;
  }

  Future<void> deleteInventoryItem(int id) async {
    final db = await dbHelper.database;
    await db.delete('inventory_items', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  Future<void> recordInventoryPurchase({
    required InventoryItem item,
    required double quantity,
    required double cost,
    required DateTime date,
    DateTime? expiryDate,
    String? photoPath,
    String notes = '',
  }) async {
    final db = await dbHelper.database;
    final txId = await db.insert(
      'inventory_transactions',
      InventoryTransaction(
        itemId: item.id!,
        txType: 'purchase',
        quantity: quantity,
        cost: cost,
        date: date,
        expiryDate: expiryDate,
        photoPath: photoPath,
        notes: notes,
      ).toMap(),
    );

    final updatedItem = item.copyWith(
      currentStock: item.currentStock + quantity,
      defaultPrice: cost > 0 ? cost : item.defaultPrice,
      expiryDate: expiryDate ?? item.expiryDate,
    );
    await db.update(
      'inventory_items',
      updatedItem.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );

    if (cost > 0) {
      final finCat = switch (item.category) {
        InventoryCategory.bedding ||
        InventoryCategory.hygiene => FinanceCategory.bedding,
        InventoryCategory.accessory => FinanceCategory.accessory,
        _ => FinanceCategory.feed,
      };
      await db.insert(
        'expenses_income',
        FinanceEntry(
          date: date,
          isIncome: false,
          category: finCat,
          isRecurring: finCat.defaultRecurring,
          amount: cost,
          title: 'Einkauf: ${item.name} ($quantity ${item.unit})',
          photoPath: photoPath,
          linkedRefType: 'inventory_tx',
          linkedRefId: txId,
        ).toMap(),
      );
    }

    await reloadAll();
  }

  Future<void> recordInventoryConsumption({
    required InventoryItem item,
    required double quantity,
    required DateTime date,
    int? coopId,
    String notes = '',
  }) async {
    final db = await dbHelper.database;
    await db.insert(
      'inventory_transactions',
      InventoryTransaction(
        itemId: item.id!,
        txType: 'consume',
        quantity: -quantity.abs(),
        cost: 0,
        date: date,
        coopId: coopId,
        notes: notes,
      ).toMap(),
    );

    final newStock = (item.currentStock - quantity.abs()).clamp(
      0.0,
      double.infinity,
    );
    await db.update(
      'inventory_items',
      item.copyWith(currentStock: newStock).toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    await reloadAll();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Coop Maintenance & Cleaning Plan
  // -------------------------------------------------------------------------

  Future<int> saveMaintenanceTask(MaintenanceTask task) async {
    final db = await dbHelper.database;
    int id;
    if (task.id == null) {
      id = await db.insert('maintenance_tasks', task.toMap());
    } else {
      await db.update(
        'maintenance_tasks',
        task.toMap(),
        where: 'id = ?',
        whereArgs: [task.id],
      );
      id = task.id!;
    }
    await reloadAll();
    await _syncPlatformState();
    return id;
  }

  Future<void> markTaskDone(MaintenanceTask task, {String notes = ''}) async {
    final db = await dbHelper.database;
    final today = dateOnly(DateTime.now());
    final nextDue = today.add(Duration(days: task.effectiveIntervalDays(today)));
    await db.insert(
      'maintenance_logs',
      MaintenanceLog(taskId: task.id!, doneDate: today, notes: notes).toMap(),
    );
    await db.update(
      'maintenance_tasks',
      task.copyWith(lastDoneDate: today, nextDueDate: nextDue).toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
    await reloadAll();
    await _syncPlatformState();
  }

  Future<void> snoozeTaskToTomorrow(MaintenanceTask task) async {
    final db = await dbHelper.database;
    final tomorrow = dateOnly(DateTime.now()).add(const Duration(days: 1));
    await db.update(
      'maintenance_tasks',
      task.copyWith(nextDueDate: tomorrow).toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
    await reloadAll();
    await _syncPlatformState();
  }

  Future<void> deleteMaintenanceTask(int id) async {
    final db = await dbHelper.database;
    await db.delete('maintenance_tasks', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
    await _syncPlatformState();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Finance
  // -------------------------------------------------------------------------

  Future<int> saveFinanceEntry(FinanceEntry entry) async {
    final db = await dbHelper.database;
    int id;
    if (entry.id == null) {
      id = await db.insert('expenses_income', entry.toMap());
    } else {
      await db.update(
        'expenses_income',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      id = entry.id!;
    }
    await reloadAll();
    return id;
  }

  Future<void> deleteFinanceEntry(int id) async {
    final db = await dbHelper.database;
    await db.delete('expenses_income', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Incubation & Chicks
  // -------------------------------------------------------------------------

  Future<int> saveIncubation(Incubation incubation) async {
    final db = await dbHelper.database;
    int id;
    if (incubation.id == null) {
      id = await db.insert('incubations', incubation.toMap());
    } else {
      await db.update(
        'incubations',
        incubation.toMap(),
        where: 'id = ?',
        whereArgs: [incubation.id],
      );
      id = incubation.id!;
    }
    await reloadAll();
    await _syncPlatformState();
    return id;
  }

  Future<void> deleteIncubation(int id) async {
    final db = await dbHelper.database;
    await db.delete('incubations', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
    await _syncPlatformState();
  }

  /// Imports newly hatched chicks into the chosen coop and logs them to the Bestandsregister.
  Future<void> importHatchedChicks({
    required Incubation incubation,
    required int hatchedCount,
    required String breed,
    int? coopId,
  }) async {
    final db = await dbHelper.database;
    final today = dateOnly(DateTime.now());
    final targetCoopId =
        coopId ??
        incubation.coopId ??
        (coops.length > 1 ? coops[1].id : (coops.isNotEmpty ? coops.first.id : null));

    for (var i = 1; i <= hatchedCount; i++) {
      await db.insert(
        'chickens',
        Chicken(
          name: 'Küken ${incubation.title} #$i',
          breed: breed.isEmpty ? 'Eigene Nachzucht' : breed,
          sex: ChickenSex.chick,
          sizeClass: ChickenSizeClass.chick,
          coopId: targetCoopId,
          hatchDate: today,
          origin: 'Eigene Brut (${incubation.title})',
          status: ChickenStatus.pullet,
        ).toMap(),
      );
    }

    if (hatchedCount > 0) {
      await db.insert(
        'stock_register',
        StockRegisterEntry(
          date: today,
          entryType: StockRegisterEntryType.hatch,
          quantity: hatchedCount,
          breed: breed.isEmpty ? 'Eigene Nachzucht' : breed,
          partnerNameAddress: 'Eigene Brut (${incubation.mode.label})',
          reason: 'Schlupf aus Brut "${incubation.title}"',
        ).toMap(),
      );
    }

    await db.update(
      'incubations',
      incubation
          .copyWith(
            chicksHatched: hatchedCount,
            status: IncubationStatus.hatched,
            chicksImported: true,
          )
          .toMap(),
      where: 'id = ?',
      whereArgs: [incubation.id],
    );

    await reloadAll();
    await _syncPlatformState();
  }

  // -------------------------------------------------------------------------
  // CRUD Operations — Stock Register & Settings
  // -------------------------------------------------------------------------

  Future<void> addStockRegisterEntry(StockRegisterEntry entry) async {
    final db = await dbHelper.database;
    await db.insert('stock_register', entry.toMap());
    await reloadAll();
  }

  Future<void> deleteStockRegisterEntry(int id) async {
    final db = await dbHelper.database;
    await db.delete('stock_register', where: 'id = ?', whereArgs: [id]);
    await reloadAll();
  }

  Future<void> saveSettings(FarmSettings next) async {
    final db = await dbHelper.database;
    final pairs = <String, String>{
      'owner_name': next.ownerName,
      'owner_address': next.ownerAddress,
      'betriebsnummer': next.betriebsnummer,
      'tsk_number': next.tskNumber,
      'vet_name': next.vetName,
      'vet_phone': next.vetPhone,
      'vet_address': next.vetAddress,
      'emergency_contact': next.emergencyContact,
      'biosecurity_lockdown': next.biosecurityLockdown ? '1' : '0',
      'egg_reference_value': next.eggReferenceValue.toStringAsFixed(2),
      'nd_interval_days': next.ndIntervalDays.toString(),
      'theme_mode': switch (next.themeMode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
      if (next.lastBackupDate != null)
        'last_backup_date': toIsoDate(next.lastBackupDate!),
      'vacation_notes': next.vacationNotes,
    };

    final batch = db.batch();
    for (final e in pairs.entries) {
      batch.insert('farm_settings', {
        'key': e.key,
        'value': e.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await reloadAll();
  }
}
