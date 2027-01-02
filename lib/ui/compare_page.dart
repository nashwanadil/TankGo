import 'package:material_ui/material_ui.dart';

import '../countries.dart';
import '../data.dart';
import '../premium.dart';
import '../settings.dart';
import '../strings.dart';
import '../trip.dart';
import 'brand.dart';
import 'fmt.dart';
import 'number_row.dart';
import 'home.dart' show fuelColor, fuelName, fuelOrder;
import 'paywall.dart';

/// Distance one way (km) up to which driving there and back costs less fuel than it saves.
double worthKm({required double saving, required double consumption, required double price}) => saving / (2 * consumption / 100 * price);

/// Country-vs-neighbours list. [all] shows every EU country (Premium page).
class CompareList extends StatefulWidget {
  const CompareList({super.key, required this.entries, required this.home, required this.premium, required this.fuel, this.settings, this.all = false, this.onShowAll});
  final Settings? settings;
  final Map<String, Entry> entries;
  final String home;
  final Premium premium;
  final String fuel;
  final bool all;
  final VoidCallback? onShowAll;
  @override
  State<CompareList> createState() => _CompareListState();
}

class _CompareListState extends State<CompareList> {
  final _l = TextEditingController(text: '50');
  late final _cons = TextEditingController(text: inputText(widget.settings?.consumption(widget.fuel) ?? 6.5, 1, widget.settings?.lang ?? 'en'));

  @override
  void dispose() {
    _l.dispose();
    _cons.dispose();
    super.dispose();
  }

  ShapeBorder _shape(BuildContext c, {Color? accent}) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(rCard),
    side: BorderSide(color: accent ?? Theme.of(c).dividerColor.withValues(alpha: 0.4), width: accent != null ? 2 : 1),
  );

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final fuel = widget.fuel;
    final eu = widget.entries.entries.where((e) => e.value.currency == 'EUR');
    final rows = [
      for (final e in eu)
        if (e.value.prices.containsKey(fuel)) (e.key, e.value.prices[fuel]!),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    if (rows.isEmpty) return const SizedBox();
    final homePrice = rows.where((r) => r.$1 == widget.home).map((r) => r.$2).firstOrNull;
    final liters = double.tryParse(_l.text.replaceAll(',', '.')) ?? 0;
    final cons = double.tryParse(_cons.text.replaceAll(',', '.')) ?? 0;
    final near = neighbours[widget.home] ?? const <String>[];
    final nearSet = {widget.home, ...(near.isEmpty ? rows.take(4).map((r) => r.$1) : near)};
    return ListenableBuilder(
      listenable: widget.premium,
      builder: (context, _) {
        final full = widget.premium.isPremium;
        final showAll = widget.all && full;
        final shown = showAll ? rows : rows.where((r) => nearSet.contains(r.$1)).toList();
        bool locked(String cc) => !full && cc != widget.home && premiumCountries.contains(cc);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NumberRow(icon: Icons.local_gas_station, label: tx(context, 'cmpLiters'), controller: _l, suffix: ' L', color: gold, onChanged: (_) => setState(() {})),
            if (homePrice != null)
              NumberRow(
                icon: Icons.water_drop_outlined,
                label: tx(context, 'tripCons'),
                controller: _cons,
                color: gold,
                onChanged: (_) => setState(() => widget.settings?.setConsumption(double.tryParse(_cons.text.replaceAll(',', '.')) ?? 0)),
              ),
            if (homePrice != null && liters > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '${countryByCode(widget.home)!.flag} \u2068${countryByCode(widget.home)!.name}\u2069: ${fmtTank(liters, homePrice, 'EUR', lang)}',
                  key: const ValueKey('homeTank'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            for (final r in shown)
              Builder(
                builder: (context) {
                  final c = countryByCode(r.$1)!;
                  final isHome = r.$1 == widget.home;
                  if (locked(r.$1)) {
                    return Card(
                      shape: _shape(context),
                      child: ListTile(
                        leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                        title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(tx(context, 'premium')),
                        trailing: const Icon(Icons.lock, color: gold),
                        onTap: () => showPaywall(context, widget.premium),
                      ),
                    );
                  }
                  final diff = homePrice == null ? null : (homePrice - r.$2) * liters;
                  return Card(
                    shape: _shape(context, accent: isHome ? fuelColor(context, fuel) : null),
                    child: ListTile(
                      leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                      title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isHome ? tx(context, 'yourCountry') : (diff == null ? '' : '${tx(context, 'cmpSave')}: ${diff >= 0 ? '+' : ''}${fmtMoney(diff, 'EUR', lang, 2)}'),
                            style: TextStyle(color: isHome || diff == null ? null : (diff >= 0 ? positive : Theme.of(context).colorScheme.error), fontWeight: FontWeight.w600),
                          ),
                          if (!isHome && diff != null && diff > 0 && cons > 0)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tx(context, 'cmpWorth').replaceFirst('{km}', fmtNum(worthKm(saving: diff, consumption: cons, price: homePrice!).floorToDouble(), lang, 0)),
                                maxLines: 1,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(fmtMoney(r.$2, 'EUR', lang), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                          if (liters > 0) Text(fmtTank(liters, r.$2, 'EUR', lang), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (homePrice != null && cons > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                child: Text(tx(context, 'cmpWorthNote'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              ),
            if (!showAll)
              Card(
                shape: _shape(context),
                child: ListTile(
                  leading: Icon(full ? Icons.public : Icons.lock, color: gold),
                  title: Text(tx(context, full ? 'cmpAll' : 'cmpMore')),
                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface),
                  onTap: full ? widget.onShowAll : () => showPaywall(context, widget.premium),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Full comparison of all EU countries (Premium).
class ComparePage extends StatefulWidget {
  const ComparePage({super.key, required this.entries, required this.home, required this.premium, this.fuel = 'e95', this.settings});
  final Settings? settings;
  final Map<String, Entry> entries;
  final String home;
  final Premium premium;
  final String fuel;
  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  late String _fuel = widget.fuel;

  @override
  Widget build(BuildContext context) {
    final eu = widget.entries.values.where((e) => e.currency == 'EUR');
    final fuels = fuelOrder.where((f) => eu.any((e) => e.prices.containsKey(f))).toList();
    if (!fuels.contains(_fuel)) _fuel = fuels.first;
    return Scaffold(
      appBar: AppBar(title: Text(tx(context, 'compare'))),
      body: ListView(
        padding: padNav(context, const EdgeInsets.all(16)),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in fuels)
                ChoiceChip(label: Text(fuelName(context, f)), selected: _fuel == f, onSelected: (_) => setState(() => _fuel = f)),
            ],
          ),
          const SizedBox(height: 12),
          CompareList(entries: widget.entries, home: widget.home, premium: widget.premium, fuel: _fuel, settings: widget.settings, all: true),
        ],
      ),
    );
  }
}
