// lib/features/vault/view/screens/vault_form_screen.dart
//
// إضافة / تعديل فرصة في "ذاكرة العقار".
// VaultFormScreen(kind: 'offer' | 'request')  أو  VaultFormScreen(item: existing)

import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/estate/data/models/district_model.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart' show estateCategoryIcon;
import 'package:abaad_flutter/features/vault/controller/vault_controller.dart';
import 'package:abaad_flutter/features/vault/data/vault_item_model.dart';
import 'package:abaad_flutter/features/vault/view/widgets/vault_ui.dart';
import 'package:abaad_flutter/features/zones/controller/zone_controller.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class VaultFormScreen extends StatefulWidget {
  final String kind;
  final VaultItem? item;
  const VaultFormScreen({super.key, this.kind = VaultKind.offer, this.item});

  @override
  State<VaultFormScreen> createState() => _VaultFormScreenState();
}

class _VaultFormScreenState extends State<VaultFormScreen> {
  late String _kind;
  bool get _isRequest => _kind == VaultKind.request;
  String _status = 'new';
  String? _purpose;
  String? _usage;
  VaultOption? _category;
  VaultOption? _region;
  VaultOption? _city;
  final List<VaultOption> _districts = [];
  final _areaMin = TextEditingController();
  final _areaMax = TextEditingController();
  final _priceMin = TextEditingController();
  final _priceMax = TextEditingController();
  final _clientName = TextEditingController();
  final _clientPhone = TextEditingController();
  final _notes = TextEditingController();
  String? _role;
  DateTime? _followUp;

  /// هل السعر قابل للتفاوض (null = لم يُحدَّد).
  bool? _negotiable;

  /// واجهات العقار (اختيار متعدد).
  final Set<String> _facades = {};

  /// الشوارع التي يطل عليها العقار (حتى 4).
  final List<_StreetDraft> _streets = [];

  bool _loadingCities = false;
  bool _loadingDistricts = false;
  bool _submitted = false;
  String _initial = '';

  bool get _isEdit => widget.item != null;
  bool get _ar => Get.locale?.languageCode == 'ar';
  Color get _accent => VaultKind.color(_kind);

  List<TextEditingController> get _texts =>
      [_areaMin, _areaMax, _priceMin, _priceMax, _clientName, _clientPhone, _notes];

  String get _signature => [
    _kind, _status, _purpose, _usage, _category?.id, _region?.id, _city?.id,
    (_districts.map((d) => d.id).toList()..sort()).join(','),
    ..._texts.map((c) => c.text.trim()), _role, _followUp?.toIso8601String(),
    _negotiable, _streets.map((s) => '${s.direction}:${s.width.text.trim()}').join(','),
    (_facades.toList()..sort()).join(','),
  ].join('|');

  bool get _dirty => _signature != _initial;

  @override
  void initState() {
    super.initState();
    final k = widget.item?.kind ?? widget.kind;
    // الإضافة الجديدة دائمًا عقار؛ تعديل طلب قديم يبقى طلبًا
    _kind = (widget.item != null && k == VaultKind.request) ? VaultKind.request : VaultKind.offer;
    VaultController.to;
    final zone = Get.find<ZoneController>();
    if (zone.categoryList == null) zone.getCategoryList();
    final cat = Get.find<CategoryController>();
    if (cat.subCategoryList == null || cat.subCategoryList!.isEmpty) {
      cat.getSubCategoryList('0', 1, loadProducts: false);
    }
    for (final c in _texts) {
      c.addListener(() => setState(() {}));
    }
    if (_isEdit) _prefill(widget.item!);
    _initial = _signature;
  }

  void _prefill(VaultItem it) {
    _status = it.status;
    _purpose = it.purpose.isEmpty ? null : it.purpose;
    _usage = it.usageType.isEmpty ? null : it.usageType;
    _category = VaultOption('${it.categoryId}', it.categoryLabel);
    _region = VaultOption('${it.regionId}', it.regionLabel);
    _city = VaultOption('${it.cityId}', it.cityLabel);
    _districts.addAll(it.districts.map((d) => VaultOption(d.id, d.label)));
    _areaMin.text = it.areaMin == null ? '' : vaultNumber(it.areaMin!);
    _areaMax.text = it.areaMax == null ? '' : vaultNumber(it.areaMax!);
    _priceMin.text = it.priceMin == null ? '' : vaultNumber(it.priceMin!);
    _priceMax.text = it.priceMax == null ? '' : vaultNumber(it.priceMax!);
    _clientName.text = it.clientName;
    _clientPhone.text = _localPhone(it.clientPhone);
    _notes.text = it.notes;
    _role = it.clientRole.isEmpty ? null : it.clientRole;
    _followUp = it.followUpAt;
    _negotiable = it.negotiable;
    _facades.addAll(it.facades);
    for (final st in it.streets) {
      _addStreet(direction: st.direction, width: st.width == null ? '' : vaultNumber(st.width!));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final zone = Get.find<ZoneController>();
      setState(() {
        _loadingCities = true;
        _loadingDistricts = true;
      });
      await zone.getSubCategoryList(it.regionId);
      if (!mounted) return;
      setState(() => _loadingCities = false);
      await zone.getSubSubCategoryList(it.cityId);
      if (!mounted) return;
      setState(() => _loadingDistricts = false);
    });
  }

  @override
  void dispose() {
    for (final c in _texts) {
      c.dispose();
    }
    for (final st in _streets) {
      st.width.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // أدوات
  // ---------------------------------------------------------------------

  static double? _num(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '').trim());

  static bool _badRange(TextEditingController a, TextEditingController b) {
    final x = _num(a), y = _num(b);
    return x != null && y != null && x > y;
  }

  static String _localPhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00966')) d = d.substring(2);
    if (d.startsWith('966')) d = '0${d.substring(3)}';
    if (d.startsWith('5') && d.length == 9) d = '0$d';
    return d;
  }

  /// '' إذا كان فارغًا، 9665XXXXXXXX إذا صحيح، null إذا غير صحيح.
  String? get _phoneValue {
    final raw = _clientPhone.text.trim();
    if (raw.isEmpty) return '';
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00966')) d = d.substring(2);
    if (d.startsWith('05') && d.length == 10) d = '966${d.substring(1)}';
    if (d.startsWith('5') && d.length == 9) d = '966$d';
    return RegExp(r'^9665\d{8}$').hasMatch(d) ? d : null;
  }

  bool get _basicsDone => _purpose != null && _category != null;
  bool get _locationDone => _region != null && _city != null;

  String _fmtDate(DateTime d) => '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

  // ---------------------------------------------------------------------
  // الاختيارات
  // ---------------------------------------------------------------------

  Future<void> _pickRegion(ZoneController c) async {
    final res = await showVaultPicker(context,
        title: 'request_estate_region'.tr,
        options: [
          for (final z in (c.categoryList ?? const []))
            VaultOption('${z.regionId}', _ar ? '${z.nameAr}' : '${z.nameEn}'),
        ],
        selected: [if (_region != null) _region!.id]);
    if (res == null || res.isEmpty || res.first.id == _region?.id) return;
    setState(() {
      _region = res.first;
      _city = null;
      _districts.clear();
      _loadingCities = true;
    });
    await c.getSubCategoryList(int.parse(res.first.id));
    if (mounted) setState(() => _loadingCities = false);
  }

  Future<void> _pickCity(ZoneController c) async {
    if (_region == null) return;
    final res = await showVaultPicker(context,
        title: 'request_estate_city'.tr,
        options: [
          for (final city in (c.subCategoryList ?? const []))
            VaultOption('${city.cityId}', _ar ? '${city.nameAr}' : '${city.nameEn}'),
        ],
        selected: [if (_city != null) _city!.id]);
    if (res == null || res.isEmpty || res.first.id == _city?.id) return;
    setState(() {
      _city = res.first;
      _districts.clear();
      _loadingDistricts = true;
    });
    await c.getSubSubCategoryList(int.parse(res.first.id));
    if (mounted) setState(() => _loadingDistricts = false);
  }

  Future<void> _pickDistricts(ZoneController c) async {
    if (_city == null) return;
    final res = await showVaultPicker(context,
        title: 'vault_districts_of'.trParams({'city': _city!.label}),
        options: [
          for (final DistrictModel d in (c.subSubCategoryList ?? const <DistrictModel>[]))
            VaultOption('${d.districtId}', _ar ? d.nameAr : d.nameEn),
        ],
        selected: _districts.map((d) => d.id).toList(),
        // العقار في حي واحد فقط؛ الطلبات القديمة تبقى متعددة
        multi: _isRequest,
        max: _isRequest ? 20 : 1);
    if (res == null) return;
    setState(() => _districts
      ..clear()
      ..addAll(res));
  }

  Future<void> _pickRole() async {
    final res = await showVaultPicker(context,
        title: (_isRequest ? 'vault_role_title_request' : 'vault_role_title_offer').tr,
        searchable: false,
        options: [for (final r in VaultClientRole.all) VaultOption(r, VaultClientRole.label(r))],
        selected: [if (_role != null) _role!]);
    if (res != null && res.isNotEmpty) setState(() => _role = res.first.id);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _followUp ?? today.add(const Duration(days: 1)),
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 730)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: VaultColors.navy2)),
        child: child!,
      ),
    );
    if (d != null) setState(() => _followUp = d);
  }

  // ---------------------------------------------------------------------
  // الحفظ
  // ---------------------------------------------------------------------

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_basicsDone || !_locationDone) {
      showCustomSnackBar('vault_fill_required'.tr);
      return;
    }
    if (_isRequest && (_badRange(_areaMin, _areaMax) || _badRange(_priceMin, _priceMax))) {
      showCustomSnackBar('request_range_invalid'.tr);
      return;
    }
    final phone = _phoneValue;
    if (phone == null) {
      showCustomSnackBar('request_phone_invalid'.tr);
      return;
    }
    final err = await VaultController.to.save(
      VaultItemBody(
        status: _status,
        purpose: _purpose!,
        usageType: _usage,
        categoryId: int.parse(_category!.id),
        regionId: int.parse(_region!.id),
        cityId: int.parse(_city!.id),
        districtIds: _districts.map((d) => d.id).toList(),
        areaMin: _num(_areaMin),
        // العقار: مساحة ثابتة واحدة (تُحفظ في الحدّين)
        areaMax: _isRequest ? _num(_areaMax) : _num(_areaMin),
        priceMin: _num(_priceMin),
        // العقار: سعر ثابت واحد (يُحفظ في الحدّين)
        priceMax: _isRequest ? _num(_priceMax) : _num(_priceMin),
        clientName: _clientName.text,
        clientPhone: phone,
        clientRole: _role,
        followUpAt: _followUp,
        notes: _notes.text,
        negotiable: _isRequest ? null : _negotiable,
        facades: _isRequest ? const [] : (_facades.toList()..sort((a, b) =>
            VaultStreet.directions.indexOf(a).compareTo(VaultStreet.directions.indexOf(b)))),
        streets: _isRequest
            ? const []
            : [
          for (final st in _streets)
            VaultStreet(st.direction, double.tryParse(st.width.text.replaceAll(',', '').trim())),
        ], kind: '',
      ),
      id: widget.item?.id,
    );
    if (!mounted) return;
    if (err != null) {
      showCustomSnackBar(err);
      return;
    }
    _initial = _signature;
    showCustomSnackBar((_isEdit ? 'vault_saved' : 'vault_added').tr, isError: false);
    Get.back(result: true);
  }

  Future<bool> _confirmDiscard() async {
    final r = await Get.dialog<bool>(AlertDialog(
      backgroundColor: VaultColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text('request_edit_discard_title'.tr, style: vts(16.5, weight: FontWeight.w700, color: VaultColors.text)),
      content: Text('request_edit_discard_desc'.tr, style: vts(13.5, color: VaultColors.sub)),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: Text('request_edit_keep'.tr, style: vts(14, weight: FontWeight.w600, color: VaultColors.brand)),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text('request_edit_discard'.tr, style: vts(14, weight: FontWeight.w700, color: VaultColors.danger)),
        ),
      ],
    ));
    return r ?? false;
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && mounted) {
          _initial = _signature;
          Get.back();
        }
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: VaultColors.canvas,
          body: GetBuilder<ZoneController>(builder: (zone) {
            return GetBuilder<CategoryController>(builder: (catCtrl) {
              return Column(
                children: [
                  _header(context),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        _privacyNote(),
                        const SizedBox(height: 14),
                        _basicsSection(catCtrl),
                        const SizedBox(height: 14),
                        _locationSection(zone),
                        const SizedBox(height: 14),
                        // المساحة والميزانية للطلبات القديمة فقط؛ العقار: التفاوض + الشوارع
                        _isRequest ? _specsSection() : _detailsSection(),
                        const SizedBox(height: 14),
                        _clientSection(),
                        const SizedBox(height: 14),
                        _followSection(),
                        const SizedBox(height: 14),
                        VaultSection(
                          icon: Icons.sticky_note_2_rounded,
                          title: 'request_estate_notes'.tr,
                          optional: true,
                          child: TextField(
                            controller: _notes,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 2000,
                            style: vts(14, color: VaultColors.text, height: 1.7),
                            cursorColor: VaultColors.brand,
                            decoration: vaultInput(hint: 'vault_notes_hint'.tr),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _bottomBar(),
                ],
              );
            });
          }),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [VaultColors.navy, VaultColors.navy2],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (_isEdit
                      ? (_isRequest ? 'vault_edit_request_title' : 'vault_edit_offer_title')
                      : (_isRequest ? 'vault_add_request_title' : 'vault_add_offer_title'))
                      .tr,
                  style: vts(18.5, weight: FontWeight.w700, color: Colors.white, height: 1.3),
                ),
              ),
            ],
          ),
          // مفتاح (عقار / طلب) مخفي: الإضافة للعقارات فقط
          if (false && !_isEdit) ...[ // ignore: dead_code
            const SizedBox(height: 14),
            _KindToggle(
              value: _kind,
              onChanged: (k) => setState(() => _kind = k),
            ),
          ],
        ],
      ),
    );
  }

  Widget _privacyNote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VaultColors.gold.withValues(alpha: VaultColors.dark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_rounded, size: 20, color: VaultColors.gold),
          const SizedBox(width: 10),
          Expanded(child: Text('vault_private_note'.tr, style: vts(12.5, color: VaultColors.text, height: 1.6))),
        ],
      ),
    );
  }

  Widget _basicsSection(CategoryController catCtrl) {
    final cats = [
      for (final c in (catCtrl.subCategoryList ?? const []))
        if ((c.id ?? 0) != 0)
          VaultOption('${c.id}', (_ar ? c.nameAr : c.name) ?? '', estateCategoryIcon('${c.nameAr} ${c.name}')),
    ];
    return VaultSection(
      icon: Icons.tune_rounded,
      title: 'vault_basics'.tr,
      accent: _accent,
      error: _submitted && !_basicsDone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('request_purpose_label'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            VaultChip(
              label: (_isRequest ? 'request_purpose_sale' : 'vault_purpose_sale_offer').tr,
              icon: Icons.sell_rounded,
              selected: _purpose == 'sale',
              color: _accent,
              onTap: () => setState(() => _purpose = 'sale'),
            ),
            VaultChip(
              label: 'request_purpose_rent'.tr,
              icon: Icons.vpn_key_rounded,
              selected: _purpose == 'rent',
              color: _accent,
              onTap: () => setState(() => _purpose = 'rent'),
            ),
          ]),
          const SizedBox(height: 14),
          _label('request_usage_label'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            // خيار واحد فقط: سكني / تجاري / سكني تجاري
            for (final u in const ['residential', 'commercial', 'residential_commercial'])
              VaultChip(
                label: 'request_usage_$u'.tr,
                icon: u == 'commercial'
                    ? Icons.storefront_rounded
                    : (u == 'residential_commercial' ? Icons.domain_rounded : Icons.family_restroom_rounded),
                selected: _usage == u,
                color: _accent,
                onTap: () => setState(() => _usage = _usage == u ? null : u),
              ),
          ]),
          const SizedBox(height: 14),
          _label('request_estate_type_section'.tr),
          cats.isEmpty
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: VaultColors.brand))
              : Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in cats)
              VaultChip(
                label: c.label,
                icon: c.icon,
                selected: _category?.id == c.id,
                color: _accent,
                onTap: () => setState(() => _category = c),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _locationSection(ZoneController zone) {
    return VaultSection(
      icon: Icons.place_rounded,
      title: 'request_estate_location_section'.tr,
      accent: _accent,
      error: _submitted && !_locationDone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VaultSelectField(
            label: 'request_estate_region'.tr,
            hint: 'request_estate_select_region'.tr,
            value: _region?.label,
            icon: Icons.map_rounded,
            loading: zone.categoryList == null,
            onTap: () => _pickRegion(zone),
          ),
          const SizedBox(height: 10),
          VaultSelectField(
            label: 'request_estate_city'.tr,
            hint: _region == null ? 'request_estate_choose_region_first'.tr : 'request_estate_select_city'.tr,
            value: _city?.label,
            icon: Icons.location_city_rounded,
            enabled: _region != null,
            loading: _loadingCities,
            onTap: () => _pickCity(zone),
          ),
          const SizedBox(height: 10),
          VaultSelectField(
            label: (_isRequest ? 'request_estate_districts' : 'vault_district').tr,
            hint: _city == null
                ? 'request_estate_choose_city_first'.tr
                : (_isRequest ? 'request_estate_select_districts' : 'vault_select_district').tr,
            value: _districts.isEmpty
                ? null
                : (_isRequest
                ? 'request_estate_selected_count'.trParams({'count': '${_districts.length}'})
                : _districts.first.label),
            icon: Icons.holiday_village_rounded,
            enabled: _city != null,
            loading: _loadingDistricts,
            onTap: () => _pickDistricts(zone),
            onClear: () => setState(_districts.clear),
          ),
          if (_isRequest && _districts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in _districts)
                  Container(
                    padding: const EdgeInsetsDirectional.only(start: 10, end: 2, top: 2, bottom: 2),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(d.label, style: vts(12.5, weight: FontWeight.w600, color: _accent, height: 1.2)),
                      IconButton(
                        onPressed: () => setState(() => _districts.removeWhere((e) => e.id == d.id)),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        icon: Icon(Icons.close_rounded, size: 15, color: _accent),
                      ),
                    ]),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _specsSection() {
    final badArea = _badRange(_areaMin, _areaMax);
    final badPrice = _badRange(_priceMin, _priceMax);
    return VaultSection(
      icon: Icons.straighten_rounded,
      title: 'request_specs_section'.tr,
      accent: _accent,
      optional: true,
      error: badArea || badPrice,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _rangeRow('${'request_area'.tr} (${'request_unit_sqm'.tr})', _areaMin, _areaMax, badArea),
          const SizedBox(height: 14),
          _rangeRow(
            '${(_purpose == 'rent' ? 'request_price_rent' : (_isRequest ? 'request_price_sale' : 'vault_price_offer')).tr} (${'request_unit_sar'.tr})',
            _priceMin,
            _priceMax,
            badPrice,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // تفاصيل العقار: قابل للتفاوض + الشوارع
  // ---------------------------------------------------------------------

  void _addStreet({String? direction, String width = ''}) {
    final used = _streets.map((s) => s.direction).toSet();
    final dir = direction ??
        VaultStreet.directions.firstWhere((d) => !used.contains(d), orElse: () => VaultStreet.directions.first);
    final c = TextEditingController(text: width)..addListener(() => setState(() {}));
    _streets.add(_StreetDraft(dir, c));
  }

  Widget _detailsSection() {
    return VaultSection(
      icon: Icons.fact_check_rounded,
      title: 'vault_details_section'.tr,
      accent: _accent,
      optional: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // المساحة: قيمة ثابتة واحدة
          _label('${'vault_area_label'.tr} (${'request_unit_sqm'.tr})'),
          TextField(
            controller: _areaMin,
            keyboardType: TextInputType.number,
            inputFormatters: [VaultThousandsFormatter()],
            style: vts(15, weight: FontWeight.w700, color: VaultColors.text, height: 1.2),
            cursorColor: VaultColors.brand,
            decoration: vaultInput(
              hint: 'vault_area_hint'.tr,
              prefix: Icon(Icons.square_foot_rounded, color: _accent, size: 20),
            ),
          ),
          const SizedBox(height: 16),
          // السعر: قيمة ثابتة واحدة
          _label('${'vault_price_offer'.tr} (${'request_unit_sar'.tr})'),
          TextField(
            controller: _priceMin,
            keyboardType: TextInputType.number,
            inputFormatters: [VaultThousandsFormatter()],
            style: vts(15, weight: FontWeight.w700, color: VaultColors.text, height: 1.2),
            cursorColor: VaultColors.brand,
            decoration: vaultInput(
              hint: 'vault_price_hint'.tr,
              prefix: Icon(Icons.payments_rounded, color: _accent, size: 20),
            ),
          ),
          const SizedBox(height: 16),
          // الواجهات
          _label('vault_facades_label'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in VaultStreet.directions)
              VaultChip(
                label: 'vault_facade_$d'.tr,
                icon: Icons.crop_square_rounded,
                selected: _facades.contains(d),
                color: _accent,
                onTap: () => setState(() => _facades.contains(d) ? _facades.remove(d) : _facades.add(d)),
              ),
          ]),
          if (_facades.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('vault_facades_count'.trParams({'n': '${_facades.length}'}),
                style: vts(12, weight: FontWeight.w600, color: VaultColors.sub)),
          ],
          const SizedBox(height: 16),
          _label('vault_negotiable_label'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            VaultChip(
              label: 'vault_negotiable_yes'.tr,
              icon: Icons.handshake_rounded,
              selected: _negotiable == true,
              color: _accent,
              onTap: () => setState(() => _negotiable = _negotiable == true ? null : true),
            ),
            VaultChip(
              label: 'vault_negotiable_no'.tr,
              icon: Icons.block_rounded,
              selected: _negotiable == false,
              color: _accent,
              onTap: () => setState(() => _negotiable = _negotiable == false ? null : false),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _label('vault_streets_label'.tr)),
            if (_streets.isNotEmpty)
              Text('${_streets.length}/4', style: vts(12, weight: FontWeight.w700, color: VaultColors.sub)),
          ]),
          for (int i = 0; i < _streets.length; i++) ...[
            _streetRow(i),
            const SizedBox(height: 10),
          ],
          if (_streets.length < 4)
            OutlinedButton.icon(
              onPressed: () => setState(() => _addStreet()),
              icon: Icon(Icons.add_road_rounded, size: 19, color: _accent),
              label: Text(
                (_streets.isEmpty ? 'vault_street_add' : 'vault_street_add_more').tr,
                style: vts(13.5, weight: FontWeight.w700, color: _accent),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                side: BorderSide(color: _accent.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _streetRow(int i) {
    final st = _streets[i];
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
      decoration: BoxDecoration(
        color: VaultColors.field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VaultColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.signpost_rounded, size: 18, color: _accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text('vault_street_n'.trParams({'n': '${i + 1}'}),
                  style: vts(13.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.2)),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'vault_street_remove'.tr,
              onPressed: () => setState(() {
                _streets.removeAt(i).width.dispose();
              }),
              icon: const Icon(Icons.close_rounded, size: 18, color: VaultColors.danger),
            ),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final d in VaultStreet.directions)
              VaultChip(
                label: VaultStreet.label(d),
                selected: st.direction == d,
                color: _accent,
                onTap: () => setState(() => st.direction = d),
              ),
          ]),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: TextField(
              controller: st.width,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(5)],
              style: vts(15, weight: FontWeight.w700, color: VaultColors.text, height: 1.2),
              cursorColor: VaultColors.brand,
              decoration: vaultInput(
                hint: 'vault_street_width_hint'.tr,
                suffix: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('vault_street_m'.tr, style: vts(13, weight: FontWeight.w600, color: VaultColors.sub)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rangeRow(String label, TextEditingController a, TextEditingController b, bool bad) {
    Widget field(TextEditingController c, String hint) => Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [VaultThousandsFormatter()],
        style: vts(15, weight: FontWeight.w700, color: VaultColors.text, height: 1.2),
        cursorColor: VaultColors.brand,
        decoration: vaultInput(hint: hint, error: bad),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        Row(children: [
          field(a, 'request_range_min'.tr),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.east_rounded, size: 16, color: VaultColors.sub),
          ),
          field(b, 'request_range_max'.tr),
        ]),
        if (bad) ...[
          const SizedBox(height: 6),
          Text('request_range_invalid'.tr, style: vts(11.5, color: VaultColors.danger)),
        ],
      ],
    );
  }

  Widget _clientSection() {
    final phone = _phoneValue;
    final badPhone = phone == null;
    return VaultSection(
      icon: Icons.person_rounded,
      title: (_isRequest ? 'vault_client_section' : 'vault_owner_section').tr,
      subtitle: 'vault_client_hint'.tr,
      accent: _accent,
      optional: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _clientName,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            style: vts(14.5, weight: FontWeight.w600, color: VaultColors.text, height: 1.3),
            cursorColor: VaultColors.brand,
            decoration: vaultInput(
              hint: 'vault_client_name'.tr,
              prefix: Icon(Icons.badge_rounded, size: 20, color: VaultColors.sub),
            ),
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: _clientPhone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+٠-٩ ]')),
                LengthLimitingTextInputFormatter(16),
              ],
              style: vts(15.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.2).copyWith(letterSpacing: 1),
              cursorColor: VaultColors.brand,
              decoration: vaultInput(
                hint: '05XXXXXXXX',
                error: badPhone,
                prefix: Icon(Icons.phone_iphone_rounded, size: 20, color: VaultColors.sub),
                suffix: phone != null && phone.isNotEmpty
                    ? const Icon(Icons.check_circle_rounded, color: VaultColors.success, size: 20)
                    : null,
              ),
            ),
          ),
          if (badPhone) ...[
            const SizedBox(height: 6),
            Text('request_phone_invalid'.tr, style: vts(11.5, color: VaultColors.danger)),
          ],
          const SizedBox(height: 10),
          VaultSelectField(
            label: (_isRequest ? 'vault_role_title_request' : 'vault_role_title_offer').tr,
            hint: 'vault_role_choose'.tr,
            value: _role == null ? null : VaultClientRole.label(_role!),
            icon: Icons.work_outline_rounded,
            onTap: _pickRole,
            onClear: () => setState(() => _role = null),
          ),
        ],
      ),
    );
  }

  Widget _followSection() {
    final today = DateUtils.dateOnly(DateTime.now());
    Widget quick(String key, int days) {
      final d = today.add(Duration(days: days));
      return VaultChip(
        label: key.tr,
        selected: _followUp != null && DateUtils.isSameDay(_followUp, d),
        color: VaultColors.gold,
        onTap: () => setState(() => _followUp = d),
      );
    }

    return VaultSection(
      icon: Icons.track_changes_rounded,
      title: 'vault_follow_section'.tr,
      subtitle: 'vault_follow_hint'.tr,
      accent: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('vault_stage'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in VaultStatus.all)
              VaultChip(
                label: VaultStatus.label(s),
                icon: VaultStatus.icon(s),
                selected: _status == s,
                color: VaultStatus.color(s),
                onTap: () => setState(() => _status = s),
              ),
          ]),
          const SizedBox(height: 14),
          _label('vault_follow_date'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            quick('vault_follow_tomorrow', 1),
            quick('vault_follow_3days', 3),
            quick('vault_follow_week', 7),
            VaultChip(
              label: _followUp == null ? 'vault_follow_pick'.tr : _fmtDate(_followUp!),
              icon: Icons.event_rounded,
              selected: _followUp != null &&
                  ![1, 3, 7].any((n) => DateUtils.isSameDay(_followUp, today.add(Duration(days: n)))),
              color: VaultColors.gold,
              onTap: _pickDate,
            ),
            if (_followUp != null)
              IconButton(
                onPressed: () => setState(() => _followUp = null),
                icon: Icon(Icons.close_rounded, size: 18, color: VaultColors.sub),
                tooltip: 'request_estate_clear'.tr,
              ),
          ]),
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t, style: vts(12.5, weight: FontWeight.w700, color: VaultColors.sub, height: 1.2)),
  );

  Widget _bottomBar() {
    return GetBuilder<VaultController>(builder: (c) {
      final ready = _basicsDone && _locationDone && (!_isEdit || _dirty);
      return Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
          color: VaultColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, -4))],
        ),
        child: SizedBox(
          height: 54,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: c.isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: ready ? VaultColors.navy2 : VaultColors.navy2.withValues(alpha: 0.5),
              disabledBackgroundColor: VaultColors.navy2.withValues(alpha: 0.5),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: c.isSaving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_rounded, size: 18, color: VaultColors.gold),
              const SizedBox(width: 8),
              Text(
                (_isEdit ? 'request_edit_save' : 'vault_save_to_vault').tr,
                style: vts(15.5, weight: FontWeight.w700, color: Colors.white, height: 1.2),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

/// مبدّل نوع العنصر في رأس النموذج: عقار / طلب عميل.
class _KindToggle extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _KindToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          for (final k in const [VaultKind.offer, VaultKind.request])
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(k),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: value == k ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      if (value == k)
                        BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(VaultKind.icon(k), size: 18, color: value == k ? VaultKind.color(k) : Colors.white70),
                      const SizedBox(width: 6),
                      Text(
                        VaultKind.label(k),
                        style: vts(13.5,
                            weight: FontWeight.w700,
                            color: value == k ? VaultColors.navy : Colors.white70,
                            height: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


/// شارع أثناء التعديل في النموذج.
class _StreetDraft {
  String direction;
  final TextEditingController width;
  _StreetDraft(this.direction, this.width);
}