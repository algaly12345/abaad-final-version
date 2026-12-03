import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/estate/data/models/district_model.dart';
import 'package:abaad_flutter/features/filter/view/widgets/slider_view.dart';
import 'package:abaad_flutter/features/zones/controller/zone_controller.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/shared/utils/dimensions.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:abaad_flutter/shared/widgets/custom_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// شاشة الفلتر.
///
/// طريقتا استخدام:
/// - `Get.dialog(FiltersScreen())` كما في الخريطة: عند التطبيق تُحفظ الشروط
///   في CategoryController (setFilterIndex) وتُغلق الشاشة، كما كان سابقًا.
/// - `Get.dialog<EstateFilter>(FiltersScreen(returnResult: true))`: تُعيد
///   الشروط المختارة لمن فتحها، فيعرض شاشة النتائج FilterResultsScreen.
///   `initial` يملأ الشاشة بشروط سابقة عند "تعديل الفلتر".
class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key, this.returnResult = false, this.initial});

  final bool returnResult;
  final EstateFilter? initial;

  @override
  _FiltersScreenState createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  /// القيم المرسلة للخادم بالعربي في كل اللغات، والترجمة للنص الظاهر فقط.
  static const List<String> _typeValues = ['', 'بيع', 'إيجار'];
  static const List<String> _typeKeys = ['map_type_all', 'map_type_sale', 'map_type_rent'];

  String selectedPropertyType = '';
  int _categoryIndex = 0;

  /// رقم المنطقة المختارة في القائمة (0 = لم تُختر).
  int _value1 = 0;
  bool _zoneRestored = false;

  /// المدينة: القيمة للخادم بالعربي، والنص الظاهر بلغة التطبيق.
  String ctiy_name = '';
  String _cityLabel = '';

  /// الحي: نفس الفكرة. كان يُرسل بالإنجليزي عند اختيار اللغة الإنجليزية
  /// فلا يطابق أي عقار.
  String _districtValue = '';
  String? districts;

  double distValue = 0;
  bool _virtualTour = false;
  bool _withOffers = false;

  bool _isLoadingCities = false;
  bool _isLoadingDistricts = false;

  bool get isArabic => Get.locale?.languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    Get.find<ZoneController>().getCategoryList();

    final categoryController = Get.find<CategoryController>();
    if (categoryController.subCategoryList == null ||
        categoryController.subCategoryList!.isEmpty) {
      // loadProducts: false حتى لا تُعاد قائمة الصفحة الرئيسية عند فتح الفلتر.
      categoryController.getSubCategoryList('0', 1, loadProducts: false);
    }

    final initial = widget.initial;
    if (initial != null) {
      selectedPropertyType = initial.type;
      _categoryIndex = initial.categoryIndex;
      ctiy_name = initial.city;
      _cityLabel = initial.cityLabel;
      _districtValue = initial.district;
      districts = initial.districtLabel.isEmpty ? null : initial.districtLabel;
      distValue = (initial.space * 10).toDouble();
      _virtualTour = initial.virtualTour;
      _withOffers = initial.withOffers;
      _value1 = initial.zoneIndex;
      _zoneRestored = true;
    } else {
      _categoryIndex = categoryController.subCategoryIndex;
    }

    // بدون مدينة محفوظة في الشروط، لا تعرض قائمة المدن مدينة قديمة من
    // فتح سابق للفلتر (كانت تظهر مدينة لا تُطبَّق فعليًا).
    if (ctiy_name.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Get.find<ZoneController>().setSubCategoryIndex(0, true);
      });
    }
  }

  /// يعرض المنطقة المحفوظة حاليًا (zone_id) بدل "اختر المنطقة" عند الفتح.
  Future<void> _restoreSavedZone(ZoneController zoneController) async {
    _zoneRestored = true;
    final prefs = await SharedPreferences.getInstance();
    final int? savedZoneId = prefs.getInt('zone_id');
    final list = zoneController.categoryList;
    if (savedZoneId == null || savedZoneId == 0 || list == null) return;
    final int idx = list.indexWhere((z) => z.regionId == savedZoneId);
    if (idx == -1 || !mounted) return;

    setState(() {
      _value1 = idx + 1;
      _isLoadingCities = true;
    });
    zoneController.setCategoryIndex(idx + 1, true);
    await zoneController.getSubCategoryList(list[idx].regionId);
    if (mounted) setState(() => _isLoadingCities = false);
  }

  // ---------------------------------------------------------------------
  // التطبيق وإعادة الضبط
  // ---------------------------------------------------------------------

  void _reset(ZoneController zoneController) {
    setState(() {
      selectedPropertyType = '';
      _categoryIndex = 0;
      _value1 = 0;
      ctiy_name = '';
      _cityLabel = '';
      _districtValue = '';
      districts = null;
      distValue = 0;
      _virtualTour = false;
      _withOffers = false;
    });
    zoneController.setCategoryIndex(0, true);
    zoneController.setSubCategoryIndex(0, true);
  }

  Future<void> _apply(
      CategoryController categoryController,
      ZoneController zoneController,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    // المنطقة تُحفظ عند التطبيق فقط (كانت تُحفظ فور اختيارها، فتتغيّر
    // المنطقة حتى لو أُغلقت الشاشة بدون تطبيق).
    int zoneId = 0;
    String zoneLabel = '';
    final zones = zoneController.categoryList;
    if (_value1 != 0 && zones != null && _value1 - 1 < zones.length) {
      final zone = zones[_value1 - 1];
      zoneId = zone.regionId;
      zoneLabel = isArabic ? zone.nameAr : zone.nameEn;
      await prefs.setString('zone_name', zoneLabel);
      await prefs.setInt('zone_id', zoneId);
      final double? lat = double.tryParse('${zone.latitude}');
      final double? lng = double.tryParse('${zone.longitude}');
      if (lat != null) await prefs.setDouble('filter_zone_lat', lat);
      if (lng != null) await prefs.setDouble('filter_zone_lng', lng);
    } else {
      await prefs.remove('zone_name');
      await prefs.remove('zone_id');
      await prefs.remove('filter_zone_lat');
      await prefs.remove('filter_zone_lng');
    }

    final categories = categoryController.subCategoryList ?? [];
    final int catIdx =
    (_categoryIndex >= 0 && _categoryIndex < categories.length) ? _categoryIndex : 0;
    final int categoryId = categories.isNotEmpty ? (categories[catIdx].id ?? 0) : 0;
    final String categoryLabel = categories.isNotEmpty && catIdx != 0
        ? ((isArabic ? categories[catIdx].nameAr : categories[catIdx].name) ?? '')
        : '';
    await prefs.setInt('sub_category_id', categoryId);

    final filter = EstateFilter(
      type: selectedPropertyType,
      categoryId: categoryId,
      categoryIndex: catIdx,
      categoryLabel: categoryLabel,
      zoneId: zoneId,
      zoneIndex: zoneId == 0 ? 0 : _value1,
      zoneLabel: zoneLabel,
      city: ctiy_name,
      cityLabel: _cityLabel,
      district: _districtValue,
      districtLabel: districts ?? '',
      space: distValue ~/ 10,
      virtualTour: _virtualTour,
      withOffers: _withOffers,
    );

    if (widget.returnResult) {
      Get.back(result: filter);
      return;
    }

    // السلوك السابق (الخريطة): حفظ الشروط في الكنترولر ثم الإغلاق.
    categoryController.setSubCategoryIndex(catIdx, zoneId, loadList: false);
    categoryController.setFilterIndex(
      zoneId,
      categoryId,
      ctiy_name,
      _districtValue,
      distValue ~/ 10,
      // كانت الشروط تُقارن بعد دمجها بفاصلة، فعند اختيار الخيارين معًا
      // لا يُطبَّق أيٌّ منهما.
      _virtualTour ? 1 : 0,
      _withOffers ? 1 : 0,
      selectedPropertyType,
    );
    Get.back();
  }

  int get _activeCount => [
    selectedPropertyType.isNotEmpty,
    _categoryIndex != 0,
    _value1 != 0,
    ctiy_name.isNotEmpty,
    _districtValue.isNotEmpty,
    distValue >= 10,
    _virtualTour,
    _withOffers,
  ].where((v) => v).length;

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = Get.isDarkMode;
    final Color primary = theme.primaryColor;
    final Color canvas = isDark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
    final Color surface = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    return GetBuilder<ZoneController>(builder: (zoneController) {
      return GetBuilder<CategoryController>(builder: (categoryController) {
        if (zoneController.subCategoryList == null) {
          return Scaffold(
            backgroundColor: canvas,
            body: Center(child: CircularProgressIndicator(color: primary)),
          );
        }

        if (!_zoneRestored && zoneController.categoryList != null) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _restoreSavedZone(zoneController));
          _zoneRestored = true;
        }

        return Scaffold(
          backgroundColor: canvas,
          body: Column(
            children: [
              _buildHeader(context, surface, primary, zoneController),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    _section(
                      surface: surface,
                      title: 'filter_operation_type'.tr,
                      icon: Icons.sell_outlined,
                      primary: primary,
                      child: _buildTypeSegment(primary, isDark),
                    ),
                    _section(
                      surface: surface,
                      title: 'type_property'.tr,
                      icon: Icons.home_work_outlined,
                      primary: primary,
                      child: _buildCategories(categoryController, primary, isDark),
                    ),
                    _section(
                      surface: surface,
                      title: 'filter_location'.tr,
                      icon: Icons.location_on_outlined,
                      primary: primary,
                      child: _buildLocation(context, zoneController, primary, isDark),
                    ),
                    _section(
                      surface: surface,
                      title: 'space'.tr,
                      icon: Icons.square_foot_rounded,
                      primary: primary,
                      child: SliderView(
                        distValue: distValue,
                        onChangedistValue: (double value) =>
                            setState(() => distValue = value),
                      ),
                    ),
                    _section(
                      surface: surface,
                      title: 'filter_extra_options'.tr,
                      icon: Icons.tune_rounded,
                      primary: primary,
                      child: Column(
                        children: [
                          _switchTile(
                            icon: Icons.view_in_ar_outlined,
                            label: 'virtual_ture'.tr,
                            value: _virtualTour,
                            primary: primary,
                            isDark: isDark,
                            onChanged: (v) => setState(() => _virtualTour = v),
                          ),
                          _switchTile(
                            icon: Icons.local_offer_outlined,
                            label: 'it_includes_offers'.tr,
                            value: _withOffers,
                            primary: primary,
                            isDark: isDark,
                            onChanged: (v) => setState(() => _withOffers = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildApplyBar(surface, primary, categoryController, zoneController),
            ],
          ),
        );
      });
    });
  }

  Widget _buildHeader(
      BuildContext context,
      Color surface,
      Color primary,
      ZoneController zoneController,
      ) {
    final int count = _activeCount;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: Colors.black.withOpacity(0.06))),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.close_rounded),
                tooltip: 'action_close'.tr,
              ),
              Expanded(
                child: Text(
                  'filter'.tr,
                  textAlign: TextAlign.center,
                  style: robotoBold.copyWith(fontSize: 18),
                ),
              ),
              TextButton(
                onPressed: count == 0 ? null : () => _reset(zoneController),
                child: Text(
                  'filter_reset'.tr,
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: count == 0 ? Colors.grey : primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    required Color surface,
    required String title,
    required IconData icon,
    required Color primary,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: primary),
              const SizedBox(width: 8),
              Text(title, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  /// الكل / بيع / إيجار
  Widget _buildTypeSegment(Color primary, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF1F3F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (int i = 0; i < _typeValues.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => selectedPropertyType = _typeValues[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedPropertyType == _typeValues[i]
                        ? primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    _typeKeys[i].tr,
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeDefault,
                      color: selectedPropertyType == _typeValues[i]
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// أنواع العقار كشرائح تلتف على أكثر من سطر بدل التمرير الأفقي.
  Widget _buildCategories(CategoryController controller, Color primary, bool isDark) {
    final list = controller.subCategoryList;
    if (list == null) {
      return Center(child: CircularProgressIndicator(color: primary, strokeWidth: 2));
    }
    final String baseUrl =
        Get.find<SplashController>().configModel?.baseUrls?.categoryImageUrl ?? '';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int i = 0; i < list.length; i++)
          _chip(
            label: i == 0
                ? 'map_type_all'.tr
                : ((isArabic ? list[i].nameAr : list[i].name) ?? ''),
            selected: _categoryIndex == i,
            primary: primary,
            isDark: isDark,
            leading: i == 0
                ? null
                : CustomImage(
              image: '$baseUrl/${list[i].image}',
              height: 18,
              width: 18,
              colors: _categoryIndex == i ? Colors.white : primary,
            ),
            onTap: () => setState(() => _categoryIndex = i),
          ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required Color primary,
    required bool isDark,
    required VoidCallback onTap,
    Widget? leading,
  }) {
    return Material(
      color: selected ? primary : (isDark ? const Color(0xFF2A2A3C) : Colors.white),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? primary : Colors.black.withOpacity(0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading, const SizedBox(width: 6)],
              Text(
                label,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// المنطقة ثم المدينة ثم الحي، كل واحد تحت الآخر.
  Widget _buildLocation(
      BuildContext context,
      ZoneController zoneController,
      Color primary,
      bool isDark,
      ) {
    final zones = zoneController.categoryList;
    final cities = zoneController.subCategoryList;
    final bool zoneOk = _value1 >= 0 && _value1 < zoneController.zoneIds.length;
    final int cityIndex = zoneController.subCategoryIndex;
    final bool cityOk = cityIndex >= 0 && cityIndex < zoneController.cityIds.length;

    return Column(
      children: [
        _fieldShell(
          label: 'zone'.tr,
          isDark: isDark,
          child: DropdownButton<int>(
            value: zoneOk ? _value1 : 0,
            isExpanded: true,
            underline: const SizedBox(),
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: primary),
            dropdownColor: isDark ? const Color(0xFF2A2A3C) : Colors.white,
            items: [
              for (int idx = 0; idx < zoneController.zoneIds.length; idx++)
                DropdownMenuItem<int>(
                  value: idx,
                  child: Text(
                    idx == 0 || zones == null || idx - 1 >= zones.length
                        ? 'filter_select_region'.tr
                        : (isArabic ? zones[idx - 1].nameAr : zones[idx - 1].nameEn),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (int? value) async {
              if (value == null) return;
              setState(() {
                _value1 = value;
                _isLoadingCities = true;
                ctiy_name = '';
                _cityLabel = '';
                _districtValue = '';
                districts = null;
              });
              zoneController.setCategoryIndex(value, true);
              await zoneController.getSubCategoryList(
                value != 0 && zones != null ? zones[value - 1].regionId : 0,
              );
              if (mounted) setState(() => _isLoadingCities = false);
            },
          ),
        ),
        const SizedBox(height: 12),
        _fieldShell(
          label: 'city'.tr,
          isDark: isDark,
          child: _isLoadingCities
              ? _inlineLoader(primary)
              : DropdownButton<int>(
            value: cityOk ? cityIndex : 0,
            isExpanded: true,
            underline: const SizedBox(),
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: primary),
            dropdownColor: isDark ? const Color(0xFF2A2A3C) : Colors.white,
            items: [
              for (int idx = 0; idx < zoneController.cityIds.length; idx++)
                DropdownMenuItem<int>(
                  value: idx,
                  child: Text(
                    idx == 0 || cities == null || idx - 1 >= cities.length
                        ? 'filter_select_city'.tr
                        : (isArabic ? cities[idx - 1].nameAr : cities[idx - 1].nameEn),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (int? value) async {
              if (value == null) return;
              zoneController.setSubCategoryIndex(value, true);
              setState(() {
                _isLoadingDistricts = true;
                _districtValue = '';
                districts = null;
                if (value == 0 || cities == null) {
                  ctiy_name = '';
                  _cityLabel = '';
                } else {
                  ctiy_name = cities[value - 1].nameAr;
                  _cityLabel = isArabic ? cities[value - 1].nameAr : cities[value - 1].nameEn;
                }
              });
              await zoneController.getSubSubCategoryList(
                value != 0 && cities != null ? cities[value - 1].cityId : 0,
              );
              if (mounted) setState(() => _isLoadingDistricts = false);
            },
          ),
        ),
        const SizedBox(height: 12),
        _fieldShell(
          label: 'district'.tr,
          isDark: isDark,
          child: _isLoadingDistricts
              ? _inlineLoader(primary)
              : InkWell(
            onTap: ctiy_name.isEmpty
                ? null
                : () => _showDistrictPicker(context, zoneController, primary),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      (districts ?? '').isNotEmpty
                          ? districts!
                          : (ctiy_name.isEmpty
                          ? 'filter_choose_city_first'.tr
                          : 'filter_select_district'.tr),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: (districts ?? '').isEmpty
                            ? Colors.grey
                            : (isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                  ),
                  if ((districts ?? '').isNotEmpty)
                    InkWell(
                      onTap: () => setState(() {
                        districts = null;
                        _districtValue = '';
                      }),
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                      ),
                    )
                  else
                    Icon(Icons.keyboard_arrow_down_rounded,
                        color: ctiy_name.isEmpty ? Colors.grey : primary),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldShell({required String label, required bool isDark, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.grey[600]),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black.withOpacity(0.08)),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _inlineLoader(Color primary) {
    return SizedBox(
      height: 48,
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: primary),
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String label,
    required bool value,
    required Color primary,
    required bool isDark,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: robotoRegular.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
            ),
            Switch.adaptive(value: value, onChanged: onChanged, activeColor: primary),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyBar(
      Color surface,
      Color primary,
      CategoryController categoryController,
      ZoneController zoneController,
      ) {
    final int count = _activeCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: Colors.black.withOpacity(0.06))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => _apply(categoryController, zoneController),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'filter_show_results'.tr,
                  style: robotoBold.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeLarge),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: robotoBold.copyWith(color: primary, fontSize: Dimensions.fontSizeSmall),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // اختيار الحي
  // ---------------------------------------------------------------------

  Future<void> _showDistrictPicker(
      BuildContext context,
      ZoneController zoneController,
      Color primary,
      ) async {
    final List<DistrictModel> all =
    List<DistrictModel>.from(zoneController.subSubCategoryList ?? <DistrictModel>[]);

    final selected = await showModalBottomSheet<DistrictModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Get.isDarkMode ? const Color(0xFF1E1E2C) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        List<DistrictModel> filtered = List.of(all);
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: EdgeInsets.only(
              top: 12,
              left: 16,
              right: 16,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 12,
            ),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.6,
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('filter_select_district'.tr,
                      style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: false,
                    decoration: InputDecoration(
                      hintText: 'filter_search_district'.tr,
                      prefixIcon: Icon(Icons.search_rounded, color: primary),
                      isDense: true,
                      filled: true,
                      fillColor: Get.isDarkMode ? const Color(0xFF2A2A3C) : const Color(0xFFF1F3F7),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (query) {
                      final q = query.trim().toLowerCase();
                      setSheetState(() {
                        filtered = all
                            .where((d) =>
                        d.nameAr.toLowerCase().contains(q) ||
                            d.nameEn.toLowerCase().contains(q))
                            .toList();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                      child: Text(
                        'filter_no_districts'.tr,
                        style: robotoRegular.copyWith(color: Colors.grey),
                      ),
                    )
                        : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: Colors.grey.withOpacity(0.15)),
                      itemBuilder: (_, index) {
                        final item = filtered[index];
                        final bool isCurrent = item.nameAr == _districtValue;
                        return ListTile(
                          title: Text(
                            isArabic ? item.nameAr : item.nameEn,
                            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                          ),
                          trailing: isCurrent
                              ? Icon(Icons.check_rounded, color: primary)
                              : null,
                          onTap: () => Navigator.pop(sheetContext, item),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (selected == null) return;
    final list = zoneController.subSubCategoryList ?? <DistrictModel>[];
    final index = list.indexWhere((e) => e.districtId == selected.districtId);
    if (index != -1) zoneController.setSubSubCategoryIndex(index + 1, true);
    setState(() {
      _districtValue = selected.nameAr;
      districts = isArabic ? selected.nameAr : selected.nameEn;
    });
  }
}