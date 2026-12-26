import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'chickenmanager_reminders';
  static const String _channelName = 'Stall- & Geflügel-Erinnerungen';
  static const String _channelDesc =
      'Erinnerungen für Stallreinigung, ND-Impfung, Bruttermine, Wartezeiten & Tierseuchenkasse';

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Europe/Berlin'));

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: settings);

      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImpl?.requestNotificationsPermission();
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped/error: $e');
    }
  }

  Future<void> syncAllReminders({
    required List<MaintenanceTask> tasks,
    required List<HealthRecord> healthRecords,
    required List<Incubation> incubations,
    required List<Chicken> chickens,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
      final now = DateTime.now();

      // 1. Stallreinigung & Wartung (IDs 1000..1999)
      for (final task in tasks) {
        if (!task.isActive || !task.reminderEnabled || task.id == null) {
          continue;
        }
        final due = task.nextDueDate ?? dateOnly(now);
        final scheduled = DateTime(
          due.year,
          due.month,
          due.day,
          task.reminderHour,
          0,
        );
        final target = scheduled.isAfter(now)
            ? scheduled
            : now.add(const Duration(minutes: 2));
        if (due.difference(dateOnly(now)).inDays <= 60) {
          await _scheduleOne(
            id: 1000 + (task.id! % 900),
            title: 'Stallplan fällig: ${task.title}',
            body: task.notes.isNotEmpty
                ? task.notes
                : 'Intervall: alle ${task.effectiveIntervalDays()} Tage',
            when: target,
          );
        }
      }

      // 2. Impfungen & Folgebehandlungen (IDs 2000..2999)
      for (final rec in healthRecords) {
        if (rec.id == null) continue;
        if (rec.nextDueDate != null) {
          final reminderDay = rec.nextDueDate!.subtract(
            const Duration(days: 2),
          );
          final when = DateTime(
            reminderDay.year,
            reminderDay.month,
            reminderDay.day,
            9,
            0,
          );
          if (when.isAfter(now)) {
            await _scheduleOne(
              id: 2000 + (rec.id! % 400),
              title: 'Vorsorge bald fällig: ${rec.title}',
              body:
                  'Fällig am ${rec.nextDueDate!.day}.${rec.nextDueDate!.month}.${rec.nextDueDate!.year}',
              when: when,
            );
          }
        }
        if (rec.eggWithdrawalUntil != null) {
          final endDay = rec.eggWithdrawalUntil!.add(const Duration(days: 1));
          final when = DateTime(endDay.year, endDay.month, endDay.day, 8, 0);
          if (when.isAfter(now)) {
            await _scheduleOne(
              id: 2500 + (rec.id! % 400),
              title: 'Eier-Wartezeit beendet',
              body:
                  'Wartezeit nach "${rec.title}" ist abgelaufen – Eier wieder verwendbar.',
              when: when,
            );
          }
        }
      }

      // 3. Brutkalender Meilensteine (IDs 3000..3999)
      for (final inc in incubations) {
        if (inc.id == null || inc.status != IncubationStatus.active) continue;
        final milestones = <int, (DateTime, String, String)>{
          1: (
            inc.candle1Date,
            'Brut "${inc.title}": 1. Schieren (Tag 7)',
            'Heute Eier durchleuchten & unbefruchtete aussortieren.',
          ),
          2: (
            inc.candle2Date,
            'Brut "${inc.title}": 2. Schieren (Tag 14)',
            'Heute erneut schieren & Entwicklung prüfen.',
          ),
          3: (
            inc.lockdownDate,
            'Brut "${inc.title}": Schlupfphase (Tag 18)',
            inc.mode == IncubationMode.incubator
                ? 'Wenden stoppen & Luftfeuchte auf 65–75 % erhöhen!'
                : 'Glucke ab heute nicht mehr stören!',
          ),
          4: (
            inc.expectedHatchDate,
            'Brut "${inc.title}": Schlupftag (Tag 21)!',
            'Heute ist der berechnete Schlupftermin.',
          ),
        };
        for (final entry in milestones.entries) {
          final dt = entry.value.$1;
          final when = DateTime(dt.year, dt.month, dt.day, 9, 0);
          if (when.isAfter(now)) {
            await _scheduleOne(
              id: 3000 + ((inc.id! * 10 + entry.key) % 900),
              title: entry.value.$2,
              body: entry.value.$3,
              when: when,
            );
          }
        }
      }

      // 4. Quarantäne-Ende (IDs 4000..4499)
      for (final ch in chickens) {
        if (ch.id == null ||
            ch.status != ChickenStatus.quarantine ||
            ch.quarantineUntil == null) {
          continue;
        }
        final when = DateTime(
          ch.quarantineUntil!.year,
          ch.quarantineUntil!.month,
          ch.quarantineUntil!.day,
          9,
          0,
        );
        if (when.isAfter(now)) {
          await _scheduleOne(
            id: 4000 + (ch.id! % 400),
            title: 'Quarantäne-Ende: ${ch.name}',
            body: 'Quarantänezeit läuft heute ab – Gesundheits-Check vor Integration.',
            when: when,
          );
        }
      }

      // 5. Tierseuchenkasse Stichtag (01.01. nächstes Jahr) (ID 5001)
      final nextTsk = DateTime(now.year + 1, 1, 1, 10, 0);
      await _scheduleOne(
        id: 5001,
        title: 'Tierseuchenkasse: Jahresmeldung (Stichtag 01.01.)',
        body: 'Aktuellen Geflügelbestand in ChickenManager prüfen & melden.',
        when: nextTsk,
      );
    } catch (e) {
      debugPrint('Notification sync error: $e');
    }
  }

  Future<void> _scheduleOne({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    final tzTime = tz.TZDateTime.from(when, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzTime,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> showTestNotification() async {
    if (!_initialized || kIsWeb) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      id: 9999,
      title: 'ChickenManager Erinnerung aktiv',
      body: 'Stallplan-, Impf- und Brut-Erinnerungen funktionieren offline!',
      notificationDetails: details,
    );
  }
}
