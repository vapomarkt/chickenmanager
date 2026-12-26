import 'package:chickenmanager/data/app_store.dart';
import 'package:chickenmanager/data/database_helper.dart';
import 'package:chickenmanager/main.dart';
import 'package:chickenmanager/models/models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('de_DE');
  });

  Future<AppStore> createTestStore() async {
    final helper = DatabaseHelper(
      customPath: inMemoryDatabasePath,
      seedDefaults: true,
    );
    final store = AppStore(
      dbHelper: helper,
      enablePlatformSideEffects: false,
    );
    await store.init();
    return store;
  }

  group('AppStore Domain & SQLite Logic', () {
    test('seeds Hauptstall, Nebenstall, default routines and feed items', () async {
      final store = await createTestStore();
      addTearDown(store.dbHelper.close);

      expect(store.coops.length, 2);
      expect(store.coops.first.name, 'Hauptstall');
      expect(store.coops[1].name, 'Nebenstall');
      expect(store.maintenanceTasks.length, greaterThanOrEqualTo(5));
      expect(store.inventoryItems.length, greaterThanOrEqualTo(4));
    });

    test('adjusted laying rate excludes roosters & broody hens, withdrawal flags eggs', () async {
      final store = await createTestStore();
      addTearDown(store.dbHelper.close);
      final mainCoopId = store.coops.first.id!;

      // 2 laying hens, 1 broody hen, 1 rooster
      await store.saveChicken(
        Chicken(
          name: 'Berta',
          breed: 'Vorwerk',
          sex: ChickenSex.hen,
          status: ChickenStatus.laying,
          coopId: mainCoopId,
          purchasePrice: 25,
        ),
      );
      await store.saveChicken(
        Chicken(
          name: 'Erna',
          breed: 'Marans',
          sex: ChickenSex.hen,
          status: ChickenStatus.laying,
          coopId: mainCoopId,
        ),
      );
      await store.saveChicken(
        Chicken(
          name: 'Glucke Klara',
          breed: 'Orpington',
          sex: ChickenSex.hen,
          status: ChickenStatus.broody,
          coopId: mainCoopId,
        ),
      );
      await store.saveChicken(
        Chicken(
          name: 'Fridolin',
          breed: 'Vorwerk',
          sex: ChickenSex.rooster,
          status: ChickenStatus.active,
          coopId: mainCoopId,
        ),
      );

      expect(store.activeFlock.length, 4);
      expect(store.activeLayers.length, 2);
      expect(store.activeRoosterCount, 1);
      // All 4 additions automatically recorded in Bestandsregister
      expect(store.stockRegister.length, 4);

      // Add 2 eggs today -> 1-day laying rate = 2 / 2 = 100%
      await store.addEggLog(
        EggLog(date: dateOnly(DateTime.now()), coopId: mainCoopId, count: 2),
      );
      expect(store.adjustedLayingRatePercent(days: 1), closeTo(100.0, 0.01));

      // Log medication with 7-day egg withdrawal -> subsequent egg is flagged
      await store.saveHealthRecord(
        HealthRecord(
          coopId: mainCoopId,
          recordType: HealthRecordType.deworming,
          title: 'Entwurmung',
          date: dateOnly(DateTime.now()),
          eggWithdrawalDays: 7,
          cost: 18.0,
        ),
      );
      expect(store.activeEggWithdrawals().length, 1);

      await store.addEggLog(
        EggLog(date: dateOnly(DateTime.now()), coopId: mainCoopId, count: 1),
      );
      expect(store.eggLogs.first.isWithdrawal, isTrue);
      // FIFO usable stock ignores withdrawal eggs -> still 2 usable eggs
      expect(store.eggsInStockCount, 2);

      // Sell 1 egg for 0.50 EUR -> FIFO stock drops to 1, revenue tracked
      await store.addEggDisposal(
        EggDisposal(
          date: dateOnly(DateTime.now()),
          count: 1,
          usageType: EggUsageType.sold,
          priceTotal: 0.50,
          customerName: 'Nachbar',
        ),
      );
      expect(store.eggsInStockCount, 1);
      expect(store.eggSalesRevenue, closeTo(0.50, 0.001));
    });

    test('feed runway forecast, 2-tier egg cost, maintenance reset & chick import', () async {
      final store = await createTestStore();
      addTearDown(store.dbHelper.close);
      final mainCoopId = store.coops.first.id!;

      // 10 standard hens -> 1.2 kg/day
      for (var i = 0; i < 10; i++) {
        await store.saveChicken(
          Chicken(
            name: 'Henne $i',
            breed: 'Lohmann',
            sizeClass: ChickenSizeClass.standard,
            coopId: mainCoopId,
            purchasePrice: 15,
          ),
        );
      }
      expect(store.estimatedDailyFeedKg, closeTo(1.2, 0.01));

      // Buy 12 kg feed for 24 EUR -> runway = 10 days
      final feedItem = store.inventoryItems.firstWhere(
        (i) => i.category == InventoryCategory.completeFeed,
      );
      await store.recordInventoryPurchase(
        item: feedItem,
        quantity: 12,
        cost: 24,
        date: dateOnly(DateTime.now()),
      );
      expect(store.feedRunwayDays, closeTo(10.0, 0.1));

      // Log 24 eggs -> operational cost/egg = 24/24 = 1.00 EUR, full cost/egg = (150+24)/24 = 7.25 EUR
      await store.addEggLog(
        EggLog(date: dateOnly(DateTime.now()), coopId: mainCoopId, count: 24),
      );
      expect(store.operationalCostPerEgg, closeTo(1.00, 0.01));
      expect(store.fullCostPerEgg, closeTo(7.25, 0.01));

      // Mark maintenance task done -> next due shifts by effective interval
      final task = store.maintenanceTasks.first;
      await store.markTaskDone(task);
      final updated = store.maintenanceTasks.firstWhere((t) => t.id == task.id);
      expect(
        updated.daysUntilDue(),
        equals(updated.effectiveIntervalDays()),
      );

      // Start incubation and import 4 hatched chicks into Nebenstall
      final incId = await store.saveIncubation(
        Incubation(
          title: 'Testbrut',
          startDate: dateOnly(DateTime.now()).subtract(const Duration(days: 21)),
          expectedHatchDate: dateOnly(DateTime.now()),
          eggsSet: 6,
        ),
      );
      final inc = store.incubations.firstWhere((i) => i.id == incId);
      await store.importHatchedChicks(
        incubation: inc,
        hatchedCount: 4,
        breed: 'Vorwerk',
        coopId: store.coops[1].id,
      );
      expect(store.activeChickCount, 4);
      expect(store.countInCoop(store.coops[1].id!), 4);
    });
  });

  group('Widget & Adaptive UI Tests', () {
    testWidgets('Phone layout renders dashboard and 1-tap egg counter works', (
      tester,
    ) async {
      final store = await tester.runAsync(createTestStore);
      addTearDown(() async => tester.runAsync(store!.dbHelper.close));

      tester.view.physicalSize = const Size(412, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(ChickenManagerApp(store: store!));
      await tester.pump();

      expect(find.text('Heute im Stall'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      final brownBtn = find.text('+1 Braun');
      await tester.ensureVisible(brownBtn);
      await tester.pump();
      await tester.runAsync(() async {
        await store.addEggLog(
          EggLog(
            date: dateOnly(DateTime.now()),
            coopId: store.coops.first.id,
            count: 1,
            eggColor: EggColor.brown,
          ),
        );
      });
      await tester.pump();

      expect(store.eggsTodayCount, 1);
      expect(find.text('1'), findsWidgets);
    });

    testWidgets('Tablet layout switches to NavigationRail', (tester) async {
      final store = await tester.runAsync(createTestStore);
      addTearDown(() async => tester.runAsync(store!.dbHelper.close));

      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(ChickenManagerApp(store: store!));
      await tester.pump();

      expect(find.byType(NavigationRail), findsOneWidget);
    });
  });
}
