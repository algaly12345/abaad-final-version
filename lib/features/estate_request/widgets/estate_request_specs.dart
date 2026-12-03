// lib/features/estate_request/view/widgets/estate_request_specs.dart
//
// عرض مواصفات طلب العقار (الغرض، الاستخدام، المساحة، السعر) وأزرار التواصل.
// مشترك بين "طلباتي" و"طلبات العملاء".

import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _sale = Color(0xFF7C3AED);
const Color _rent = Color(0xFF0891B2);
const Color _whatsapp = Color(0xFF128C7E);

TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.3}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

/// شارات الغرض والاستخدام + سطر المساحة والسعر.
class EstateRequestSpecs extends StatelessWidget {
  final EstateRequestModel request;
  const EstateRequestSpecs({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final dark = Get.isDarkMode;
    final textMain = dark ? Colors.white : const Color(0xFF1B2433);
    final textSub = dark ? Colors.white60 : const Color(0xFF6B7280);
    final hasBadges = r.purposeLabel.isNotEmpty || r.usageLabel.isNotEmpty;
    final hasRanges = r.areaLabel.isNotEmpty || r.priceLabel.isNotEmpty;
    final hasStreet = r.streetWidth != null || r.facades.isNotEmpty;
    if (!hasBadges && !hasRanges && !hasStreet) return const SizedBox.shrink();

    Widget badge(String text, IconData icon, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(text, style: _ts(11.5, weight: FontWeight.w700, color: color, height: 1.2)),
        ],
      ),
    );

    Widget metric(IconData icon, String label, String value, String unit) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: _brand),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: _ts(10.5, color: textSub, height: 1.2)),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: value.isEmpty ? '—' : value),
                      if (value.isNotEmpty) TextSpan(text: ' $unit', style: _ts(10.5, color: textSub)),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(12.5, weight: FontWeight.w700, color: textMain, height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasBadges)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (r.purposeLabel.isNotEmpty)
                badge(r.purposeLabel, r.isRent ? Icons.vpn_key_rounded : Icons.sell_rounded, r.isRent ? _rent : _sale),
              if (r.usageLabel.isNotEmpty)
                badge(
                  r.usageLabel,
                  r.usageType == 'commercial'
                      ? Icons.storefront_rounded
                      : (r.usageType == 'residential_commercial' ? Icons.domain_rounded : Icons.family_restroom_rounded),
                  r.usageType == 'commercial'
                      ? const Color(0xFFD97706)
                      : (r.usageType == 'residential_commercial' ? const Color(0xFF7C3AED) : const Color(0xFF16A34A)),
                ),
            ],
          ),
        if (hasBadges && hasRanges) const SizedBox(height: 8),
        if (hasRanges)
          Row(
            children: [
              metric(Icons.square_foot_rounded, 'request_area'.tr, r.areaLabel, 'request_unit_sqm'.tr),
              const SizedBox(width: 8),
              metric(
                Icons.payments_rounded,
                (r.isRent ? 'request_price_rent' : 'request_price_sale').tr,
                r.priceLabel,
                'request_unit_sar'.tr,
              ),
            ],
          ),
        if (hasStreet) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              metric(
                Icons.add_road_rounded,
                'request_street_width'.tr,
                r.streetWidth == null ? '' : 'request_min_value'.trParams({'v': formatRequestNumber(r.streetWidth!)}),
                'request_unit_m'.tr,
              ),
              const SizedBox(width: 8),
              metric(Icons.crop_square_rounded, 'request_facades'.tr, r.facadesLabel, ''),
            ],
          ),
        ],
      ],
    );
  }
}

/// أزرار الاتصال وواتساب حسب طريقة التواصل التي اختارها صاحب الطلب.
class EstateRequestContactButtons extends StatelessWidget {
  final EstateRequestModel request;
  const EstateRequestContactButtons({super.key, required this.request});

  Future<void> _open(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) showCustomSnackBar('request_contact_open_failed'.tr);
    } catch (_) {
      showCustomSnackBar('request_contact_open_failed'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final phone = r.contactPhone.replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return const SizedBox.shrink();
    final dark = Get.isDarkMode;
    final textSub = dark ? Colors.white60 : const Color(0xFF6B7280);

    final message = 'request_whatsapp_message'.trParams({
      'type': r.categoryLabel,
      'city': r.cityLabel,
      'id': '${r.id}',
    });

    Widget button({
      required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap,
      bool filled = true,
    }) =>
        Expanded(
          child: SizedBox(
            height: 50,
            child: filled
                ? ElevatedButton.icon(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: Icon(icon, size: 19),
              label: Text(label, style: _ts(14, weight: FontWeight.w700, color: Colors.white)),
            )
                : OutlinedButton.icon(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: Icon(icon, size: 19),
              label: Text(label, style: _ts(14, weight: FontWeight.w700, color: color)),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.support_agent_rounded, size: 18, color: textSub),
            const SizedBox(width: 6),
            Text('request_contact_section'.tr, style: _ts(13.5, weight: FontWeight.w700, color: textSub)),
            const Spacer(),
            Text(
              r.phoneDisplay,
              textDirection: TextDirection.ltr,
              style: _ts(14, weight: FontWeight.w700, color: dark ? Colors.white : const Color(0xFF1B2433))
                  .copyWith(letterSpacing: 0.8),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            button(
              icon: Icons.call_rounded,
              label: 'request_contact_call'.tr,
              color: _brand,
              filled: !r.hasWhatsapp,
              onTap: () => _open(Uri(scheme: 'tel', path: '+$phone')),
            ),
            if (r.hasWhatsapp) ...[
              const SizedBox(width: 10),
              button(
                icon: Icons.chat_rounded,
                label: 'request_contact_whatsapp'.tr,
                color: _whatsapp,
                onTap: () => _open(Uri.https('wa.me', '/$phone', {'text': message})),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
