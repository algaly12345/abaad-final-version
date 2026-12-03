// lib/features/estate_request/view/screens/estate_request_screen.dart
//
// شاشة "طلب عقار" (إنشاء أو تعديل):
//   ١ الغرض والاستخدام  ٢ نوع العقار  ٣ المنطقة والمدينة  ٤ الأحياء
//   ٥ المساحة والسعر (اختياري)  ٦ التواصل  ٧ ملاحظات (اختياري)
//
// للتعديل: EstateRequestScreen(request: model) وترجع true عند الحفظ.

import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/estate/data/models/district_model.dart';
import 'package:abaad_flutter/features/estate_request/controller/estate_request_controller.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/features/zones/controller/zone_controller.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _brandDark = Color(0xFF1A3C5E);
const Color _danger = Color(0xFFE5484D);
const Color _success = Color(0xFF16A34A);
const int _requiredSteps = 5;
const int _notesMax = 1000;

/// نص بخط التطبيق مع ارتفاع سطر مريح للعربي.
TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

/// عنصر قابل للاختيار (منطقة / مدينة / حي / تصنيف).
class _Option {
  final String id;
  final String label;
  const _Option(this.id, this.label);
}

class EstateRequestScreen extends StatefulWidget {
  /// عند تمريره تعمل الشاشة في وضع التعديل.
  final EstateRequestModel? request;
  const EstateRequestScreen({super.key, this.request});

  @override
  State<EstateRequestScreen> createState() => _EstateRequestScreenState();
}

class _EstateRequestScreenState extends State<EstateRequestScreen> {
  _Option? _region;
  _Option? _city;
  _Option? _category;
  final List<_Option> _districts = [];
  final TextEditingController _notesController = TextEditingController();
  final FocusNode _notesFocus = FocusNode();

  String? _purpose; // sale | rent
  String? _usage; // residential | commercial | residential_commercial
  final TextEditingController _streetWidth = TextEditingController();
  final Set<String> _facades = {};
  final TextEditingController _areaMin = TextEditingController();
  final TextEditingController _areaMax = TextEditingController();
  final TextEditingController _priceMin = TextEditingController();
  final TextEditingController _priceMax = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String _contactMethod = 'call_whatsapp';

  bool _loadingCities = false;
  bool _loadingDistricts = false;
  bool _submitted = false;

  /// التعهد: مطلوب عند إضافة طلب جديد (في التعديل سبق قبوله).
  late bool _pledge = _isEdit;

  bool get _isArabic => Get.locale?.languageCode == 'ar';
  bool get _isEdit => widget.request != null;

  /// بصمة القيم الحالية لمعرفة هل تغيّر شيء في وضع التعديل.
  String get _signature {
    final ids = _districts.map((d) => d.id).toList()..sort();
    return [
      _purpose, _usage, _category?.id, _region?.id, _city?.id, ids.join(','),
      _areaMin.text, _areaMax.text, _priceMin.text, _priceMax.text,
      _phone.text, _contactMethod, _notesController.text.trim(),
      _streetWidth.text, (_facades.toList()..sort()).join(','),
    ].join('|');
  }

  String _initialSignature = '';
  bool get _hasChanges => _isEdit && _signature != _initialSignature;

  @override
  void initState() {
    super.initState();
    EstateRequestController.to; // تسجيل الكنترولر
    Get.find<ZoneController>().getCategoryList();
    final categoryController = Get.find<CategoryController>();
    if (categoryController.subCategoryList == null ||
        categoryController.subCategoryList!.isEmpty) {
      categoryController.getSubCategoryList('0', 1, loadProducts: false);
    }
    _notesFocus.addListener(() => setState(() {}));
    for (final c in [_areaMin, _areaMax, _priceMin, _priceMax, _phone, _streetWidth]) {
      c.addListener(() => setState(() {}));
    }
    if (_isEdit) {
      _prefill(widget.request!);
    } else {
      // رقم الحساب كقيمة مبدئية للتواصل
      final accountPhone = Get.find<UserController>().userInfoModel?.phone;
      _phone.text = _localPhone(accountPhone ?? '');
    }
  }

  /// تعبئة الحقول من الطلب ثم تحميل مدن المنطقة وأحياء المدينة.
  Future<void> _prefill(EstateRequestModel r) async {
    _category = _Option('${r.categoryId}', r.categoryLabel);
    _region = _Option('${r.regionId}', r.regionLabel);
    _city = _Option('${r.cityId}', r.cityLabel);
    _districts
      ..clear()
      ..addAll(r.districts.map((d) => _Option(d.id, d.label)));
    _notesController.text = r.notes;
    _purpose = r.purpose.isEmpty ? null : r.purpose;
    _usage = r.usageType.isEmpty ? null : r.usageType;
    _streetWidth.text = r.streetWidth == null ? '' : formatRequestNumber(r.streetWidth!);
    _facades.addAll(r.facades);
    _areaMin.text = r.areaMin == null ? '' : formatRequestNumber(r.areaMin!);
    _areaMax.text = r.areaMax == null ? '' : formatRequestNumber(r.areaMax!);
    _priceMin.text = r.priceMin == null ? '' : formatRequestNumber(r.priceMin!);
    _priceMax.text = r.priceMax == null ? '' : formatRequestNumber(r.priceMax!);
    _phone.text = _localPhone(r.contactPhone);
    _contactMethod = r.contactMethod;
    _initialSignature = _signature;
    _loadingCities = true;
    _loadingDistricts = true;

    final zoneController = Get.find<ZoneController>();
    await zoneController.getSubCategoryList(r.regionId);
    if (!mounted) return;
    setState(() => _loadingCities = false);
    await zoneController.getSubSubCategoryList(r.cityId);
    if (!mounted) return;
    setState(() => _loadingDistricts = false);
  }

  Future<bool> _confirmDiscard() async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('request_edit_discard_title'.tr,
            style: _ts(16.5, weight: FontWeight.w700, color: _textMain, height: 1.3)),
        content: Text('request_edit_discard_desc'.tr, style: _ts(13.5, color: _textSub, height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('request_edit_keep'.tr, style: _ts(14, weight: FontWeight.w600, color: _brand)),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text('request_edit_discard'.tr, style: _ts(14, weight: FontWeight.w700, color: _danger)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  void dispose() {
    _notesController.dispose();
    _notesFocus.dispose();
    for (final c in [_areaMin, _areaMax, _priceMin, _priceMax, _phone, _streetWidth]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // الألوان
  // ---------------------------------------------------------------------

  bool get _dark => Get.isDarkMode;
  Color get _canvas => _dark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
  Color get _surface => _dark ? const Color(0xFF1E1E2C) : Colors.white;
  Color get _field => _dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF7F9FC);
  Color get _textMain => _dark ? Colors.white : const Color(0xFF1B2433);
  Color get _textSub => _dark ? Colors.white60 : const Color(0xFF6B7280);
  Color get _border => _dark ? Colors.white12 : const Color(0xFFE3E8EF);

  // ---------------------------------------------------------------------
  // القوائم
  // ---------------------------------------------------------------------

  List<_Option> _regionOptions(ZoneController c) => [
    for (final z in (c.categoryList ?? const []))
      _Option('${z.regionId}', _isArabic ? '${z.nameAr}' : '${z.nameEn}'),
  ];

  List<_Option> _cityOptions(ZoneController c) => [
    for (final city in (c.subCategoryList ?? const []))
      _Option('${city.cityId}', _isArabic ? '${city.nameAr}' : '${city.nameEn}'),
  ];

  List<_Option> _districtOptions(ZoneController c) => [
    for (final DistrictModel d in (c.subSubCategoryList ?? const <DistrictModel>[]))
      _Option('${d.districtId}', _isArabic ? d.nameAr : d.nameEn),
  ];

  /// أيقونة حسب اسم التصنيف (عربي أو إنجليزي) لتمييز البطاقات.
  List<(_Option, IconData)> _categoryOptions(CategoryController c) => [
    for (final cat in (c.subCategoryList ?? const []))
      if ((cat.id ?? 0) != 0)
        (
        _Option('${cat.id}', (_isArabic ? cat.nameAr : cat.name) ?? ''),
        estateCategoryIcon('${cat.nameAr} ${cat.name}'),
        ),
  ];

  // ---------------------------------------------------------------------
  // حالة الخطوات
  // ---------------------------------------------------------------------

  bool get _purposeDone => _purpose != null && _usage != null;
  bool get _step1Done => _category != null;
  bool get _step2Done => _region != null && _city != null;
  bool get _step3Done => _districts.isNotEmpty;
  bool get _step4Done => _notesController.text.trim().isNotEmpty;
  bool get _rangesFilled =>
      [_areaMin, _areaMax, _priceMin, _priceMax].any((c) => c.text.trim().isNotEmpty);
  bool get _areaInvalid => _rangeInvalid(_areaMin, _areaMax);
  bool get _priceInvalid => _rangeInvalid(_priceMin, _priceMax);
  bool get _contactDone => _normalizedPhone != null;
  bool get _allRequiredDone =>
      _purposeDone && _step1Done && _step2Done && _step3Done && _contactDone && !_areaInvalid && !_priceInvalid &&
          _pledge;
  int get _doneCount =>
      [_purposeDone, _step1Done, _step2Done, _step3Done, _contactDone].where((e) => e).length;

  static double? _numOf(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim());

  static bool _rangeInvalid(TextEditingController min, TextEditingController max) {
    final a = _numOf(min), b = _numOf(max);
    return a != null && b != null && a > b;
  }

  /// 9665XXXXXXXX أو null إن كان الرقم غير صحيح.
  String? get _normalizedPhone {
    var d = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00966')) d = d.substring(2);
    if (d.startsWith('05') && d.length == 10) d = '966${d.substring(1)}';
    if (d.startsWith('5') && d.length == 9) d = '966$d';
    return RegExp(r'^9665\d{8}$').hasMatch(d) ? d : null;
  }

  /// 9665XXXXXXXX / +966... => 05XXXXXXXX للعرض في الحقل.
  static String _localPhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00966')) d = d.substring(2);
    if (d.startsWith('966')) d = '0${d.substring(3)}';
    if (d.startsWith('5') && d.length == 9) d = '0$d';
    return d;
  }

  // ---------------------------------------------------------------------
  // الاختيار
  // ---------------------------------------------------------------------

  Future<void> _pickRegion(ZoneController c) async {
    final picked = await _showPicker(
      title: 'request_estate_region'.tr,
      icon: Icons.map_rounded,
      options: _regionOptions(c),
      selected: _region == null ? const [] : [_region!],
    );
    if (picked == null || picked.isEmpty) return;
    final region = picked.first;
    if (region.id == _region?.id) return;
    setState(() {
      _region = region;
      _city = null;
      _districts.clear();
      _loadingCities = true;
    });
    await c.getSubCategoryList(int.tryParse(region.id) ?? 0);
    if (mounted) setState(() => _loadingCities = false);
  }

  Future<void> _pickCity(ZoneController c) async {
    if (_region == null) {
      showCustomSnackBar('request_estate_choose_region_first'.tr);
      return;
    }
    final picked = await _showPicker(
      title: 'request_estate_city'.tr,
      icon: Icons.location_city_rounded,
      options: _cityOptions(c),
      selected: _city == null ? const [] : [_city!],
    );
    if (picked == null || picked.isEmpty) return;
    final city = picked.first;
    if (city.id == _city?.id) return;
    setState(() {
      _city = city;
      _districts.clear();
      _loadingDistricts = true;
    });
    await c.getSubSubCategoryList(int.tryParse(city.id) ?? 0);
    if (mounted) setState(() => _loadingDistricts = false);
  }

  Future<void> _pickDistricts(ZoneController c) async {
    if (_city == null) {
      showCustomSnackBar('request_estate_choose_city_first'.tr);
      return;
    }
    final picked = await _showPicker(
      title: 'request_estate_districts'.tr,
      icon: Icons.holiday_village_rounded,
      options: _districtOptions(c),
      selected: _districts,
      multi: true,
      max: 20,
    );
    if (picked == null) return;
    setState(() {
      _districts
        ..clear()
        ..addAll(picked);
    });
  }

  /// يضيف عبارة جاهزة لبداية سطر جديد في الملاحظات.
  void _insertNoteHint(String text) {
    final current = _notesController.text;
    final prefix = current.isEmpty || current.endsWith('\n') ? '' : '\n';
    final next = '$current$prefix$text ';
    if (next.length > _notesMax) return;
    _notesController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _notesFocus.requestFocus();
    setState(() {});
  }

  // ---------------------------------------------------------------------
  // الإرسال
  // ---------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_purposeDone || !_step1Done || !_step2Done || !_step3Done) {
      showCustomSnackBar('request_estate_fill_all'.tr);
      return;
    }
    if (_areaInvalid || _priceInvalid) {
      showCustomSnackBar('request_range_invalid'.tr);
      return;
    }
    if (!_contactDone) {
      showCustomSnackBar('request_phone_invalid'.tr);
      return;
    }
    if (!_pledge) {
      showCustomSnackBar('request_pledge_required'.tr);
      return;
    }
    if (_isEdit && !_hasChanges) {
      showCustomSnackBar('request_edit_no_changes'.tr);
      return;
    }
    final body = EstateRequestBody(
      regionId: int.parse(_region!.id),
      cityId: int.parse(_city!.id),
      categoryId: int.parse(_category!.id),
      districtIds: _districts.map((d) => d.id).toList(),
      notes: _notesController.text,
      purpose: _purpose!,
      usageType: _usage!,
      areaMin: _numOf(_areaMin),
      areaMax: _numOf(_areaMax),
      priceMin: _numOf(_priceMin),
      priceMax: _numOf(_priceMax),
      contactPhone: _normalizedPhone!,
      contactMethod: _contactMethod,
      streetWidth: _numOf(_streetWidth),
      facades: kRequestFacades.where(_facades.contains).toList(),
    );
    final controller = EstateRequestController.to;
    final error = _isEdit
        ? await controller.updateRequest(widget.request!.id, body)
        : await controller.submit(body);
    if (!mounted) return;
    if (error != null) {
      showCustomSnackBar(error);
      return;
    }
    await _showSuccess();
    _initialSignature = _signature; // حتى لا يظهر تأكيد التجاهل عند الخروج
    if (mounted) Get.back(result: true);
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ZoneController>(builder: (zoneController) {
      return GetBuilder<CategoryController>(builder: (categoryController) {
        final categories = _categoryOptions(categoryController);
        return PopScope(
          canPop: !_hasChanges,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (await _confirmDiscard() && mounted) {
              _initialSignature = _signature;
              Get.back();
            }
          },
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Scaffold(
              backgroundColor: _canvas,
              body: Column(
                children: [
                  _header(context),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        // ١ الغرض والاستخدام
                        _section(
                          step: 1,
                          icon: Icons.flag_rounded,
                          title: 'request_purpose_section'.tr,
                          subtitle: 'request_purpose_hint'.tr,
                          done: _purposeDone,
                          error: _submitted && !_purposeDone,
                          child: _purposeAndUsage(),
                        ),
                        const SizedBox(height: 12),

                        // ٢ نوع العقار
                        _section(
                          step: 2,
                          icon: Icons.home_work_rounded,
                          title: 'request_estate_type_section'.tr,
                          subtitle: 'request_estate_type_hint'.tr,
                          done: _step1Done,
                          error: _submitted && !_step1Done,
                          child: categories.isEmpty
                              ? _loader()
                              : GridView.count(
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.05,
                            children: [
                              for (final (cat, icon) in categories) _categoryCard(cat, icon),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ٣ الموقع
                        _section(
                          step: 3,
                          icon: Icons.place_rounded,
                          title: 'request_estate_location_section'.tr,
                          subtitle: 'request_estate_location_hint'.tr,
                          done: _step2Done,
                          error: _submitted && !_step2Done,
                          child: Column(
                            children: [
                              _selectField(
                                label: 'request_estate_region'.tr,
                                hint: 'request_estate_select_region'.tr,
                                value: _region?.label,
                                icon: Icons.map_rounded,
                                loading: zoneController.categoryList == null,
                                onTap: () => _pickRegion(zoneController),
                              ),
                              const SizedBox(height: 10),
                              _selectField(
                                label: 'request_estate_city'.tr,
                                hint: 'request_estate_select_city'.tr,
                                value: _city?.label,
                                icon: Icons.location_city_rounded,
                                loading: _loadingCities,
                                enabled: _region != null,
                                onTap: () => _pickCity(zoneController),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ٤ الأحياء
                        _section(
                          step: 4,
                          icon: Icons.holiday_village_rounded,
                          title: 'request_estate_districts'.tr,
                          subtitle: 'request_estate_districts_hint'.tr,
                          done: _step3Done,
                          error: _submitted && !_step3Done,
                          trailing: _districts.isEmpty
                              ? null
                              : _pill(
                            'request_estate_selected_count'
                                .trParams({'count': '${_districts.length}'}),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _addDistrictsButton(zoneController),
                              if (_districts.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [for (final d in _districts) _districtChip(d)],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ٥ المساحة والسعر
                        _section(
                          step: 5,
                          icon: Icons.straighten_rounded,
                          title: 'request_specs_section'.tr,
                          subtitle: 'request_specs_hint'.tr,
                          done: _rangesFilled && !_areaInvalid && !_priceInvalid,
                          error: _areaInvalid || _priceInvalid,
                          optional: true,
                          child: Column(
                            children: [
                              _rangeFields(
                                label: 'request_area'.tr,
                                unit: 'request_unit_sqm'.tr,
                                icon: Icons.square_foot_rounded,
                                min: _areaMin,
                                max: _areaMax,
                                invalid: _areaInvalid,
                              ),
                              const SizedBox(height: 14),
                              _rangeFields(
                                label: (_purpose == 'rent' ? 'request_price_rent' : 'request_price_sale').tr,
                                unit: 'request_unit_sar'.tr,
                                icon: Icons.payments_rounded,
                                min: _priceMin,
                                max: _priceMax,
                                invalid: _priceInvalid,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ٦ الشارع والواجهات
                        _section(
                          step: 6,
                          icon: Icons.add_road_rounded,
                          title: 'request_site_section'.tr,
                          subtitle: 'request_site_hint'.tr,
                          done: _streetWidth.text.trim().isNotEmpty || _facades.isNotEmpty,
                          optional: true,
                          child: _streetAndFacades(),
                        ),
                        const SizedBox(height: 12),

                        // ٧ التواصل
                        _section(
                          step: 7,
                          icon: Icons.contact_phone_rounded,
                          title: 'request_contact_section'.tr,
                          subtitle: 'request_contact_hint'.tr,
                          done: _contactDone,
                          error: _submitted && !_contactDone,
                          child: _contactFields(),
                        ),
                        const SizedBox(height: 12),

                        // ٨ الملاحظات
                        _section(
                          step: 8,
                          icon: Icons.sticky_note_2_rounded,
                          title: 'request_estate_notes'.tr,
                          subtitle: 'request_estate_notes_hint'.tr,
                          done: _step4Done,
                          optional: true,
                          child: _notesField(),
                        ),
                        const SizedBox(height: 20),
                        // ── قبل الإرسال ──
                        _groupTitle(Icons.task_alt_rounded, 'request_before_submit'.tr),
                        const SizedBox(height: 10),
                        _infoNote(),
                        const SizedBox(height: 12),
                        _pledgeCard(),
                      ],
                    ),
                  ),
                  _bottomBar(),
                ],
              ),
            ),
          ),
        );
      });
    });
  }

  // ---------------------------------------------------------------------
  // الرأس
  // ---------------------------------------------------------------------

  Widget _header(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_brand, _brandDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _circleButton(Icons.arrow_back_ios_new_rounded, () => Navigator.of(context).maybePop()),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (_isEdit ? 'request_edit_title' : 'request_estate_title').tr,
                  style: _ts(19, weight: FontWeight.w700, color: Colors.white, height: 1.3),
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _isEdit ? Icons.edit_note_rounded : Icons.manage_search_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _isEdit
                ? 'request_edit_subtitle'.trParams({'id': '${widget.request!.id}'})
                : 'request_estate_subtitle'.tr,
            style: _ts(13, color: Colors.white.withValues(alpha: 0.85), height: 1.6),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: _doneCount / _requiredSteps),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'request_estate_progress'.trParams({'done': '$_doneCount', 'total': '$_requiredSteps'}),
                style: _ts(12, weight: FontWeight.w600, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 18)),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الأقسام
  // ---------------------------------------------------------------------

  Widget _section({
    required int step,
    required String title,
    required String subtitle,
    required Widget child,
    required bool done,
    IconData icon = Icons.circle,
    Widget? trailing,
    bool error = false,
    bool optional = false,
  }) {
    final Color accent = error ? _danger : (done ? _success : _brand);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: error ? _danger : (done ? _success.withValues(alpha: 0.35) : _border),
          width: error ? 1.4 : 1,
        ),
        boxShadow: [
          if (!_dark)
            BoxShadow(
              color: const Color(0xFF1A3C5E).withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── رأس القسم ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: done ? _success : accent.withValues(alpha: _dark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(done ? Icons.check_rounded : icon, size: 21, color: done ? Colors.white : accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('$step.', style: _ts(13, weight: FontWeight.w700, color: accent, height: 1.3)),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _ts(15, weight: FontWeight.w700, color: _textMain, height: 1.3),
                            ),
                          ),
                          if (optional) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                              decoration: BoxDecoration(
                                color: _textSub.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('request_estate_optional'.tr,
                                  style: _ts(10.5, weight: FontWeight.w600, color: _textSub, height: 1.5)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(subtitle, maxLines: 2, style: _ts(11.5, color: _textSub, height: 1.4)),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 6), trailing],
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: _border.withValues(alpha: 0.7)),
          // ── المحتوى ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                child,
                if (error) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 15, color: _danger),
                      const SizedBox(width: 4),
                      Text('request_estate_required'.tr, style: _ts(11.5, color: _danger)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// عنوان مجموعة صغيرة بين الأقسام (مثل "قبل الإرسال").
  Widget _groupTitle(IconData icon, String text) {
    return Row(children: [
      Icon(icon, size: 18, color: _brand),
      const SizedBox(width: 6),
      Text(text, style: _ts(14.5, weight: FontWeight.w700, color: _textMain, height: 1.3)),
      const SizedBox(width: 10),
      Expanded(child: Divider(height: 1, color: _border)),
    ]);
  }

  /// عنوان حقل موحّد: أيقونة + اسم + (الوحدة).
  Widget _fieldLabel(IconData icon, String label, {String? unit, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: _brand),
          const SizedBox(width: 6),
          Text(label, style: _ts(13.5, weight: FontWeight.w700, color: _textMain, height: 1.2)),
          if (unit != null) ...[
            const SizedBox(width: 5),
            Text('($unit)', style: _ts(11.5, color: _textSub, height: 1.2)),
          ],
          if (hint != null) ...[
            const SizedBox(width: 6),
            Flexible(child: Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(11, color: _textSub, height: 1.2))),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _brand.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: _ts(11.5, weight: FontWeight.w700, color: _brand, height: 1.2)),
    );
  }

  Widget _categoryCard(_Option cat, IconData icon) {
    final bool selected = _category?.id == cat.id;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _category = cat),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? _brand : _field,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? _brand : _border),
            boxShadow: [
              if (selected)
                BoxShadow(
                  color: _brand.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: selected ? Colors.white : _brand),
              const SizedBox(height: 8),
              Text(
                cat.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: _ts(
                  12.5,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : _textMain,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectField({
    required String label,
    required String hint,
    required String? value,
    required IconData icon,
    required VoidCallback onTap,
    bool loading = false,
    bool enabled = true,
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
          onTap: loading ? null : onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: has ? _brand.withValues(alpha: 0.45) : _border),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: has ? _brand : _brand.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: has ? Colors.white : _brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _ts(11.5, color: _textSub, height: 1.2)),
                      const SizedBox(height: 3),
                      Text(
                        has ? v! : hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(
                          14.5,
                          weight: has ? FontWeight.w700 : FontWeight.w500,
                          color: has ? _textMain : _textSub.withValues(alpha: 0.8),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                loading
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
                )
                    : Icon(Icons.keyboard_arrow_down_rounded, color: _textSub),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _addDistrictsButton(ZoneController c) {
    final bool enabled = _city != null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _loadingDistricts ? null : () => _pickDistricts(c),
          child: CustomPaint(
            painter: _DashedBorderPainter(color: _brand.withValues(alpha: 0.5), radius: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _brand.withValues(alpha: _dark ? 0.08 : 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _loadingDistricts
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
                  )
                      : Icon(
                    _districts.isEmpty ? Icons.add_location_alt_rounded : Icons.edit_location_alt_rounded,
                    color: _brand,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    !enabled
                        ? 'request_estate_choose_city_first'.tr
                        : (_districts.isEmpty
                        ? 'request_estate_select_districts'.tr
                        : 'request_estate_edit_districts'.tr),
                    style: _ts(14, weight: FontWeight.w700, color: _brand, height: 1.2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _districtChip(_Option d) {
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _brand.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.place_rounded, size: 14, color: _brand),
          const SizedBox(width: 4),
          Text(d.label, style: _ts(12.5, weight: FontWeight.w600, color: _textMain, height: 1.2)),
          const SizedBox(width: 2),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => setState(() => _districts.removeWhere((e) => e.id == d.id)),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 15, color: _textSub),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الغرض والاستخدام
  // ---------------------------------------------------------------------

  Widget _purposeAndUsage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('request_purpose_label'.tr, style: _ts(12.5, weight: FontWeight.w600, color: _textSub, height: 1.2)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _bigChoice(
                icon: Icons.sell_rounded,
                title: 'request_purpose_sale'.tr,
                subtitle: 'request_purpose_sale_desc'.tr,
                selected: _purpose == 'sale',
                onTap: () => setState(() => _purpose = 'sale'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _bigChoice(
                icon: Icons.vpn_key_rounded,
                title: 'request_purpose_rent'.tr,
                subtitle: 'request_purpose_rent_desc'.tr,
                selected: _purpose == 'rent',
                onTap: () => setState(() => _purpose = 'rent'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('request_usage_label'.tr, style: _ts(12.5, weight: FontWeight.w600, color: _textSub, height: 1.2)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (i, u, icon) in const [
              (0, 'residential', Icons.family_restroom_rounded),
              (1, 'commercial', Icons.storefront_rounded),
              (2, 'residential_commercial', Icons.domain_rounded),
            ]) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _compactChoice(
                  icon: icon,
                  title: 'request_usage_$u'.tr,
                  selected: _usage == u,
                  onTap: () => setState(() => _usage = u),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// خيار صغير عمودي (أيقونة فوق الاسم) — لثلاثة خيارات في صف واحد.
  Widget _compactChoice({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _brand.withValues(alpha: _dark ? 0.22 : 0.08) : _field,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? _brand : _border, width: selected ? 1.6 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: selected ? _brand : _brand.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: selected ? Colors.white : _brand),
              ),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title,
                    maxLines: 1,
                    style: _ts(12.5, weight: FontWeight.w700, color: selected ? _brand : _textMain, height: 1.2)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bigChoice({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
    Color color = _brand,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: _dark ? 0.22 : 0.08) : _field,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? color : _border, width: selected ? 1.6 : 1),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? color : color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 21, color: selected ? Colors.white : color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _ts(14.5, weight: FontWeight.w700, color: selected ? color : _textMain, height: 1.25)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(11, color: _textSub, height: 1.35),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle_rounded, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // المساحة والسعر
  // ---------------------------------------------------------------------

  // ---------------------------------------------------------------------
  // عرض الشارع والواجهات
  // ---------------------------------------------------------------------

  Widget _streetAndFacades() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(Icons.add_road_rounded, 'request_street_width'.tr, unit: 'request_unit_m'.tr),
        _numberField(_streetWidth, 'request_street_width_hint'.tr, false, maxDigits: 3),
        const SizedBox(height: 16),
        _fieldLabel(Icons.crop_square_rounded, 'request_facades'.tr, hint: 'request_facades_hint'.tr),
        Row(
          children: [
            for (int k = 0; k < kRequestFacades.length; k++) ...[
              if (k > 0) const SizedBox(width: 6),
              Expanded(child: _facadeChip(kRequestFacades[k])),
            ],
          ],
        ),
      ],
    );
  }

  static const Map<String, IconData> _facadeIcons = {
    'north': Icons.north_rounded,
    'south': Icons.south_rounded,
    'east': Icons.east_rounded,
    'west': Icons.west_rounded,
  };

  Widget _facadeChip(String f) {
    final selected = _facades.contains(f);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => selected ? _facades.remove(f) : _facades.add(f)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 62,
          decoration: BoxDecoration(
            color: selected ? _brand.withValues(alpha: _dark ? 0.22 : 0.08) : _field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? _brand : _border, width: selected ? 1.6 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? Icons.check_circle_rounded : _facadeIcons[f], size: 19, color: selected ? _brand : _textSub),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('request_facade_$f'.tr,
                    style: _ts(12, weight: FontWeight.w700, color: selected ? _brand : _textMain, height: 1.2)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rangeFields({
    required String label,
    required String unit,
    required IconData icon,
    required TextEditingController min,
    required TextEditingController max,
    required bool invalid,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(icon, label, unit: unit),
        Row(
          children: [
            Expanded(child: _numberField(min, 'request_range_min'.tr, invalid)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.east_rounded, size: 16, color: _textSub),
            ),
            Expanded(child: _numberField(max, 'request_range_max'.tr, invalid)),
          ],
        ),
        if (invalid) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 14, color: _danger),
              const SizedBox(width: 4),
              Text('request_range_invalid'.tr, style: _ts(11.5, color: _danger, height: 1.2)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _numberField(TextEditingController c, String hint, bool invalid, {int? maxDigits}) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: false),
      textAlign: TextAlign.center,
      inputFormatters: maxDigits == null
          ? [_ThousandsFormatter()]
          : [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(maxDigits)],
      style: _ts(15, weight: FontWeight.w700, color: _textMain, height: 1.2),
      cursorColor: _brand,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _ts(13, color: _textSub, height: 1.2),
        filled: true,
        fillColor: _field,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        suffixIcon: c.text.isEmpty
            ? null
            : GestureDetector(
          onTap: c.clear,
          child: Icon(Icons.close_rounded, size: 16, color: _textSub),
        ),
        suffixIconConstraints: const BoxConstraints(minWidth: 30),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: invalid ? _danger : (c.text.isEmpty ? _border : _brand.withValues(alpha: 0.45))),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: invalid ? _danger : _brand, width: 1.4),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // التواصل
  // ---------------------------------------------------------------------

  Widget _contactFields() {
    final bool hasText = _phone.text.isNotEmpty;
    final bool phoneBad = hasText && !_contactDone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+٠-٩]')),
              LengthLimitingTextInputFormatter(14),
            ],
            style: _ts(16, weight: FontWeight.w700, color: _textMain, height: 1.2).copyWith(letterSpacing: 1),
            cursorColor: _brand,
            decoration: InputDecoration(
              hintText: '05XXXXXXXX',
              hintStyle: _ts(15, color: _textSub, height: 1.2).copyWith(letterSpacing: 1),
              filled: true,
              fillColor: _field,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              prefixIcon: Container(
                margin: const EdgeInsetsDirectional.only(start: 8, end: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: BorderDirectional(end: BorderSide(color: _border)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.phone_iphone_rounded, size: 20, color: _brand),
                  ],
                ),
              ),
              suffixIcon: _contactDone
                  ? const Icon(Icons.check_circle_rounded, color: _success, size: 20)
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: phoneBad ? _danger : (_contactDone ? _success.withValues(alpha: 0.6) : _border)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: phoneBad ? _danger : _brand, width: 1.4),
              ),
            ),
          ),
        ),
        if (phoneBad) ...[
          const SizedBox(height: 6),
          Text('request_phone_invalid'.tr, style: _ts(11.5, color: _danger, height: 1.2)),
        ],
        const SizedBox(height: 14),
        Text('request_contact_method'.tr, style: _ts(12.5, weight: FontWeight.w600, color: _textSub, height: 1.2)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _bigChoice(
                icon: Icons.call_rounded,
                title: 'request_contact_call'.tr,
                subtitle: 'request_contact_call_desc'.tr,
                selected: _contactMethod == 'call',
                onTap: () => setState(() => _contactMethod = 'call'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _bigChoice(
                icon: Icons.chat_rounded,
                title: 'request_contact_call_whatsapp'.tr,
                subtitle: 'request_contact_call_whatsapp_desc'.tr,
                selected: _contactMethod == 'call_whatsapp',
                color: const Color(0xFF128C7E),
                onTap: () => setState(() => _contactMethod = 'call_whatsapp'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_outlined, size: 16, color: _textSub),
            const SizedBox(width: 6),
            Expanded(
              child: Text('request_contact_privacy'.tr, style: _ts(11.5, color: _textSub, height: 1.6)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _notesField() {
    final bool focused = _notesFocus.hasFocus;
    final int length = _notesController.text.length;
    final hints = <String>[
      'request_estate_note_budget'.tr,
      'request_estate_note_rooms'.tr,
      'request_estate_note_area'.tr,
      'request_estate_note_street'.tr,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: _field,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: focused ? _brand : _border,
              width: focused ? 1.4 : 1,
            ),
          ),
          child: Column(
            children: [
              TextField(
                controller: _notesController,
                focusNode: _notesFocus,
                minLines: 4,
                maxLines: 7,
                maxLength: _notesMax,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
                style: _ts(14, color: _textMain, height: 1.7),
                cursorColor: _brand,
                decoration: InputDecoration(
                  hintText: 'request_estate_notes_placeholder'.tr,
                  hintStyle: _ts(13, color: _textSub.withValues(alpha: 0.8), height: 1.7),
                  hintMaxLines: 3,
                  border: InputBorder.none,
                  counterText: '',
                  contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 10, 8),
                child: Row(
                  children: [
                    Icon(Icons.edit_note_rounded, size: 18, color: _textSub),
                    const Spacer(),
                    if (length > 0)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(_notesController.clear),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text('request_estate_clear'.tr, style: _ts(11.5, color: _danger)),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      '$length / $_notesMax',
                      textDirection: TextDirection.ltr,
                      style: _ts(
                        11.5,
                        weight: FontWeight.w600,
                        color: length > _notesMax * 0.9 ? _danger : _textSub,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in hints)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _insertNoteHint(h),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 14, color: _brand),
                        const SizedBox(width: 4),
                        Text(h, style: _ts(12, weight: FontWeight.w600, color: _textMain, height: 1.2)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _infoNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _brand.withValues(alpha: _dark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.notifications_active_rounded, color: _brand, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text('request_estate_note'.tr, style: _ts(12.5, color: _textMain, height: 1.7)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // التعهد
  // ---------------------------------------------------------------------

  Widget _pledgeCard() {
    final bool error = _submitted && !_pledge;
    final Color accent = error ? _danger : (_pledge ? _success : _brand);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: error || _pledge ? accent.withValues(alpha: 0.55) : _border, width: error ? 1.4 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.verified_user_rounded, color: accent, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('request_pledge_title'.tr,
                    style: _ts(15.5, weight: FontWeight.w700, color: _textMain, height: 1.3)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: (_pledge ? _success : _brand).withValues(alpha: _dark ? 0.16 : 0.07),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _pledge = !_pledge),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _pledge,
                      activeColor: _success,
                      side: BorderSide(color: error ? _danger : _textSub, width: 1.6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                      onChanged: (v) => setState(() => _pledge = v ?? false),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        child: Text('request_pledge_accept'.tr,
                            style: _ts(13.5, weight: FontWeight.w700, color: error ? _danger : _textMain, height: 1.7)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (error)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, top: 6),
              child: Text('request_pledge_required'.tr, style: _ts(12, color: _danger, height: 1.3)),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return GetBuilder<EstateRequestController>(
      builder: (controller) {
        final bool ready = _allRequiredDone && (!_isEdit || _hasChanges);
        return Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _dark ? 0.3 : 0.07),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!ready && !_isEdit) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 15, color: _textSub),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _doneCount < _requiredSteps
                            ? 'request_bar_remaining'.trParams({'n': '${_requiredSteps - _doneCount}'})
                            : ((_areaInvalid || _priceInvalid) ? 'request_range_invalid' : 'request_pledge_required').tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(12, color: _textSub, height: 1.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                height: 54,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: ready
                          ? const [_brand, _brandDark]
                          : [_brand.withValues(alpha: 0.55), _brandDark.withValues(alpha: 0.55)],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: controller.isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: controller.isLoading
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          (_isEdit ? 'request_edit_save' : 'request_estate_submit').tr,
                          style: _ts(15.5, weight: FontWeight.w700, color: Colors.white, height: 1.2),
                        ),
                        const SizedBox(width: 8),
                        Icon(_isEdit ? Icons.save_rounded : Icons.send_rounded, size: 19, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _loader() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
      ),
    ),
  );

  // ---------------------------------------------------------------------
  // نافذة النجاح
  // ---------------------------------------------------------------------

  Future<void> _showSuccess() {
    return Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        backgroundColor: _surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.5, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.elasticOut,
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _success.withValues(alpha: 0.12),
                  ),
                  child: const Icon(Icons.check_circle_rounded, color: _success, size: 46),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                (_isEdit ? 'request_edit_success_title' : 'request_estate_success_title').tr,
                textAlign: TextAlign.center,
                style: _ts(18, weight: FontWeight.w700, color: _textMain, height: 1.3),
              ),
              const SizedBox(height: 8),
              Text(
                (_isEdit ? 'request_edit_success_desc' : 'request_estate_success_desc').tr,
                textAlign: TextAlign.center,
                style: _ts(13, color: _textSub, height: 1.7),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'request_estate_done'.tr,
                    style: _ts(15, weight: FontWeight.w700, color: Colors.white, height: 1.2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  // ---------------------------------------------------------------------
  // نافذة الاختيار (بحث + اختيار واحد أو متعدد)
  // ---------------------------------------------------------------------

  Future<List<_Option>?> _showPicker({
    required String title,
    required IconData icon,
    required List<_Option> options,
    required List<_Option> selected,
    bool multi = false,
    int? max,
  }) {
    final Set<String> chosen = selected.map((e) => e.id).toSet();
    String query = '';

    return showModalBottomSheet<List<_Option>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(builder: (sheetContext, setSheet) {
          final q = query.trim().toLowerCase();
          final filtered =
          q.isEmpty ? options : options.where((o) => o.label.toLowerCase().contains(q)).toList();
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.72,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(4)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: _brand.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: _brand, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(title, style: _ts(16.5, weight: FontWeight.w700, color: _textMain, height: 1.3)),
                        ),
                        if (multi && chosen.isNotEmpty)
                          TextButton(
                            onPressed: () => setSheet(chosen.clear),
                            child: Text('request_estate_clear'.tr, style: _ts(13, weight: FontWeight.w600, color: _danger)),
                          ),
                      ],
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
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: _border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _brand),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 40, color: _textSub),
                        const SizedBox(height: 8),
                        Text('request_estate_no_results'.tr, style: _ts(13.5, color: _textSub)),
                      ],
                    )
                        : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final o = filtered[i];
                        final bool isOn = chosen.contains(o.id);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Material(
                            color: isOn ? _brand.withValues(alpha: 0.08) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                if (!multi) {
                                  Navigator.of(sheetContext).pop([o]);
                                  return;
                                }
                                if (!isOn && max != null && chosen.length >= max) {
                                  showCustomSnackBar(
                                    'request_estate_max_districts'.trParams({'max': '$max'}),
                                  );
                                  return;
                                }
                                setSheet(() => isOn ? chosen.remove(o.id) : chosen.add(o.id));
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        o.label,
                                        style: _ts(
                                          14.5,
                                          weight: isOn ? FontWeight.w700 : FontWeight.w500,
                                          color: isOn ? _brand : _textMain,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                    if (multi)
                                      Icon(
                                        isOn ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                        color: isOn ? _brand : _textSub,
                                      )
                                    else if (isOn)
                                      const Icon(Icons.check_circle_rounded, color: _brand),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (multi)
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + MediaQuery.of(sheetContext).padding.bottom),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(
                            options.where((o) => chosen.contains(o.id)).toList(),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _brand,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(
                            chosen.isEmpty
                                ? 'request_estate_confirm'.tr
                                : 'request_estate_confirm_count'.trParams({'count': '${chosen.length}'}),
                            style: _ts(15, weight: FontWeight.w700, color: Colors.white, height: 1.2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

/// حد متقطع لزر "اختر الأحياء".
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    const double dash = 6, gap = 4;
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color || old.radius != radius;
}

/// فواصل الآلاف أثناء الكتابة: 1500000 => 1,500,000 (ويقبل الأرقام العربية).
class _ThousandsFormatter extends TextInputFormatter {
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