import 'dart:async';

// import 'package:abaad_chatbot_ui/abaad_chatbot_ui.dart';
// معلَّقة مؤقتًا مع الحزمة في pubspec.yaml (مستودعها الخاص غير قابل للوصول حاليًا).
// import 'package:abaad_chatbot_ui/abaad_chatbot_ui.dart' show AbaadChatbotScreen;
import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/provider/controller/provider_permission_controller.dart';
import 'package:abaad_flutter/features/home/controller/banner_controller.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/shared/helpers/responsive_helper.dart';
import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/core/routes/route_observer.dart';
import 'package:abaad_flutter/shared/utils/app_constants.dart';
import 'package:abaad_flutter/shared/utils/dimensions.dart';
import 'package:abaad_flutter/shared/widgets/custom_button.dart';
import 'package:abaad_flutter/shared/widgets/custom_text_field.dart';
import 'package:abaad_flutter/shared/widgets/drawer_menu.dart';
import 'package:abaad_flutter/shared/widgets/not_logged_in_screen.dart';
import 'package:abaad_flutter/shared/widgets/web_menu_bar.dart';

import 'package:abaad_flutter/features/favourite/view/screens/favourite_screen.dart';
import 'package:abaad_flutter/features/map/view/screens/map_view_screen.dart';
import 'package:abaad_flutter/features/zones/view/screens/zones_screen.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:abaad_flutter/features/estate_request/view/screens/estate_request_screen.dart';
import 'package:abaad_flutter/features/estate_request/controller/estate_request_controller.dart';

// ذاكرة الوسيط (كانت "مذكرة الوسيط" / الخزنة)
import 'package:abaad_flutter/features/vault/controller/vault_controller.dart';

import '../../../services/view/screens/services_hub_screen.dart';
import '../../../vault/screens/vault_screen.dart';
import '../widgets/bottom_nav_item_tow.dart';

// ===========================================================================
// ألوان وخط الصفحة الرئيسية
// ===========================================================================

const String _font = 'IBMPlexSansArabic';
const Color _ink = Color(0xFF1B2433);
const Color _sub = Color(0xFF5B6472);

/// ألوان البطاقات الثلاث (قريبة من التصميم المرجعي).
class _Tone {
  final Color main; // الأيقونة والعنوان
  final Color bg; // خلفية البطاقة
  final Color border;
  const _Tone(this.main, this.bg, this.border);

  static const green = _Tone(Color(0xFF1FA35B), Color(0xFFDDF5E6), Color(0xFFC6EBD4));
  static const purple = _Tone(Color(0xFF8B5CF6), Color(0xFFF1EAFF), Color(0xFFE2D6FB));
}

TextStyle _ts(double size, {FontWeight w = FontWeight.w500, Color c = _ink, double h = 1.35}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: w, color: c, height: h);

class DashboardScreen extends StatefulWidget {
  final bool fromSignUp;
  final bool fromHome;
  final String route;
  final int pageIndex;

  const DashboardScreen({
    super.key,
    this.fromSignUp = false,
    this.fromHome = false,
    this.route = "",
    this.pageIndex = 0,
  });

  static Future<void> loadData(bool reload) async {
    Get.find<AuthController>().getZoneList();
    Get.find<BannerController>().getBannerList(false, 1);

    if (Get.find<AuthController>().isLoggedIn()) {
      await Get.find<UserController>().getUserInfo();
      Get.find<ProviderPermissionController>().loadPermissions();
      EstateRequestController.to.getMyRequests(reload: true);
      // أرقام ذاكرة الوسيط (العروض / الطلبات)
      VaultController.to.load(reload: true);
    }
  }

  /// من يرى "ذاكرة الوسيط": مستخدم مسجّل نوع عضويته وسيط/مسوق عقاري.
  /// لعرضها فقط لمن لديه إعلانات سابقة أضف: && (user?.estateCount ?? 0) > 0
  static bool isBrokerUser() {
    if (!Get.find<AuthController>().isLoggedIn()) return false;
    final user = Get.find<UserController>().userInfoModel;
    final type = (user?.membershipType ?? '').trim();
    return type.contains('مسوق') || type.contains('وسيط') || type.toLowerCase().contains('agent');
  }

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with RouteAware {
  PageController? _pageController;
  int _pageIndex = 0;
  List<Widget> _screens = [];
  final GlobalKey<ScaffoldState> _key = GlobalKey();

  /// لقياس ارتفاع الشريط السفلي حتى يبقى زر الشات بوت فوقه دائمًا.
  final GlobalKey _bottomKey = GlobalKey();
  double _bottomHeight = 120;

  /// تحميل أثناء التحقق من رقم رخصة فال بعد الضغط على "أضف إعلان عقاري".
  bool _addAdLoading = false;

  @override
  void initState() {
    super.initState();
    DashboardScreen.loadData(true);
    _requestAppPermissions();

    _pageIndex = widget.pageIndex;
    _pageController = PageController(initialPage: widget.pageIndex);

    _screens = [
      MapViewScreen(),
      ZonesScreen(),
      ServicesHubScreen(),
      FavouriteScreen(),
    ];
  }

  void _measureBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _bottomKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !mounted) return;
      final h = box.size.height;
      if ((h - _bottomHeight).abs() > 1) setState(() => _bottomHeight = h);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<UserController>(
      builder: (userController) {
        _measureBottom();
        return WillPopScope(
          onWillPop: () async {
            if (_pageIndex != 0) {
              _setPage(0);
              return false;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('back_press_again_to_exit'.tr, style: const TextStyle(color: Colors.white)),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
                margin: const EdgeInsets.all(Dimensions.PADDING_SIZE_SMALL),
              ),
            );
            return false;
          },
          child: Stack(
            children: [
              Scaffold(
                key: _key,
                // false: الخريطة/القوائم تنتهي فوق اللوحة السفلية فلا يختفي منها شيء
                extendBody: false,
                extendBodyBehindAppBar: true,
                backgroundColor: Colors.white,
                appBar: WebMenuBar(
                  ontop: () => _key.currentState?.openDrawer(),
                  fromPage: '',
                ),
                drawer: DrawerMenu(),
                onDrawerChanged: (isOpened) {
                  if (isOpened) DrawerMenu.ensureUserDataLoaded();
                },
                bottomNavigationBar: ResponsiveHelper.isDesktop(context)
                    ? (_showQuickActions
                    ? Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _homePanel(),
                  ),
                )
                    : const SizedBox())
                    : Column(
                  key: _bottomKey,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => SizeTransition(
                        sizeFactor: anim,
                        axisAlignment: 1,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: _showQuickActions
                          ? _homePanel()
                          : const SizedBox.shrink(key: ValueKey('no-actions')),
                    ),
                    _bottomNav(),
                  ],
                ),
                body: PageView.builder(
                  controller: _pageController,
                  itemCount: _screens.length,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) => _screens[index],
                ),
              ),

              // زر الشات بوت العائم — فوق الشريط السفلي دائمًا مهما تغيّر ارتفاعه
              Positioned(
                right: 16,
                bottom: ResponsiveHelper.isDesktop(context) ? 40 : _bottomHeight + 14,
                child: _ChatbotFab(
                  onTap: () {
                    // Get.to(() => const AbaadChatbotScreen());
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        child: BottomAppBar(
          elevation: 0,
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                BottomNavItem(
                  iconData: Icons.home_rounded,
                  name: "home".tr,
                  isSelected: _pageIndex == 0,
                  onTap: () => _setPage(0),
                ),
                BottomNavItem(
                  iconData: Icons.menu_rounded,
                  name: "menu".tr,
                  isSelected: _pageIndex == 1,
                  onTap: () => _setPage(1),
                ),
                BottomNavItem(
                  iconData: Icons.design_services_rounded,
                  name: "services".tr,
                  isSelected: _pageIndex == 2,
                  onTap: () => _setPage(2),
                ),
                BottomNavItem(
                  iconData: Icons.favorite_rounded,
                  name: "favorite".tr,
                  isSelected: _pageIndex == 3,
                  onTap: () => _setPage(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // لوحة الصفحة الرئيسية: 3 بطاقات للجميع + ذاكرة الوسيط للوسيط المسجّل
  // ---------------------------------------------------------------------

  /// اللوحة تظهر في الصفحة الرئيسية فقط.
  bool get _showQuickActions => _pageIndex == 0;

  /// شريط رفيع بثلاث أزرار فقط: أضف إعلان عقاري · إضافة طلب عقاري · ذاكرة العقار.
  /// ارتفاعه صغير ولا يغطي الخريطة (الخريطة تنتهي فوقه).
  Widget _homePanel() {
    final bool loggedIn = Get.find<AuthController>().isLoggedIn();
    if (loggedIn) VaultController.to; // تسجيل الكنترولر قبل GetBuilder

    Widget memory(int count) => _HomeTile(
      icon: Icons.work_rounded,
      label: 'vault_title'.tr,
      tone: _Tone.purple,
      badge: count,
      onTap: () => _openMemory(null),
    );

    return Container(
      key: const ValueKey('home-panel'),
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EDF3)),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1A3C5E).withValues(alpha: 0.10), blurRadius: 18, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          // يمين ← يسار في العربية
          Expanded(
            child: _HomeTile(
              icon: Icons.add_home_rounded,
              label: 'home_add_ad'.tr,
              primary: true,
              loading: _addAdLoading,
              // قبل شاشة الترخيص: رقم رخصة فال إجباري (نافذة إن لم يكن في الحساب)
              onTap: () => _runVerified(_openAddAd),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _HomeTile(
              icon: Icons.post_add_rounded,
              label: 'home_add_request'.tr,
              tone: _Tone.green,
              onTap: () => _runVerified(() => Get.to(() => const EstateRequestScreen())),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: loggedIn
                ? GetBuilder<VaultController>(builder: (v) => memory(v.counts.all))
                : memory(0),
          ),
        ],
      ),
    );
  }

  /// "أضف إعلان عقاري": يتأكد من رقم رخصة فال (مع مؤشر تحميل على الزر)، ثم شاشة الترخيص.
  Future<void> _openAddAd() async {
    if (_addAdLoading) return; // منع الضغط المتكرر
    final uc = Get.find<UserController>();
    if (uc.falLicenseNumber.isEmpty) {
      setState(() => _addAdLoading = true);
      try {
        await uc.getUserInfo(); // قد يكون الرقم أُضيف حديثًا
      } finally {
        if (mounted) setState(() => _addAdLoading = false);
      }
      final ok = await uc.ensureFalLicense(alreadyChecked: true);
      if (!ok) return;
    }
    Get.toNamed(RouteHelper.getAddLicenseRoute());
  }

  /// يفتح ذاكرة الوسيط على تبويب محدد (null = الكل).
  void _openMemory(String? kind) {
    _runVerified(() {
      VaultController.to.setKind(kind);
      Get.to(() => const VaultScreen());
    });
  }

  /// الزائر: يُطلب منه التسجيل. المسجّل غير الموثّق: توثيق نفاذ. ثم الإجراء.
  void _runVerified(VoidCallback action) {
    if (!Get.find<AuthController>().isLoggedIn()) {
      Get.to(() => NotLoggedInScreen());
      return;
    }
    final userController = Get.find<UserController>();
    if (userController.userInfoModel?.accountVerification == "0") {
      showBottomSheet(context);
      return;
    }
    action();
  }

  // ---------------------------------------------------------------------
  // توثيق نفاذ (كما هو)
  // ---------------------------------------------------------------------

  void showBottomSheet(BuildContext context) {
    final TextEditingController phoneController = TextEditingController();
    Get.dialog(
      GetBuilder<UserController>(
        builder: (userController) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Material(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.max,
                        children: <Widget>[
                          const Text(
                            "توثيق الحساب بالنفاذ الوطني",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.2, color: Colors.black87),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            "your_account_is_not_verified_verify_the_account_through_nafath".tr,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2, color: Colors.black87),
                          ),
                          const SizedBox(height: 15),
                          const Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              "ادخل رقم الهوية الوطنية لتوثيق حسابك",
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black54),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [BoxShadow(blurRadius: 10, color: Colors.grey[300]!, spreadRadius: 5)],
                            ),
                            child: Column(
                              children: <Widget>[
                                CustomTextField(
                                  hintText: '1000000000',
                                  controller: phoneController,
                                  inputType: TextInputType.phone,
                                  textAlign: TextAlign.center,
                                  divider: false,
                                ),
                                const SizedBox(height: 15),
                                !userController.isLoading
                                    ? CustomButton(
                                  onPressed: () {
                                    userController.validateNafath(phoneController.text.trim(), context);
                                  },
                                  margin: const EdgeInsets.all(Dimensions.PADDING_SIZE_SMALL),
                                  buttonText: 'verification'.tr,
                                )
                                    : const Center(child: CircularProgressIndicator()),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void handleMyLink(Uri url) {
    final List<String> parts = url.path.split('/');
    Get.toNamed(RouteHelper.getDetailsRoute(int.parse(parts[1])));
  }

  void _setPage(int pageIndex) {
    setState(() {
      _pageController!.jumpToPage(pageIndex);
      _pageIndex = pageIndex;
    });
    // إعادة القياس بعد انتهاء حركة ظهور/اختفاء اللوحة
    Future.delayed(const Duration(milliseconds: 320), () {
      if (mounted) _measureBottom();
    });
  }

  Future<void> _requestAppPermissions() async {
    try {
      final prefs = Get.find<SharedPreferences>();
      final alreadyRequested = prefs.getBool(AppConstants.STARTUP_PERMISSIONS_REQUESTED) ?? false;
      if (alreadyRequested) return;
      await [Permission.locationWhenInUse, Permission.notification].request();
      await prefs.setBool(AppConstants.STARTUP_PERMISSIONS_REQUESTED, true);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) routeObserver.subscribe(this, route);
  }

  /// يعيد التحميل عند الرجوع للرئيسية (نوع الحساب، أرقام ذاكرة الوسيط...).
  @override
  void didPopNext() {
    super.didPopNext();
    DashboardScreen.loadData(true);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }
}

// ===========================================================================
// زر من أزرار اللوحة الرئيسية
// ===========================================================================

class _HomeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final _Tone tone;
  final int badge;
  final bool loading;

  const _HomeTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.tone = _Tone.green,
    this.badge = 0,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg = primary ? Colors.white : tone.main;
    return _Pressable(
      onTap: loading ? () {} : onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Color(0xFF2B8BF0), Color(0xFF1257C4)],
          )
              : null,
          color: primary ? null : tone.bg,
          borderRadius: BorderRadius.circular(14),
          border: primary ? null : Border.all(color: tone.border),
          boxShadow: primary
              ? [BoxShadow(color: const Color(0xFF1257C4).withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 2))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                loading
                    ? SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
                )
                    : Icon(icon, color: fg, size: 19),
                if (badge > 0)
                  PositionedDirectional(
                    top: -6,
                    end: -14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: tone.main,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(badge > 99 ? '99+' : '$badge',
                          style: _ts(9.5, w: FontWeight.w800, c: Colors.white, h: 1.3)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: _ts(11.5, w: FontWeight.w700, c: primary ? Colors.white : _ink, h: 1.2)),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================

/// تأثير ضغط بسيط (تصغير) لأي بطاقة.
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Pressable({required this.child, required this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );
  }
}

// ===========================================================================
// زر الشات بوت العائم (كما هو)
// ===========================================================================

class _ChatbotFab extends StatefulWidget {
  final VoidCallback onTap;
  const _ChatbotFab({required this.onTap});

  @override
  State<_ChatbotFab> createState() => _ChatbotFabState();
}

class _ChatbotFabState extends State<_ChatbotFab> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bounce;
  late final Animation<double> _rotation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _bounce = Tween<double>(begin: 0.0, end: -10.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _rotation = Tween<double>(begin: -0.08, end: 0.08)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      width: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E6DA4), Color(0xFF1A3C5E)],
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1A3C5E).withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, _bounce.value),
                child: Transform.rotate(angle: _rotation.value, child: child),
              ),
              child: const Icon(Icons.smart_toy_outlined, size: 28, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}