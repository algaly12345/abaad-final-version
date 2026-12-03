// lib/features/estate_request/view/widgets/market_requests_filter_sheet.dart
//
// فلتر طلبات العملاء: نوع العقار، المنطقة ← المدينة ← الحي، تاريخ الطلب، الترتيب.
// الاستخدام: final f = await showMarketRequestsFilter(context, current);

import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/estate/data/models/district_model.dart';
import 'package:abaad_flutter/features/estate_request/controller/market_requests_controller.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:abaad_flutter/features/zones/controller/zone_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _danger = Color(0xFFE5484D);

TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

Future<MarketRequestFilter?> showMarketRequestsFilter(BuildContext context, MarketRequestFilter current) {
  return showModalBottomSheet<MarketRequestFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _Opt {
  final String id;
  final String label;
  const _Opt(this.id, this.label);
}

enum _DatePreset { any, today, week, month, custom }

class _FilterSheet extends StatefulWidget {
  final MarketRequestFilter initial;
  const _FilterSheet({required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  _Opt? _category;
  _Opt? _region;
  _Opt? _city;
  _Opt? _district;
  DateTime? _from;
  DateTime? _to;
  _DatePreset _preset = _DatePreset.any;
  bool _oldestFirst = false;
  String? _purpose;
  String? _usage;
  final TextEditingController _priceMin = TextEditingController();
  final TextEditingController _priceMax = TextEditingController();
  final TextEditingController _areaMin = TextEditingController();
  final TextEditingController _areaMax = TextEditingController();

  static String _fmtNum(double? v) => v == null ? '' : formatRequestNumber(v);
  static double? _numOf(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '').trim());

  @override
  void dispose() {
    for (final c in [_priceMin, _priceMax, _areaMin, _areaMax]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _loadingCities = false;
  bool _loadingDistricts = false;

  bool get _ar => Get.locale?.languageCode == 'ar';
  bool get _dark => Get.isDarkMode;
  Color get _surface => _dark ? const Color(0xFF1E1E2C) : Colors.white;
  Color get _field => _dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF7F9FC);
  Color get _textMain => _dark ? Colors.white : const Color(0xFF1B2433);
  Color get _textSub => _dark ? Colors.white60 : const Color(0xFF6B7280);
  Color get _border => _dark ? Colors.white12 : const Color(0xFFE3E8EF);

  @override
  void initState() {
    super.initState();
    final f = widget.initial;
    if (f.categoryId != null) _category = _Opt('${f.categoryId}', f.categoryLabel);
    if (f.regionId != null) _region = _Opt('${f.regionId}', f.regionLabel);
    if (f.cityId != null) _city = _Opt('${f.cityId}', f.cityLabel);
    if (f.districtId != null) _district = _Opt(f.districtId!, f.districtLabel);
    _from = f.from;
    _to = f.to;
    _preset = _guessPreset();
    _oldestFirst = f.oldestFirst;
    _purpose = f.purpose;
    _usage = f.usageType;
    _priceMin.text = _fmtNum(f.priceMin);
    _priceMax.text = _fmtNum(f.priceMax);
    _areaMin.text = _fmtNum(f.areaMin);
    _areaMax.text = _fmtNum(f.areaMax);
    for (final c in [_priceMin, _priceMax, _areaMin, _areaMax]) {
      c.addListener(() => setState(() {}));
    }

    final zone = Get.find<ZoneController>();
    if (zone.categoryList == null) zone.getCategoryList();
    final cat = Get.find<CategoryController>();
    if (cat.subCategoryList == null || cat.subCategoryList!.isEmpty) {
      cat.getSubCategoryList('0', 1, loadProducts: false);
    }
    // تحميل مدن/أحياء الاختيار الحالي حتى تعمل القوائم مباشرة
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_region != null) {
        setState(() => _loadingCities = true);
        await zone.getSubCategoryList(int.parse(_region!.id));
        if (mounted) setState(() => _loadingCities = false);
      }
      if (_city != null && mounted) {
        setState(() => _loadingDistricts = true);
        await zone.getSubSubCategoryList(int.parse(_city!.id));
        if (mounted) setState(() => _loadingDistricts = false);
      }
    });
  }

  _DatePreset _guessPreset() {
    if (_from == null && _to == null) return _DatePreset.any;
    if (_to != null) return _DatePreset.custom;
    final days = DateUtils.dateOnly(DateTime.now()).difference(DateUtils.dateOnly(_from!)).inDays;
    if (days == 0) return _DatePreset.today;
    if (days == 7) return _DatePreset.week;
    if (days == 30) return _DatePreset.month;
    return _DatePreset.custom;
  }

  int get _count => [
    _purpose != null,
    _usage != null,
    _priceMin.text.isNotEmpty || _priceMax.text.isNotEmpty,
    _areaMin.text.isNotEmpty || _areaMax.text.isNotEmpty,
    _category != null,
    _region != null,
    _city != null,
    _district != null,
    _from != null || _to != null,
  ].where((e) => e).length;

  void _reset() {
    setState(() {
      _category = null;
      _region = null;
      _city = null;
      _district = null;
      _from = null;
      _to = null;
      _preset = _DatePreset.any;
      _oldestFirst = false;
      _purpose = null;
      _usage = null;
      for (final c in [_priceMin, _priceMax, _areaMin, _areaMax]) {
        c.clear();
      }
    });
  }

  void _apply() {
    Navigator.of(context).pop(MarketRequestFilter(
      q: widget.initial.q,
      categoryId: _category == null ? null : int.tryParse(_category!.id),
      categoryLabel: _category?.label ?? '',
      regionId: _region == null ? null : int.tryParse(_region!.id),
      regionLabel: _region?.label ?? '',
      cityId: _city == null ? null : int.tryParse(_city!.id),
      cityLabel: _city?.label ?? '',
      districtId: _district?.id,
      districtLabel: _district?.label ?? '',
      from: _from,
      to: _to,
      oldestFirst: _oldestFirst,
      purpose: _purpose,
      usageType: _usage,
      priceMin: _numOf(_priceMin),
      priceMax: _numOf(_priceMax),
      areaMin: _numOf(_areaMin),
      areaMax: _numOf(_areaMax),
    ));
  }

  // ---------------------------------------------------------------------
  // الاختيارات
  // ---------------------------------------------------------------------

  Future<void> _pickRegion(ZoneController c) async {
    final picked = await _picker('request_estate_region'.tr, [
      for (final z in (c.categoryList ?? const []))
        _Opt('${z.regionId}', _ar ? '${z.nameAr}' : '${z.nameEn}'),
    ], _region);
    if (picked == null || picked.id == _region?.id) return;
    setState(() {
      _region = picked;
      _city = null;
      _district = null;
      _loadingCities = true;
    });
    await c.getSubCategoryList(int.parse(picked.id));
    if (mounted) setState(() => _loadingCities = false);
  }

  Future<void> _pickCity(ZoneController c) async {
    if (_region == null) return;
    final picked = await _picker('request_estate_city'.tr, [
      for (final city in (c.subCategoryList ?? const []))
        _Opt('${city.cityId}', _ar ? '${city.nameAr}' : '${city.nameEn}'),
    ], _city);
    if (picked == null || picked.id == _city?.id) return;
    setState(() {
      _city = picked;
      _district = null;
      _loadingDistricts = true;
    });
    await c.getSubSubCategoryList(int.parse(picked.id));
    if (mounted) setState(() => _loadingDistricts = false);
  }

  Future<void> _pickDistrict(ZoneController c) async {
    if (_city == null) return;
    final picked = await _picker('market_filter_district'.tr, [
      for (final DistrictModel d in (c.subSubCategoryList ?? const <DistrictModel>[]))
        _Opt('${d.districtId}', _ar ? d.nameAr : d.nameEn),
    ], _district);
    if (picked != null) setState(() => _district = picked);
  }

  Future<void> _setPreset(_DatePreset p) async {
    final today = DateUtils.dateOnly(DateTime.now());
    switch (p) {
      case _DatePreset.any:
        setState(() {
          _preset = p;
          _from = null;
          _to = null;
        });
      case _DatePreset.today:
        setState(() {
          _preset = p;
          _from = today;
          _to = null;
        });
      case _DatePreset.week:
        setState(() {
          _preset = p;
          _from = today.subtract(const Duration(days: 7));
          _to = null;
        });
      case _DatePreset.month:
        setState(() {
          _preset = p;
          _from = today.subtract(const Duration(days: 30));
          _to = null;
        });
      case _DatePreset.custom:
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2024),
          lastDate: today,
          initialDateRange: _from != null ? DateTimeRange(start: _from!, end: _to ?? today) : null,
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _brand),
            ),
            child: child!,
          ),
        );
        if (range == null) return;
        setState(() {
          _preset = p;
          _from = range.start;
          _to = range.end;
        });
    }
  }

  String _fmt(DateTime d) => '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Container(
      height: h * 0.9,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: GetBuilder<ZoneController>(builder: (zone) {
        return GetBuilder<CategoryController>(builder: (catController) {
          final categories = <(_Opt, IconData)>[
            for (final cat in (catController.subCategoryList ?? const []))
              if ((cat.id ?? 0) != 0)
                (
                _Opt('${cat.id}', (_ar ? cat.nameAr : cat.name) ?? ''),
                estateCategoryIcon('${cat.nameAr} ${cat.name}'),
                ),
          ];
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(4)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded, color: _brand),
                    const SizedBox(width: 8),
                    Text('market_filter_title'.tr, style: _ts(18, weight: FontWeight.w700, color: _textMain, height: 1.3)),
                    if (_count > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _brand, borderRadius: BorderRadius.circular(20)),
                        child: Text('$_count', style: _ts(12, weight: FontWeight.w700, color: Colors.white, height: 1.3)),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: _textSub),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: _border),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _title('request_purpose_label'.tr, Icons.swap_horiz_rounded),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choice('market_filter_all'.tr, null, _purpose == null, () => setState(() => _purpose = null)),
                        _choice('request_purpose_sale'.tr, Icons.sell_rounded, _purpose == 'sale',
                                () => setState(() => _purpose = 'sale')),
                        _choice('request_purpose_rent'.tr, Icons.vpn_key_rounded, _purpose == 'rent',
                                () => setState(() => _purpose = 'rent')),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _title('request_usage_label'.tr, Icons.apartment_rounded),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choice('market_filter_all'.tr, null, _usage == null, () => setState(() => _usage = null)),
                        _choice('request_usage_residential'.tr, Icons.family_restroom_rounded, _usage == 'residential',
                                () => setState(() => _usage = 'residential')),
                        _choice('request_usage_commercial'.tr, Icons.storefront_rounded, _usage == 'commercial',
                                () => setState(() => _usage = 'commercial')),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _title('request_estate_type_section'.tr, Icons.category_rounded),
                    categories.isEmpty
                        ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _brand)),
                    )
                        : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choice('market_filter_all'.tr, Icons.apps_rounded, _category == null,
                                () => setState(() => _category = null)),
                        for (final (o, icon) in categories)
                          _choice(o.label, icon, _category?.id == o.id, () => setState(() => _category = o)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _title('request_estate_location_section'.tr, Icons.place_rounded),
                    _select(
                      label: 'request_estate_region'.tr,
                      value: _region?.label,
                      hint: 'market_filter_any_region'.tr,
                      icon: Icons.map_rounded,
                      loading: zone.categoryList == null,
                      onTap: () => _pickRegion(zone),
                      onClear: _region == null
                          ? null
                          : () => setState(() {
                        _region = null;
                        _city = null;
                        _district = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                    _select(
                      label: 'request_estate_city'.tr,
                      value: _city?.label,
                      hint: _region == null ? 'request_estate_choose_region_first'.tr : 'market_filter_any_city'.tr,
                      icon: Icons.location_city_rounded,
                      enabled: _region != null,
                      loading: _loadingCities,
                      onTap: () => _pickCity(zone),
                      onClear: _city == null
                          ? null
                          : () => setState(() {
                        _city = null;
                        _district = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                    _select(
                      label: 'market_filter_district'.tr,
                      value: _district?.label,
                      hint: _city == null ? 'request_estate_choose_city_first'.tr : 'market_filter_any_district'.tr,
                      icon: Icons.holiday_village_rounded,
                      enabled: _city != null,
                      loading: _loadingDistricts,
                      onTap: () => _pickDistrict(zone),
                      onClear: _district == null ? null : () => setState(() => _district = null),
                    ),
                    const SizedBox(height: 24),
                    _title(
                      '${(_purpose == 'rent' ? 'request_price_rent' : 'market_filter_budget').tr} (${'request_unit_sar'.tr})',
                      Icons.payments_rounded,
                    ),
                    _range(_priceMin, _priceMax),
                    const SizedBox(height: 20),
                    _title('${'request_area'.tr} (${'request_unit_sqm'.tr})', Icons.square_foot_rounded),
                    _range(_areaMin, _areaMax),
                    const SizedBox(height: 24),
                    _title('market_filter_date'.tr, Icons.event_rounded),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choice('market_filter_any_time'.tr, null, _preset == _DatePreset.any,
                                () => _setPreset(_DatePreset.any)),
                        _choice('market_filter_today'.tr, null, _preset == _DatePreset.today,
                                () => _setPreset(_DatePreset.today)),
                        _choice('market_filter_week'.tr, null, _preset == _DatePreset.week,
                                () => _setPreset(_DatePreset.week)),
                        _choice('market_filter_month'.tr, null, _preset == _DatePreset.month,
                                () => _setPreset(_DatePreset.month)),
                        _choice(
                          _preset == _DatePreset.custom && _from != null
                              ? '${_fmt(_from!)} – ${_fmt(_to ?? DateTime.now())}'
                              : 'market_filter_custom'.tr,
                          Icons.date_range_rounded,
                          _preset == _DatePreset.custom,
                              () => _setPreset(_DatePreset.custom),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _title('market_filter_sort'.tr, Icons.swap_vert_rounded),
                    _segmented(),
                  ],
                ),
              ),
              _bottom(),
            ],
          );
        });
      }),
    );
  }

  Widget _title(String text, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, size: 18, color: _brand),
        const SizedBox(width: 6),
        Text(text, style: _ts(15, weight: FontWeight.w700, color: _textMain, height: 1.3)),
      ],
    ),
  );

  Widget _choice(String label, IconData? icon, bool selected, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _brand : _field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? _brand : _border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: selected ? Colors.white : _brand),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                textDirection: label.contains('/') ? TextDirection.ltr : null,
                style: _ts(13, weight: FontWeight.w600, color: selected ? Colors.white : _textMain, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _select({
    required String label,
    required String? value,
    required String hint,
    required IconData icon,
    required VoidCallback onTap,
    VoidCallback? onClear,
    bool enabled = true,
    bool loading = false,
  }) {
    final String? v = value;
    final bool has = v != null && v.isNotEmpty;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled && !loading ? onTap : null,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: has ? _brand.withValues(alpha: 0.45) : _border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: has ? _brand : _brand.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 19, color: has ? Colors.white : _brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _ts(11.5, color: _textSub, height: 1.2)),
                      const SizedBox(height: 2),
                      Text(
                        has ? v! : hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(14, weight: has ? FontWeight.w700 : FontWeight.w500, color: has ? _textMain : _textSub, height: 1.3),
                      ),
                    ],
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _brand)),
                  )
                else if (onClear != null)
                  IconButton(
                    onPressed: onClear,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: _textSub),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: _textSub),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _range(TextEditingController min, TextEditingController max) {
    Widget field(TextEditingController c, String hint) => Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [_DigitsWithCommas()],
        style: _ts(14.5, weight: FontWeight.w700, color: _textMain, height: 1.2),
        cursorColor: _brand,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: _ts(13, color: _textSub, height: 1.2),
          filled: true,
          fillColor: _field,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: c.text.isEmpty ? _border : _brand.withValues(alpha: 0.45)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _brand, width: 1.4),
          ),
        ),
      ),
    );
    return Row(
      children: [
        field(min, 'request_range_min'.tr),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.east_rounded, size: 16, color: _textSub),
        ),
        field(max, 'request_range_max'.tr),
      ],
    );
  }

  Widget _segmented() {
    Widget item(String label, bool selected, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              if (selected)
                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Text(
            label,
            style: _ts(13.5, weight: FontWeight.w700, color: selected ? _brand : _textSub, height: 1.2),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: _field, borderRadius: BorderRadius.circular(16), border: Border.all(color: _border)),
      child: Row(
        children: [
          item('market_sort_latest'.tr, !_oldestFirst, () => setState(() => _oldestFirst = false)),
          item('market_sort_oldest'.tr, _oldestFirst, () => setState(() => _oldestFirst = true)),
        ],
      ),
    );
  }

  Widget _bottom() {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _danger,
                  side: BorderSide(color: _border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text('market_filter_reset'.tr, style: _ts(14, weight: FontWeight.w700, color: _danger, height: 1.2)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text('market_filter_apply'.tr, style: _ts(15, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// قائمة اختيار واحد مع بحث.
  Future<_Opt?> _picker(String title, List<_Opt> options, _Opt? current) {
    String query = '';
    return showModalBottomSheet<_Opt>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final q = query.trim().toLowerCase();
        final list = q.isEmpty ? options : options.where((o) => o.label.toLowerCase().contains(q)).toList();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(width: 42, height: 4, decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(4))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(title, style: _ts(16.5, weight: FontWeight.w700, color: _textMain, height: 1.3)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setSheet(() => query = v),
                    style: _ts(14, color: _textMain),
                    cursorColor: _brand,
                    decoration: InputDecoration(
                      hintText: 'request_estate_search'.tr,
                      hintStyle: _ts(13.5, color: _textSub),
                      prefixIcon: Icon(Icons.search_rounded, color: _textSub),
                      filled: true,
                      fillColor: _field,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _border)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _brand)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: list.isEmpty
                      ? Center(child: Text('request_estate_no_results'.tr, style: _ts(13.5, color: _textSub)))
                      : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final o = list[i];
                      final on = o.id == current?.id;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Material(
                          color: on ? _brand.withValues(alpha: 0.08) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.of(ctx).pop(o),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      o.label,
                                      style: _ts(14.5, weight: on ? FontWeight.w700 : FontWeight.w500, color: on ? _brand : _textMain, height: 1.3),
                                    ),
                                  ),
                                  if (on) const Icon(Icons.check_circle_rounded, color: _brand),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// أرقام فقط مع فواصل الآلاف (ويقبل الأرقام العربية).
class _DigitsWithCommas extends TextInputFormatter {
  static const _arabic = '٠١٢٣٤٥٦٧٨٩';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final buf = StringBuffer();
    for (final ch in newValue.text.split('')) {
      final i = _arabic.indexOf(ch);
      if (i >= 0) {
        buf.write(i);
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        buf.write(ch);
      }
    }
    var digits = buf.toString().replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    if (digits.isEmpty) return const TextEditingValue();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    final text = out.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}