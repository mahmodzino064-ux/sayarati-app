import 'package:flutter/material.dart';

import 'models.dart';
import 'store.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// إضافة / تعديل سيارة
// ---------------------------------------------------------------------------

class CarFormPage extends StatefulWidget {
  const CarFormPage({
    super.key,
    this.existing,
    required this.onSave,
    required this.onCancel,
  });

  final Car? existing;
  final ValueChanged<Car> onSave;
  final VoidCallback onCancel;

  @override
  State<CarFormPage> createState() => _CarFormPageState();
}

class _CarFormPageState extends State<CarFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _plate;
  late final TextEditingController _year;
  late final TextEditingController _km;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _plate = TextEditingController(text: e?.plate ?? '');
    _year = TextEditingController(text: e?.year?.toString() ?? '');
    _km = TextEditingController(text: e == null ? '' : e.km.toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    _year.dispose();
    _km.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.existing;
    widget.onSave(
      Car(
        id: existing?.id ?? newId(),
        name: _name.text.trim(),
        plate: _plate.text.trim(),
        year: parseLooseInt(_year.text),
        km: parseLooseInt(_km.text) ?? 0,
        createdAt: existing?.createdAt,
        services: existing?.services,
        documents: existing?.documents,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: widget.onCancel),
        title: Text(editing ? 'تعديل السيارة' : 'سيارة جديدة'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'اسم السيارة',
                hintText: 'مثال: تويوتا كامري',
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'اكتب اسماً للسيارة';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _plate,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'رقم اللوحة (اختياري)',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _year,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'سنة الصنع',
                      hintText: '2019',
                    ),
                    validator: (value) {
                      final year = parseLooseInt(value);
                      if (value != null &&
                          value.trim().isNotEmpty &&
                          (year == null || year < 1950 || year > 2100)) {
                        return 'سنة غير صحيحة';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _km,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: false,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'العداد (كم)',
                      hintText: '45000',
                    ),
                    validator: (value) {
                      if (value != null && value.trim().isNotEmpty) {
                        final km = parseLooseInt(value);
                        if (km == null || km < 0) return 'رقم غير صحيح';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submit,
              child: Text(editing ? 'حفظ التعديلات' : 'إضافة السيارة'),
            ),
            const SizedBox(height: 12),
            Text(
              'العداد يُستخدم لمعرفة متى يحين موعد الصيانة القادم بالكيلومترات.',
              style: mutedStyle(context, size: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// إضافة / تعديل صيانة
// ---------------------------------------------------------------------------

class ServiceFormPage extends StatefulWidget {
  const ServiceFormPage({
    super.key,
    required this.car,
    this.existing,
    required this.onSave,
    required this.onCancel,
  });

  final Car car;
  final ServiceRecord? existing;
  final ValueChanged<ServiceRecord> onSave;
  final VoidCallback onCancel;

  @override
  State<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends State<ServiceFormPage> {
  late ServiceKind _kind;
  late DateTime _date;
  DateTime? _nextDate;
  late final TextEditingController _km;
  late final TextEditingController _cost;
  late final TextEditingController _workshop;
  late final TextEditingController _note;
  late final TextEditingController _nextKm;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _kind = e?.kind ?? ServiceKind.oil;
    _date = dateOnly(e?.date ?? DateTime.now());
    _nextDate = e?.nextDate;
    _km = TextEditingController(text: (e?.km ?? widget.car.km).toString());
    _cost = TextEditingController(
      text: e == null || e.cost <= 0 ? '' : _plainNumber(e.cost),
    );
    _workshop = TextEditingController(text: e?.workshop ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _nextKm = TextEditingController(text: e?.nextKm?.toString() ?? '');
    if (e == null) _applySuggestion();
  }

  @override
  void dispose() {
    _km.dispose();
    _cost.dispose();
    _workshop.dispose();
    _note.dispose();
    _nextKm.dispose();
    super.dispose();
  }

  String _plainNumber(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  void _applySuggestion() {
    final baseKm = parseLooseInt(_km.text) ?? widget.car.km;
    final kmStep = _kind.defaultKm;
    final months = _kind.defaultMonths;
    _nextKm.text = kmStep == null ? '' : '${baseKm + kmStep}';
    _nextDate = months == null
        ? null
        : DateTime(_date.year, _date.month + months, _date.day);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
      helpText: 'تاريخ الصيانة',
    );
    if (picked != null && mounted) {
      setState(() => _date = dateOnly(picked));
    }
  }

  Future<void> _pickNextDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDate ??
          DateTime(_date.year, _date.month + 6, _date.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'تاريخ التذكير القادم',
    );
    if (picked != null && mounted) {
      setState(() => _nextDate = dateOnly(picked));
    }
  }

  void _submit() {
    final km = parseLooseInt(_km.text);
    if (km == null || km < 0) {
      _showError('أدخل العداد الحالي بالكيلومترات');
      return;
    }
    final nextKm = parseLooseInt(_nextKm.text);
    if (nextKm != null && nextKm <= km) {
      _showError('موعد التذكير القادم يجب أن يكون أكبر من العداد الحالي');
      return;
    }
    widget.onSave(
      ServiceRecord(
        id: widget.existing?.id ?? newId(),
        kind: _kind,
        date: _date,
        km: km,
        cost: parseLooseDouble(_cost.text) ?? 0,
        workshop: _workshop.text.trim(),
        note: _note.text.trim(),
        nextKm: nextKm,
        nextDate: _nextDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final suggestedKm = _kind.defaultKm;
    final suggestedMonths = _kind.defaultMonths;
    final hint = [
      if (suggestedKm != null) '${fmtMoney(suggestedKm.toDouble())} كم',
      if (suggestedMonths != null) '$suggestedMonths أشهر',
    ].join(' أو ');

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: widget.onCancel),
        title: Text(editing ? 'تعديل الصيانة' : 'إضافة صيانة'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          DropdownButtonFormField<ServiceKind>(
            initialValue: _kind,
            decoration: const InputDecoration(
              labelText: 'نوع الصيانة',
              prefixIcon: Icon(Icons.build_outlined),
            ),
            items: ServiceKind.values
                .map(
                  (k) => DropdownMenuItem<ServiceKind>(
                    value: k,
                    child: Text(k.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _kind = value;
                _applySuggestion();
              });
            },
          ),
          const SizedBox(height: 12),
          _dateTile(
            label: 'تاريخ الصيانة',
            value: fmtDate(_date),
            icon: Icons.event_outlined,
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _km,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'العداد (كم)',
                    suffixText: 'كم',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'التكلفة',
                    suffixText: AppStore.instance.currencySymbol,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _workshop,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'الورشة / المركز (اختياري)',
              prefixIcon: Icon(Icons.store_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ملاحظات (اختياري)',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'التذكير القادم',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(_applySuggestion),
                      child: const Text('اقتراح'),
                    ),
                  ],
                ),
                Text(
                  hint.isEmpty
                      ? 'أدخل موعد التذكير يدوياً'
                      : 'المعتاد لهذا النوع: $hint',
                  style: mutedStyle(context, size: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nextKm,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: false,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'عند كم',
                          suffixText: 'كم',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: _pickNextDate,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'أو تاريخ',
                            suffixIcon: IconButton(
                              tooltip: 'مسح',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: _nextDate == null
                                  ? null
                                  : () => setState(() => _nextDate = null),
                            ),
                          ),
                          child: Text(
                            _nextDate == null ? 'بدون تاريخ' : fmtDate(_nextDate!),
                            style: TextStyle(
                              fontSize: 14,
                              color: _nextDate == null
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submit,
            child: Text(editing ? 'حفظ التعديلات' : 'حفظ الصيانة'),
          ),
        ],
      ),
    );
  }

  Widget _dateTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.expand_more),
        ),
        child: Text(value),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// إضافة / تعديل وثيقة
// ---------------------------------------------------------------------------

class DocumentFormPage extends StatefulWidget {
  const DocumentFormPage({
    super.key,
    this.existing,
    required this.onSave,
    required this.onCancel,
  });

  final DocumentRecord? existing;
  final ValueChanged<DocumentRecord> onSave;
  final VoidCallback onCancel;

  @override
  State<DocumentFormPage> createState() => _DocumentFormPageState();
}

class _DocumentFormPageState extends State<DocumentFormPage> {
  late String _kind;
  late DateTime _expiry;
  late final TextEditingController _cost;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _kind = e?.kind ?? kDocumentKinds.first;
    _expiry = dateOnly(e?.expiry ?? DateTime.now().add(const Duration(days: 365)));
    _cost = TextEditingController(
      text: e == null || e.cost <= 0
          ? ''
          : (e.cost == e.cost.roundToDouble()
                ? e.cost.toStringAsFixed(0)
                : e.cost.toStringAsFixed(2)),
    );
    _note = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _cost.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'تاريخ الانتهاء',
    );
    if (picked != null && mounted) {
      setState(() => _expiry = dateOnly(picked));
    }
  }

  void _submit() {
    widget.onSave(
      DocumentRecord(
        id: widget.existing?.id ?? newId(),
        kind: _kind,
        expiry: _expiry,
        cost: parseLooseDouble(_cost.text) ?? 0,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: widget.onCancel),
        title: Text(editing ? 'تعديل الوثيقة' : 'وثيقة جديدة'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _kind,
            decoration: const InputDecoration(
              labelText: 'نوع الوثيقة',
              prefixIcon: Icon(Icons.description_outlined),
            ),
            items: kDocumentKinds
                .map(
                  (k) => DropdownMenuItem<String>(value: k, child: Text(k)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _kind = value);
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickExpiry,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'تاريخ الانتهاء',
                prefixIcon: Icon(Icons.event_busy_outlined),
                suffixIcon: Icon(Icons.expand_more),
              ),
              child: Text(fmtDate(_expiry)),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _cost,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'التكلفة (اختياري)',
              prefixIcon: const Icon(Icons.payments_outlined),
              suffixText: AppStore.instance.currencySymbol,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ملاحظات (اختياري)',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submit,
            child: Text(editing ? 'حفظ التعديلات' : 'حفظ الوثيقة'),
          ),
          const SizedBox(height: 12),
          Text(
            'التطبيق يذكّرك بالتاريخ فقط، ولا يجدد الوثيقة عنك.',
            style: mutedStyle(context, size: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
