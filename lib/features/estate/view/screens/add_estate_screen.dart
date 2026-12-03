// شاشة إضافة العقار — ملف واحد كامل.
//
// يحتوي على: الشاشة بخطواتها الخمس، عناصر عرض التفاصيل (بديل MyTextField)،
// وبطاقة تخفيض السعر. لا يحتاج أي ملف مساعد آخر.
//
// المطلوب خارج هذا الملف: إضافة الحقلين discountPercent و priceAfterDiscount
// إلى EstateBody وإرسالهما في EstateRepo.addEstate.

import 'dart:convert';

import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/features/estate/data/bodies/estate_body.dart';
import 'package:abaad_flutter/features/estate/view/screens/business_plan/widgets/success_widget.dart';
import 'package:abaad_flutter/features/estate/view/widgets/confiram_location_view.dart';
import 'package:abaad_flutter/features/map/controller/location_controller.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:abaad_flutter/shared/widgets/custom_image.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:abaad_flutter/shared/widgets/not_logged_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AddEstateScreen extends StatefulWidget {
  const AddEstateScreen({super.key});

  @override
  State<AddEstateScreen> createState() => _AddEstateScreenState();
}

class _AddEstateScreenState extends State<AddEstateScreen> {
  static const int _stepCount = 5;
  static const List<String> _stepTitles = [
    'العقار والموقع',
    'السعر والمواصفات',
    'المعلن والترخيص',
    'خدمات أبعاد',
    'مراجعة الإعلان',
  ];

  /// القيم التي قد تعيدها الرخصة لنوع العقار "أرض"، بهمزة وبدونها.
  static const Set<String> _landTypes = {'ارض', 'أرض'};
  static const int _maxCount = 8;

  int currentStep = 1;
  final ScrollController _scrollController = ScrollController();

  // ---- الحقول التي يكتبها المعلن ----
  final TextEditingController _shortDescController = TextEditingController();
  final TextEditingController _longDescController = TextEditingController();
  final TextEditingController _propertyAgeController = TextEditingController();
  final TextEditingController _arPathController = TextEditingController();
  final FocusNode _shortDescFocus = FocusNode();
  final FocusNode _longDescFocus = FocusNode();

  // ---- بيانات رخصة الإعلان (للعرض فقط) ----
  String _propertyType = '';
  String _advertisementType = '';
  String _space = '';
  String _streetWidth = '';
  String _propertyFace = '';
  String _planNumber = '';
  String _price = '';
  String _totalPrice = '';

  String _region = '';
  String _regionCode = '';
  String _city = '';
  String _district = '';
  String _street = '';
  String _postalCode = '';
  String _address = '';

  String _northLimit = '';
  String _southLimit = '';
  String _eastLimit = '';
  String _westLimit = '';

  String _advertiserName = '';
  String _advertiserPhone = '';
  String _authorizationNumber = '';
  String _deedNumber = '';
  String _adLicenseNumber = '';
  String _licenseNumber = '';
  String _advertiserNumber = '';
  String _advertiserIdType = '';

  LatLng? location;
  double? latitude;
  double? longitude;
  bool add = true;

  // ---- اختيارات المعلن ----
  bool _isNegotiable = false;
  final PriceDiscount _discount = PriceDiscount();

  int _selectedRoomIndex = 0;
  int _selectedBathroomsIndex = 0;
  int _selectedLounge = 0;
  int _selectedkitchen = 0;

  /// 0 = مفوّض، 1 = مالك
  int _djectivePresenter = 0;
  bool isCheckBoxChecked = false;

  /// في الأرض يكون السعر سعر المتر، ويُعرض معه إجمالي سعر الأرض.
  bool get _isLand => _landTypes.contains(_propertyType.trim());
  String get _priceLabel => _isLand ? 'سعر المتر' : 'price'.tr;
  double get _priceValue => EstateAmount.parse(_price);
  double get _totalPriceValue => EstateAmount.parse(_totalPrice);

  @override
  void initState() {
    super.initState();
    Get.find<AuthController>().getZoneList();
    Get.find<CategoryController>().getFacilitiesList(true);
    Get.find<CategoryController>().getAdvantages(true);
    Get.find<AuthController>().resetBusiness();
    Get.find<AuthController>().getPackageList();
    Get.find<LocationController>().getCategoryList();

    _loadCachedData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _shortDescController.dispose();
    _longDescController.dispose();
    _propertyAgeController.dispose();
    _arPathController.dispose();
    _shortDescFocus.dispose();
    _longDescFocus.dispose();
    _discount.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // تحميل بيانات الرخصة من الكاش
  // ---------------------------------------------------------------------

  Map<String, dynamic> _decodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // بيانات كاش تالفة: نتعامل معها كأنها غير موجودة.
    }
    return <String, dynamic>{};
  }

  String _text(dynamic value) => value?.toString() ?? '';

  /// يدمج أجزاء الحد (الاسم، الوصف، الطول) ويحذف الفراغات الزائدة.
  String _joinParts(List<dynamic> parts) {
    return parts
        .map(_text)
        .where((part) => part.trim().isNotEmpty)
        .join(' ')
        .trim();
  }

  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _decodeMap(prefs.getString('license_data'));
    final data2 = _decodeMap(prefs.getString('license_data2'));
    final loc = data['location'] is Map
        ? Map<String, dynamic>.from(data['location'] as Map)
        : <String, dynamic>{};

    final lat = double.tryParse(_text(loc['latitude']));
    final lng = double.tryParse(_text(loc['longitude']));

    if (!mounted) return;
    setState(() {
      _propertyType = _text(data['propertyType']);
      _advertisementType = _text(data['advertisementType']);
      _space = _text(data['propertyArea']);
      _streetWidth = _text(data['streetWidth']);
      _propertyFace = _text(data['propertyFace']);
      _planNumber = _text(data['planNumber']);
      _price = _text(data['propertyPrice']);
      _totalPrice = _text(data['landTotalPrice']);
      _propertyAgeController.text = _text(data['propertyAge']);

      _advertiserName = _text(data['advertiserName']);
      _advertiserPhone = _text(data['phoneNumber']);
      _deedNumber = _text(data['deedNumber']);
      _adLicenseNumber = _text(data['adLicenseNumber']);
      _authorizationNumber =
          _text(data['brokerageAndMarketingLicenseNumber']);

      _region = _text(loc['region']);
      _regionCode = _text(loc['regionCode']);
      _city = _text(loc['city']);
      _district = _text(loc['district']);
      _street = _text(loc['street']);
      _postalCode = _text(loc['postalCode']);
      if (loc.isNotEmpty) {
        // نفس صيغة العنوان التي كان التطبيق يرسلها سابقًا.
        _address = ' $_region   مدينة  $_city  حي  $_district $_street';
      }

      latitude = lat;
      longitude = lng;
      if (lat != null && lng != null) location = LatLng(lat, lng);

      _northLimit = _joinParts([
        data2['northLimitName'],
        data2['northLimitDescription'],
        data2['northLimitLengthChar'],
      ]);
      _southLimit = _joinParts([
        data2['southLimitName'],
        data2['southLimitDescription'],
        data2['southLimitLengthChar'],
      ]);
      _eastLimit = _joinParts([
        data2['eastLimitName'],
        data2['eastLimitDescription'],
        data2['eastLimitLengthChar'],
      ]);
      _westLimit = _joinParts([
        data2['westLimitName'],
        data2['westLimitDescription'],
        data2['westLimitLengthChar'],
      ]);

      _licenseNumber = prefs.getString('numberLicense') ?? '';
      _advertiserNumber = prefs.getString('advertiserNumber') ?? '';
      _advertiserIdType =
          prefs.getInt('advertiserTypeInput')?.toString() ?? '';
    });
  }

  // ---------------------------------------------------------------------
  // التنقل بين الخطوات
  // ---------------------------------------------------------------------

  void next() {
    if (currentStep < _stepCount) goTo(currentStep + 1);
  }

  void back() {
    if (currentStep > 1) goTo(currentStep - 1);
  }

  void goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => currentStep = step);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _onPrimaryPressed(
      EstateController estateController,
      CategoryController categoryController,
      UserController userController,
      ) {
    FocusScope.of(context).unfocus();

    if (currentStep == 1) {
      if (_price.trim().isEmpty) {
        showCustomSnackBar('enter_price'.tr);
      } else if (_space.trim().isEmpty) {
        showCustomSnackBar('enter_space'.tr);
      } else if (_shortDescController.text.trim().isEmpty) {
        showCustomSnackBar('enter_short_desc'.tr);
        _shortDescFocus.requestFocus();
      } else {
        next();
      }
    } else if (currentStep == 3) {
      if (_djectivePresenter == 0 && _authorizationNumber.trim().isEmpty) {
        showCustomSnackBar('ادخل رقم التفويض');
      } else if (_adLicenseNumber.trim().isEmpty) {
        showCustomSnackBar('ادخل رقم الإعلان'.tr);
      } else {
        next();
      }
    } else if (currentStep == _stepCount) {
      _submit(estateController, categoryController, userController);
    } else {
      next();
    }
  }

  void _submit(
      EstateController estateController,
      CategoryController categoryController,
      UserController userController,
      ) {
    // صيغة القوائم (مفاتيح بعلامات تنصيص ثم toString) مطابقة لما كان
    // التطبيق يرسله، لأن الخادم وشاشات العرض تعتمد عليها.
    final List<Map<String, dynamic>> interests = [];
    final facilities = categoryController.facilitiesList;
    final facilitiesSelected = categoryController.interestSelectedList;
    if (facilities != null && facilitiesSelected != null) {
      for (int index = 0; index < facilities.length; index++) {
        if (index < facilitiesSelected.length && facilitiesSelected[index]) {
          interests.add({
            '"name"': '"${facilities[index].name}"',
            '"image"': '"${facilities[index].image}"',
          });
        }
      }
    }

    final List<Map<String, dynamic>> advan = [];
    final advantages = categoryController.advanList;
    final advantagesSelected = categoryController.advanSelectedList;
    if (advantages != null && advantagesSelected != null) {
      for (int index = 0; index < advantages.length; index++) {
        if (index < advantagesSelected.length && advantagesSelected[index]) {
          advan.add({'"name"': '"${advantages[index].name}"'});
        }
      }
    }

    final String property =
        '[{"name":"حمام", "number":"$_selectedBathroomsIndex"},{"name":"غرف نوم", "number":"$_selectedRoomIndex"},{"name":"صالات", "number":"$_selectedLounge"},{"name":"مطبخ", "number":"$_selectedkitchen"}]';

    final bool hasDiscount = _discount.isActive && _priceValue > 0;

    estateController.addEstate(EstateBody(
      address: _address,
      space: _space.trim(),
      longDescription: _longDescController.text,
      shortDescription: _shortDescController.text.trim(),
      ageEstate: _propertyAgeController.text,
      arPath: _arPathController.text.trim(),
      districts: _district,
      floors: "4545",
      latitude: latitude?.toString() ?? '',
      longitude: longitude?.toString() ?? '',
      near: "near",
      networkType: "$interests",
      ownershipType: _djectivePresenter == 1 ? "مالك" : 'مفوض',
      property: property,
      serviceOffers: "serviceOffers",
      facilities: "$interests",
      territoryId: "1",
      zoneId: _regionCode,
      nationalAddress: "234234",
      user_id: userController.userInfoModel?.id.toString(),
      city: _city,
      otherAdvantages: "$advan",
      interface: "[]",
      streetSpace: _streetWidth,
      price: _price,
      priceNegotiation: _isNegotiable ? "قابل للتفاوض" : "غير قابل للتفاوض",
      buildSpace: '',
      documentNumber: _deedNumber,
      estate_type: _advertiserIdType,
      adNumber: _adLicenseNumber,
      authorization_number: _authorizationNumber,
      feature: "$isCheckBoxChecked",
      propertyFace: _propertyFace,
      deedNumber: _deedNumber,
      categoryName: _propertyType,
      totalPrice: _totalPrice,
      advertisementType: _advertisementType,
      postalCode: _postalCode,
      planNumber: _planNumber,
      northLimit: _northLimit,
      eastLimit: _eastLimit,
      westLimit: _westLimit,
      southLimit: _southLimit,
      licenseNumber: _licenseNumber,
      advertiserNumber: _advertiserNumber,
      idType: _advertiserIdType,
      // التخفيض: السعر الأصلي يبقى في price، وهذان حقلان إضافيان.
      discountPercent:
      hasDiscount ? _discount.percent.toStringAsFixed(2) : '',
      priceAfterDiscount: hasDiscount
          ? EstateAmount.plain(_discount.priceAfter(_priceValue))
          : '',
    ));
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF114B89),
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      titleSpacing: 4,
      leading: Padding(
        padding: const EdgeInsets.all(10),
        child: Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pop(context),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ),
      title: const Text(
        'إضافة عقار',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          fontFamily: 'Tajawal',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);

    if (!Get.find<AuthController>().isLoggedIn()) {
      return Scaffold(appBar: _buildAppBar(), body: NotLoggedInScreen());
    }

    // زر الرجوع في النظام يعيد خطوة واحدة بدل إغلاق النموذج وفقدان ما كُتب.
    // سهم الشريط العلوي يغلق الشاشة كما كان.
    return PopScope(
      canPop: currentStep == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        appBar: _buildAppBar(),
        body: GetBuilder<AuthController>(builder: (authController) {
          return GetBuilder<EstateController>(builder: (estateController) {
            return GetBuilder<CategoryController>(
                builder: (categoryController) {
                  return GetBuilder<UserController>(builder: (userController) {
                    return Column(
                      children: [
                        EstateStepHeader(
                          currentStep: currentStep,
                          titles: _stepTitles,
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            child: _buildStep(
                              p,
                              authController,
                              categoryController,
                              userController,
                            ),
                          ),
                        ),
                        _buildBottomBar(
                          p,
                          estateController,
                          categoryController,
                          userController,
                        ),
                      ],
                    );
                  });
                });
          });
        }),
      ),
    );
  }

  Widget _buildStep(
      EstatePalette p,
      AuthController authController,
      CategoryController categoryController,
      UserController userController,
      ) {
    switch (currentStep) {
      case 1:
        return _buildPropertyStep(p);
      case 2:
        return _buildPriceStep(p, categoryController);
      case 3:
        return _buildAdvertiserStep(p, userController);
      case 4:
        return _buildServicesStep(p, authController);
      default:
        return _buildReviewStep(p, authController);
    }
  }

  Widget _buildBottomBar(
      EstatePalette p,
      EstateController estateController,
      CategoryController categoryController,
      UserController userController,
      ) {
    final bool loading = estateController.isLoading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            if (currentStep > 1) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: loading ? null : back,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.brand,
                    side: BorderSide(color: p.line),
                    minimumSize: const Size.fromHeight(52),
                    shape: shape,
                  ),
                  child: Text(
                    'back'.tr,
                    style: robotoMedium.copyWith(fontSize: 15, color: p.brand),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: loading
                    ? null
                    : () => _onPrimaryPressed(
                  estateController,
                  categoryController,
                  userController,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  foregroundColor: p.onBrand,
                  minimumSize: const Size.fromHeight(52),
                  shape: shape,
                ),
                child: loading
                    ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: p.brand,
                  ),
                )
                    : Text(
                  currentStep == _stepCount ? 'confirm'.tr : 'next'.tr,
                  style: robotoBold.copyWith(
                    fontSize: 15,
                    color: p.onBrand,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الخطوة 1: العقار والموقع
  // ---------------------------------------------------------------------

  Widget _buildPropertyStep(EstatePalette p) {
    return Column(
      children: [
        EstateSectionCard(
          title: 'بيانات العقار',
          icon: Icons.home_work_outlined,
          trailing: const EstateLicenseBadge(),
          child: EstateInfoGrid(
            tiles: [
              EstateInfoTile(label: 'نوع العقار', value: _propertyType),
              EstateInfoTile(label: 'نوع الإعلان', value: _advertisementType),
              EstateInfoTile(
                label: 'space'.tr,
                value: _space.trim().isEmpty ? '' : '$_space م²',
              ),
              EstateInfoTile(
                label: 'عرض الشارع',
                value: _streetWidth.trim().isEmpty ? '' : '$_streetWidth م',
              ),
              EstateInfoTile(label: 'واجهة العقار', value: _propertyFace),
              EstateInfoTile(label: 'المخطط', value: _planNumber),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'وصف الإعلان',
          subtitle: 'أول ما يقرؤه الباحث عن عقار',
          icon: Icons.edit_note_rounded,
          child: Column(
            children: [
              EstateInputField(
                label: 'shot_description'.tr,
                hint: 'enter_shot_description'.tr,
                controller: _shortDescController,
                focusNode: _shortDescFocus,
                nextFocus: _longDescFocus,
                isRequired: true,
              ),
              const SizedBox(height: 16),
              EstateInputField(
                label: 'long_description'.tr,
                hint: 'enter_long_desc'.tr,
                controller: _longDescController,
                focusNode: _longDescFocus,
                maxLines: 4,
              ),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'الموقع',
          icon: Icons.location_on_outlined,
          trailing: const EstateLicenseBadge(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstateInfoTile(label: 'العنوان', value: _displayAddress),
              const SizedBox(height: 14),
              _buildMapPreview(p),
              const SizedBox(height: 16),
              EstateInfoGrid(
                tiles: [
                  EstateInfoTile(label: 'المنطقة', value: _region),
                  EstateInfoTile(label: 'المدينة', value: _city),
                  EstateInfoTile(label: 'الحي', value: _district),
                  EstateInfoTile(label: 'الشارع', value: _street),
                  EstateInfoTile(label: 'كود المنطقة', value: _regionCode),
                  EstateInfoTile(label: 'الرمز البريدي', value: _postalCode),
                ],
              ),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'حدود العقار',
          icon: Icons.crop_free_rounded,
          trailing: const EstateLicenseBadge(),
          child: Column(
            children: [
              EstateBoundaryRow(
                direction: 'الحد الشمالي',
                icon: Icons.north_rounded,
                value: _northLimit,
              ),
              Divider(height: 24, thickness: 1, color: p.line),
              EstateBoundaryRow(
                direction: 'الحد الجنوبي',
                icon: Icons.south_rounded,
                value: _southLimit,
              ),
              Divider(height: 24, thickness: 1, color: p.line),
              EstateBoundaryRow(
                direction: 'الحد الشرقي',
                icon: Icons.east_rounded,
                value: _eastLimit,
              ),
              Divider(height: 24, thickness: 1, color: p.line),
              EstateBoundaryRow(
                direction: 'الحد الغربي',
                icon: Icons.west_rounded,
                value: _westLimit,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// العنوان للعرض فقط، بدون الفراغات المكررة الموجودة في الصيغة المرسلة.
  String get _displayAddress =>
      _address.replaceAll(RegExp(r'\s+'), ' ').trim();

  Widget _buildMapPreview(EstatePalette p) {
    final target = location;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 160,
        width: double.infinity,
        child: target == null
            ? Container(
          color: p.field,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, color: p.muted),
              const SizedBox(height: 6),
              Text(
                'لا توجد إحداثيات لهذا العقار في الرخصة',
                style: robotoRegular.copyWith(
                  fontSize: 12.5,
                  color: p.muted,
                ),
              ),
            ],
          ),
        )
            : GoogleMap(
          initialCameraPosition: CameraPosition(
            target: target,
            zoom: 16.0,
          ),
          markers: {
            Marker(
              markerId: const MarkerId('propertyLocation'),
              position: target,
              infoWindow: const InfoWindow(title: 'موقع العقار'),
            ),
          },
          // معاينة فقط: السحب معطّل حتى لا يتعارض مع تمرير الصفحة.
          scrollGesturesEnabled: false,
          rotateGesturesEnabled: false,
          tiltGesturesEnabled: false,
          zoomControlsEnabled: false,
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الخطوة 2: السعر والمواصفات
  // ---------------------------------------------------------------------

  Widget _buildPriceStep(EstatePalette p, CategoryController controller) {
    return Column(
      children: [
        EstateSectionCard(
          title: 'السعر',
          icon: Icons.payments_outlined,
          trailing: const EstateLicenseBadge(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstateInfoTile(
                label: _priceLabel,
                value: EstateAmount.pretty(_price),
                large: true,
              ),
              if (_isLand) ...[
                Divider(height: 24, thickness: 1, color: p.line),
                EstateInfoTile(
                  label: 'إجمالي سعر الأرض',
                  value: EstateAmount.pretty(_totalPrice),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'التفاوض على السعر',
                style: robotoMedium.copyWith(fontSize: 13, color: p.ink),
              ),
              const SizedBox(height: 8),
              EstateSegmented<bool>(
                options: {
                  true: 'negotiate'.tr,
                  false: 'non_negotiable'.tr,
                },
                value: _isNegotiable,
                onChanged: (value) => setState(() => _isNegotiable = value),
              ),
            ],
          ),
        ),
        PriceDiscountCard(
          discount: _discount,
          basePrice: _priceValue,
          priceLabel: _priceLabel,
          totalPrice: _isLand ? _totalPriceValue : null,
          totalLabel: 'إجمالي سعر الأرض',
        ),
        if (!_isLand) ...[
          EstateSectionCard(
            title: 'مواصفات العقار',
            icon: Icons.meeting_room_outlined,
            child: Column(
              children: [
                EstateCounterTile(
                  label: 'number_rooms'.tr,
                  icon: Icons.bed_outlined,
                  value: _selectedRoomIndex,
                  max: _maxCount,
                  onChanged: (v) => setState(() => _selectedRoomIndex = v),
                ),
                Divider(height: 20, thickness: 1, color: p.line),
                EstateCounterTile(
                  label: 'number_toilets'.tr,
                  icon: Icons.bathtub_outlined,
                  value: _selectedBathroomsIndex,
                  max: _maxCount,
                  onChanged: (v) =>
                      setState(() => _selectedBathroomsIndex = v),
                ),
                Divider(height: 20, thickness: 1, color: p.line),
                EstateCounterTile(
                  label: 'عدد الصالات',
                  icon: Icons.weekend_outlined,
                  value: _selectedLounge,
                  max: _maxCount,
                  onChanged: (v) => setState(() => _selectedLounge = v),
                ),
                Divider(height: 20, thickness: 1, color: p.line),
                EstateCounterTile(
                  label: 'عدد المطابخ',
                  icon: Icons.kitchen_outlined,
                  value: _selectedkitchen,
                  max: _maxCount,
                  onChanged: (v) => setState(() => _selectedkitchen = v),
                ),
                const SizedBox(height: 18),
                EstateInputField(
                  label: 'عمر العقار',
                  hint: 'ادخل عمر العقار',
                  controller: _propertyAgeController,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          _buildFacilitiesCard(controller),
          _buildAdvantagesCard(controller),
        ],
      ],
    );
  }

  Widget _buildFacilitiesCard(CategoryController controller) {
    final facilities = controller.facilitiesList;
    final selected = controller.interestSelectedList;
    if (facilities == null || selected == null || facilities.isEmpty) {
      return const SizedBox.shrink();
    }
    final imageBaseUrl = Get.find<SplashController>()
        .configModel
        ?.baseUrls
        ?.categoryImageUrl ??
        '';

    return EstateSectionCard(
      title: 'إضافة تغطية',
      icon: Icons.wifi_rounded,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (int index = 0; index < facilities.length; index++)
              EstateSelectChip(
                label: '${facilities[index].name}',
                selected: index < selected.length && selected[index],
                onTap: () => controller.addInterestSelection(index),
                leading: CustomImage(
                  image: '$imageBaseUrl/${facilities[index].image}',
                  height: 20,
                  width: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvantagesCard(CategoryController controller) {
    final advantages = controller.advanList;
    final selected = controller.advanSelectedList;
    if (advantages == null || selected == null || advantages.isEmpty) {
      return const SizedBox.shrink();
    }

    return EstateSectionCard(
      title: 'other_advantages'.tr,
      icon: Icons.star_outline_rounded,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (int index = 0; index < advantages.length; index++)
              EstateSelectChip(
                label: '${advantages[index].name ?? ''}',
                selected: index < selected.length && selected[index],
                onTap: () => controller.addAdvantSelection(index),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الخطوة 3: المعلن والترخيص
  // ---------------------------------------------------------------------

  Widget _buildAdvertiserStep(EstatePalette p, UserController userController) {
    // كما في السابق: إن لم يوجد رقم جوال في الرخصة نعرض بيانات الحساب.
    final bool useAccount = _advertiserPhone.trim().isEmpty;
    final String name = useAccount
        ? (userController.userInfoModel?.name ?? '')
        : _advertiserName;
    final String phone = useAccount
        ? (userController.userInfoModel?.phone ?? '')
        : _advertiserPhone;

    return Column(
      children: [
        EstateSectionCard(
          title: 'بيانات المعلن',
          icon: Icons.badge_outlined,
          trailing: const EstateLicenseBadge(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstateInfoTile(label: 'advertiser_name'.tr, value: name),
              Divider(height: 24, thickness: 1, color: p.line),
              EstateInfoGrid(
                tiles: [
                  EstateInfoTile(label: 'phone'.tr, value: phone),
                  EstateInfoTile(
                    label: 'هوية المعلن',
                    value: _advertiserNumber,
                  ),
                ],
              ),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'نوع المعلن',
          icon: Icons.verified_user_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstateSegmented<int>(
                options: {0: 'authorized'.tr, 1: 'owner'.tr},
                value: _djectivePresenter,
                onChanged: (value) =>
                    setState(() => _djectivePresenter = value),
              ),
              if (_djectivePresenter == 0) ...[
                const SizedBox(height: 16),
                EstateInfoTile(
                  label: 'authorization_number'.tr,
                  value: _authorizationNumber,
                ),
              ],
            ],
          ),
        ),
        EstateSectionCard(
          title: 'الترخيص والملكية',
          icon: Icons.description_outlined,
          trailing: const EstateLicenseBadge(),
          child: EstateInfoGrid(
            tiles: [
              EstateInfoTile(
                label: 'رقم رخصة الإعلان',
                value: _adLicenseNumber,
              ),
              EstateInfoTile(
                label: 'رقم وثيقة الملكية',
                value: _deedNumber,
              ),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'جولة افتراضية',
          subtitle: 'اختياري',
          icon: Icons.view_in_ar_outlined,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _arPathController,
            builder: (context, value, _) {
              final bool hasLink = value.text.trim().isNotEmpty;
              return EstateInputField(
                label: 'رابط الجولة',
                hint: 'enter_virtual_tour_link'.tr,
                controller: _arPathController,
                keyboardType: TextInputType.url,
                suffix: TextButton(
                  onPressed: hasLink
                      ? () => _showWebViewDialog(context, value.text.trim())
                      : null,
                  child: const Text('معاينة'),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showWebViewDialog(BuildContext context, String url) {
    final String fullUrl = url.contains('://') ? url : 'https://$url';
    final Uri? uri = Uri.tryParse(fullUrl);
    if (uri == null) {
      showCustomSnackBar('رابط الجولة غير صحيح');
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final controller = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..loadRequest(uri);
        return AlertDialog(
          title: const Text('معاينة الجولة الافتراضية'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: WebViewWidget(controller: controller),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // الخطوة 4: خدمات أبعاد
  // ---------------------------------------------------------------------

  Widget _buildServicesStep(EstatePalette p, AuthController authController) {
    if (authController.businessPlanStatus == 'complete') {
      return SuccessWidget();
    }

    final bool isArabic = Get.locale?.languageCode == 'ar';
    final config = Get.find<SplashController>().configModel;
    final String html =
        (isArabic ? config?.featureAr : config?.feature) ?? '';

    return Column(
      children: [
        EstateSectionCard(
          title: 'dimension_services_request'.tr,
          icon: Icons.support_agent_outlined,
          child: HtmlWidget(html),
        ),
        _ChoiceTile(
          title: 'yes_want'.tr,
          subtitle: 'i_agree_with'.tr,
          selected: isCheckBoxChecked,
          onTap: () => setState(() => isCheckBoxChecked = true),
        ),
        const SizedBox(height: 10),
        _ChoiceTile(
          title: 'i_dont_want'.tr,
          selected: !isCheckBoxChecked,
          onTap: () => setState(() => isCheckBoxChecked = false),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // الخطوة 5: المراجعة
  // ---------------------------------------------------------------------

  Widget _buildReviewStep(EstatePalette p, AuthController authController) {
    if (authController.businessPlanStatus == 'complete') {
      return SuccessWidget();
    }

    final double base = _priceValue;
    final bool hasDiscount = _discount.isActive && base > 0;

    return Column(
      children: [
        _buildReviewSummary(p, base, hasDiscount),
        EstateSectionCard(
          title: 'بيانات الإعلان',
          icon: Icons.home_work_outlined,
          trailing: _editButton(p, 1),
          child: Column(
            children: [
              _ReviewRow(label: 'نوع الاعلان', value: _advertisementType),
              _ReviewRow(
                label: 'space'.tr,
                value: _space.trim().isEmpty ? '' : '$_space م²',
              ),
              _ReviewRow(
                label: 'shot_description'.tr,
                value: _shortDescController.text,
              ),
              if (_longDescController.text.trim().isNotEmpty)
                _ReviewRow(
                  label: 'long_description'.tr,
                  value: _longDescController.text,
                ),
            ],
          ),
        ),
        EstateSectionCard(
          title: 'السعر',
          icon: Icons.payments_outlined,
          trailing: _editButton(p, 2),
          child: Column(
            children: [
              _ReviewRow(
                label: _priceLabel,
                value: EstateAmount.pretty(_price),
              ),
              if (_isLand)
                _ReviewRow(
                  label: 'اجمالي سعر الارض',
                  value: EstateAmount.pretty(_totalPrice),
                ),
              if (hasDiscount) ...[
                _ReviewRow(
                  label: 'نسبة التخفيض',
                  value: '${_discount.percentLabel}%',
                ),
                _ReviewRow(
                  label: '$_priceLabel بعد التخفيض',
                  value: EstateAmount.withCurrency(_discount.priceAfter(base)),
                ),
                if (_isLand && _totalPriceValue > 0)
                  _ReviewRow(
                    label: 'الإجمالي بعد التخفيض',
                    value: EstateAmount.withCurrency(
                      _discount.scale(_totalPriceValue, base),
                    ),
                  ),
              ],
              _ReviewRow(
                label: 'التفاوض',
                value: _isNegotiable ? 'negotiate'.tr : 'non_negotiable'.tr,
              ),
            ],
          ),
        ),
        if (!_isLand)
          EstateSectionCard(
            title: 'مواصفات العقار',
            icon: Icons.meeting_room_outlined,
            trailing: _editButton(p, 2),
            child: Column(
              children: [
                _ReviewRow(
                  label: 'number_rooms'.tr,
                  value: '$_selectedRoomIndex',
                ),
                _ReviewRow(
                  label: 'number_toilets'.tr,
                  value: '$_selectedBathroomsIndex',
                ),
                _ReviewRow(label: 'عدد الصالات', value: '$_selectedLounge'),
                _ReviewRow(label: 'عدد المطابخ', value: '$_selectedkitchen'),
                _ReviewRow(
                  label: 'عمر العقار',
                  value: _propertyAgeController.text,
                ),
              ],
            ),
          ),
        EstateSectionCard(
          title: 'المعلن',
          icon: Icons.badge_outlined,
          trailing: _editButton(p, 3),
          child: Column(
            children: [
              _ReviewRow(
                label: 'نوع المعلن',
                value: _djectivePresenter == 1 ? 'owner'.tr : 'authorized'.tr,
              ),
              _ReviewRow(label: 'رقم رخصة الإعلان', value: _adLicenseNumber),
            ],
          ),
        ),
        ConfirmMapView(
          fromView: true,
          lat: latitude,
          lot: longitude,
          add: add,
        ),
      ],
    );
  }

  /// ملخص أعلى صفحة المراجعة: نوع العقار، العنوان، والسعر النهائي.
  Widget _buildReviewSummary(EstatePalette p, double base, bool hasDiscount) {
    const Color onNavy = Colors.white;
    final Color onNavyMuted = Colors.white.withValues(alpha: 0.72);
    final String headline = [_propertyType, _advertisementType]
        .where((part) => part.trim().isNotEmpty)
        .join('، ');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF114B89),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headline.isNotEmpty)
            Text(
              headline,
              style: robotoBold.copyWith(fontSize: 17, color: onNavy),
            ),
          if (_displayAddress.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _displayAddress,
                style: robotoRegular.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  color: onNavyMuted,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            hasDiscount ? '$_priceLabel بعد التخفيض' : _priceLabel,
            style: robotoRegular.copyWith(fontSize: 12, color: onNavyMuted),
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                hasDiscount
                    ? EstateAmount.withCurrency(_discount.priceAfter(base))
                    : EstateAmount.pretty(_price),
                style: robotoBold.copyWith(fontSize: 24, color: onNavy),
              ),
              if (hasDiscount) ...[
                Text(
                  EstateAmount.withCurrency(base),
                  style: robotoRegular.copyWith(
                    fontSize: 13,
                    color: onNavyMuted,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: onNavyMuted,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'خصم ${_discount.percentLabel}%',
                    style: robotoBold.copyWith(
                      fontSize: 12,
                      color: EstatePalette.light.sale,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _editButton(EstatePalette p, int step) {
    return TextButton.icon(
      onPressed: () => goTo(step),
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        visualDensity: VisualDensity.compact,
      ),
      icon: const Icon(Icons.edit_outlined, size: 16),
      label: const Text('تعديل'),
    );
  }
}

// ---------------------------------------------------------------------------
// عناصر خاصة بهذه الشاشة
// ---------------------------------------------------------------------------

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final text = value.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: robotoRegular.copyWith(fontSize: 13, color: p.muted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text.isEmpty ? '—' : text,
              style: robotoMedium.copyWith(
                fontSize: 14,
                height: 1.4,
                color: text.isEmpty ? p.muted : p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.brandSoft : p.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? p.brand : p.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? p.brand : p.muted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: robotoMedium.copyWith(
                          fontSize: 14.5,
                          color: p.ink,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle!,
                            style: robotoRegular.copyWith(
                              fontSize: 12,
                              color: p.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// عناصر الواجهة: الألوان، عرض التفاصيل، حقل الإدخال، العدّادات والشرائح
// ===========================================================================

// ---------------------------------------------------------------------------
// الألوان
// ---------------------------------------------------------------------------

@immutable
class EstatePalette {
  const EstatePalette({
    required this.brand,
    required this.accent,
    required this.onBrand,
    required this.brandSoft,
    required this.canvas,
    required this.surface,
    required this.field,
    required this.line,
    required this.ink,
    required this.muted,
    required this.success,
    required this.successSoft,
    required this.sale,
    required this.saleSoft,
    required this.warn,
    required this.warnSoft,
  });

  final Color brand;
  final Color accent;
  final Color onBrand;
  final Color brandSoft;
  final Color canvas;
  final Color surface;
  final Color field;
  final Color line;
  final Color ink;
  final Color muted;
  final Color success;
  final Color successSoft;
  final Color sale;
  final Color saleSoft;
  final Color warn;
  final Color warnSoft;

  static const EstatePalette light = EstatePalette(
    brand: Color(0xFF114B89),
    accent: Color(0xFF0F5BD7),
    onBrand: Color(0xFFFFFFFF),
    brandSoft: Color(0xFFEAF2FB),
    canvas: Color(0xFFF4F6F9),
    surface: Color(0xFFFFFFFF),
    field: Color(0xFFF7F9FC),
    line: Color(0xFFE1E7EF),
    ink: Color(0xFF14233A),
    muted: Color(0xFF66758C),
    success: Color(0xFF0E7A55),
    successSoft: Color(0xFFE4F4EC),
    sale: Color(0xFFC8372D),
    saleSoft: Color(0xFFFDF0EE),
    warn: Color(0xFF9A6200),
    warnSoft: Color(0xFFFFF5DF),
  );

  static const EstatePalette dark = EstatePalette(
    brand: Color(0xFF8DB8F2),
    accent: Color(0xFF8DB8F2),
    onBrand: Color(0xFF0B1B30),
    brandSoft: Color(0xFF1A2B44),
    canvas: Color(0xFF0F1622),
    surface: Color(0xFF172132),
    field: Color(0xFF1C283B),
    line: Color(0xFF2A384F),
    ink: Color(0xFFE8EEF7),
    muted: Color(0xFF94A3B8),
    success: Color(0xFF5FD0A3),
    successSoft: Color(0xFF12352A),
    sale: Color(0xFFFF8A7E),
    saleSoft: Color(0xFF3A1D1B),
    warn: Color(0xFFF2C063),
    warnSoft: Color(0xFF3A2E12),
  );

  static EstatePalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

// ---------------------------------------------------------------------------
// المبالغ
// ---------------------------------------------------------------------------

class EstateAmount {
  EstateAmount._();

  static final NumberFormat _display = NumberFormat('#,##0.##', 'en');
  static final NumberFormat _integer = NumberFormat('#,##0', 'en');

  /// يُبقي الأرقام والفاصلة العشرية فقط، ويحوّل الأرقام العربية والفارسية
  /// إلى لاتينية. "١٬٢٥٠٬٠٠٠ ريال" تصبح "1250000".
  static String normalize(String raw) {
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.writeCharCode(rune);
      } else if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(rune - 0x0660 + 0x30);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(rune - 0x06F0 + 0x30);
      } else if (rune == 0x2E || rune == 0x066B) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  static double parse(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    return double.tryParse(normalize(raw)) ?? 0;
  }

  /// 1250000 تصبح "1,250,000"
  static String format(num value) => _display.format(value);

  static String formatInteger(int value) => _integer.format(value);

  static String withCurrency(num value) => '${format(value)} ر.س';

  /// صيغة الإرسال للخادم: بدون فواصل، وبدون أصفار عشرية زائدة.
  static String plain(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }

  /// يعرض نص السعر الخام القادم من الرخصة بشكل مقروء؛ وإن لم يكن رقمًا
  /// يُعاد كما هو.
  static String pretty(String raw) {
    final value = parse(raw);
    if (value <= 0) return raw.trim();
    return withCurrency(value);
  }
}

/// يضيف فواصل الآلاف أثناء الكتابة، ويسمح بخانتين عشريتين.
class EstateAmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    final normalized = EstateAmount.normalize(newValue.text);
    if (normalized.isEmpty) return const TextEditingValue();

    final dot = normalized.indexOf('.');
    var integerPart = dot == -1 ? normalized : normalized.substring(0, dot);
    final String? fraction =
    dot == -1 ? null : normalized.substring(dot + 1).replaceAll('.', '');

    if (integerPart.length > 12) integerPart = integerPart.substring(0, 12);

    var text = integerPart.isEmpty
        ? '0'
        : EstateAmount.formatInteger(int.parse(integerPart));
    if (fraction != null) {
      text += '.${fraction.length > 2 ? fraction.substring(0, 2) : fraction}';
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ---------------------------------------------------------------------------
// رأس الخطوات
// ---------------------------------------------------------------------------

class EstateStepHeader extends StatelessWidget {
  const EstateStepHeader({
    super.key,
    required this.currentStep,
    required this.titles,
  });

  /// يبدأ من 1
  final int currentStep;
  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final index = (currentStep - 1).clamp(0, titles.length - 1).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الخطوة ${index + 1} من ${titles.length}',
            style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
          ),
          const SizedBox(height: 2),
          Text(
            titles[index],
            style: robotoBold.copyWith(fontSize: 18, color: p.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < titles.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= index ? p.brand : p.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// بطاقة القسم
// ---------------------------------------------------------------------------

class EstateSectionCard extends StatelessWidget {
  const EstateSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: p.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: robotoBold.copyWith(fontSize: 15, color: p.ink),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: robotoRegular.copyWith(
                            fontSize: 12,
                            color: p.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// شارة توضّح أن بيانات القسم مأخوذة من رخصة الإعلان ولا تُعدَّل هنا.
class EstateLicenseBadge extends StatelessWidget {
  const EstateLicenseBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: p.successSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 13, color: p.success),
          const SizedBox(width: 4),
          Text(
            'من الرخصة',
            style: robotoMedium.copyWith(fontSize: 11, color: p.success),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عرض التفاصيل (بديل الحقول المعطّلة)
// ---------------------------------------------------------------------------

class EstateInfoTile extends StatelessWidget {
  const EstateInfoTile({
    super.key,
    required this.label,
    required this.value,
    this.large = false,
  });

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final text = value.trim();
    final hasValue = text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
        ),
        const SizedBox(height: 4),
        Text(
          hasValue ? text : '—',
          style: (large ? robotoBold : robotoMedium).copyWith(
            fontSize: large ? 20 : 14.5,
            height: 1.35,
            color: hasValue ? p.ink : p.muted,
          ),
        ),
      ],
    );
  }
}

/// يرتّب عناصر التفاصيل في أعمدة متساوية يفصل بين صفوفها خط رفيع.
class EstateInfoGrid extends StatelessWidget {
  const EstateInfoGrid({super.key, required this.tiles, this.columns = 2});

  final List<Widget> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final rows = <Widget>[];

    for (int start = 0; start < tiles.length; start += columns) {
      if (start > 0) {
        rows.add(Divider(height: 24, thickness: 1, color: p.line));
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int col = 0; col < columns; col++) ...[
              if (col > 0) const SizedBox(width: 12),
              Expanded(
                child: start + col < tiles.length
                    ? tiles[start + col]
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

/// صف لأحد حدود العقار: أيقونة الاتجاه ثم الوصف.
class EstateBoundaryRow extends StatelessWidget {
  const EstateBoundaryRow({
    super.key,
    required this.direction,
    required this.icon,
    required this.value,
  });

  final String direction;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final text = value.trim();
    final hasValue = text.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: p.field, shape: BoxShape.circle),
          child: Icon(icon, size: 17, color: p.brand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                direction,
                style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
              ),
              const SizedBox(height: 2),
              Text(
                hasValue ? text : '—',
                style: robotoMedium.copyWith(
                  fontSize: 14.5,
                  height: 1.35,
                  color: hasValue ? p.ink : p.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// حقل الإدخال
// ---------------------------------------------------------------------------

class EstateInputField extends StatelessWidget {
  const EstateInputField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.focusNode,
    this.nextFocus,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.isRequired = false,
    this.suffix,
    this.suffixText,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? errorText;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final TextInputType keyboardType;
  final int maxLines;
  final bool isRequired;
  final Widget? suffix;
  final String? suffixText;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: robotoMedium.copyWith(fontSize: 13, color: p.ink),
            children: [
              if (isRequired)
                TextSpan(text: ' *', style: TextStyle(color: p.sale)),
            ],
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
          maxLines: maxLines,
          minLines: maxLines > 1 ? maxLines : null,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          textInputAction: maxLines > 1
              ? TextInputAction.newline
              : (nextFocus != null
              ? TextInputAction.next
              : TextInputAction.done),
          onSubmitted: (_) {
            if (nextFocus != null) {
              FocusScope.of(context).requestFocus(nextFocus);
            }
          },
          cursorColor: p.accent,
          style: robotoRegular.copyWith(
            fontSize: 15,
            height: 1.4,
            color: p.ink,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: robotoRegular.copyWith(fontSize: 14, color: p.muted),
            helperText: helper,
            helperMaxLines: 2,
            helperStyle: robotoRegular.copyWith(fontSize: 12, color: p.muted),
            errorText: errorText,
            errorMaxLines: 2,
            isDense: true,
            filled: true,
            fillColor: p.field,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            suffixIcon: suffix,
            suffixText: suffixText,
            suffixStyle: robotoMedium.copyWith(fontSize: 13, color: p.muted),
            border: border(p.line),
            enabledBorder: border(p.line),
            focusedBorder: border(p.accent, 1.5),
            errorBorder: border(p.sale),
            focusedErrorBorder: border(p.sale, 1.5),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// اختيار من خيارين أو أكثر
// ---------------------------------------------------------------------------

class EstateSegmented<T> extends StatelessWidget {
  const EstateSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  /// القيمة ثم النص الظاهر، بترتيب العرض.
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.field,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          for (final option in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: option.key == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(option.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: option.key == value
                          ? p.brand
                          : p.brand.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      option.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: robotoMedium.copyWith(
                        fontSize: 13.5,
                        color: option.key == value ? p.onBrand : p.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عدّاد (غرف، حمامات ...)
// ---------------------------------------------------------------------------

class EstateCounterTile extends StatelessWidget {
  const EstateCounterTile({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 8,
  });

  final String label;
  final IconData icon;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: p.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: robotoMedium.copyWith(fontSize: 14, color: p.ink),
          ),
        ),
        EstateRoundButton(
          icon: Icons.remove_rounded,
          semanticLabel: 'إنقاص $label',
          onTap: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 38,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: robotoBold.copyWith(fontSize: 17, color: p.ink),
          ),
        ),
        EstateRoundButton(
          icon: Icons.add_rounded,
          semanticLabel: 'زيادة $label',
          onTap: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class EstateRoundButton extends StatelessWidget {
  const EstateRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        color: enabled ? p.brandSoft : p.field,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled ? p.brand : p.muted.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريحة اختيار
// ---------------------------------------------------------------------------

class EstateSelectChip extends StatelessWidget {
  const EstateSelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.brand : p.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.brand : p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 6),
                ] else if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: p.onBrand),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: robotoMedium.copyWith(
                      fontSize: 13,
                      color: selected ? p.onBrand : p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// تنبيه داخل الصفحة
// ---------------------------------------------------------------------------

enum EstateNoticeTone { info, warning }

class EstateNotice extends StatelessWidget {
  const EstateNotice({
    super.key,
    required this.text,
    this.tone = EstateNoticeTone.info,
  });

  final String text;
  final EstateNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final isWarning = tone == EstateNoticeTone.warning;
    final foreground = isWarning ? p.warn : p.muted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isWarning ? p.warnSoft : p.field,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isWarning
                  ? Icons.warning_amber_rounded
                  : Icons.info_outline_rounded,
              size: 16,
              color: foreground,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: robotoRegular.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: isWarning ? p.warn : p.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// تخفيض السعر
// ===========================================================================

/// حالة التخفيض. تُحفظ في الشاشة الأم حتى لا تضيع عند التنقل بين الخطوات.
class PriceDiscount extends ChangeNotifier {
  static const double maxPercent = 90;
  static const double highPercent = 50;
  static const List<int> quickPercents = [5, 10, 15, 20, 25, 30];

  bool _enabled = false;
  double _percent = 0;

  /// السعر الذي كتبه المستخدم حرفيًا (إن وُجد) حتى لا يتغيّر بسبب التقريب.
  double? _exactFinal;

  bool get enabled => _enabled;

  /// النسبة الفعلية؛ صفر ما دام التخفيض غير مفعّل.
  double get percent => _enabled ? _percent : 0;

  bool get isActive => _enabled && _percent > 0;

  bool get isHigh => isActive && _percent >= highPercent;

  /// "10" أو "12.5" بدون أصفار زائدة.
  String get percentLabel {
    final value = percent;
    final rounded = (value * 10).roundToDouble() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
  }

  void setPercent(double value) {
    _percent = value.clamp(0, maxPercent).toDouble();
    _exactFinal = null;
    notifyListeners();
  }

  /// يضبط التخفيض انطلاقًا من السعر النهائي المطلوب.
  /// يعيد false إن لم يكن السعر صالحًا (ليس أقل من الأصلي، أو التخفيض
  /// يتجاوز الحد الأقصى) ولا يغيّر شيئًا في هذه الحالة.
  bool setFinalPrice(double finalPrice, double basePrice) {
    if (basePrice <= 0 || finalPrice <= 0 || finalPrice >= basePrice) {
      return false;
    }
    final percent = (1 - finalPrice / basePrice) * 100;
    if (percent > maxPercent) return false;

    _percent = percent;
    _exactFinal = finalPrice;
    notifyListeners();
    return true;
  }

  double priceAfter(double basePrice) {
    if (!isActive || basePrice <= 0) return basePrice;
    return _exactFinal ?? _round2(basePrice * (1 - _percent / 100));
  }

  /// يطبّق نفس نسبة التخفيض على مبلغ آخر (مثل إجمالي سعر الأرض).
  double scale(double amount, double basePrice) {
    if (!isActive || basePrice <= 0) return amount;
    return _round2(amount * priceAfter(basePrice) / basePrice);
  }

  double saving(double basePrice) => basePrice - priceAfter(basePrice);

  static double _round2(double value) => (value * 100).roundToDouble() / 100;
}

class PriceDiscountCard extends StatefulWidget {
  const PriceDiscountCard({
    super.key,
    required this.discount,
    required this.basePrice,
    required this.priceLabel,
    this.totalPrice,
    this.totalLabel,
  });

  final PriceDiscount discount;

  /// السعر الأصلي (أو سعر المتر في الأراضي).
  final double basePrice;

  /// "السعر" أو "سعر المتر".
  final String priceLabel;

  /// إجمالي سعر الأرض، يُعرض مع التخفيض نفسه إن وُجد.
  final double? totalPrice;
  final String? totalLabel;

  @override
  State<PriceDiscountCard> createState() => _PriceDiscountCardState();
}

class _PriceDiscountCardState extends State<PriceDiscountCard> {
  final TextEditingController _finalController = TextEditingController();
  final FocusNode _finalFocus = FocusNode();
  String? _finalError;

  @override
  void initState() {
    super.initState();
    widget.discount.addListener(_onDiscountChanged);
    _finalFocus.addListener(_onFocusChanged);
    _syncField();
  }

  @override
  void didUpdateWidget(covariant PriceDiscountCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.discount != widget.discount) {
      oldWidget.discount.removeListener(_onDiscountChanged);
      widget.discount.addListener(_onDiscountChanged);
    }
    if (oldWidget.basePrice != widget.basePrice) {
      // تغيير نص الحقل أثناء البناء غير مسموح، لذا يؤجَّل لما بعد الإطار.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_finalFocus.hasFocus) _syncField();
      });
    }
  }

  @override
  void dispose() {
    widget.discount.removeListener(_onDiscountChanged);
    _finalFocus.removeListener(_onFocusChanged);
    _finalFocus.dispose();
    _finalController.dispose();
    super.dispose();
  }

  /// يجعل حقل "السعر بعد التخفيض" مطابقًا للحالة الحالية.
  void _syncField() {
    final discount = widget.discount;
    final text = discount.isActive
        ? EstateAmount.format(discount.priceAfter(widget.basePrice))
        : '';
    if (_finalController.text != text) _finalController.text = text;
  }

  void _onDiscountChanged() {
    if (!mounted || _finalFocus.hasFocus) return;
    _syncField();
    if (_finalError != null) setState(() => _finalError = null);
  }

  void _onFocusChanged() {
    if (_finalFocus.hasFocus || !mounted) return;

    // عند مغادرة الحقل: إن كان المكتوب غير صالح نوضّح السبب ونعيد الحقل
    // إلى السعر المعتمد حاليًا.
    final typed = EstateAmount.parse(_finalController.text);
    final base = widget.basePrice;
    String? error;
    if (typed > 0 && base > 0) {
      if (typed >= base) {
        error = 'اكتب سعرًا أقل من ${EstateAmount.withCurrency(base)}';
      } else if ((1 - typed / base) * 100 > PriceDiscount.maxPercent) {
        error = 'أقصى تخفيض ${PriceDiscount.maxPercent.toStringAsFixed(0)}%';
      }
    }
    _syncField();
    setState(() => _finalError = error);
  }

  void _onFinalTyped(String text) {
    if (_finalError != null) setState(() => _finalError = null);

    final typed = EstateAmount.parse(text);
    if (typed <= 0) {
      widget.discount.setPercent(0);
      return;
    }
    // القيم غير الصالحة أثناء الكتابة (كأول خانة من الرقم) تُتجاهل بصمت،
    // ويُعرض الخطأ فقط عند مغادرة الحقل.
    widget.discount.setFinalPrice(typed, widget.basePrice);
  }

  void _applyPercent(double value) {
    // إن كان المستخدم يكتب في الحقل ثم انتقل للشريط/الشرائح، نمسح ما كتبه
    // حتى لا يُعرض خطأ عن قيمة تخلّى عنها؛ الحقل يُملأ من جديد بعد المغادرة.
    if (_finalFocus.hasFocus) {
      _finalController.clear();
      _finalFocus.unfocus();
    }
    widget.discount.setPercent(value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.discount,
      builder: (context, _) => _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final p = EstatePalette.of(context);
    final discount = widget.discount;
    final hasPrice = widget.basePrice > 0;
    final open = discount.enabled && hasPrice;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: discount.isActive ? p.sale : p.line,
            width: discount.isActive ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: hasPrice
                  ? () => discount.setEnabled(!discount.enabled)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.saleSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.sell_outlined, size: 19, color: p.sale),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تخفيض على السعر',
                            style: robotoBold.copyWith(
                              fontSize: 15,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            discount.isActive
                                ? 'خصم ${discount.percentLabel}% مفعّل'
                                : 'اختياري: اعرض العقار بسعر أقل من سعره الأصلي',
                            style: robotoRegular.copyWith(
                              fontSize: 12,
                              color: discount.isActive ? p.sale : p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: open,
                      activeTrackColor: p.sale,
                      onChanged: hasPrice ? discount.setEnabled : null,
                    ),
                  ],
                ),
              ),
            ),
            if (!hasPrice)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: EstateNotice(
                  text: 'لا يمكن إضافة تخفيض لأن سعر العقار غير متوفر '
                      'في رخصة الإعلان.',
                ),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _buildBody(context, p),
              )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, EstatePalette p) {
    final discount = widget.discount;
    final percent = discount.percent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPreview(p),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'نسبة التخفيض',
                style: robotoMedium.copyWith(fontSize: 13, color: p.ink),
              ),
            ),
            Text(
              '${discount.percentLabel}%',
              style: robotoBold.copyWith(
                fontSize: 16,
                color: discount.isActive ? p.sale : p.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final quick in PriceDiscount.quickPercents)
              EstateSelectChip(
                label: '$quick%',
                selected: percent == quick,
                onTap: () => _applyPercent(quick.toDouble()),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            EstateRoundButton(
              icon: Icons.remove_rounded,
              semanticLabel: 'إنقاص النسبة',
              onTap: percent > 0
                  ? () => _applyPercent((percent - 1).ceilToDouble())
                  : null,
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: p.sale,
                  inactiveTrackColor: p.line,
                  thumbColor: p.sale,
                  overlayColor: p.sale.withValues(alpha: 0.12),
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                ),
                child: Slider(
                  value: percent.clamp(0, PriceDiscount.maxPercent).toDouble(),
                  min: 0,
                  max: PriceDiscount.maxPercent,
                  divisions: PriceDiscount.maxPercent.toInt(),
                  semanticFormatterCallback: (value) =>
                  '${value.round()} بالمئة',
                  onChanged: (value) => _applyPercent(value.roundToDouble()),
                ),
              ),
            ),
            EstateRoundButton(
              icon: Icons.add_rounded,
              semanticLabel: 'زيادة النسبة',
              onTap: percent < PriceDiscount.maxPercent
                  ? () => _applyPercent((percent + 1).floorToDouble())
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        EstateInputField(
          label: 'أو اكتب ${widget.priceLabel} بعد التخفيض',
          hint: EstateAmount.format(widget.basePrice),
          helper: 'نحسب النسبة تلقائيًا من السعر الذي تكتبه.',
          errorText: _finalError,
          controller: _finalController,
          focusNode: _finalFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [EstateAmountFormatter()],
          suffixText: 'ر.س',
          onChanged: _onFinalTyped,
        ),
        if (discount.isHigh) ...[
          const SizedBox(height: 12),
          EstateNotice(
            tone: EstateNoticeTone.warning,
            text: 'خصم ${discount.percentLabel}% نسبة مرتفعة. '
                'راجع السعر الجديد قبل المتابعة.',
          ),
        ],
        const SizedBox(height: 12),
        const EstateNotice(
          text: 'السعر الأصلي يبقى محفوظًا كما في رخصة الإعلان، '
              'ويُحفظ السعر بعد التخفيض بجانبه.',
        ),
      ],
    );
  }

  /// معاينة مباشرة: السعر القديم مشطوبًا، السعر الجديد، ومقدار التوفير.
  Widget _buildPreview(EstatePalette p) {
    final discount = widget.discount;
    final base = widget.basePrice;
    final active = discount.isActive;
    final total = widget.totalPrice ?? 0;

    final struck = robotoRegular.copyWith(
      fontSize: 13,
      color: p.muted,
      decoration: TextDecoration.lineThrough,
      decorationColor: p.muted,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: active ? p.saleSoft : p.field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  active
                      ? '${widget.priceLabel} بعد التخفيض'
                      : widget.priceLabel,
                  style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
                ),
              ),
              if (active)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.sale,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'خصم ${discount.percentLabel}%',
                    style: robotoBold.copyWith(fontSize: 12, color: p.surface),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (active) Text(EstateAmount.withCurrency(base), style: struck),
          Text(
            EstateAmount.withCurrency(discount.priceAfter(base)),
            style: robotoBold.copyWith(fontSize: 24, height: 1.3, color: p.ink),
          ),
          const SizedBox(height: 4),
          Text(
            active
                ? 'يوفّر المشتري ${EstateAmount.withCurrency(discount.saving(base))}'
                : 'اختر نسبة من الأسفل أو اكتب السعر الجديد.',
            style: active
                ? robotoMedium.copyWith(fontSize: 12.5, color: p.success)
                : robotoRegular.copyWith(fontSize: 12.5, color: p.muted),
          ),
          if (total > 0) ...[
            Divider(height: 24, thickness: 1, color: p.line),
            Text(
              widget.totalLabel ?? 'الإجمالي',
              style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  EstateAmount.withCurrency(discount.scale(total, base)),
                  style: robotoBold.copyWith(fontSize: 15, color: p.ink),
                ),
                if (active) Text(EstateAmount.withCurrency(total), style: struck),
              ],
            ),
          ],
        ],
      ),
    );
  }
}