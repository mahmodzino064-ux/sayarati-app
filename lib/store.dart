import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// مخزن واحد لكل بيانات التطبيق — محلي بالكامل على الجهاز.
class AppStore extends ChangeNotifier {
  AppStore._();

  static final AppStore instance = AppStore._();

  static const String _dataKey = 'sayarati_v1';
  static const String _currencyKey = 'sayarati_currency';
  static const String _darkKey = 'sayarati_dark';

  final List<Car> cars = <Car>[];
  String currency = 'SAR';
  bool darkMode = false;
  bool loaded = false;

  SharedPreferences? _prefs;

  String get currencySymbol => kCurrencies[currency] ?? currency;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs?.getString(_dataKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final list = decoded['cars'];
          if (list is List) {
            cars
              ..clear()
              ..addAll(
                list.whereType<Map>().map(
                  (m) => Car.fromJson(Map<String, dynamic>.from(m)),
                ),
              );
          }
        }
      }
      currency = _prefs?.getString(_currencyKey) ?? 'SAR';
      darkMode = _prefs?.getBool(_darkKey) ?? false;
    } catch (_) {
      // بيانات تالفة؟ نتجاهلها ونبدأ من جديد بدل إسقاط التطبيق.
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final payload = jsonEncode({
        'version': 1,
        'cars': cars.map((c) => c.toJson()).toList(),
      });
      await _prefs?.setString(_dataKey, payload);
    } catch (_) {
      // تجاهل أخطاء الحفظ — البيانات تبقى في الذاكرة.
    }
  }

  void _changed() {
    _persist();
    notifyListeners();
  }

  Car? carById(String? id) {
    if (id == null) return null;
    for (final c in cars) {
      if (c.id == id) return c;
    }
    return null;
  }

  void upsertCar(Car car) {
    final index = cars.indexWhere((c) => c.id == car.id);
    if (index >= 0) {
      cars[index] = car;
    } else {
      cars.add(car);
    }
    _changed();
  }

  void deleteCar(String id) {
    cars.removeWhere((c) => c.id == id);
    _changed();
  }

  void addService(String carId, ServiceRecord record) {
    carById(carId)?.services.add(record);
    _changed();
  }

  void updateService(String carId, ServiceRecord record) {
    final car = carById(carId);
    if (car == null) return;
    final index = car.services.indexWhere((s) => s.id == record.id);
    if (index >= 0) {
      car.services[index] = record;
    } else {
      car.services.add(record);
    }
    _changed();
  }

  void deleteService(String carId, String serviceId) {
    carById(carId)?.services.removeWhere((s) => s.id == serviceId);
    _changed();
  }

  void addDocument(String carId, DocumentRecord record) {
    carById(carId)?.documents.add(record);
    _changed();
  }

  void updateDocument(String carId, DocumentRecord record) {
    final car = carById(carId);
    if (car == null) return;
    final index = car.documents.indexWhere((d) => d.id == record.id);
    if (index >= 0) {
      car.documents[index] = record;
    } else {
      car.documents.add(record);
    }
    _changed();
  }

  void deleteDocument(String carId, String documentId) {
    carById(carId)?.documents.removeWhere((d) => d.id == documentId);
    _changed();
  }

  void setCurrency(String value) {
    currency = value;
    _prefs?.setString(_currencyKey, value);
    notifyListeners();
  }

  void setDarkMode(bool value) {
    darkMode = value;
    _prefs?.setBool(_darkKey, value);
    notifyListeners();
  }

  String exportJson() => jsonEncode({
    'app': 'sayarati',
    'version': 1,
    'exportedAt': DateTime.now().toIso8601String(),
    'cars': cars.map((c) => c.toJson()).toList(),
  });

  Future<bool> importJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return false;
      final list = decoded['cars'];
      if (list is! List) return false;
      final imported = list
          .whereType<Map>()
          .map((m) => Car.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      cars
        ..clear()
        ..addAll(imported);
      _changed();
      return true;
    } catch (_) {
      return false;
    }
  }

  void clearAll() {
    cars.clear();
    _changed();
  }
}
