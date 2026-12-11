import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'forms.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.load();
  runApp(const SayaratiApp());
}

class SayaratiApp extends StatelessWidget {
  const SayaratiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'سيارتي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const RootShell(),
        );
      },
    );
  }
}

enum _Page { home, car, carForm, serviceForm, documentForm, settings }

class _Entry {
  const _Entry(
    this.page, {
    this.carId,
    this.serviceId,
    this.documentId,
  });

  final _Page page;
  final String? carId;
  final String? serviceId;
  final String? documentId;
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  final AppStore store = AppStore.instance;
  final List<_Entry> _stack = <_Entry>[const _Entry(_Page.home)];

  void _push(_Entry entry) => setState(() => _stack.add(entry));

  void _pop() {
    if (_stack.length > 1) setState(() => _stack.removeLast());
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<bool> _confirm(
    String title,
    String message,
    String action, {
    bool danger = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(backgroundColor: kRed)
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final entry = _stack.last;
    final Widget page = switch (entry.page) {
      _Page.home => _home(),
      _Page.settings => _settings(),
      _Page.car => _carPage(entry.carId),
      _Page.carForm => _carForm(entry.carId),
      _Page.serviceForm => _serviceForm(entry.carId, entry.serviceId),
      _Page.documentForm => _documentForm(entry.carId, entry.documentId),
    };
    return PopScope(
      canPop: _stack.length == 1,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _stack.length > 1) _pop();
      },
      child: page,
    );
  }

  // -------------------------------------------------------------------------
  // الرئيسية
  // -------------------------------------------------------------------------

  Widget _home() {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.directions_car_filled, size: 24),
            SizedBox(width: 8),
            Text(
              'سيارتي',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _push(const _Entry(_Page.settings)),
          ),
        ],
      ),
      body: store.cars.isEmpty ? _emptyHome() : _carsList(),
      floatingActionButton: store.cars.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _push(const _Entry(_Page.carForm)),
              icon: const Icon(Icons.add),
              label: const Text('أضف سيارة'),
            ),
    );
  }

  Widget _emptyHome() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: kSeed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_car_filled,
                size: 48,
                color: kSeed,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'ابدأ بمتابعة سيارتك',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'سجّل الصيانة، واعرف متى يحين موعد الزيت أو الفحص أو التأمين\nقبل أن يفوتك الموعد.',
              style: mutedStyle(context, size: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _push(const _Entry(_Page.carForm)),
              icon: const Icon(Icons.add),
              label: const Text('أضف سيارتك الأولى'),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 15,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  'بياناتك على جهازك فقط',
                  style: mutedStyle(context, size: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _carsList() {
    final cars = store.cars;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      itemCount: cars.length,
      itemBuilder: (context, index) => _carCard(cars[index]),
    );
  }

  Widget _carCard(Car car) {
    final dues = computeDues(car);
    final stats = computeStats(car);
    final first = dues.isEmpty ? null : dues.first;
    final color = first == null
        ? kGreen
        : (first.overdue ? kRed : (first.soon ? kAmber : kGreen));
    final symbol = store.currencySymbol;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _push(_Entry(_Page.car, carId: car.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Icon(
                      Icons.directions_car_filled,
                      color: color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          car.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (car.plate.isNotEmpty) car.plate,
                            if (car.year != null) '${car.year}',
                          ].join(' · '),
                          style: mutedStyle(context, size: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.speed,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${fmtMoney(car.km.toDouble())} كم',
                    style: mutedStyle(context, size: 12),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.payments_outlined,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${fmtMoney(stats.thisYear)} $symbol هذه السنة',
                    style: mutedStyle(context, size: 12),
                  ),
                ],
              ),
              if (dues.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...dues.take(2).map((d) => _dueChip(d)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dueChip(DueItem d) {
    final color = d.overdue ? kRed : (d.soon ? kAmber : kGreen);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              d.isDocument ? Icons.description_outlined : Icons.build_outlined,
              size: 15,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                d.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              d.remainingLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // صفحة السيارة
  // -------------------------------------------------------------------------

  Widget _carPage(String? carId) {
    final car = store.carById(carId);
    if (car == null) return _home();
    final dues = computeDues(car);
    final services = [...car.services]
      ..sort((a, b) => b.date.compareTo(a.date));
    final documents = [...car.documents]
      ..sort((a, b) => a.expiry.compareTo(b.expiry));
    final stats = computeStats(car);
    final symbol = store.currencySymbol;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _pop),
        title: Text(
          car.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تعديل',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _push(_Entry(_Page.carForm, carId: car.id)),
          ),
          IconButton(
            tooltip: 'حذف',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteCar(car),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _kmHeader(car),
          const SizedBox(height: 18),
          _sectionTitle('التنبيهات القادمة'),
          const SizedBox(height: 8),
          if (dues.isEmpty)
            _hintCard(
              'لا توجد تنبيهات بعد. عند إضافة صيانة، أدخل «الموعد القادم» بالكيلومترات أو بالتاريخ وسيظهر هنا.',
            )
          else
            ...dues.map(_dueCard),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      _push(_Entry(_Page.serviceForm, carId: car.id)),
                  icon: const Icon(Icons.build_outlined, size: 18),
                  label: const Text('أضف صيانة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _push(_Entry(_Page.documentForm, carId: car.id)),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text('أضف وثيقة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('سجل الصيانة', trailing: '${services.length}'),
          const SizedBox(height: 8),
          if (services.isEmpty)
            _hintCard('لم تُسجّل أي صيانة بعد.')
          else
            ...services.map((s) => _serviceTile(car, s, symbol)),
          const SizedBox(height: 20),
          _sectionTitle('الوثائق', trailing: '${documents.length}'),
          const SizedBox(height: 8),
          if (documents.isEmpty)
            _hintCard('أضف التأمين والاستمارة والفحص الدوري لتتابع انتهاءها.')
          else
            ...documents.map((d) => _documentTile(car, d, symbol)),
          const SizedBox(height: 20),
          _sectionTitle('التكاليف'),
          const SizedBox(height: 8),
          _costsCard(stats, symbol),
        ],
      ),
    );
  }

  Widget _kmHeader(Car car) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('عداد السيارة', style: mutedStyle(context, size: 12)),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        fmtMoney(car.km.toDouble()),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'كم',
                        style: mutedStyle(context, size: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (car.plate.isNotEmpty) car.plate,
                      if (car.year != null) 'موديل ${car.year}',
                    ].join(' · '),
                    style: mutedStyle(context, size: 12),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _updateKm(car),
              icon: const Icon(Icons.speed, size: 18),
              label: const Text('تحديث'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dueCard(DueItem d) {
    final color = d.overdue ? kRed : (d.soon ? kAmber : kGreen);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                d.isDocument
                    ? Icons.description_outlined
                    : Icons.build_outlined,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                d.remainingLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: d.progress,
              minHeight: 6,
              color: color,
              backgroundColor: color.withValues(alpha: 0.18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serviceTile(Car car, ServiceRecord s, String symbol) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _push(
          _Entry(_Page.serviceForm, carId: car.id, serviceId: s.id),
        ),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: kSeed.withValues(alpha: 0.10),
          child: Icon(
            _iconForService(s.kind),
            size: 20,
            color: kSeed,
          ),
        ),
        title: Text(
          s.kind.label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            fmtDate(s.date),
            '${fmtMoney(s.km.toDouble())} كم',
            if (s.workshop.isNotEmpty) s.workshop,
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.cost <= 0 ? '—' : '${fmtMoney(s.cost)} $symbol',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            IconButton(
              tooltip: 'حذف',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 19),
              onPressed: () => _deleteService(car, s),
            ),
          ],
        ),
      ),
    );
  }

  Widget _documentTile(Car car, DocumentRecord d, String symbol) {
    final days = dateOnly(d.expiry).difference(dateOnly(DateTime.now())).inDays;
    final color = days < 0 ? kRed : (days <= 30 ? kAmber : kGreen);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _push(
          _Entry(_Page.documentForm, carId: car.id, documentId: d.id),
        ),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.description_outlined, size: 20, color: color),
        ),
        title: Text(
          d.kind,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'تنتهي ${fmtDate(d.expiry)} · '
          '${days < 0 ? 'متأخرة ${-days} يوم' : (days == 0 ? 'تنتهي اليوم' : 'باقي $days يوم')}',
          style: TextStyle(fontSize: 11.5, color: color),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (d.cost > 0)
              Text(
                '${fmtMoney(d.cost)} $symbol',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            IconButton(
              tooltip: 'حذف',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 19),
              onPressed: () => _deleteDocument(car, d),
            ),
          ],
        ),
      ),
    );
  }

  Widget _costsCard(CarStats stats, String symbol) {
    final entries = stats.byKind.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = entries.isEmpty ? 1.0 : entries.first.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _statBox(
                    'إجمالي التكاليف',
                    '${fmtMoney(stats.total)} $symbol',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statBox(
                    'هذه السنة',
                    '${fmtMoney(stats.thisYear)} $symbol',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statBox(
                    'تكلفة الكيلومتر',
                    stats.perKm == null
                        ? '—'
                        : '${stats.perKm!.toStringAsFixed(2)} $symbol',
                  ),
                ),
              ],
            ),
            if (entries.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 10),
              ...entries.take(5).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          Text(
                            '${fmtMoney(entry.value)} $symbol',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: maxValue <= 0 ? 0 : entry.value / maxValue,
                          minHeight: 6,
                          backgroundColor: kSeed.withValues(alpha: 0.10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: mutedStyle(context, size: 11)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            maxLines: 1,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, {String? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: kSeed.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              trailing,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: kSeed,
              ),
            ),
          ),
      ],
    );
  }

  Widget _hintCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: mutedStyle(context, size: 12.5)),
    );
  }

  // -------------------------------------------------------------------------
  // عمليات
  // -------------------------------------------------------------------------

  Future<void> _updateKm(Car car) async {
    final controller = TextEditingController(text: car.km.toString());
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحديث العداد'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          decoration: const InputDecoration(
            labelText: 'الكيلومترات الحالية',
            suffixText: 'كم',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    final value = parseLooseInt(result);
    if (value != null && value >= 0) {
      car.km = value;
      store.upsertCar(car);
      _snack('تم تحديث العداد إلى ${fmtMoney(value.toDouble())} كم');
    }
  }

  Future<void> _deleteCar(Car car) async {
    final yes = await _confirm(
      'حذف السيارة',
      'سيتم حذف «${car.name}» وكل سجلات الصيانة والوثائق نهائياً.',
      'حذف',
    );
    if (!yes || !mounted) return;
    store.deleteCar(car.id);
    _pop();
    _snack('تم حذف السيارة');
  }

  Future<void> _deleteService(Car car, ServiceRecord record) async {
    final yes = await _confirm(
      'حذف السجل',
      'سيتم حذف سجل «${record.kind.label}» نهائياً.',
      'حذف',
    );
    if (!yes || !mounted) return;
    store.deleteService(car.id, record.id);
  }

  Future<void> _deleteDocument(Car car, DocumentRecord record) async {
    final yes = await _confirm(
      'حذف الوثيقة',
      'سيتم حذف «${record.kind}» نهائياً.',
      'حذف',
    );
    if (!yes || !mounted) return;
    store.deleteDocument(car.id, record.id);
  }

  // -------------------------------------------------------------------------
  // النماذج
  // -------------------------------------------------------------------------

  ServiceRecord? _findService(Car car, String? id) {
    if (id == null) return null;
    for (final s in car.services) {
      if (s.id == id) return s;
    }
    return null;
  }

  DocumentRecord? _findDocument(Car car, String? id) {
    if (id == null) return null;
    for (final d in car.documents) {
      if (d.id == id) return d;
    }
    return null;
  }

  Widget _carForm(String? carId) {
    final existing = store.carById(carId);
    return CarFormPage(
      existing: existing,
      onCancel: _pop,
      onSave: (car) {
        store.upsertCar(car);
        _pop();
        _snack(existing == null ? 'تمت إضافة السيارة' : 'تم حفظ التعديلات');
      },
    );
  }

  Widget _serviceForm(String? carId, String? serviceId) {
    final car = store.carById(carId);
    if (car == null) return _home();
    final existing = _findService(car, serviceId);
    return ServiceFormPage(
      car: car,
      existing: existing,
      onCancel: _pop,
      onSave: (record) {
        if (existing == null) {
          store.addService(car.id, record);
        } else {
          store.updateService(car.id, record);
        }
        _pop();
        _snack('تم حفظ الصيانة');
      },
    );
  }

  Widget _documentForm(String? carId, String? documentId) {
    final car = store.carById(carId);
    if (car == null) return _home();
    final existing = _findDocument(car, documentId);
    return DocumentFormPage(
      existing: existing,
      onCancel: _pop,
      onSave: (record) {
        if (existing == null) {
          store.addDocument(car.id, record);
        } else {
          store.updateDocument(car.id, record);
        }
        _pop();
        _snack('تم حفظ الوثيقة');
      },
    );
  }

  // -------------------------------------------------------------------------
  // الإعدادات
  // -------------------------------------------------------------------------

  Widget _settings() {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _pop),
        title: const Text('الإعدادات'),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('الوضع الداكن'),
            value: store.darkMode,
            onChanged: store.setDarkMode,
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('العملة'),
            trailing: DropdownButton<String>(
              value: store.currency,
              underline: const SizedBox.shrink(),
              items: kCurrencies.entries
                  .map(
                    (e) => DropdownMenuItem<String>(
                      value: e.key,
                      child: Text(e.value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) store.setCurrency(value);
              },
            ),
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.copy_all_outlined),
            title: const Text('نسخ نسخة احتياطية'),
            subtitle: const Text('انسخ كل بياناتك كنص واحفظه في مكان آمن'),
            onTap: _exportData,
          ),
          ListTile(
            leading: const Icon(Icons.paste_outlined),
            title: const Text('استعادة من نسخة'),
            subtitle: const Text('الصق النص المنسوخ لاستعادة البيانات'),
            onTap: _importData,
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: kRed),
            title: const Text(
              'حذف كل البيانات',
              style: TextStyle(color: kRed),
            ),
            onTap: _clearAll,
          ),
          const Divider(height: 24),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'سيارتي — الإصدار 1.0.0',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'كل بياناتك محفوظة على جهازك فقط: لا حساب، ولا إنترنت، ولا إرسال لأي جهة. حذف التطبيق يحذف البيانات، لذلك احفظ نسخة احتياطية من حين لآخر.',
                  style: mutedStyle(context, size: 12.5),
                ),
                const SizedBox(height: 10),
                Text(
                  'التطبيق أداة تنظيم وتذكير، وليس بديلاً عن دليل الصيانة الرسمي للشركة المصنّعة أو عن فحص فني مختص.',
                  style: mutedStyle(context, size: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData() async {
    final data = store.exportJson();
    await Clipboard.setData(ClipboardData(text: data));
    if (!mounted) return;
    _snack('تم نسخ النسخة الاحتياطية (${store.cars.length} سيارة)');
  }

  Future<void> _importData() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clip?.text;
    if (text == null || text.trim().isEmpty) {
      _snack('الحافظة فارغة — انسخ النسخة الاحتياطية أولاً');
      return;
    }
    if (!mounted) return;
    final yes = await _confirm(
      'استعادة نسخة',
      'سيتم استبدال البيانات الحالية بالنسخة الموجودة في الحافظة.',
      'استعادة',
      danger: false,
    );
    if (!yes || !mounted) return;
    final ok = await store.importJson(text);
    if (!mounted) return;
    _snack(ok ? 'تمت استعادة البيانات' : 'النص غير صالح');
  }

  Future<void> _clearAll() async {
    final yes = await _confirm(
      'حذف كل البيانات',
      'سيتم حذف كل السيارات والسجلات نهائياً. لا يمكن التراجع.',
      'حذف الكل',
    );
    if (!yes || !mounted) return;
    store.clearAll();
    _snack('تم حذف كل البيانات');
  }
}

IconData _iconForService(ServiceKind kind) {
  return switch (kind) {
    ServiceKind.oil => Icons.oil_barrel_outlined,
    ServiceKind.oilFilter => Icons.filter_alt_outlined,
    ServiceKind.airFilter => Icons.air,
    ServiceKind.acFilter => Icons.ac_unit,
    ServiceKind.tires => Icons.trip_origin,
    ServiceKind.brakes => Icons.disc_full,
    ServiceKind.battery => Icons.battery_charging_full,
    ServiceKind.sparkPlugs => Icons.flash_on,
    ServiceKind.gearOil => Icons.settings,
    ServiceKind.coolant => Icons.water_drop_outlined,
    ServiceKind.wipers => Icons.cleaning_services_outlined,
    ServiceKind.inspection => Icons.fact_check_outlined,
    ServiceKind.other => Icons.build_outlined,
  };
}
