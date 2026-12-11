import 'dart:math' as math;

/// أسماء الأشهر بالعربية.
const List<String> kMonthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const Map<String, String> kCurrencies = {
  'SAR': 'ر.س',
  'AED': 'د.إ',
  'KWD': 'د.ك',
  'QAR': 'ر.ق',
  'OMR': 'ر.ع',
  'BHD': 'د.ب',
  'USD': r'$',
};

final math.Random _rnd = math.Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}_${_rnd.nextInt(99999)}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String fmtDate(DateTime d) => '${d.day} ${kMonthsAr[d.month - 1]} ${d.year}';

String fmtDateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String fmtMoney(double v) {
  final negative = v < 0;
  final a = v.abs();
  final fixed = (a - a.roundToDouble()).abs() < 0.005
      ? a.toStringAsFixed(0)
      : a.toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  final out = parts.length > 1 ? '$buffer.${parts[1]}' : buffer.toString();
  return negative ? '-$out' : out;
}

const String _arDigits = '٠١٢٣٤٥٦٧٨٩';
const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    final ai = _arDigits.indexOf(ch);
    if (ai >= 0) {
      buffer.write(ai);
      continue;
    }
    final fi = _faDigits.indexOf(ch);
    if (fi >= 0) {
      buffer.write(fi);
      continue;
    }
    buffer.write(ch);
  }
  return buffer.toString();
}

int? parseLooseInt(String? input) {
  if (input == null || input.trim().isEmpty) return null;
  final cleaned = normalizeDigits(input)
      .replaceAll(',', '')
      .replaceAll(RegExp(r'[^0-9\-]'), '');
  if (cleaned.isEmpty || cleaned == '-') return null;
  return int.tryParse(cleaned);
}

double? parseLooseDouble(String? input) {
  if (input == null || input.trim().isEmpty) return null;
  final cleaned = normalizeDigits(input)
      .replaceAll(',', '.')
      .replaceAll(RegExp(r'[^0-9.\-]'), '');
  if (cleaned.isEmpty || cleaned == '-') return null;
  return double.tryParse(cleaned);
}

// ---------------------------------------------------------------------------
// أنواع الصيانة
// ---------------------------------------------------------------------------

enum ServiceKind {
  oil,
  oilFilter,
  airFilter,
  acFilter,
  tires,
  brakes,
  battery,
  sparkPlugs,
  gearOil,
  coolant,
  wipers,
  inspection,
  other,
}

extension ServiceKindInfo on ServiceKind {
  String get label => switch (this) {
    ServiceKind.oil => 'تغيير الزيت',
    ServiceKind.oilFilter => 'فلتر الزيت',
    ServiceKind.airFilter => 'فلتر الهواء',
    ServiceKind.acFilter => 'فلتر المكيف',
    ServiceKind.tires => 'الإطارات',
    ServiceKind.brakes => 'الفرامل',
    ServiceKind.battery => 'البطارية',
    ServiceKind.sparkPlugs => 'شمعات الاحتراق',
    ServiceKind.gearOil => 'زيت القير',
    ServiceKind.coolant => 'سائل التبريد',
    ServiceKind.wipers => 'مساحات الزجاج',
    ServiceKind.inspection => 'فحص شامل',
    ServiceKind.other => 'أخرى',
  };

  /// المسافة الافتراضية للتذكير القادم بالكيلومترات.
  int? get defaultKm => switch (this) {
    ServiceKind.oil => 5000,
    ServiceKind.oilFilter => 5000,
    ServiceKind.airFilter => 15000,
    ServiceKind.acFilter => 15000,
    ServiceKind.tires => 40000,
    ServiceKind.brakes => 30000,
    ServiceKind.battery => null,
    ServiceKind.sparkPlugs => 40000,
    ServiceKind.gearOil => 60000,
    ServiceKind.coolant => 60000,
    ServiceKind.wipers => null,
    ServiceKind.inspection => 20000,
    ServiceKind.other => null,
  };

  /// المدة الافتراضية للتذكير القادم بالأشهر.
  int? get defaultMonths => switch (this) {
    ServiceKind.oil => 6,
    ServiceKind.oilFilter => 6,
    ServiceKind.airFilter => 12,
    ServiceKind.acFilter => 12,
    ServiceKind.tires => 36,
    ServiceKind.brakes => 24,
    ServiceKind.battery => 36,
    ServiceKind.sparkPlugs => 36,
    ServiceKind.gearOil => 48,
    ServiceKind.coolant => 48,
    ServiceKind.wipers => 12,
    ServiceKind.inspection => 12,
    ServiceKind.other => null,
  };
}

class ServiceRecord {
  ServiceRecord({
    required this.id,
    required this.kind,
    required this.date,
    required this.km,
    this.cost = 0,
    this.workshop = '',
    this.note = '',
    this.nextKm,
    this.nextDate,
  });

  String id;
  ServiceKind kind;
  DateTime date;
  int km;
  double cost;
  String workshop;
  String note;
  int? nextKm;
  DateTime? nextDate;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'date': date.toIso8601String(),
    'km': km,
    'cost': cost,
    'workshop': workshop,
    'note': note,
    'nextKm': nextKm,
    'nextDate': nextDate?.toIso8601String(),
  };

  factory ServiceRecord.fromJson(Map<String, dynamic> j) {
    return ServiceRecord(
      id: j['id'] as String? ?? newId(),
      kind: ServiceKind.values.firstWhere(
        (k) => k.name == j['kind'],
        orElse: () => ServiceKind.other,
      ),
      date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
      km: (j['km'] as num?)?.toInt() ?? 0,
      cost: (j['cost'] as num?)?.toDouble() ?? 0,
      workshop: j['workshop'] as String? ?? '',
      note: j['note'] as String? ?? '',
      nextKm: (j['nextKm'] as num?)?.toInt(),
      nextDate: DateTime.tryParse(j['nextDate'] as String? ?? ''),
    );
  }
}

const List<String> kDocumentKinds = [
  'تأمين',
  'استمارة',
  'فحص دوري',
  'رخصة سير',
  'أخرى',
];

class DocumentRecord {
  DocumentRecord({
    required this.id,
    required this.kind,
    required this.expiry,
    this.cost = 0,
    this.note = '',
  });

  String id;
  String kind;
  DateTime expiry;
  double cost;
  String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'expiry': expiry.toIso8601String(),
    'cost': cost,
    'note': note,
  };

  factory DocumentRecord.fromJson(Map<String, dynamic> j) {
    return DocumentRecord(
      id: j['id'] as String? ?? newId(),
      kind: j['kind'] as String? ?? 'أخرى',
      expiry: DateTime.tryParse(j['expiry'] as String? ?? '') ?? DateTime.now(),
      cost: (j['cost'] as num?)?.toDouble() ?? 0,
      note: j['note'] as String? ?? '',
    );
  }
}

class Car {
  Car({
    required this.id,
    required this.name,
    this.plate = '',
    this.year,
    this.km = 0,
    DateTime? createdAt,
    List<ServiceRecord>? services,
    List<DocumentRecord>? documents,
  }) : createdAt = createdAt ?? DateTime.now(),
       services = services ?? <ServiceRecord>[],
       documents = documents ?? <DocumentRecord>[];

  String id;
  String name;
  String plate;
  int? year;
  int km;
  DateTime createdAt;
  List<ServiceRecord> services;
  List<DocumentRecord> documents;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'plate': plate,
    'year': year,
    'km': km,
    'createdAt': createdAt.toIso8601String(),
    'services': services.map((s) => s.toJson()).toList(),
    'documents': documents.map((d) => d.toJson()).toList(),
  };

  factory Car.fromJson(Map<String, dynamic> j) {
    return Car(
      id: j['id'] as String? ?? newId(),
      name: j['name'] as String? ?? 'سيارة',
      plate: j['plate'] as String? ?? '',
      year: (j['year'] as num?)?.toInt(),
      km: (j['km'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
      services: ((j['services'] as List?) ?? [])
          .whereType<Map>()
          .map((m) => ServiceRecord.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      documents: ((j['documents'] as List?) ?? [])
          .whereType<Map>()
          .map((m) => DocumentRecord.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// الاستحقاقات القادمة
// ---------------------------------------------------------------------------

class DueItem {
  DueItem({
    required this.title,
    this.kmLeft,
    this.daysLeft,
    this.progress = 0,
    this.isDocument = false,
    this.serviceId,
    this.documentId,
  });

  final String title;
  final int? kmLeft;
  final int? daysLeft;
  final double progress;
  final bool isDocument;
  final String? serviceId;
  final String? documentId;

  bool get overdue =>
      (kmLeft != null && kmLeft! < 0) || (daysLeft != null && daysLeft! < 0);

  bool get soon =>
      !overdue &&
      ((kmLeft != null && kmLeft! <= 500) ||
          (daysLeft != null && daysLeft! <= 30));

  int get severity => overdue ? 0 : (soon ? 1 : 2);

  String get remainingLabel {
    final parts = <String>[];
    if (daysLeft != null) {
      if (daysLeft == 0) {
        parts.add('اليوم');
      } else if (daysLeft! < 0) {
        parts.add('متأخر ${-daysLeft!} يوم');
      } else {
        parts.add('باقي $daysLeft يوم');
      }
    }
    if (kmLeft != null) {
      if (kmLeft == 0) {
        parts.add('الآن');
      } else if (kmLeft! < 0) {
        parts.add('تجاوزت ${fmtMoney(-kmLeft!.toDouble())} كم');
      } else {
        parts.add('باقي ${fmtMoney(kmLeft!.toDouble())} كم');
      }
    }
    return parts.isEmpty ? '—' : parts.join(' · ');
  }
}

List<DueItem> computeDues(Car car, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final items = <DueItem>[];

  // أحدث سجل لكل نوع صيانة
  final latest = <ServiceKind, ServiceRecord>{};
  for (final s in car.services) {
    final current = latest[s.kind];
    if (current == null ||
        s.date.isAfter(current.date) ||
        (s.date.isAtSameMomentAs(current.date) && s.km > current.km)) {
      latest[s.kind] = s;
    }
  }

  for (final s in latest.values) {
    if (s.nextKm == null && s.nextDate == null) continue;
    final kmLeft = s.nextKm == null ? null : s.nextKm! - car.km;
    final daysLeft = s.nextDate == null
        ? null
        : dateOnly(s.nextDate!).difference(today).inDays;

    double progress = 0;
    if (s.nextKm != null && s.nextKm! > s.km) {
      progress = (car.km - s.km) / (s.nextKm! - s.km);
    }
    if (s.nextDate != null) {
      final total = s.nextDate!.difference(s.date).inHours;
      if (total > 0) {
        final used =
            today.difference(s.date).inHours / total; // قد يكون سالباً
        if (used > progress) progress = used;
      }
    }

    items.add(
      DueItem(
        title: s.kind.label,
        kmLeft: kmLeft,
        daysLeft: daysLeft,
        progress: progress.clamp(0.0, 1.0).toDouble(),
        serviceId: s.id,
      ),
    );
  }

  for (final d in car.documents) {
    final daysLeft = dateOnly(d.expiry).difference(today).inDays;
    final progress = ((365 - daysLeft) / 365).clamp(0.0, 1.0).toDouble();
    items.add(
      DueItem(
        title: d.kind,
        daysLeft: daysLeft,
        progress: progress,
        isDocument: true,
        documentId: d.id,
      ),
    );
  }

  double urgency(DueItem d) {
    final days = d.daysLeft == null ? 1e9 : d.daysLeft!.toDouble() / 30.0;
    final km = d.kmLeft == null ? 1e9 : d.kmLeft!.toDouble() / 1000.0;
    return days < km ? days : km;
  }

  items.sort((a, b) {
    if (a.severity != b.severity) return a.severity.compareTo(b.severity);
    return urgency(a).compareTo(urgency(b));
  });
  return items;
}

class CarStats {
  CarStats({
    required this.total,
    required this.thisYear,
    required this.perKm,
    required this.byKind,
    required this.months,
  });

  final double total;
  final double thisYear;
  final double? perKm;
  final Map<String, double> byKind;
  final double months;
}

CarStats computeStats(Car car, {DateTime? now}) {
  final today = now ?? DateTime.now();
  var total = 0.0;
  var thisYear = 0.0;
  final byKind = <String, double>{};
  var minKm = car.km;
  DateTime? firstDate;
  var hasRecord = false;

  for (final s in car.services) {
    total += s.cost;
    if (s.date.year == today.year) thisYear += s.cost;
    byKind[s.kind.label] = (byKind[s.kind.label] ?? 0) + s.cost;
    if (!hasRecord || s.km < minKm) minKm = s.km;
    if (firstDate == null || s.date.isBefore(firstDate!)) firstDate = s.date;
    hasRecord = true;
  }
  for (final d in car.documents) {
    total += d.cost;
    if (d.expiry.year == today.year) thisYear += d.cost;
    byKind[d.kind] = (byKind[d.kind] ?? 0) + d.cost;
    if (!hasRecord) {
      firstDate = d.expiry;
      hasRecord = true;
    }
  }

  final distance = car.km - minKm;
  final months = firstDate == null
      ? 0.0
      : (today.difference(firstDate).inDays / 30.0).clamp(0.0, 1000.0);

  return CarStats(
    total: total,
    thisYear: thisYear,
    perKm: distance > 0 ? total / distance : null,
    byKind: byKind,
    months: months.toDouble(),
  );
}
