import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// Enums with German labels & domain logic
// ---------------------------------------------------------------------------

enum CoopPurpose {
  main('main', 'Hauptstall'),
  secondary('secondary', 'Nebenstall'),
  quarantine('quarantine', 'Quarantäne / Krankenstall'),
  brooder('brooder', 'Glucken- / Kükenstall');

  const CoopPurpose(this.key, this.label);
  final String key;
  final String label;

  static CoopPurpose fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => main);
}

enum ChickenSex {
  hen('hen', 'Henne'),
  rooster('rooster', 'Hahn'),
  chick('chick', 'Küken / Jungtier');

  const ChickenSex(this.key, this.label);
  final String key;
  final String label;

  static ChickenSex fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => hen);
}

enum ChickenSizeClass {
  bantam('bantam', 'Zwerghuhn (~80 g/Tag)', 80),
  standard('standard', 'Normalrasse (~120 g/Tag)', 120),
  large('large', 'Großrasse (~145 g/Tag)', 145),
  chick('chick', 'Küken (~35 g/Tag)', 35);

  const ChickenSizeClass(this.key, this.label, this.dailyFeedGrams);
  final String key;
  final String label;
  final int dailyFeedGrams;

  static ChickenSizeClass fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => standard);
}

enum ChickenStatus {
  laying('laying', 'Legereif', true, true),
  pullet('pullet', 'Jungtier', true, false),
  broody('broody', 'Glucke', true, false),
  molting('molting', 'Mauser', true, false),
  sick('sick', 'Krank', true, false),
  quarantine('quarantine', 'Quarantäne', true, false),
  active('active', 'Aktiv (Hahn/Sonst.)', true, false),
  sold('sold', 'Verkauft', false, false),
  deceased('deceased', 'Verstorben / Verlust', false, false),
  slaughtered('slaughtered', 'Geschlachtet', false, false);

  const ChickenStatus(
    this.key,
    this.label,
    this.isInFlock,
    this.countsAsActiveLayer,
  );
  final String key;
  final String label;
  final bool isInFlock;
  final bool countsAsActiveLayer;

  static ChickenStatus fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => laying);
}

enum EggColor {
  brown('brown', 'Braun', Color(0xFFC68642)),
  white('white', 'Weiß', Color(0xFFF2EFE9)),
  green('green', 'Grün / Oliv', Color(0xFF8FA876)),
  chocolate('chocolate', 'Schokobraun', Color(0xFF6B3A23)),
  cream('cream', 'Creme / Beige', Color(0xFFE7D3B1)),
  mixed('mixed', 'Gemischt', Color(0xFFB59B82));

  const EggColor(this.key, this.label, this.swatch);
  final String key;
  final String label;
  final Color swatch;

  static EggColor fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => brown);
}

enum EggQualityTag {
  normal('normal', 'Normal'),
  softShell('soft_shell', 'Windei'),
  thinShell('thin_shell', 'Dünne/Raue Schale'),
  doubleYolk('double_yolk', 'Doppeldotter'),
  bloodSpot('blood_spot', 'Blutfleck'),
  broken('broken', 'Kaputt / Angepickt'),
  dirty('dirty', 'Stark verschmutzt');

  const EggQualityTag(this.key, this.label);
  final String key;
  final String label;

  bool get isShellAnomaly => this == softShell || this == thinShell;

  static EggQualityTag fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => normal);
}

enum EggUsageType {
  personal('personal', 'Eigenverbrauch'),
  gifted('gifted', 'Verschenkt'),
  sold('sold', 'Verkauft (Eierkasse)'),
  hatching('hatching', 'Bruteier'),
  discarded('discarded', 'Verworfen / Wartezeit');

  const EggUsageType(this.key, this.label);
  final String key;
  final String label;

  static EggUsageType fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => personal);
}

enum HealthRecordType {
  illness('illness', 'Krankheit / Behandlung'),
  vaccination('vaccination', 'Impfung (z. B. ND)'),
  deworming('deworming', 'Entwurmung / Kotprobe'),
  parasite('parasite', 'Parasiten / Milben'),
  vetVisit('vet_visit', 'Tierarztbesuch'),
  checkup('checkup', 'Routine-Check');

  const HealthRecordType(this.key, this.label);
  final String key;
  final String label;

  static HealthRecordType fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => illness);
}

enum InventoryCategory {
  completeFeed('complete_feed', 'Alleinfutter / Legemehl', true),
  grainMix('grain_mix', 'Körnermix', true),
  chickFeed('chick_feed', 'Küken- / Junghennenfutter', true),
  gritCalcium('grit_calcium', 'Muschelgrit & Steinchen', false),
  supplement('supplement', 'Zusätze & Vitamine', false),
  bedding('bedding', 'Einstreu', false),
  hygiene('hygiene', 'Hygiene & Kieselgur', false),
  accessory('accessory', 'Zubehör & Ersatzteile', false);

  const InventoryCategory(this.key, this.label, this.isFeedCategory);
  final String key;
  final String label;
  final bool isFeedCategory;

  static InventoryCategory fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => completeFeed);
}

enum MaintenanceCategory {
  cleaning('cleaning', 'Stallreinigung'),
  hygiene('hygiene', 'Tränke & Hygiene'),
  parasites('parasites', 'Milben & Parasiten'),
  equipment('equipment', 'Technik & Zaun'),
  seasonal('seasonal', 'Saisonal (Frost/Sommer)');

  const MaintenanceCategory(this.key, this.label);
  final String key;
  final String label;

  static MaintenanceCategory fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => cleaning);
}

enum FinanceCategory {
  feed('feed', 'Futter & Zusätze', false, true),
  bedding('bedding', 'Einstreu & Hygiene', false, true),
  vetMeds('vet_meds', 'Tierarzt & Medikamente', false, true),
  accessory('accessory', 'Zubehör & Technik', false, false),
  coopInvest('coop_invest', 'Stallbau & Zaun', false, false),
  animalPurchase('animal_purchase', 'Tierkauf / Bruteier', false, false),
  otherExpense('other', 'Sonstige Ausgaben', false, true),
  eggSale('egg_sale', 'Eierverkauf (Eierkasse)', true, true),
  animalSale('animal_sale', 'Tier- / Bruteiverkauf', true, true);

  const FinanceCategory(
    this.key,
    this.label,
    this.isIncome,
    this.defaultRecurring,
  );
  final String key;
  final String label;
  final bool isIncome;
  final bool defaultRecurring;

  static FinanceCategory fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => otherExpense);
}

enum IncubationMode {
  broodyHen('broody_hen', 'Naturbrut (Glucke)'),
  incubator('incubator', 'Kunstbrut (Brutautomat)');

  const IncubationMode(this.key, this.label);
  final String key;
  final String label;

  static IncubationMode fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => broodyHen);
}

enum IncubationStatus {
  active('active', 'Läuft'),
  hatched('hatched', 'Geschlüpft'),
  aborted('aborted', 'Abgebrochen');

  const IncubationStatus(this.key, this.label);
  final String key;
  final String label;

  static IncubationStatus fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => active);
}

enum StockRegisterEntryType {
  arrival('arrival', 'Zugang (Kauf / Übernahme)'),
  hatch('hatch', 'Zugang (Eigene Brut)'),
  departure('departure', 'Abgang (Verkauf / Abgabe)'),
  death('death', 'Verlust (Tod / Raubtier)'),
  slaughter('slaughter', 'Abgang (Schlachtung)');

  const StockRegisterEntryType(this.key, this.label);
  final String key;
  final String label;

  bool get isAddition => this == arrival || this == hatch;

  static StockRegisterEntryType fromKey(String? key) =>
      values.firstWhere((e) => e.key == key, orElse: () => arrival);
}

// ---------------------------------------------------------------------------
// Date helpers
// ---------------------------------------------------------------------------

DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

String toIsoDate(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  return parsed == null ? null : dateOnly(parsed);
}

bool isSummerSeason(DateTime dt) => dt.month >= 4 && dt.month <= 9;

// ---------------------------------------------------------------------------
// Entity Models
// ---------------------------------------------------------------------------

class Coop {
  const Coop({
    this.id,
    required this.name,
    this.purpose = CoopPurpose.main,
    this.capacity = 15,
    this.areaSqm,
    this.notes = '',
  });

  final int? id;
  final String name;
  final CoopPurpose purpose;
  final int capacity;
  final double? areaSqm;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'purpose': purpose.key,
    'capacity': capacity,
    'area_sqm': areaSqm,
    'notes': notes,
  };

  factory Coop.fromMap(Map<String, Object?> m) => Coop(
    id: m['id'] as int?,
    name: (m['name'] as String?) ?? 'Stall',
    purpose: CoopPurpose.fromKey(m['purpose'] as String?),
    capacity: (m['capacity'] as int?) ?? 15,
    areaSqm: (m['area_sqm'] as num?)?.toDouble(),
    notes: (m['notes'] as String?) ?? '',
  );

  Coop copyWith({
    int? id,
    String? name,
    CoopPurpose? purpose,
    int? capacity,
    double? areaSqm,
    String? notes,
  }) => Coop(
    id: id ?? this.id,
    name: name ?? this.name,
    purpose: purpose ?? this.purpose,
    capacity: capacity ?? this.capacity,
    areaSqm: areaSqm ?? this.areaSqm,
    notes: notes ?? this.notes,
  );
}

class Chicken {
  const Chicken({
    this.id,
    required this.name,
    required this.breed,
    this.sex = ChickenSex.hen,
    this.sizeClass = ChickenSizeClass.standard,
    this.ringColor = '',
    this.ringNumber = '',
    this.eggColor = EggColor.brown,
    this.coopId,
    this.hatchDate,
    this.purchaseDate,
    this.purchasePrice = 0,
    this.origin = '',
    this.photoPath,
    this.status = ChickenStatus.laying,
    this.quarantineUntil,
    this.exitDate,
    this.exitReason = '',
    this.exitRecipient = '',
    this.exitRevenue = 0,
    this.notes = '',
  });

  final int? id;
  final String name;
  final String breed;
  final ChickenSex sex;
  final ChickenSizeClass sizeClass;
  final String ringColor;
  final String ringNumber;
  final EggColor eggColor;
  final int? coopId;
  final DateTime? hatchDate;
  final DateTime? purchaseDate;
  final double purchasePrice;
  final String origin;
  final String? photoPath;
  final ChickenStatus status;
  final DateTime? quarantineUntil;
  final DateTime? exitDate;
  final String exitReason;
  final String exitRecipient;
  final double exitRevenue;
  final String notes;

  bool get isInFlock => status.isInFlock;

  bool get isActiveLayer =>
      sex == ChickenSex.hen && status.countsAsActiveLayer;

  int get dailyFeedGrams {
    if (sex == ChickenSex.chick || status == ChickenStatus.pullet) {
      return 45;
    }
    return sizeClass.dailyFeedGrams;
  }

  String get ageLabel {
    final ref = hatchDate ?? purchaseDate;
    if (ref == null) return 'Alter unbekannt';
    final days = dateOnly(DateTime.now()).difference(dateOnly(ref)).inDays;
    if (days < 0) return 'Schlupf bald';
    if (days < 70) return '${(days / 7).floor()} Wo.';
    if (days < 365) return '${(days / 30.4).floor()} Mon.';
    final years = days ~/ 365;
    final months = ((days % 365) / 30.4).floor();
    return months > 0 ? '$years J. $months M.' : '$years J.';
  }

  String get ringLabel {
    final parts = [
      if (ringColor.trim().isNotEmpty) ringColor.trim(),
      if (ringNumber.trim().isNotEmpty) '#${ringNumber.trim()}',
    ];
    return parts.join(' ');
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'breed': breed,
    'sex': sex.key,
    'size_class': sizeClass.key,
    'ring_color': ringColor,
    'ring_number': ringNumber,
    'egg_color': eggColor.key,
    'coop_id': coopId,
    'hatch_date': hatchDate == null ? null : toIsoDate(hatchDate!),
    'purchase_date': purchaseDate == null ? null : toIsoDate(purchaseDate!),
    'purchase_price': purchasePrice,
    'origin': origin,
    'photo_path': photoPath,
    'status': status.key,
    'quarantine_until':
        quarantineUntil == null ? null : toIsoDate(quarantineUntil!),
    'exit_date': exitDate == null ? null : toIsoDate(exitDate!),
    'exit_reason': exitReason,
    'exit_recipient': exitRecipient,
    'exit_revenue': exitRevenue,
    'notes': notes,
  };

  factory Chicken.fromMap(Map<String, Object?> m) => Chicken(
    id: m['id'] as int?,
    name: (m['name'] as String?) ?? '',
    breed: (m['breed'] as String?) ?? '',
    sex: ChickenSex.fromKey(m['sex'] as String?),
    sizeClass: ChickenSizeClass.fromKey(m['size_class'] as String?),
    ringColor: (m['ring_color'] as String?) ?? '',
    ringNumber: (m['ring_number'] as String?) ?? '',
    eggColor: EggColor.fromKey(m['egg_color'] as String?),
    coopId: m['coop_id'] as int?,
    hatchDate: parseIsoDate(m['hatch_date'] as String?),
    purchaseDate: parseIsoDate(m['purchase_date'] as String?),
    purchasePrice: (m['purchase_price'] as num?)?.toDouble() ?? 0,
    origin: (m['origin'] as String?) ?? '',
    photoPath: m['photo_path'] as String?,
    status: ChickenStatus.fromKey(m['status'] as String?),
    quarantineUntil: parseIsoDate(m['quarantine_until'] as String?),
    exitDate: parseIsoDate(m['exit_date'] as String?),
    exitReason: (m['exit_reason'] as String?) ?? '',
    exitRecipient: (m['exit_recipient'] as String?) ?? '',
    exitRevenue: (m['exit_revenue'] as num?)?.toDouble() ?? 0,
    notes: (m['notes'] as String?) ?? '',
  );

  Chicken copyWith({
    int? id,
    String? name,
    String? breed,
    ChickenSex? sex,
    ChickenSizeClass? sizeClass,
    String? ringColor,
    String? ringNumber,
    EggColor? eggColor,
    int? coopId,
    DateTime? hatchDate,
    DateTime? purchaseDate,
    double? purchasePrice,
    String? origin,
    String? photoPath,
    ChickenStatus? status,
    DateTime? quarantineUntil,
    DateTime? exitDate,
    String? exitReason,
    String? exitRecipient,
    double? exitRevenue,
    String? notes,
  }) => Chicken(
    id: id ?? this.id,
    name: name ?? this.name,
    breed: breed ?? this.breed,
    sex: sex ?? this.sex,
    sizeClass: sizeClass ?? this.sizeClass,
    ringColor: ringColor ?? this.ringColor,
    ringNumber: ringNumber ?? this.ringNumber,
    eggColor: eggColor ?? this.eggColor,
    coopId: coopId ?? this.coopId,
    hatchDate: hatchDate ?? this.hatchDate,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    purchasePrice: purchasePrice ?? this.purchasePrice,
    origin: origin ?? this.origin,
    photoPath: photoPath ?? this.photoPath,
    status: status ?? this.status,
    quarantineUntil: quarantineUntil ?? this.quarantineUntil,
    exitDate: exitDate ?? this.exitDate,
    exitReason: exitReason ?? this.exitReason,
    exitRecipient: exitRecipient ?? this.exitRecipient,
    exitRevenue: exitRevenue ?? this.exitRevenue,
    notes: notes ?? this.notes,
  );
}

class ChickenWeight {
  const ChickenWeight({
    this.id,
    required this.chickenId,
    required this.date,
    required this.weightGrams,
    this.notes = '',
  });

  final int? id;
  final int chickenId;
  final DateTime date;
  final int weightGrams;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'chicken_id': chickenId,
    'date': toIsoDate(date),
    'weight_grams': weightGrams,
    'notes': notes,
  };

  factory ChickenWeight.fromMap(Map<String, Object?> m) => ChickenWeight(
    id: m['id'] as int?,
    chickenId: m['chicken_id'] as int,
    date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
    weightGrams: (m['weight_grams'] as int?) ?? 0,
    notes: (m['notes'] as String?) ?? '',
  );
}

class HealthRecord {
  const HealthRecord({
    this.id,
    this.chickenId,
    this.coopId,
    required this.recordType,
    required this.title,
    this.symptoms = '',
    this.medication = '',
    this.dosage = '',
    this.batchNumber = '',
    this.vetName = '',
    required this.date,
    this.nextDueDate,
    this.eggWithdrawalDays = 0,
    this.meatWithdrawalDays = 0,
    this.eggWithdrawalUntil,
    this.meatWithdrawalUntil,
    this.cost = 0,
    this.photoPath,
    this.notes = '',
  });

  final int? id;
  final int? chickenId;
  final int? coopId;
  final HealthRecordType recordType;
  final String title;
  final String symptoms;
  final String medication;
  final String dosage;
  final String batchNumber;
  final String vetName;
  final DateTime date;
  final DateTime? nextDueDate;
  final int eggWithdrawalDays;
  final int meatWithdrawalDays;
  final DateTime? eggWithdrawalUntil;
  final DateTime? meatWithdrawalUntil;
  final double cost;
  final String? photoPath;
  final String notes;

  bool isEggWithdrawalActive(DateTime referenceDay) {
    if (eggWithdrawalUntil == null) return false;
    return !dateOnly(referenceDay).isAfter(dateOnly(eggWithdrawalUntil!));
  }

  bool isMeatWithdrawalActive(DateTime referenceDay) {
    if (meatWithdrawalUntil == null) return false;
    return !dateOnly(referenceDay).isAfter(dateOnly(meatWithdrawalUntil!));
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'chicken_id': chickenId,
    'coop_id': coopId,
    'record_type': recordType.key,
    'title': title,
    'symptoms': symptoms,
    'medication': medication,
    'dosage': dosage,
    'batch_number': batchNumber,
    'vet_name': vetName,
    'date': toIsoDate(date),
    'next_due_date': nextDueDate == null ? null : toIsoDate(nextDueDate!),
    'egg_withdrawal_days': eggWithdrawalDays,
    'meat_withdrawal_days': meatWithdrawalDays,
    'egg_withdrawal_until':
        eggWithdrawalUntil == null ? null : toIsoDate(eggWithdrawalUntil!),
    'meat_withdrawal_until':
        meatWithdrawalUntil == null ? null : toIsoDate(meatWithdrawalUntil!),
    'cost': cost,
    'photo_path': photoPath,
    'notes': notes,
  };

  factory HealthRecord.fromMap(Map<String, Object?> m) => HealthRecord(
    id: m['id'] as int?,
    chickenId: m['chicken_id'] as int?,
    coopId: m['coop_id'] as int?,
    recordType: HealthRecordType.fromKey(m['record_type'] as String?),
    title: (m['title'] as String?) ?? '',
    symptoms: (m['symptoms'] as String?) ?? '',
    medication: (m['medication'] as String?) ?? '',
    dosage: (m['dosage'] as String?) ?? '',
    batchNumber: (m['batch_number'] as String?) ?? '',
    vetName: (m['vet_name'] as String?) ?? '',
    date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
    nextDueDate: parseIsoDate(m['next_due_date'] as String?),
    eggWithdrawalDays: (m['egg_withdrawal_days'] as int?) ?? 0,
    meatWithdrawalDays: (m['meat_withdrawal_days'] as int?) ?? 0,
    eggWithdrawalUntil: parseIsoDate(m['egg_withdrawal_until'] as String?),
    meatWithdrawalUntil: parseIsoDate(m['meat_withdrawal_until'] as String?),
    cost: (m['cost'] as num?)?.toDouble() ?? 0,
    photoPath: m['photo_path'] as String?,
    notes: (m['notes'] as String?) ?? '',
  );
}

class EggLog {
  const EggLog({
    this.id,
    required this.date,
    this.coopId,
    this.chickenId,
    required this.count,
    this.eggColor = EggColor.brown,
    this.avgWeightGrams,
    this.qualityTag = EggQualityTag.normal,
    this.isWithdrawal = false,
    this.notes = '',
  });

  final int? id;
  final DateTime date;
  final int? coopId;
  final int? chickenId;
  final int count;
  final EggColor eggColor;
  final int? avgWeightGrams;
  final EggQualityTag qualityTag;
  final bool isWithdrawal;
  final String notes;

  String? get sizeClassLabel {
    final g = avgWeightGrams;
    if (g == null) return null;
    if (g < 53) return 'S';
    if (g < 63) return 'M';
    if (g < 73) return 'L';
    return 'XL';
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'date': toIsoDate(date),
    'coop_id': coopId,
    'chicken_id': chickenId,
    'count': count,
    'egg_color': eggColor.key,
    'avg_weight_grams': avgWeightGrams,
    'quality_tag': qualityTag.key,
    'is_withdrawal': isWithdrawal ? 1 : 0,
    'notes': notes,
  };

  factory EggLog.fromMap(Map<String, Object?> m) => EggLog(
    id: m['id'] as int?,
    date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
    coopId: m['coop_id'] as int?,
    chickenId: m['chicken_id'] as int?,
    count: (m['count'] as int?) ?? 1,
    eggColor: EggColor.fromKey(m['egg_color'] as String?),
    avgWeightGrams: m['avg_weight_grams'] as int?,
    qualityTag: EggQualityTag.fromKey(m['quality_tag'] as String?),
    isWithdrawal: (m['is_withdrawal'] as int?) == 1,
    notes: (m['notes'] as String?) ?? '',
  );
}

class EggDisposal {
  const EggDisposal({
    this.id,
    required this.date,
    required this.count,
    required this.usageType,
    this.priceTotal = 0,
    this.customerName = '',
    this.isPaid = true,
    this.notes = '',
  });

  final int? id;
  final DateTime date;
  final int count;
  final EggUsageType usageType;
  final double priceTotal;
  final String customerName;
  final bool isPaid;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'date': toIsoDate(date),
    'count': count,
    'usage_type': usageType.key,
    'price_total': priceTotal,
    'customer_name': customerName,
    'is_paid': isPaid ? 1 : 0,
    'notes': notes,
  };

  factory EggDisposal.fromMap(Map<String, Object?> m) => EggDisposal(
    id: m['id'] as int?,
    date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
    count: (m['count'] as int?) ?? 0,
    usageType: EggUsageType.fromKey(m['usage_type'] as String?),
    priceTotal: (m['price_total'] as num?)?.toDouble() ?? 0,
    customerName: (m['customer_name'] as String?) ?? '',
    isPaid: (m['is_paid'] as int?) != 0,
    notes: (m['notes'] as String?) ?? '',
  );
}

class EggFreshnessBatch {
  const EggFreshnessBatch({
    required this.laidDate,
    required this.remainingCount,
    required this.ageDays,
  });

  final DateTime laidDate;
  final int remainingCount;
  final int ageDays;

  /// <= 18 days: room temperature ok; 19-28 days: refrigerate; > 28 days: expired
  bool get isExpired => ageDays > 28;
  bool get shouldRefrigerate => ageDays > 18 && ageDays <= 28;
}

class InventoryItem {
  const InventoryItem({
    this.id,
    required this.name,
    required this.category,
    this.unit = 'kg',
    this.currentStock = 0,
    this.minStock = 5,
    this.defaultPackageSize = 25,
    this.defaultPrice = 0,
    this.expiryDate,
    this.isDailyFeed = true,
    this.notes = '',
  });

  final int? id;
  final String name;
  final InventoryCategory category;
  final String unit;
  final double currentStock;
  final double minStock;
  final double defaultPackageSize;
  final double defaultPrice;
  final DateTime? expiryDate;
  final bool isDailyFeed;
  final String notes;

  bool get isLowStock => currentStock <= minStock;

  bool get isExpiringSoon {
    if (expiryDate == null) return false;
    final days = dateOnly(expiryDate!).difference(dateOnly(DateTime.now())).inDays;
    return days <= 14;
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'category': category.key,
    'unit': unit,
    'current_stock': currentStock,
    'min_stock': minStock,
    'default_package_size': defaultPackageSize,
    'default_price': defaultPrice,
    'expiry_date': expiryDate == null ? null : toIsoDate(expiryDate!),
    'is_daily_feed': isDailyFeed ? 1 : 0,
    'notes': notes,
  };

  factory InventoryItem.fromMap(Map<String, Object?> m) => InventoryItem(
    id: m['id'] as int?,
    name: (m['name'] as String?) ?? '',
    category: InventoryCategory.fromKey(m['category'] as String?),
    unit: (m['unit'] as String?) ?? 'kg',
    currentStock: (m['current_stock'] as num?)?.toDouble() ?? 0,
    minStock: (m['min_stock'] as num?)?.toDouble() ?? 5,
    defaultPackageSize: (m['default_package_size'] as num?)?.toDouble() ?? 25,
    defaultPrice: (m['default_price'] as num?)?.toDouble() ?? 0,
    expiryDate: parseIsoDate(m['expiry_date'] as String?),
    isDailyFeed: (m['is_daily_feed'] as int?) == 1,
    notes: (m['notes'] as String?) ?? '',
  );

  InventoryItem copyWith({
    int? id,
    String? name,
    InventoryCategory? category,
    String? unit,
    double? currentStock,
    double? minStock,
    double? defaultPackageSize,
    double? defaultPrice,
    DateTime? expiryDate,
    bool? isDailyFeed,
    String? notes,
  }) => InventoryItem(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    unit: unit ?? this.unit,
    currentStock: currentStock ?? this.currentStock,
    minStock: minStock ?? this.minStock,
    defaultPackageSize: defaultPackageSize ?? this.defaultPackageSize,
    defaultPrice: defaultPrice ?? this.defaultPrice,
    expiryDate: expiryDate ?? this.expiryDate,
    isDailyFeed: isDailyFeed ?? this.isDailyFeed,
    notes: notes ?? this.notes,
  );
}

class InventoryTransaction {
  const InventoryTransaction({
    this.id,
    required this.itemId,
    required this.txType,
    required this.quantity,
    this.cost = 0,
    required this.date,
    this.coopId,
    this.expiryDate,
    this.photoPath,
    this.notes = '',
  });

  final int? id;
  final int itemId;
  final String txType; // 'purchase', 'consume', 'adjustment'
  final double quantity;
  final double cost;
  final DateTime date;
  final int? coopId;
  final DateTime? expiryDate;
  final String? photoPath;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'item_id': itemId,
    'tx_type': txType,
    'quantity': quantity,
    'cost': cost,
    'date': toIsoDate(date),
    'coop_id': coopId,
    'expiry_date': expiryDate == null ? null : toIsoDate(expiryDate!),
    'photo_path': photoPath,
    'notes': notes,
  };

  factory InventoryTransaction.fromMap(Map<String, Object?> m) =>
      InventoryTransaction(
        id: m['id'] as int?,
        itemId: m['item_id'] as int,
        txType: (m['tx_type'] as String?) ?? 'purchase',
        quantity: (m['quantity'] as num?)?.toDouble() ?? 0,
        cost: (m['cost'] as num?)?.toDouble() ?? 0,
        date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
        coopId: m['coop_id'] as int?,
        expiryDate: parseIsoDate(m['expiry_date'] as String?),
        photoPath: m['photo_path'] as String?,
        notes: (m['notes'] as String?) ?? '',
      );
}

class MaintenanceTask {
  const MaintenanceTask({
    this.id,
    required this.title,
    this.coopId,
    this.category = MaintenanceCategory.cleaning,
    required this.intervalDays,
    this.summerIntervalDays,
    this.lastDoneDate,
    this.nextDueDate,
    this.reminderEnabled = true,
    this.reminderHour = 9,
    this.notes = '',
    this.isActive = true,
  });

  final int? id;
  final String title;
  final int? coopId;
  final MaintenanceCategory category;
  final int intervalDays;
  final int? summerIntervalDays;
  final DateTime? lastDoneDate;
  final DateTime? nextDueDate;
  final bool reminderEnabled;
  final int reminderHour;
  final String notes;
  final bool isActive;

  int effectiveIntervalDays([DateTime? ref]) {
    final now = ref ?? DateTime.now();
    if (summerIntervalDays != null && isSummerSeason(now)) {
      return summerIntervalDays!;
    }
    return intervalDays;
  }

  int daysUntilDue([DateTime? ref]) {
    final today = dateOnly(ref ?? DateTime.now());
    final due = nextDueDate ?? today;
    return dateOnly(due).difference(today).inDays;
  }

  bool isDueOrOverdue([DateTime? ref]) => daysUntilDue(ref) <= 0;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'coop_id': coopId,
    'category': category.key,
    'interval_days': intervalDays,
    'summer_interval_days': summerIntervalDays,
    'last_done_date': lastDoneDate == null ? null : toIsoDate(lastDoneDate!),
    'next_due_date': nextDueDate == null ? null : toIsoDate(nextDueDate!),
    'reminder_enabled': reminderEnabled ? 1 : 0,
    'reminder_hour': reminderHour,
    'notes': notes,
    'is_active': isActive ? 1 : 0,
  };

  factory MaintenanceTask.fromMap(Map<String, Object?> m) => MaintenanceTask(
    id: m['id'] as int?,
    title: (m['title'] as String?) ?? '',
    coopId: m['coop_id'] as int?,
    category: MaintenanceCategory.fromKey(m['category'] as String?),
    intervalDays: (m['interval_days'] as int?) ?? 7,
    summerIntervalDays: m['summer_interval_days'] as int?,
    lastDoneDate: parseIsoDate(m['last_done_date'] as String?),
    nextDueDate: parseIsoDate(m['next_due_date'] as String?),
    reminderEnabled: (m['reminder_enabled'] as int?) != 0,
    reminderHour: (m['reminder_hour'] as int?) ?? 9,
    notes: (m['notes'] as String?) ?? '',
    isActive: (m['is_active'] as int?) != 0,
  );

  MaintenanceTask copyWith({
    int? id,
    String? title,
    int? coopId,
    MaintenanceCategory? category,
    int? intervalDays,
    int? summerIntervalDays,
    DateTime? lastDoneDate,
    DateTime? nextDueDate,
    bool? reminderEnabled,
    int? reminderHour,
    String? notes,
    bool? isActive,
  }) => MaintenanceTask(
    id: id ?? this.id,
    title: title ?? this.title,
    coopId: coopId ?? this.coopId,
    category: category ?? this.category,
    intervalDays: intervalDays ?? this.intervalDays,
    summerIntervalDays: summerIntervalDays ?? this.summerIntervalDays,
    lastDoneDate: lastDoneDate ?? this.lastDoneDate,
    nextDueDate: nextDueDate ?? this.nextDueDate,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    notes: notes ?? this.notes,
    isActive: isActive ?? this.isActive,
  );
}

class MaintenanceLog {
  const MaintenanceLog({
    this.id,
    required this.taskId,
    required this.doneDate,
    this.notes = '',
  });

  final int? id;
  final int taskId;
  final DateTime doneDate;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'task_id': taskId,
    'done_date': toIsoDate(doneDate),
    'notes': notes,
  };

  factory MaintenanceLog.fromMap(Map<String, Object?> m) => MaintenanceLog(
    id: m['id'] as int?,
    taskId: m['task_id'] as int,
    doneDate: parseIsoDate(m['done_date'] as String?) ?? DateTime.now(),
    notes: (m['notes'] as String?) ?? '',
  );
}

class FinanceEntry {
  const FinanceEntry({
    this.id,
    required this.date,
    required this.isIncome,
    required this.category,
    required this.isRecurring,
    required this.amount,
    required this.title,
    this.photoPath,
    this.linkedRefType,
    this.linkedRefId,
    this.notes = '',
  });

  final int? id;
  final DateTime date;
  final bool isIncome;
  final FinanceCategory category;
  final bool isRecurring;
  final double amount;
  final String title;
  final String? photoPath;
  final String? linkedRefType;
  final int? linkedRefId;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'date': toIsoDate(date),
    'is_income': isIncome ? 1 : 0,
    'category': category.key,
    'is_recurring': isRecurring ? 1 : 0,
    'amount': amount,
    'title': title,
    'photo_path': photoPath,
    'linked_ref_type': linkedRefType,
    'linked_ref_id': linkedRefId,
    'notes': notes,
  };

  factory FinanceEntry.fromMap(Map<String, Object?> m) => FinanceEntry(
    id: m['id'] as int?,
    date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
    isIncome: (m['is_income'] as int?) == 1,
    category: FinanceCategory.fromKey(m['category'] as String?),
    isRecurring: (m['is_recurring'] as int?) != 0,
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    title: (m['title'] as String?) ?? '',
    photoPath: m['photo_path'] as String?,
    linkedRefType: m['linked_ref_type'] as String?,
    linkedRefId: m['linked_ref_id'] as int?,
    notes: (m['notes'] as String?) ?? '',
  );
}

class Incubation {
  const Incubation({
    this.id,
    required this.title,
    this.mode = IncubationMode.broodyHen,
    this.coopId,
    this.broodyChickenId,
    required this.startDate,
    required this.expectedHatchDate,
    required this.eggsSet,
    this.eggsFertileDay7,
    this.eggsViableDay14,
    this.chicksHatched,
    this.status = IncubationStatus.active,
    this.chicksImported = false,
    this.notes = '',
  });

  final int? id;
  final String title;
  final IncubationMode mode;
  final int? coopId;
  final int? broodyChickenId;
  final DateTime startDate;
  final DateTime expectedHatchDate;
  final int eggsSet;
  final int? eggsFertileDay7;
  final int? eggsViableDay14;
  final int? chicksHatched;
  final IncubationStatus status;
  final bool chicksImported;
  final String notes;

  int currentDay([DateTime? ref]) {
    final today = dateOnly(ref ?? DateTime.now());
    return today.difference(dateOnly(startDate)).inDays + 1;
  }

  int daysRemaining([DateTime? ref]) {
    final today = dateOnly(ref ?? DateTime.now());
    return dateOnly(expectedHatchDate).difference(today).inDays;
  }

  DateTime get candle1Date => dateOnly(startDate).add(const Duration(days: 7));
  DateTime get candle2Date => dateOnly(startDate).add(const Duration(days: 14));
  DateTime get lockdownDate =>
      dateOnly(startDate).add(const Duration(days: 18));

  String get currentPhaseHint {
    final day = currentDay();
    if (day < 1) return 'Brut startet bald';
    if (day <= 6) {
      return mode == IncubationMode.incubator
          ? '37,8 °C • 45–50 % LF • Regelmäßig wenden'
          : 'Glucke in Ruhe lassen • Futter & Wasser in Reichweite';
    }
    if (day == 7) return '1. Schieren (Tag 7): Unbefruchtete Eier aussortieren';
    if (day <= 13) return 'Entwicklung läuft • Gleichmäßige Bedingungen halten';
    if (day == 14) return '2. Schieren (Tag 14): Abgestorbene Eier entfernen';
    if (day <= 17) return 'Letzte Wendetage vor der Schlupfphase';
    if (day <= 20) {
      return mode == IncubationMode.incubator
          ? 'Schlupfphase (Tag 18–20): Wenden STOPPEN • 65–75 % LF!'
          : 'Schlupfphase: Glucke nicht mehr stören!';
    }
    if (day == 21) return 'Schlupftag (Tag 21)! Küken 24h abtrocknen lassen';
    return 'Schlupfphase überschritten (Tag $day) – Nachzügler prüfen';
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'mode': mode.key,
    'coop_id': coopId,
    'broody_chicken_id': broodyChickenId,
    'start_date': toIsoDate(startDate),
    'expected_hatch_date': toIsoDate(expectedHatchDate),
    'eggs_set': eggsSet,
    'eggs_fertile_day7': eggsFertileDay7,
    'eggs_viable_day14': eggsViableDay14,
    'chicks_hatched': chicksHatched,
    'status': status.key,
    'chicks_imported': chicksImported ? 1 : 0,
    'notes': notes,
  };

  factory Incubation.fromMap(Map<String, Object?> m) {
    final start = parseIsoDate(m['start_date'] as String?) ?? DateTime.now();
    return Incubation(
      id: m['id'] as int?,
      title: (m['title'] as String?) ?? '',
      mode: IncubationMode.fromKey(m['mode'] as String?),
      coopId: m['coop_id'] as int?,
      broodyChickenId: m['broody_chicken_id'] as int?,
      startDate: start,
      expectedHatchDate: parseIsoDate(m['expected_hatch_date'] as String?) ??
          start.add(const Duration(days: 21)),
      eggsSet: (m['eggs_set'] as int?) ?? 0,
      eggsFertileDay7: m['eggs_fertile_day7'] as int?,
      eggsViableDay14: m['eggs_viable_day14'] as int?,
      chicksHatched: m['chicks_hatched'] as int?,
      status: IncubationStatus.fromKey(m['status'] as String?),
      chicksImported: (m['chicks_imported'] as int?) == 1,
      notes: (m['notes'] as String?) ?? '',
    );
  }

  Incubation copyWith({
    int? id,
    String? title,
    IncubationMode? mode,
    int? coopId,
    int? broodyChickenId,
    DateTime? startDate,
    DateTime? expectedHatchDate,
    int? eggsSet,
    int? eggsFertileDay7,
    int? eggsViableDay14,
    int? chicksHatched,
    IncubationStatus? status,
    bool? chicksImported,
    String? notes,
  }) => Incubation(
    id: id ?? this.id,
    title: title ?? this.title,
    mode: mode ?? this.mode,
    coopId: coopId ?? this.coopId,
    broodyChickenId: broodyChickenId ?? this.broodyChickenId,
    startDate: startDate ?? this.startDate,
    expectedHatchDate: expectedHatchDate ?? this.expectedHatchDate,
    eggsSet: eggsSet ?? this.eggsSet,
    eggsFertileDay7: eggsFertileDay7 ?? this.eggsFertileDay7,
    eggsViableDay14: eggsViableDay14 ?? this.eggsViableDay14,
    chicksHatched: chicksHatched ?? this.chicksHatched,
    status: status ?? this.status,
    chicksImported: chicksImported ?? this.chicksImported,
    notes: notes ?? this.notes,
  );
}

class StockRegisterEntry {
  const StockRegisterEntry({
    this.id,
    required this.date,
    required this.entryType,
    required this.quantity,
    this.species = 'Haushuhn',
    this.breed = '',
    this.partnerNameAddress = '',
    this.reason = '',
    this.chickenId,
    this.notes = '',
  });

  final int? id;
  final DateTime date;
  final StockRegisterEntryType entryType;
  final int quantity;
  final String species;
  final String breed;
  final String partnerNameAddress;
  final String reason;
  final int? chickenId;
  final String notes;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'date': toIsoDate(date),
    'entry_type': entryType.key,
    'quantity': quantity,
    'species': species,
    'breed': breed,
    'partner_name_address': partnerNameAddress,
    'reason': reason,
    'chicken_id': chickenId,
    'notes': notes,
  };

  factory StockRegisterEntry.fromMap(Map<String, Object?> m) =>
      StockRegisterEntry(
        id: m['id'] as int?,
        date: parseIsoDate(m['date'] as String?) ?? DateTime.now(),
        entryType: StockRegisterEntryType.fromKey(m['entry_type'] as String?),
        quantity: (m['quantity'] as int?) ?? 1,
        species: (m['species'] as String?) ?? 'Haushuhn',
        breed: (m['breed'] as String?) ?? '',
        partnerNameAddress: (m['partner_name_address'] as String?) ?? '',
        reason: (m['reason'] as String?) ?? '',
        chickenId: m['chicken_id'] as int?,
        notes: (m['notes'] as String?) ?? '',
      );
}

class FarmSettings {
  const FarmSettings({
    this.ownerName = '',
    this.ownerAddress = '',
    this.betriebsnummer = '',
    this.tskNumber = '',
    this.vetName = '',
    this.vetPhone = '',
    this.vetAddress = '',
    this.emergencyContact = '',
    this.biosecurityLockdown = false,
    this.eggReferenceValue = 0.45,
    this.ndIntervalDays = 84,
    this.themeMode = ThemeMode.system,
    this.lastBackupDate,
    this.vacationNotes = '',
  });

  final String ownerName;
  final String ownerAddress;
  final String betriebsnummer;
  final String tskNumber;
  final String vetName;
  final String vetPhone;
  final String vetAddress;
  final String emergencyContact;
  final bool biosecurityLockdown;
  final double eggReferenceValue;
  final int ndIntervalDays;
  final ThemeMode themeMode;
  final DateTime? lastBackupDate;
  final String vacationNotes;

  FarmSettings copyWith({
    String? ownerName,
    String? ownerAddress,
    String? betriebsnummer,
    String? tskNumber,
    String? vetName,
    String? vetPhone,
    String? vetAddress,
    String? emergencyContact,
    bool? biosecurityLockdown,
    double? eggReferenceValue,
    int? ndIntervalDays,
    ThemeMode? themeMode,
    DateTime? lastBackupDate,
    String? vacationNotes,
  }) => FarmSettings(
    ownerName: ownerName ?? this.ownerName,
    ownerAddress: ownerAddress ?? this.ownerAddress,
    betriebsnummer: betriebsnummer ?? this.betriebsnummer,
    tskNumber: tskNumber ?? this.tskNumber,
    vetName: vetName ?? this.vetName,
    vetPhone: vetPhone ?? this.vetPhone,
    vetAddress: vetAddress ?? this.vetAddress,
    emergencyContact: emergencyContact ?? this.emergencyContact,
    biosecurityLockdown: biosecurityLockdown ?? this.biosecurityLockdown,
    eggReferenceValue: eggReferenceValue ?? this.eggReferenceValue,
    ndIntervalDays: ndIntervalDays ?? this.ndIntervalDays,
    themeMode: themeMode ?? this.themeMode,
    lastBackupDate: lastBackupDate ?? this.lastBackupDate,
    vacationNotes: vacationNotes ?? this.vacationNotes,
  );
}

class SmartAlert {
  const SmartAlert({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.severity,
    required this.icon,
    this.targetTabIndex,
  });

  final String id;
  final String title;
  final String subtitle;
  final AlertSeverity severity;
  final IconData icon;
  final int? targetTabIndex;
}

enum AlertSeverity { critical, warning, info }
