import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/features/profile/data/models/userinfo_model.dart';
import 'package:abaad_flutter/shared/widgets/custom_image.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:abaad_flutter/shared/widgets/estate_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:abaad_flutter/shared/utils/images.dart';
import 'package:abaad_flutter/shared/widgets/details_dilog.dart';

/// ملف المسوق العقاري — نفس أسماء الكلاسات والمُنشئ (AgentProfileScreen،
/// SocialIcon، kAgentColor) فلا يلزم تعديل أي مكان يفتح هذه الشاشة.
const Color kAgentColor = Color(0xff0F4C81);
const Color kAgentColorLight = Color(0xff3A7BD5);

const String _font = 'IBMPlexSansArabic';
const Color _canvas = Color(0xFFF4F6F9);
const Color _ink = Color(0xFF1B2433);
const Color _muted = Color(0xFF6B7280);
const Color _line = Color(0xFFE6EBF1);
const Color _green = Color(0xFF0E9F6E);
const Color _whatsapp = Color(0xFF25D366);

TextStyle _t(double size, {FontWeight w = FontWeight.w500, Color c = _ink, double h = 1.4}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: w, color: c, height: h);

/// أول قيمة غير فارغة (ويتجاهل "null" النصية القادمة من السيرفر).
String _first(List<String?> values) {
  for (final v in values) {
    final s = (v ?? '').trim();
    if (s.isNotEmpty && s != 'null') return s;
  }
  return '';
}

class AgentProfileScreen extends StatefulWidget {
  final Userinfo? userInfo;
  final int? isMyProfile;

  const AgentProfileScreen({Key? key, this.userInfo, this.isMyProfile}) : super(key: key);

  @override
  State<AgentProfileScreen> createState() => _AgentProfileScreenState();
}

class _AgentProfileScreenState extends State<AgentProfileScreen> {
  bool get _isMine => widget.isMyProfile == 1;

  @override
  void initState() {
    super.initState();
    Get.find<AuthController>().getZoneList();
    _load();
  }

  Future<void> _load() => Get.find<UserController>().getEstateByUser(1, false, widget.userInfo?.id ?? 0);

  // ---------------------------------------------------------------------
  // البيانات المعروضة
  // ---------------------------------------------------------------------

  String _name(UserInfoModel? a) => _first([a?.name, a?.agent?.name, a?.userinfo?.name, widget.userInfo?.name]);

  String _phone(UserInfoModel? a) =>
      _first([a?.phone, a?.agent?.phone, a?.userinfo?.phone, widget.userInfo?.phone]);

  String _fal(UserInfoModel? a) => _first([
    a?.falLicenseNumber,
    a?.agent?.falLicenseNumber,
    a?.userinfo?.falLicenseNumber,
    widget.userInfo?.falLicenseNumber,
  ]);

  String _unified(UserInfoModel? a) => _first([a?.unified_number]);

  /// تاريخ الانضمام (من سجل الحساب أو سجل المسوق)، مثل "عضو منذ 09/2026".
  String _memberSince(UserInfoModel? a) {
    final raw = _first([a?.createdAt, a?.agent?.createdAt, a?.userinfo?.createdAt, widget.userInfo?.createdAt]);
    final d = DateTime.tryParse(raw);
    if (d == null) return '';
    return 'agent_member_since'.trParams({'date': '${d.month.toString().padLeft(2, '0')}/${d.year}'});
  }

  /// نوع المعلن: منشأة إن كان له رقم موحد، وإلا فرد.
  String _advertiserType(UserInfoModel? a) =>
      (_unified(a).isNotEmpty ? 'agent_type_establishment' : 'agent_type_individual').tr;

  bool _verified(UserInfoModel? a) {
    final v = (a?.accountVerification ?? '').toLowerCase();
    return v == '1' || v == 'true';
  }

  /// 0553074809 / +966553074809 / 966553074809 → 966553074809 (لواتساب).
  String _intlPhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('05')) d = '966${d.substring(1)}';
    if (d.startsWith('5') && d.length == 9) d = '966$d';
    return d;
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      body: GetBuilder<UserController>(builder: (ctrl) {
        final agent = ctrl.agentInfoModel;
        final estates = ctrl.estateModel?.estates;
        final loading = estates == null;
        final count = ctrl.estateModel?.totalSize ?? estates?.length ?? 0;

        return RefreshIndicator(
          color: kAgentColor,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(child: _header(agent)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _stats(agent, count, loading),
                      const SizedBox(height: 14),
                      _contactButtons(agent),
                      _licenseCard(agent),
                      _socialCard(agent),
                      const SizedBox(height: 20),
                      _listTitle(count, loading),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
              if (loading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator(color: kAgentColor)),
                  ),
                )
              else if (estates.isEmpty)
                SliverToBoxAdapter(child: _emptyAds())
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GetBuilder<EstateController>(
                          builder: (_) => Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _line),
                              boxShadow: [
                                BoxShadow(
                                  color: kAgentColor.withValues(alpha: 0.05),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: EstateItem(
                                estate: estates[index],
                                onPressed: () => Get.dialog(DettailsDilog(estate: estates[index])),
                                fav: false,
                                isMyProfile: widget.isMyProfile ?? 0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      childCount: estates.length,
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.of(context).padding.bottom)),
            ],
          ),
        );
      }),
    );
  }

  // ---------------------------------------------------------------------
  // الهيدر: الصورة + الاسم + التوثيق + نوع العضوية
  // ---------------------------------------------------------------------

  Widget _header(UserInfoModel? agent) {
    final top = MediaQuery.of(context).padding.top;
    final image =
        '${Get.find<SplashController>().configModel?.baseUrls?.customerImageUrl ?? ''}/${agent?.image ?? widget.userInfo?.image ?? ''}';
    final name = _name(agent);
    final since = _memberSince(agent);
    final verified = _verified(agent);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [kAgentColorLight, kAgentColor],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(top: -50, end: -40, child: _blob(170, 0.07)),
          PositionedDirectional(bottom: 20, start: -30, child: _blob(100, 0.05)),
          Padding(
            padding: EdgeInsets.fromLTRB(8, top + 4, 8, 24),
            child: Column(
              children: [
                // شريط علوي: رجوع + العنوان
                Row(children: [
                  _circleButton(Icons.arrow_back_ios_new_rounded, () => Get.back()),
                  Expanded(
                    child: Text(
                      (_isMine ? 'agent_my_profile' : 'agent_profile_title').tr,
                      textAlign: TextAlign.center,
                      style: _t(16.5, w: FontWeight.w700, c: Colors.white, h: 1.2),
                    ),
                  ),
                  const SizedBox(width: 40),
                ]),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: ClipOval(child: CustomImage(image: image, width: 92, height: 92, fit: BoxFit.cover)),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          name.isEmpty ? 'agent_default_name'.tr : name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _t(19, w: FontWeight.w700, c: Colors.white, h: 1.3),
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
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    // بدل نوع العضوية: نوع المعلن + التوثيق + تاريخ الانضمام
                    _headerChip(
                      _unified(agent).isNotEmpty ? Icons.business_rounded : Icons.person_rounded,
                      _advertiserType(agent),
                    ),
                    if (verified) _headerChip(Icons.verified_user_rounded, 'agent_nafath_verified'.tr),
                    if (since.isNotEmpty) _headerChip(Icons.event_available_rounded, since),
                  ],
                ),
              ],
            ),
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

  Widget _circleButton(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white.withValues(alpha: 0.16),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(11), child: Icon(icon, color: Colors.white, size: 17)),
    ),
  );

  Widget _headerChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: Colors.white),
      const SizedBox(width: 5),
      Text(text, style: _t(12, w: FontWeight.w600, c: Colors.white, h: 1.2)),
    ]),
  );

  // ---------------------------------------------------------------------
  // بطاقة الأرقام
  // ---------------------------------------------------------------------

  Widget _stats(UserInfoModel? agent, int count, bool loading) {
    final fal = _fal(agent);
    Widget item(IconData icon, Color color, String value, String label) => Expanded(
      child: Column(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(height: 6),
        Text(value, maxLines: 1, style: _t(16, w: FontWeight.w700, h: 1.2)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11, c: _muted, h: 1.3)),
      ]),
    );
    Widget divider() => Container(width: 1, height: 44, color: _line);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: _card(),
        child: Row(children: [
          item(Icons.home_work_rounded, kAgentColor, loading ? '—' : '$count', 'agent_ads_count'.tr),
          divider(),
          item(
            _verified(agent) ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
            _verified(agent) ? _green : const Color(0xFFD97706),
            (_verified(agent) ? 'agent_yes' : 'agent_no').tr,
            'agent_verified_label'.tr,
          ),
          divider(),
          item(
            Icons.workspace_premium_rounded,
            fal.isEmpty ? _muted : _green,
            (fal.isEmpty ? 'agent_no' : 'agent_yes').tr,
            'agent_fal_label'.tr,
          ),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // أزرار التواصل
  // ---------------------------------------------------------------------

  Widget _contactButtons(UserInfoModel? agent) {
    final phone = _phone(agent);
    if (phone.isEmpty) return const SizedBox.shrink();
    final intl = _intlPhone(phone);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Expanded(
          child: _actionButton(
            title: 'agent_call'.tr,
            icon: Icons.call_rounded,
            color: kAgentColor,
            onTap: () async {
              final uri = Uri.parse('tel:+$intl');
              if (!await launchUrl(uri)) showCustomSnackBar('agent_call_failed'.tr);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actionButton(
            title: 'agent_whatsapp'.tr,
            icon: Icons.chat_rounded,
            color: _whatsapp,
            onTap: () async {
              final uri = Uri.parse('https://wa.me/$intl');
              if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                showCustomSnackBar('agent_whatsapp_failed'.tr);
              }
            },
          ),
        ),
      ]),
    );
  }

  Widget _actionButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(title, style: _t(14, w: FontWeight.w700, c: Colors.white, h: 1.2)),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // الترخيص والبيانات المهنية
  // ---------------------------------------------------------------------

  Widget _licenseCard(UserInfoModel? agent) {
    final fal = _fal(agent);
    final unified = _unified(agent);
    final phone = _phone(agent);
    final rows = <Widget>[
      if (fal.isNotEmpty)
        _infoRow(Icons.workspace_premium_rounded, 'agent_fal_number'.tr, fal, highlight: true),
      if (unified.isNotEmpty) _infoRow(Icons.domain_rounded, 'agent_unified_number'.tr, unified),
      if (_isMine && phone.isNotEmpty) _infoRow(Icons.phone_iphone_rounded, 'agent_phone'.tr, phone),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: _card(),
        padding: const EdgeInsets.only(bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(Icons.badge_rounded, 'agent_license_section'.tr),
            for (int i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 62, endIndent: 16, color: _line),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {bool highlight = false}) {
    final color = highlight ? _green : kAgentColor;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 6, 8),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: _t(11.5, c: _muted, h: 1.3)),
            Text(value,
                textDirection: TextDirection.ltr,
                style: _t(14.5, w: FontWeight.w700, h: 1.3).copyWith(letterSpacing: 0.6)),
          ]),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'agent_copy'.tr,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            showCustomSnackBar('agent_copied'.tr, isError: false);
          },
          icon: const Icon(Icons.copy_rounded, size: 17, color: _muted),
        ),
      ]),
    );
  }

  // ---------------------------------------------------------------------
  // روابط التواصل الاجتماعي
  // ---------------------------------------------------------------------

  Widget _socialCard(UserInfoModel? agent) {
    final links = <_SocialLink>[
      _SocialLink(icon: Images.instgram, url: agent?.instagram),
      _SocialLink(icon: Images.twiter, url: agent?.twitter),
      _SocialLink(icon: Images.website, url: agent?.website),
      _SocialLink(icon: Images.snap, url: agent?.snapchat),
      _SocialLink(icon: Images.tiktok, url: agent?.tiktok),
      _SocialLink(icon: Images.youtube, url: agent?.youtube),
    ].where((e) => _first([e.url]).isNotEmpty).toList();
    if (links.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: _card(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(Icons.public_rounded, 'agent_social'.tr),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final l in links) SocialIcon(iconData: l.icon, onPressed: () => _launchURL(l.url ?? '')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // قائمة الإعلانات
  // ---------------------------------------------------------------------

  Widget _listTitle(int count, bool loading) {
    return Row(children: [
      Container(
        width: 4,
        height: 20,
        decoration: BoxDecoration(color: kAgentColor, borderRadius: BorderRadius.circular(4)),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text((_isMine ? 'agent_my_ads' : 'agent_ads_title').tr,
            style: _t(16, w: FontWeight.w700, h: 1.3)),
      ),
      if (!loading)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: kAgentColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
          child: Text('$count', style: _t(12.5, w: FontWeight.w700, c: kAgentColor, h: 1.3)),
        ),
    ]);
  }

  Widget _emptyAds() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: _card(),
        child: Column(children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(color: kAgentColor.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: const Icon(Icons.home_work_outlined, color: kAgentColor, size: 30),
          ),
          const SizedBox(height: 12),
          Text('agent_no_ads'.tr, textAlign: TextAlign.center, style: _t(14, w: FontWeight.w600, c: _muted)),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // أدوات
  // ---------------------------------------------------------------------

  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _line),
    boxShadow: [
      BoxShadow(color: kAgentColor.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6)),
    ],
  );

  Widget _cardTitle(IconData icon, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    child: Row(children: [
      Icon(icon, size: 18, color: kAgentColor),
      const SizedBox(width: 7),
      Text(title, style: _t(14.5, w: FontWeight.w700, h: 1.3)),
    ]),
  );
}

/// يربط أيقونة برابط، لفلترة روابط التواصل الفارغة.
class _SocialLink {
  final String icon;
  final String? url;

  const _SocialLink({required this.icon, required this.url});
}

class SocialIcon extends StatelessWidget {
  final String? iconData;
  final VoidCallback? onPressed;

  const SocialIcon({super.key, this.iconData, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xffF4F7FB),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Center(child: Image.asset(iconData ?? '', height: 24, width: 24)),
        ),
      ),
    );
  }
}

Future<void> _launchURL(String link) async {
  var value = link.trim();
  if (value.isEmpty) {
    showCustomSnackBar('agent_no_link'.tr);
    return;
  }
  if (!value.startsWith('http')) value = 'https://$value';
  final url = Uri.tryParse(value);
  if (url == null || !await launchUrl(url, mode: LaunchMode.externalApplication)) {
    showCustomSnackBar('agent_bad_link'.tr);
  }
}