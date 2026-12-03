import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/features/profile/data/models/userinfo_model.dart';
import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/shared/utils/images.dart';
import 'package:abaad_flutter/shared/widgets/confirmation_dialog.dart';
import 'package:abaad_flutter/shared/widgets/custom_image.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:abaad_flutter/shared/widgets/not_logged_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

// ===========================================================================
// الألوان والخط
// ===========================================================================

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _navy = Color(0xFF1A3C5E);
const Color _canvas = Color(0xFFF4F6F9);
const Color _ink = Color(0xFF1B2433);
const Color _muted = Color(0xFF6B7280);
const Color _line = Color(0xFFE6EBF1);
const Color _green = Color(0xFF0E9F6E);
const Color _amber = Color(0xFFD97706);
const Color _danger = Color(0xFFDC2626);

TextStyle _t(double size, {FontWeight w = FontWeight.w500, Color c = _ink, double h = 1.4}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: w, color: c, height: h);

/// يرجّع أول قيمة غير فارغة (ويتجاهل "null" النصية القادمة من السيرفر).
String _first(List<String?> values) {
  for (final v in values) {
    final s = (v ?? '').trim();
    if (s.isNotEmpty && s != 'null') return s;
  }
  return '';
}

// ===========================================================================
// الشاشة
// ===========================================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// رقم الهوية يظهر مخفيًا جزئيًا حتى يضغط المستخدم على العين.
  bool _showId = false;

  @override
  void initState() {
    super.initState();
    final user = Get.find<UserController>();
    if (Get.find<AuthController>().isLoggedIn() && user.userInfoModel == null && !user.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) user.getUserInfo();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.find<AuthController>().isLoggedIn()) return const NotLoggedInScreen();

    return Scaffold(
      backgroundColor: _canvas,
      body: GetBuilder<UserController>(builder: (ctrl) {
        final user = ctrl.userInfoModel;
        if (user == null) {
          return Column(children: [
            _TopBar(title: 'profile'.tr),
            const Expanded(child: Center(child: CircularProgressIndicator(color: _brand))),
          ]);
        }
        return RefreshIndicator(
          color: _brand,
          onRefresh: () => ctrl.getUserInfo(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(child: _header(user)),
              // بطاقة الأرقام تحت الهيدر مباشرة (بدون تراكب فوقه)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: _stats(user),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _verificationBanner(user),
                    const SizedBox(height: 14),
                    // الأقسام التي ليس فيها أي بيانات لا تظهر إطلاقًا
                    for (final section in [_contactCard(user), _identityCard(user)])
                      if (section != null) ...[section, const SizedBox(height: 14)],
                    _actionsCard(user),
                    const SizedBox(height: 24),
                    _logoutButton(),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton(
                        onPressed: () => _confirmDeleteAccount(ctrl),
                        child: Text('delete_account'.tr,
                            style: _t(13, c: _danger.withValues(alpha: 0.8)).copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: _danger.withValues(alpha: 0.6),
                            )),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------------
  // الهيدر
  // ---------------------------------------------------------------------

  Widget _header(UserInfoModel user) {
    final imageUrl =
        '${Get.find<SplashController>().configModel?.baseUrls?.customerImageUrl ?? ''}/${user.image ?? ''}';
    final verified = _isVerified(user);
    // نوع العضوية: لا يظهر إن كان فارغًا أو قيمة داخلية مثل customer
    final rawType = _first([user.membershipType]);
    final type = const ['customer', 'user', 'null', '0'].contains(rawType.toLowerCase()) ? '' : rawType;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_brand, _navy],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -40,
            end: -40,
            child: _blob(160, 0.07),
          ),
          PositionedDirectional(
            bottom: 30,
            start: -30,
            child: _blob(90, 0.05),
          ),
          Column(
            children: [
              _TopBar(title: 'profile'.tr, transparent: true),
              const SizedBox(height: 4),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 18, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: ClipOval(
                      child: CustomImage(image: imageUrl, height: 96, width: 96, fit: BoxFit.cover),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 0,
                    end: -2,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Get.toNamed(RouteHelper.getUpdateProfileRoute()),
                        child: const Padding(
                          padding: EdgeInsets.all(7),
                          child: Icon(Icons.edit_rounded, size: 16, color: _brand),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _first([user.name, 'prof_no_name'.tr]),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _t(20, w: FontWeight.w700, c: Colors.white, h: 1.3),
                      ),
                    ),
                    if (verified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, color: Color(0xFF7DD3FC), size: 20),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (type.isNotEmpty) _headerChip(Icons.workspace_premium_rounded, type),
                  if (_first([user.refCode]).isNotEmpty)
                    _headerChip(Icons.tag_rounded, user.refCode!, onTap: () => _copy(user.refCode!)),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
  );

  Widget _headerChip(IconData icon, String text, {VoidCallback? onTap}) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(text, style: _t(12, w: FontWeight.w600, c: Colors.white, h: 1.2)),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              Icon(Icons.copy_rounded, size: 12, color: Colors.white.withValues(alpha: 0.8)),
            ],
          ]),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الإحصائيات
  // ---------------------------------------------------------------------

  Widget _stats(UserInfoModel user) {
    Widget item(IconData icon, Color color, String value, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 6),
            Text(value, style: _t(17, w: FontWeight.w700, h: 1.2)),
            Text(label, style: _t(11.5, c: _muted, h: 1.3)),
          ]),
        ),
      ),
    );
    Widget divider() => Container(width: 1, height: 46, color: _line);

    final wallet = (user.walletBalance ?? 0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: _cardDecoration(),
      child: Row(children: [
        item(Icons.home_work_rounded, _brand, '${user.estateCount ?? 0}', 'prof_my_ads'.tr, () => _openMyAds(user)),
        divider(),
        item(Icons.account_balance_wallet_rounded, _green,
            wallet == wallet.roundToDouble() ? wallet.toStringAsFixed(0) : wallet.toStringAsFixed(2), 'prof_wallet'.tr,
                () => Get.toNamed(RouteHelper.getWalletRoute(true))),
        divider(),
        item(Icons.stars_rounded, _amber, '${user.loyaltyPoint ?? 0}', 'prof_points'.tr,
                () => Get.toNamed(RouteHelper.getWalletRoute(true))),
      ]),
    );
  }

  // ---------------------------------------------------------------------
  // حالة التوثيق
  // ---------------------------------------------------------------------

  bool _isVerified(UserInfoModel user) {
    final v = (user.accountVerification ?? '').toLowerCase();
    return v == '1' || v == 'true';
  }

  Widget _verificationBanner(UserInfoModel user) {
    final ok = _isVerified(user);
    final color = ok ? _green : _amber;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          child: Icon(ok ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((ok ? 'prof_verified' : 'prof_not_verified').tr, style: _t(14.5, w: FontWeight.w700, c: color, h: 1.3)),
            Text((ok ? 'prof_verified_desc' : 'prof_not_verified_desc').tr, style: _t(12, c: _muted, h: 1.45)),
          ]),
        ),
      ]),
    );
  }

  // ---------------------------------------------------------------------
  // بيانات التواصل
  // ---------------------------------------------------------------------

  Widget? _contactCard(UserInfoModel user) {
    final phone = _first([user.phone, user.agent?.phone, user.userinfo?.phone]);
    final email = _first([user.email]);
    if (phone.isEmpty && email.isEmpty) return null;
    return _Section(
      title: 'prof_contact'.tr,
      icon: Icons.contact_phone_rounded,
      trailing: TextButton.icon(
        onPressed: () => Get.toNamed(RouteHelper.getUpdateProfileRoute()),
        icon: const Icon(Icons.edit_outlined, size: 15, color: _brand),
        label: Text('prof_edit'.tr, style: _t(12.5, w: FontWeight.w700, c: _brand)),
      ),
      children: [
        if (phone.isNotEmpty)
          _InfoRow(
            icon: Icons.phone_iphone_rounded,
            label: 'prof_phone'.tr,
            value: phone,
            ltr: true,
            onCopy: () => _copy(phone),
          ),
        if (email.isNotEmpty)
          _InfoRow(
            icon: Icons.alternate_email_rounded,
            label: 'prof_email'.tr,
            value: email,
            ltr: true,
            onCopy: () => _copy(email),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // الهوية والتراخيص
  // ---------------------------------------------------------------------

  Widget? _identityCard(UserInfoModel user) {
    final nationalId = _first([user.agent?.identity, user.userinfo?.identity]);
    final fal = _first([user.falLicenseNumber, user.userinfo?.falLicenseNumber, user.agent?.falLicenseNumber]);
    final unified = _first([user.unified_number]);
    final advertiser = _first([user.advertiserNo, user.agent?.advertiserNo, user.userinfo?.advertiserNo]);
    final cr = _first([user.agent?.commercialRegisterionNo, user.userinfo?.commercialRegisterionNo]);

    if ([nationalId, fal, unified, advertiser, cr].every((v) => v.isEmpty)) return null;

    String masked(String v) => v.length <= 4 ? v : '${'•' * (v.length - 4)}${v.substring(v.length - 4)}';

    return _Section(
      title: 'prof_identity'.tr,
      icon: Icons.badge_rounded,
      children: [
        if (nationalId.isNotEmpty)
          _InfoRow(
            icon: Icons.credit_card_rounded,
            label: 'prof_national_id'.tr,
            value: _showId ? nationalId : masked(nationalId),
            ltr: true,
            action: IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() => _showId = !_showId),
              icon: Icon(_showId ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: _muted),
            ),
          ),
        if (fal.isNotEmpty)
          _InfoRow(
            icon: Icons.workspace_premium_rounded,
            label: 'prof_fal'.tr,
            value: fal,
            ltr: true,
            highlight: true,
            onCopy: () => _copy(fal),
          ),
        if (unified.isNotEmpty)
          _InfoRow(
            icon: Icons.domain_rounded,
            label: 'prof_unified'.tr,
            value: unified,
            ltr: true,
            onCopy: () => _copy(unified),
          ),
        if (cr.isNotEmpty)
          _InfoRow(icon: Icons.store_rounded, label: 'prof_cr'.tr, value: cr, ltr: true, onCopy: () => _copy(cr)),
        if (advertiser.isNotEmpty)
          _InfoRow(
            icon: Icons.campaign_rounded,
            label: 'prof_advertiser_no'.tr,
            value: advertiser,
            ltr: true,
            onCopy: () => _copy(advertiser),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // الإجراءات
  // ---------------------------------------------------------------------

  Widget _actionsCard(UserInfoModel user) {
    return _Section(
      title: 'my_account'.tr,
      icon: Icons.grid_view_rounded,
      children: [
        _ActionTile(
          icon: Icons.home_work_outlined,
          color: _brand,
          title: 'my_ads'.tr,
          badge: (user.estateCount ?? 0) > 0 ? '${user.estateCount}' : null,
          onTap: () => _openMyAds(user),
        ),
        _ActionTile(
          icon: Icons.account_balance_wallet_outlined,
          color: _green,
          title: 'wallet'.tr,
          onTap: () => Get.toNamed(RouteHelper.getWalletRoute(true)),
        ),
        _ActionTile(
          icon: Icons.manage_accounts_outlined,
          color: const Color(0xFF7C3AED),
          title: 'prof_edit_profile'.tr,
          onTap: () => Get.toNamed(RouteHelper.getUpdateProfileRoute()),
        ),
        _ActionTile(
          icon: Icons.settings_outlined,
          color: _muted,
          title: 'app_settings'.tr,
          onTap: () => Get.toNamed(RouteHelper.getSettingsRoute()),
        ),
      ],
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout_rounded, color: _danger, size: 20),
        label: Text('logout'.tr, style: _t(15, w: FontWeight.w700, c: _danger)),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: _danger.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // أدوات
  // ---------------------------------------------------------------------

  void _openMyAds(UserInfoModel user) {
    Get.find<UserController>().getUserInfoByID(user.id ?? 0);
    Get.toNamed(RouteHelper.getProfileAgentRoute(user.id ?? 0, 1));
  }

  void _copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    showCustomSnackBar('prof_copied'.tr, isError: false);
  }

  void _confirmLogout() {
    Get.dialog(
      ConfirmationDialog(
        icon: Images.support,
        description: 'are_you_sure_to_logout'.tr,
        isLogOut: true,
        onYesPressed: () {
          Get.find<AuthController>().clearSharedData();
          Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
        },
      ),
      useSafeArea: false,
    );
  }

  void _confirmDeleteAccount(UserController userCtrl) {
    Get.dialog(
      ConfirmationDialog(
        icon: Images.support,
        title: 'are_you_sure_to_delete_account'.tr,
        description: 'it_will_remove_your_all_information'.tr,
        isLogOut: true,
        onYesPressed: () => userCtrl.removeUser(),
      ),
      useSafeArea: false,
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(20),
  boxShadow: [
    BoxShadow(color: _navy.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 6)),
  ],
);

// ===========================================================================
// عناصر الواجهة
// ===========================================================================

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.transparent = false});

  final String title;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: transparent ? null : _navy,
      padding: EdgeInsets.fromLTRB(8, top + 6, 8, 6),
      child: Row(
        children: [
          if (Navigator.of(context).canPop())
            Material(
              color: Colors.white.withValues(alpha: 0.16),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Get.back(),
                child: const Padding(
                  padding: EdgeInsets.all(9),
                  child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                ),
              ),
            )
          else
            const SizedBox(width: 34),
          Expanded(
            child: Text(title,
                textAlign: TextAlign.center, style: _t(17, w: FontWeight.w700, c: Colors.white, h: 1.2)),
          ),
          const SizedBox(width: 34),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.children, this.trailing});

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, trailing == null ? 14 : 6, 8, trailing == null ? 8 : 0),
            child: Row(children: [
              Icon(icon, size: 17, color: _brand),
              const SizedBox(width: 7),
              Expanded(child: Text(title, style: _t(14.5, w: FontWeight.w700, h: 1.3))),
              if (trailing != null) trailing!,
            ]),
          ),
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 64, endIndent: 16, color: _line),
            children[i],
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.empty = false,
    this.ltr = false,
    this.highlight = false,
    this.onCopy,
    this.action,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool empty;
  final bool ltr;
  final bool highlight;
  final VoidCallback? onCopy;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (highlight ? _green : _brand).withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: highlight ? _green : _brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _t(11.5, c: _muted, h: 1.3)),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: ltr && !empty ? TextDirection.ltr : null,
                  style: empty
                      ? _t(13, c: _muted.withValues(alpha: 0.8), h: 1.3).copyWith(fontStyle: FontStyle.italic)
                      : _t(14.5, w: FontWeight.w600, h: 1.3).copyWith(letterSpacing: ltr ? 0.6 : 0),
                ),
              ],
            ),
          ),
          if (action != null) action!,
          if (onCopy != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'prof_copy'.tr,
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 17, color: _muted),
            ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: _t(14.5, w: FontWeight.w600, h: 1.3))),
          if (badge != null)
            Container(
              margin: const EdgeInsetsDirectional.only(end: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: _brand.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(badge!, style: _t(12, w: FontWeight.w700, c: _brand, h: 1.3)),
            ),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            color: _muted.withValues(alpha: 0.7),
          ),
        ]),
      ),
    );
  }
}