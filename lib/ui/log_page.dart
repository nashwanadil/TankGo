import 'package:material_ui/material_ui.dart';

import '../countries.dart';
import '../data.dart';
import '../fill_log.dart';
import '../settings.dart';
import '../stations.dart';
import '../strings.dart';
import 'brand.dart';
import 'country_sheet.dart';
import 'fmt.dart';
import 'home.dart' show fuelColor, fuelName, fuelOrder;
import 'number_row.dart';
import 'stations_page.dart';

/// Fuel log: fill-ups with the measured consumption and a comparison with the official average.
class LogPage extends StatefulWidget {
  const LogPage({super.key, required this.api, required this.settings});
  final Api api;
  final Settings settings;
  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  FillLog get _log => widget.settings.log;

  @override
  void initState() {
    super.initState();
    _log.resolveRefs(widget.api);
  }

  Future<void> _edit([Fill? f]) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => FillPage(api: widget.api, settings: widget.settings, fill: f)));
    if (mounted) _log.resolveRefs(widget.api);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx(context, 'log'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('logAdd'),
        backgroundColor: gold,
        foregroundColor: darkBrown,
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(tx(context, 'logAdd')),
      ),
      body: ListenableBuilder(
        listenable: _log,
        builder: (context, _) {
          final fills = _log.fills;
          if (fills.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 80),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_gas_station, size: 56, color: gold),
                    const SizedBox(height: 16),
                    Text(tx(context, 'logEmpty'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            );
          }
          final seg = segmentsOf(fills);
          return ListView(
            padding: padNav(context, const EdgeInsets.fromLTRB(16, 8, 16, 88)),
            children: [
              _stats(context, fills, seg),
              const SizedBox(height: 8),
              for (final f in fills) _row(context, f, seg[f.id]),
            ],
          );
        },
      ),
    );
  }

  /// Totals in the currency of the newest fill-up; other currencies are never mixed in.
  Widget _stats(BuildContext c, List<Fill> all, Map<String, Segment> seg) {
    final lang = Localizations.localeOf(c).languageCode;
    final cur = all.first.currency;
    final fills = all.where((f) => f.currency == cur).toList();
    final segs = [for (final f in fills) ?seg[f.id]];
    final km = segs.fold(0.0, (a, s) => a + s.km);
    final avg = _log.average();
    final year = DateTime.now().year;
    final inYear = fills.where((f) => f.date.year == year).toList();
    final scored = inYear.where((f) => f.ref != null).toList();
    final saved = scored.fold(0.0, (a, f) => a + (f.ref! - f.price) * f.litres);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rCard),
        side: const BorderSide(color: gold, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            _stat(c, tx(c, 'logAvg'), avg == null ? '–' : '\u2066${fmtNum(avg, lang, 1)} L/100 km\u2069', hint: avg == null ? tx(c, 'logNeedTwo') : null),
            if (km > 0) _stat(c, tx(c, 'logCost'), fmtMoney(segs.fold(0.0, (a, s) => a + s.cost) / km * 100, cur, lang, 2)),
            _stat(c, tx(c, 'logYear').replaceFirst('{y}', '$year'), fmtMoney(inYear.fold(0.0, (a, f) => a + f.total), cur, lang, 2)),
            if (scored.isNotEmpty)
              _stat(
                c,
                tx(c, saved >= 0 ? 'logSaved' : 'logOver').replaceFirst('{y}', '$year'),
                fmtMoney(saved.abs(), cur, lang, 2),
                color: saved >= 0 ? positive : Theme.of(c).colorScheme.error,
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext c, String label, String value, {String? hint, Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (hint != null) Text(hint, style: Theme.of(c).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: color)),
      ],
    ),
  );

  Widget _row(BuildContext c, Fill f, Segment? s) {
    final lang = Localizations.localeOf(c).languageCode;
    final detail = [
      fmtDate(f.date, lang),
      if (f.odo != null) '\u2066${fmtNum(f.odo!, lang, 0)} km\u2069',
    ].join(' · ');
    return Card(
      key: ValueKey('fill_${f.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _edit(f),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.local_gas_station, color: fuelColor(c, f.fuel)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${countryByCode(f.cc)?.flag ?? ''} ${f.place.isEmpty ? countryByCode(f.cc)?.name ?? f.cc : f.place}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(detail, style: Theme.of(c).textTheme.bodySmall),
                    if (s != null) Text('\u2066${fmtNum(s.per100, lang, 1)} L/100 km\u2069', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    if (f.ref != null) _score(c, f, lang),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(fmtMoney(f.total, f.currency, lang, 2), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  Text('\u2066${fmtNum(f.litres, lang, 2)} L\u2069', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text('\u2066${moneyRaw(f.price, f.currency, lang)} /L\u2069', style: Theme.of(c).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "6 ct/L below average": how the price compares with the official average of that country and week.
  Widget _score(BuildContext c, Fill f, String lang) {
    final ct = ((f.ref! - f.price) * 100).round();
    final key = ct == 0 ? 'logEven' : (ct > 0 ? 'logGood' : 'logBad');
    return Text(
      tx(c, key).replaceFirst('{d}', '${ct.abs()}'),
      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: ct == 0 ? null : (ct > 0 ? positive : Theme.of(c).colorScheme.error)),
    );
  }
}

/// Form for a new or an existing fill-up.
class FillPage extends StatefulWidget {
  const FillPage({super.key, required this.api, required this.settings, this.fill});
  final Api api;
  final Settings settings;
  final Fill? fill;
  @override
  State<FillPage> createState() => _FillPageState();
}

/// Countries of the price data that do not pay in euros.
const _otherCurrency = {'CZ', 'DK', 'HU', 'PL', 'RO', 'SE'};

class _FillPageState extends State<FillPage> {
  late final Fill? _old = widget.fill;
  late DateTime _date = _old?.date ?? DateUtils.dateOnly(DateTime.now());
  late String _cc = _old?.cc ?? widget.settings.country ?? 'DE';
  late String _fuel = _old?.fuel ?? widget.settings.fuel;
  late bool _full = _old?.full ?? true;
  late bool _missed = _old?.missed ?? false;
  late final _odo = TextEditingController(text: _old?.odo?.toStringAsFixed(0) ?? '');
  // From the settings, not the context: a controller may be created as late as in dispose().
  String get _lang => widget.settings.lang ?? 'en';
  late final _litres = TextEditingController(text: _old == null ? '' : inputText(_old.litres, 2, _lang));
  late final _price = TextEditingController(text: _old == null ? '' : inputText(_old.price, 3, _lang));
  late final _total = TextEditingController(text: _old == null ? '' : inputText(_old.total, 2, _lang));
  late final _place = TextEditingController(text: _old?.place ?? '');

  /// Of price and total the one typed last counts; the other is calculated.
  bool _totalTyped = false;
  Set<String> _stationCountries = const {};

  @override
  void initState() {
    super.initState();
    widget.api.stationIndex(maxAge: const Duration(days: 7)).then((v) {
      if (mounted && v != null) setState(() => _stationCountries = v);
    });
  }

  @override
  void dispose() {
    for (final c in [_odo, _litres, _price, _total, _place]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _n(TextEditingController c) {
    final v = double.tryParse(c.text.trim().replaceAll(',', '.'));
    return v == null || v <= 0 || !v.isFinite ? null : v;
  }

  void _calc() {
    final l = _n(_litres);
    if (l != null && _totalTyped) {
      final t = _n(_total);
      _price.text = t == null ? '' : inputText(t / l, 3, _lang);
    } else if (l != null) {
      final p = _n(_price);
      _total.text = p == null ? '' : inputText(p * l, 2, _lang);
    }
    setState(() {});
  }

  Future<void> _pickStation() async {
    final h = await Navigator.push(context, MaterialPageRoute<Hit>(builder: (_) => StationsPage(api: widget.api, settings: widget.settings, fuel: _fuel, pick: true)));
    if (h == null || !mounted) return;
    final s = h.station;
    _place.text = {s.name, s.city}.where((e) => e.isNotEmpty).join(', ');
    final cc = countriesAt(s.lat, s.lon);
    setState(() {
      if (cc.isNotEmpty && !cc.contains(_cc)) _cc = cc.first;
    });
    // Today's price of the station is a good start; the driver can still change it.
    if (_price.text.isEmpty && _total.text.isEmpty && DateUtils.isSameDay(_date, DateTime.now())) {
      _price.text = inputText(h.price, 3, _lang);
      _calc();
    }
  }

  Future<void> _save() async {
    final l = _n(_litres)!, p = _n(_price)!, t = _n(_total)!;
    final o = _old;
    // The stored official average stays valid only for the same country, week and fuel.
    final same = o != null && o.cc == _cc && o.fuel == _fuel && o.date == _date;
    await widget.settings.log.put(
      Fill(
        id: o?.id ?? '${DateTime.now().microsecondsSinceEpoch}', date: _date, cc: _cc, fuel: _fuel, litres: l, price: p, total: t, //
        odo: _n(_odo), full: _full, missed: _missed, place: _place.text.trim(), ref: same ? o.ref : null,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(tx(d, 'logDelQ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(tx(d, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(tx(d, 'delete'))),
        ],
      ),
    );
    if (yes != true) return;
    await widget.settings.log.remove(_old!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lang = _lang;
    final country = countryByCode(_cc);
    final odo = _n(_odo);
    final odoOk = odo == null || odoFits(widget.settings.log.fills, id: _old?.id, date: _date, fuel: _fuel, odo: odo);
    final ok = odoOk && _n(_litres) != null && _n(_price) != null && _n(_total) != null;
    final cur = _cc == 'US' ? ' \$' : ' €';
    return Scaffold(
      appBar: AppBar(
        title: Text(tx(context, _old == null ? 'logAdd' : 'logEdit')),
        actions: [if (_old != null) IconButton(key: const ValueKey('logDelete'), tooltip: tx(context, 'delete'), icon: const Icon(Icons.delete_outline), onPressed: _delete)],
      ),
      body: ListView(
        padding: padNav(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('fillDate'),
                  icon: const Icon(Icons.event, size: 18),
                  label: Text(fmtDate(_date, lang), maxLines: 1, overflow: TextOverflow.ellipsis),
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2010), lastDate: DateUtils.dateOnly(DateTime.now()));
                    if (d != null && mounted) setState(() => _date = DateUtils.dateOnly(d));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('fillCountry'),
                  onPressed: () async {
                    final v = await pickCountry(context);
                    if (v != null && mounted) setState(() => _cc = v);
                  },
                  child: Text('${country?.flag ?? ''} ${country?.name ?? _cc}', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final f in fuelOrder) ChoiceChip(key: ValueKey('fillFuel_$f'), label: Text(fuelName(context, f)), selected: _fuel == f, onSelected: (_) => setState(() => _fuel = f)),
            ],
          ),
          const SizedBox(height: 8),
          NumberRow(key: const ValueKey('fillOdo'), icon: Icons.speed, label: tx(context, 'logOdo'), controller: _odo, suffix: ' km', onChanged: (_) => setState(() {})),
          if (!odoOk)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Text(tx(context, 'logOdoBad'), key: const ValueKey('odoBad'), style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
            ),
          NumberRow(key: const ValueKey('fillLitres'), icon: Icons.water_drop_outlined, label: tx(context, 'logLitres'), controller: _litres, suffix: ' L', onChanged: (_) => _calc()),
          NumberRow(
            key: const ValueKey('fillPrice'),
            icon: Icons.sell_outlined,
            label: tx(context, 'logPrice'),
            controller: _price,
            suffix: cur,
            onChanged: (_) {
              _totalTyped = false;
              _calc();
            },
          ),
          NumberRow(
            key: const ValueKey('fillTotal'),
            icon: Icons.receipt_long_outlined,
            label: tx(context, 'logTotal'),
            controller: _total,
            suffix: cur,
            onChanged: (_) {
              _totalTyped = true;
              _calc();
            },
          ),
          if (_otherCurrency.contains(_cc))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Text(tx(context, 'logEuro'), style: Theme.of(context).textTheme.bodySmall),
            ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('fillPlace'),
            controller: _place,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.place_outlined),
              labelText: tx(context, 'logPlace'),
              counterText: '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(rElement)),
            ),
          ),
          if (_stationCountries.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(key: const ValueKey('fillPick'), onPressed: _pickStation, icon: const Icon(Icons.search, size: 18), label: Text(tx(context, 'logPick'))),
            ),
          const SizedBox(height: 4),
          Card(
            child: Column(
              children: [
                SwitchListTile(key: const ValueKey('fillFull'), title: Text(tx(context, 'logFull')), subtitle: Text(tx(context, 'logFullSub')), value: _full, onChanged: (v) => setState(() => _full = v)),
                SwitchListTile(key: const ValueKey('fillMissed'), title: Text(tx(context, 'logMissed')), value: _missed, onChanged: (v) => setState(() => _missed = v)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('fillSave'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: ok ? _save : null,
            child: Text(tx(context, 'save'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
