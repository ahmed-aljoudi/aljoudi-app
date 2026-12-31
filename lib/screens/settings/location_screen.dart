import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/city.dart';
import '../../services/location_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// اختيار المكان: موقع الجهاز، أو بحث عن أي مدينة بالعالم، أو مدن العراق
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});
  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<City> _results = const [];
  bool _loading = false;
  bool _netError = false;
  bool _locating = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQuery(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _run(q));
  }

  Future<void> _run(String q) async {
    if (q.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    setState(() {
      _loading = true;
      _netError = false;
    });
    try {
      final r = await LocationService.search(q, context.lang);
      if (mounted) setState(() => _results = r);
    } catch (_) {
      if (mounted) setState(() => _netError = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pick(City c) async {
    final s = AppScope.read(context);
    await s.setCustomPlace(c);
    // اختار مكان بيده: التحديث التلقائي ينطفي حتى ما يغيّر اختياره
    if (!_byDevice) await s.setAutoLocation(false);
    if (!mounted) return;
    showSnack(
      context,
      context.tr('place_set', {'name': c.localName(context.lang)}),
    );
    Navigator.pop(context);
  }

  /// المكان جاي من موقع الجهاز (مو اختيار يدوي)
  bool _byDevice = false;

  /// يشغّل أو يطفي التحديث التلقائي. التشغيل يحتاج موقع الجهاز مرة.
  Future<void> _toggleAuto(bool on) async {
    final s = AppScope.read(context);
    if (!on) {
      await s.setAutoLocation(false);
      return;
    }
    final before = s.city;
    await _useDevice(stay: true);
    if (!mounted) return;
    // نشغّله بس إذا الموقع اشتغل فعلاً
    final ok = s.city != before || await LocationService.hasPermission();
    if (ok) await s.setAutoLocation(true);
  }

  Future<void> _useDevice({bool stay = false}) async {
    // نشرح السبب قبل ما الجهاز يطلب الإذن
    final s = AppScope.read(context);
    if (!s.locationExplained) {
      final go = await confirmAction(
        context,
        title: context.tr('location_why_title'),
        message: context.tr('location_why_body'),
        confirmLabel: context.tr('continue_label'),
        cancelLabel: context.tr('cancel'),
        danger: false,
      );
      if (!go || !mounted) return;
      await s.setLocationExplained();
    }
    setState(() => _locating = true);
    final r = await LocationService.fromDevice(
      nameAr: Strings.get('ar', 'my_location'),
      nameEn: Strings.get('en', 'my_location'),
    );
    if (!mounted) return;
    setState(() => _locating = false);
    if (r.place != null) {
      final p = r.place!;
      // قريب من مدينة عراقية معروفة: ناخذها باسمها
      final known = LocationService.nearestKnownCity(p.lat, p.lng);
      final place = known != null ? kCities[known] : p;
      _byDevice = true;
      if (stay) {
        await s.applyAutoPlace(place);
        if (mounted) {
          showSnack(
            context,
            context.tr('place_set', {'name': s.city.localName(context.lang)}),
          );
        }
      } else if (known != null) {
        await s.setCity(known);
        if (mounted) Navigator.pop(context);
      } else {
        await _pick(place);
      }
      _byDevice = false;
      return;
    }
    final key = switch (r.error!) {
      LocateError.serviceOff => 'locate_off',
      LocateError.denied => 'locate_denied',
      LocateError.failed => 'locate_failed',
    };
    final open = await confirmAction(
      context,
      title: context.tr('my_location'),
      message: context.tr(key),
      confirmLabel: context.tr('open_settings'),
      cancelLabel: context.tr('cancel'),
      danger: false,
    );
    if (open && r.error != LocateError.failed) {
      await LocationService.openSettings(r.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final searching = _search.text.trim().length >= 2;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('location_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Card(
            color: AppColors.primarySoft,
            child: ListTile(
              leading: Icon(Icons.place, color: AppColors.primary),
              title: Text(context.tr('current_place')),
              subtitle: Text(
                s.city.localName(context.lang),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          SwitchListTile(
            key: const Key('auto_location'),
            secondary: Icon(Icons.travel_explore, color: AppColors.primary),
            title: Text(context.tr('auto_loc_title')),
            subtitle: Text(context.tr('auto_loc_sub')),
            value: s.autoLocation,
            onChanged: _locating ? null : _toggleAuto,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: FilledButton.icon(
              onPressed: _locating ? null : () => _useDevice(),
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(context.tr('use_my_location')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              context.tr('location_privacy'),
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
            child: TextField(
              controller: _search,
              onChanged: (v) {
                setState(() {});
                _onQuery(v);
              },
              decoration: InputDecoration(
                hintText: context.tr('search_city_world'),
                // أصغر تلفون (320): التلميح الطويل ينزل لسطر ثاني بدل ما ينقص
                hintMaxLines: 2,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (searching) ...[
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_netError)
              NetErrorView(onRetry: () => _run(_search.text))
            else if (_results.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Center(child: Text(context.tr('no_results'))),
              )
            else
              for (final c in _results)
                ListTile(
                  leading: const Icon(Icons.location_city),
                  title: Text(c.localName(context.lang)),
                  subtitle: Text(c.timeZone, textDirection: TextDirection.ltr),
                  onTap: () => _pick(c),
                ),
            const SourceNote(textKey: 'source_geocoding'),
          ] else ...[
            SectionTitle(context.tr('iraq_cities'), icon: Icons.location_city),
            for (var i = 0; i < kCities.length; i++)
              ListTile(
                title: Text(kCities[i].localName(context.lang)),
                trailing: s.customPlace == null && s.cityIndex == i
                    ? Icon(Icons.check_circle, color: AppColors.accent)
                    : null,
                onTap: () async {
                  await s.setCity(i);
                  await s.setAutoLocation(false);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ],
      ),
    );
  }
}
