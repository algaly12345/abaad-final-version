import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:abaad_flutter/shared/widgets/not_logged_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ===========================================================================
// أنواع الترخيص وقواعد التحقق
// ===========================================================================

/// نوع ترخيص الإعلان العقاري.
enum AdLicenseSource {
  /// مباشر: من خلال منصة الهيئة العامة للعقار.
  direct,

  /// غير مباشر: من خلال منصات أخرى.
  indirect,
}

extension AdLicenseSourceX on AdLicenseSource {
  /// القيمة المحفوظة في SharedPreferences ('license_source').
  String get key => this == AdLicenseSource.direct ? 'direct' : 'indirect';

  String get titleKey =>
      this == AdLicenseSource.direct ? 'license_direct_title' : 'license_indirect_title';

  String get descKey =>
      this == AdLicenseSource.direct ? 'license_direct_desc' : 'license_indirect_desc';

  IconData get icon =>
      this == AdLicenseSource.direct ? Icons.apartment_rounded : Icons.language_rounded;

  /// بداية رقم رخصة الإعلان:
  /// مباشر + فرد = 71، وكل الحالات الأخرى = 72.
  String licensePrefix({required bool establishment}) =>
      this == AdLicenseSource.direct && !establishment ? '71' : '72';
}

/// بداية رقم المعلن: الهوية الوطنية 1، والرقم الموحد للمنشأة 70.
String _idPrefix({required bool establishment}) => establishment ? '70' : '1';

// ===========================================================================
// الخط والألوان
// ===========================================================================

/// خط الشاشة. إن لم يكن مضافًا في pubspec.yaml يُستخدم الخط الافتراضي بلا خطأ.
const String _font = 'IBMPlexSansArabic';

class _Palette {
  const _Palette._({
    required this.brand,
    required this.brandSoft,
    required this.canvas,
    required this.surface,
    required this.field,
    required this.line,
    required this.ink,
    required this.muted,
  });

  final Color brand;
  final Color brandSoft;
  final Color canvas;
  final Color surface;
  final Color field;
  final Color line;
  final Color ink;
  final Color muted;

  static _Palette of(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const _Palette._(
      brand: Color(0xFF7FB0FF),
      brandSoft: Color(0xFF18294A),
      canvas: Color(0xFF0E1522),
      surface: Color(0xFF162133),
      field: Color(0xFF1B283C),
      line: Color(0xFF2A3A52),
      ink: Color(0xFFE8EEF7),
      muted: Color(0xFF94A3B8),
    )
        : const _Palette._(
      brand: Color(0xFF1F63D6),
      brandSoft: Color(0xFFEEF4FF),
      canvas: Color(0xFFF5F8FC),
      surface: Color(0xFFFFFFFF),
      field: Color(0xFFFFFFFF),
      line: Color(0xFFDCE4EF),
      ink: Color(0xFF0F2547),
      muted: Color(0xFF6B7A90),
    );
  }
}

TextStyle _text(double size, FontWeight weight, Color color, {double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

// ===========================================================================
// الشاشة
// ===========================================================================

/// إضافة إعلان عقاري: خطوتان.
/// 1) نوع الترخيص: مباشر (منصة الهيئة) أو غير مباشر (منصات أخرى).
/// 2) صفة المعلن (فرد / منشأة) وبيانات التحقق.
///
/// لا يلزم تغيير أي مكان يفتح AdLicenseScreen.
class AdLicenseScreen extends StatefulWidget {
  const AdLicenseScreen({super.key, this.source});

  /// إن مُرِّر تبدأ الشاشة من الخطوة الثانية مباشرة.
  final AdLicenseSource? source;

  @override
  State<AdLicenseScreen> createState() => _AdLicenseScreenState();
}

class _AdLicenseScreenState extends State<AdLicenseScreen> {
  /// رقم الهوية / الرقم الموحد لا يُعدَّل أبدًا: يُعبّأ من بيانات الحساب فقط.
  /// (رقم رخصة فال في غير المباشر + فرد يبقى قابلًا للكتابة لأنه ليس من الحساب.)
  static const bool _allowIdEdit = false;

  /// قيم صفة المعلن كما يتوقعها setAdvertiserType.
  static const String _individual = 'فرد';
  static const String _establishmentValue = 'منشأة';

  final TextEditingController _licenseController = TextEditingController();
  final TextEditingController _idController = TextEditingController();

  /// الاختيار في الخطوة الأولى.
  AdLicenseSource? _selectedSource;

  /// الخطوة الحالية: 1 اختيار النوع، 2 البيانات.
  int _step = 1;

  bool _establishment = false;
  bool _idPrefilled = false;

  /// يعمل أثناء التحقق من الرخصة بعد الضغط على "التالي".
  bool _verifying = false;

  /// غير مباشر + فرد: الحقل الثاني رقم رخصة فال بدل رقم الهوية الوطنية.
  bool get _falMode => _selectedSource == AdLicenseSource.indirect && !_establishment;

  /// رقم رخصة فال المحفوظ في الحساب: إن وُجد يُقفل الحقل، وإن لم يوجد يكتبه المستخدم.
  /// يُقرأ من users أولًا، فإن كان فارغًا من userinfo ثم agent (السيرفر قد يملؤه في أحدها فقط).
  String _accountFal(UserController user) {
    final m = user.userInfoModel;
    for (final v in [m?.falLicenseNumber, m?.userinfo?.falLicenseNumber, m?.agent?.falLicenseNumber]) {
      final t = (v ?? '').trim();
      if (t.isNotEmpty && t != 'null') return t;
    }
    return '';
  }

  /// آخر رقم رخصة فال تحقّق بنجاح على هذا الجهاز (يُحفظ في _submit).
  /// يُستخدم لتعبئة الحقل إن لم يكن الرقم موجودًا في الحساب، ويبقى قابلًا للتعديل.
  String _savedFal = '';

  /// القيمة التي عُبّئ بها حقل فال آخر مرة، حتى لا نعيد التعبئة فوق ما يكتبه المستخدم.
  String _falFilledWith = '';

  /// رقم فال المعروف: من الحساب أولًا، ثم المحفوظ على الجهاز.
  String _knownFal(UserController user) {
    final account = _accountFal(user);
    return account.isNotEmpty ? account : _savedFal;
  }

  @override
  void initState() {
    super.initState();
    _selectedSource = widget.source;
    if (widget.source != null) _step = 2;
    _establishment = Get.find<EstateController>().advertiserType == 2;
    _loadSavedFal();
    // بيانات الحساب قد لا تكون محمّلة بعد؛ نحدّثها ليصل رقم فال إن كان محفوظًا في الحساب
    final user = Get.find<UserController>();
    if (user.userInfoModel == null) user.getUserInfo();
  }

  Future<void> _loadSavedFal() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString('falLicenseNumber') ?? '').trim();
    if (!mounted || saved.isEmpty) return;
    setState(() => _savedFal = saved);
  }

  /// يعبّئ حقل فال عند توفر الرقم (حتى لو وصل بعد فتح الشاشة)، دون الكتابة فوق إدخال المستخدم.
  void _syncFal(UserController user) {
    if (!_falMode) return;
    final known = _knownFal(user);
    if (known.isEmpty || known == _falFilledWith) return;
    final current = _idController.text.trim();
    if (current.isEmpty || current == _falFilledWith || _accountFal(user).isNotEmpty) {
      _idController.text = known;
      _falFilledWith = known;
    }
  }

  @override
  void dispose() {
    _licenseController.dispose();
    _idController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // المنطق
  // ---------------------------------------------------------------------

  /// قيمة الحقل الثاني من بيانات الحساب (لا تُعدَّل في الشاشة):
  /// غير مباشر + فرد = رقم رخصة فال، فرد = الهوية الوطنية، منشأة = الرقم الموحد.
  String _accountId(UserController user, {required bool establishment}) {
    if (_selectedSource == AdLicenseSource.indirect && !establishment) {
      return _knownFal(user);
    }
    return establishment
        ? (user.userInfoModel?.unified_number ?? '')
        : (user.userInfoModel?.agent?.identity ?? '');
  }

  void _prefillId(UserController user) {
    if (_idPrefilled) return;
    _idPrefilled = true;
    if (_idController.text.isEmpty) {
      _idController.text = _accountId(user, establishment: _establishment);
    }
  }

  void _setEstablishment(bool value, EstateController estate, UserController user) {
    if (value == _establishment) return;
    setState(() {
      _establishment = value;
      _idController.text = _accountId(user, establishment: value);
      _falFilledWith = _falMode ? _idController.text : '';
    });
    estate.setAdvertiserType(value ? _establishmentValue : _individual);
  }

  Future<void> _goToDetails(EstateController estate) async {
    final source = _selectedSource;
    if (source == null) {
      showCustomSnackBar('license_choose_source'.tr);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('license_source', source.key);
    estate.setAdvertiserType(_establishment ? _establishmentValue : _individual);
    if (mounted) {
      setState(() {
        // النوع قد يغيّر معنى الحقل الثاني (هوية أو رخصة فال)، فيُعاد تعبئته
        _idPrefilled = false;
        _falFilledWith = '';
        _idController.clear();
        _step = 2;
      });
    }
  }

  void _back() {
    if (_step == 2 && widget.source == null) {
      setState(() => _step = 1);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// يعيد رسالة الخطأ، أو null إن كانت الأرقام مطابقة للنوع والصفة.
  String? _validate(String license, String id) {
    final source = _selectedSource!;
    final String licensePrefix = source.licensePrefix(establishment: _establishment);
    final String idPrefix = _idPrefix(establishment: _establishment);
    final String idLabel =
    _establishment ? 'license_unified_number'.tr : 'license_national_id'.tr;

    if (license.isEmpty) return 'license_enter_number'.tr;
    if (!license.startsWith(licensePrefix)) {
      return 'license_error_prefix'.trParams({'prefix': licensePrefix});
    }
    if (_falMode) {
      // رخصة فال: مطلوبة فقط، بدون شرط على بدايتها
      return id.isEmpty ? 'license_fal_enter'.tr : null;
    }
    if (id.isEmpty) {
      return _allowIdEdit
          ? (_establishment ? 'license_unified_number_hint'.tr : 'license_advertiser_id_hint'.tr)
          : 'license_id_missing'.tr;
    }
    if (!id.startsWith(idPrefix)) {
      return 'license_error_id_prefix'.trParams({'label': idLabel, 'prefix': idPrefix});
    }
    return null;
  }

  Future<void> _submit(EstateController estate) async {
    FocusScope.of(context).unfocus();
    final String license = _licenseController.text.trim();
    final String id = _idController.text.trim();

    final String? error = _validate(license, id);
    if (error != null) {
      showCustomSnackBar(error);
      return;
    }

    // استثناء: الترخيص غير المباشر يُرسل دائمًا كمنشأة (2) حتى لو اختار
    // المستخدم "فرد"؛ الشاشة تبقى تعرض اختياره كما هو.
    final int advertiserType =
    (_selectedSource == AdLicenseSource.indirect || _establishment) ? 2 : 1;
    estate.setAdvertiserType(_establishment ? _establishmentValue : _individual);

    setState(() => _verifying = true);
    bool isSuccess = false;
    try {
      isSuccess = await estate.verifyLicense(license, id, advertiserType);
    } catch (_) {
      isSuccess = false;
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
    if (!mounted) return;
    if (!isSuccess) {
      final String msg = '${estate.licenseVerificationMessage}'.replaceAll('null', '').trim();
      showCustomSnackBar(msg.isNotEmpty ? msg : 'license_verify_failed'.tr);
      return;
    }

    showCustomSnackBar('license_verified'.tr, isError: false);

    final prefs = await SharedPreferences.getInstance();
    final data = estate.licenseData;
    await prefs.setString('advertiserId', data['advertiserId'].toString());
    await prefs.setString('advertiserName', data['advertiserName'].toString());
    await prefs.setString('phoneNumber', data['phoneNumber'].toString());
    await prefs.setInt('advertiserType', advertiserType);
    await prefs.setString('numberLicense', license);
    await prefs.setString('advertiserNumber', id);
    await prefs.setInt('advertiserTypeInput', advertiserType);
    // ما اختاره المستخدم في الشاشة (للعرض فقط): 1 فرد، 2 منشأة
    await prefs.setInt('advertiserTypeDisplay', _establishment ? 2 : 1);
    await prefs.setString('license_source', _selectedSource!.key);
    // رقم فال يبقى محفوظًا لاستخدامه في الإعلانات القادمة (لا يُحذف عند اختيار نوع آخر)
    if (_falMode) {
      await prefs.setString('falLicenseNumber', id);
      _savedFal = id;
      // أول تحقق ناجح: يُحفظ الرقم في الحساب فيظهر مقفلًا في المرات القادمة
      if (_accountFal(Get.find<UserController>()) != id) _saveFalToAccount(id);
    }

    Get.toNamed(RouteHelper.getAddEstateRoute());
  }

  /// يحفظ رقم رخصة فال في حساب المستخدم (users.fal_license_number). يعمل في الخلفية.
  Future<void> _saveFalToAccount(String fal) async {
    try {
      final res = await Get.find<ApiClient>().postData(
        '/api/v1/customer/update-fal',
        {'fal_license_number': fal},
      );
      if (res.statusCode == 200) {
        await Get.find<UserController>().getUserInfo();
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    if (!Get.find<AuthController>().isLoggedIn()) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: [
              _Header(palette: p, onBack: _back),
              const Expanded(child: NotLoggedInScreen()),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_verifying && (_step == 1 || widget.source != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_verifying) setState(() => _step = 1);
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          bottom: false,
          child: GetBuilder<UserController>(builder: (user) {
            return GetBuilder<EstateController>(builder: (estate) {
              if (_step == 2) {
                _prefillId(user);
                _syncFal(user);
              }
              return Column(
                children: [
                  _Header(palette: p, onBack: _back),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: AbsorbPointer(
                            // لا تعديل في الحقول أثناء التحقق
                            absorbing: _verifying,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: _verifying ? 0.6 : 1,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: _step == 1
                                    ? _buildStepOne(context, p)
                                    : _buildStepTwo(p, estate, user),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _BottomBar(
                    palette: p,
                    loading: estate.isLoading || _verifying,
                    loadingText: _step == 2 ? 'license_verifying'.tr : null,
                    onNext: _step == 1 ? () => _goToDetails(estate) : () => _submit(estate),
                    onPrevious: _back,
                  ),
                ],
              );
            });
          }),
        ),
      ),
    );
  }

  // ---------- الخطوة 1 ----------

  Widget _buildStepOne(BuildContext context, _Palette p) {
    return Column(
      key: const ValueKey('step1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text('license_source_title'.tr,
                  style: _text(20, FontWeight.w700, p.ink, height: 1.3)),
            ),
            IconButton(
              tooltip: 'license_info_title'.tr,
              onPressed: () => _showInfo(context, p),
              icon: Icon(Icons.info_outline_rounded, color: p.brand),
            ),
          ],
        ),
        Text('license_source_subtitle'.tr, style: _text(14, FontWeight.w400, p.muted)),
        const SizedBox(height: 20),
        for (final source in AdLicenseSource.values) ...[
          _SourceCard(
            palette: p,
            source: source,
            selected: _selectedSource == source,
            onTap: () => setState(() => _selectedSource = source),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  void _showInfo(BuildContext context, _Palette p) {
    String row(AdLicenseSource source, bool establishment) {
      if (source == AdLicenseSource.indirect && !establishment) {
        return 'license_info_row_fal'.trParams({
          'type': 'ad_type_individual'.tr,
          'license': source.licensePrefix(establishment: establishment),
        });
      }
      return 'license_info_row'.trParams({
        'type': establishment ? 'ad_type_establishment'.tr : 'ad_type_individual'.tr,
        'license': source.licensePrefix(establishment: establishment),
        'idLabel': establishment ? 'license_unified_number'.tr : 'license_national_id'.tr,
        'idPrefix': _idPrefix(establishment: establishment),
      });
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('license_info_title'.tr, style: _text(18, FontWeight.w700, p.ink)),
              for (final source in AdLicenseSource.values) ...[
                const SizedBox(height: 16),
                Text(source.titleKey.tr, style: _text(15, FontWeight.w700, p.brand)),
                Text(source.descKey.tr, style: _text(13, FontWeight.w400, p.muted)),
                const SizedBox(height: 6),
                Text('• ${row(source, false)}', style: _text(13.5, FontWeight.w500, p.ink)),
                Text('• ${row(source, true)}', style: _text(13.5, FontWeight.w500, p.ink)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- الخطوة 2 ----------

  Widget _buildStepTwo(_Palette p, EstateController estate, UserController user) {
    final source = _selectedSource!;
    final String licensePrefix = source.licensePrefix(establishment: _establishment);
    final String idPrefix = _idPrefix(establishment: _establishment);

    return Column(
      key: const ValueKey('step2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        // ملخص النوع المختار
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.brandSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _IconTile(palette: p, icon: source.icon, background: p.surface),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(source.titleKey.tr, style: _text(16, FontWeight.w700, p.ink, height: 1.3)),
                    const SizedBox(height: 4),
                    Text(source.descKey.tr, style: _text(13, FontWeight.w400, p.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),
        Text('license_advertiser_capacity'.tr, style: _text(15, FontWeight.w700, p.ink)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _TypeTile(
                palette: p,
                label: 'ad_type_individual'.tr,
                icon: Icons.person_rounded,
                selected: !_establishment,
                onTap: () => _setEstablishment(false, estate, user),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _TypeTile(
                palette: p,
                label: 'ad_type_establishment'.tr,
                icon: Icons.business_rounded,
                selected: _establishment,
                onTap: () => _setEstablishment(true, estate, user),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),
        Text('license_verify_section'.tr, style: _text(15, FontWeight.w700, p.ink)),
        const SizedBox(height: 12),
        _Field(
          palette: p,
          label: 'license_ad_number_full'.tr,
          hint: '${licensePrefix}XXXXXXXX',
          icon: Icons.description_outlined,
          controller: _licenseController,
          helper: (_establishment
              ? 'license_prefix_hint_establishment'
              : 'license_prefix_hint_individual')
              .trParams({'prefix': licensePrefix}),
        ),
        const SizedBox(height: 16),
        _falMode
        // غير مباشر + فرد: رقم رخصة فال
        // موجود في الحساب = مقفل، غير موجود = يكتبه المستخدم
            ? _Field(
          palette: p,
          label: 'license_fal_number'.tr,
          hint: 'license_fal_hint'.tr,
          icon: Icons.workspace_premium_outlined,
          controller: _idController,
          readOnly: _accountFal(user).isNotEmpty,
          helper: _accountFal(user).isNotEmpty
              ? 'license_id_from_account'.tr
              : 'license_fal_helper'.tr,
        )
            : _Field(
          palette: p,
          label: _establishment ? 'license_unified_number'.tr : 'license_national_id'.tr,
          hint: '${idPrefix}XXXXXXXXX'.substring(0, 10),
          icon: _establishment ? Icons.domain_rounded : Icons.badge_outlined,
          controller: _idController,
          readOnly: !_allowIdEdit,
          helper: _allowIdEdit ? null : 'license_id_from_account'.tr,
        ),

        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.brandSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.info_rounded, color: p.brand, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _establishment
                      ? 'license_match_note_establishment'.tr
                      : (_falMode ? 'license_match_note_fal'.tr : 'license_match_note_individual'.tr),
                  style: _text(13, FontWeight.w500, p.ink),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// عناصر الواجهة
// ===========================================================================

class _Header extends StatelessWidget {
  const _Header({required this.palette, required this.onBack});

  final _Palette palette;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.brand, size: 20),
              ),
              const Spacer(),
              Image.asset(
                'assets/image/logo.png',
                height: 56,
                errorBuilder: (_, __, ___) => const SizedBox(height: 56),
              ),
              const Spacer(),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 6),
          Text('license_add_ad_title'.tr, style: _text(17, FontWeight.w700, p.ink)),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.palette, required this.icon, required this.background});

  final _Palette palette;
  final IconData icon;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
      child: Icon(icon, color: palette.brand, size: 36),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.palette,
    required this.source,
    required this.selected,
    required this.onTap,
  });

  final _Palette palette;
  final AdLicenseSource source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: selected ? p.brandSoft : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? p.brand : p.line, width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconTile(
                palette: p,
                icon: source.icon,
                background: selected ? p.surface : p.brandSoft,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.titleKey.tr,
                      style: _text(16, FontWeight.w700, selected ? p.brand : p.ink, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Text(source.descKey.tr, style: _text(13.5, FontWeight.w400, p.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _CheckMark(palette: p, selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckMark extends StatelessWidget {
  const _CheckMark({required this.palette, required this.selected});

  final _Palette palette;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? palette.brand : Colors.transparent,
        border: Border.all(color: selected ? palette.brand : palette.line, width: 1.6),
      ),
      child: selected ? const Icon(Icons.check_rounded, size: 17, color: Colors.white) : null,
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.palette,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final _Palette palette;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: selected ? p.brandSoft : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? p.brand : p.line, width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 100,
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 32, color: selected ? p.brand : p.muted),
                    const SizedBox(height: 8),
                    Text(label, style: _text(15, FontWeight.w700, selected ? p.brand : p.ink)),
                  ],
                ),
              ),
              if (selected)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: _CheckMark(palette: p, selected: true),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.palette,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.readOnly = false,
    this.helper,
  });

  final _Palette palette;
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool readOnly;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _text(14, FontWeight.w500, p.ink)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          // حقل القراءة فقط لا يأخذ التركيز ولا يفتح لوحة المفاتيح
          canRequestFocus: !readOnly,
          enableInteractiveSelection: !readOnly,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ],
          style: _text(17, FontWeight.w500, readOnly ? p.muted : p.ink, height: 1.2)
              .copyWith(letterSpacing: 1.2),
          cursorColor: p.brand,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: _text(16, FontWeight.w400, p.muted.withOpacity(0.7))
                .copyWith(letterSpacing: 1.2),
            helperText: helper,
            helperMaxLines: 2,
            helperStyle: _text(12.5, FontWeight.w400, p.muted),
            prefixIcon: Container(
              margin: const EdgeInsetsDirectional.only(end: 10),
              decoration: BoxDecoration(
                border: BorderDirectional(end: BorderSide(color: p.line)),
              ),
              child: Icon(icon, color: p.muted, size: 22),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 52, minHeight: 50),
            suffixIcon:
            readOnly ? Icon(Icons.lock_outline_rounded, color: p.muted, size: 18) : null,
            filled: true,
            fillColor: readOnly ? p.line.withOpacity(0.35) : p.field,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            border: border(p.line),
            enabledBorder: border(p.line),
            focusedBorder: border(p.brand, 1.5),
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.palette,
    required this.loading,
    required this.onNext,
    required this.onPrevious,
    this.loadingText,
  });

  final _Palette palette;
  final bool loading;
  final String? loadingText;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: loading ? null : onNext,
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  disabledBackgroundColor: p.brand.withOpacity(0.85),
                  disabledForegroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                  shape: shape,
                ),
                child: loading
                    ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    ),
                    if (loadingText != null) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          loadingText!,
                          overflow: TextOverflow.ellipsis,
                          style: _text(15, FontWeight.w600, Colors.white),
                        ),
                      ),
                    ],
                  ],
                )
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('next'.tr, style: _text(16, FontWeight.w700, Colors.white)),
                    const SizedBox(width: 8),
                    Icon(
                      rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: loading ? null : onPrevious,
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.brand,
                  side: BorderSide(color: p.brand, width: 1.2),
                  minimumSize: const Size.fromHeight(54),
                  shape: shape,
                ),
                child: Text('license_previous'.tr, style: _text(16, FontWeight.w600, p.brand)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}