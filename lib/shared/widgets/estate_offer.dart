// عناصر العروض المشتركة بين بطاقات العقار وصفحة التفاصيل:
// حساب الخصم، تنسيق المبالغ، شارة الخصم، ونافذة/بطاقة تفاصيل العرض.
//
// المكان: lib/shared/widgets/estate_offer.dart

import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/shared/utils/dimensions.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// لون العروض: يميّز العقار المخفّض في القوائم وفي تفاصيل العرض.
const Color kOfferColor = Color(0xFFC8372D);

/// لون العروض المقدّمة من مزوّدي الخدمة (service_offers).
const Color kServiceOfferColor = Color(0xFFE08A00);

const Set<String> _landTypes = {'ارض', 'أرض'};

/// "1,500,000" أو "١٥٠٠٠٠٠" تصبح 1500000. يعيد null إن لم يكن رقمًا.
num? estateParseAmount(String? raw) {
  if (raw == null) return null;
  final buffer = StringBuffer();
  for (final rune in raw.runes) {
    if (rune >= 0x30 && rune <= 0x39) {
      buffer.writeCharCode(rune);
    } else if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(rune - 0x0660 + 0x30);
    } else if (rune == 0x2E) {
      buffer.write('.');
    }
  }
  return num.tryParse(buffer.toString());
}

/// صيغة مختصرة للقائمة: "1.35 مليون"، "850.00 ألف"، "900".
String formatAmount(num? price) {
  if (price == null) return '—';
  if (price >= 1000000) {
    return 'amount_million'.trParams({'value': (price / 1000000).toStringAsFixed(2)});
  } else if (price >= 1000) {
    return 'amount_thousand'.trParams({'value': (price / 1000).toStringAsFixed(2)});
  }
  return NumberFormat('#,##0.##', 'en').format(price);
}

/// صيغة كاملة للتفاصيل: "1,350,000 ر.س".
String formatFullAmount(num? price) {
  if (price == null) return '—';
  return 'amount_sar'.trParams({'amount': NumberFormat('#,##0.##', 'en').format(price)});
}

/// كل ما يلزم لعرض الخصم، محسوبًا مرة واحدة من بيانات العقار.
class EstateDiscountInfo {
  EstateDiscountInfo._({
    required this.isLand,
    required this.percent,
    required this.basePrice,
    required this.priceAfter,
    required this.baseTotal,
    required this.totalAfter,
  });

  factory EstateDiscountInfo.of(Estate? estate) {
    final bool isLand = _landTypes.contains((estate?.categoryName ?? '').trim()) ||
        _landTypes.contains((estate?.property_type ?? '').trim());

    final num? basePrice = estateParseAmount(estate?.price);
    final num? priceAfter = estateParseAmount(estate?.priceAfterDiscount);
    final num? baseTotal = estateParseAmount(estate?.totalPrice);
    num? totalAfter = estateParseAmount(estate?.totalPriceAfterDiscount);

    // إن لم يحسب الخادم الإجمالي بعد الخصم (عقارات أقدم)، نحسبه بنفس النسبة.
    if (totalAfter == null && baseTotal != null && baseTotal > 0 &&
        basePrice != null && basePrice > 0 && priceAfter != null) {
      totalAfter = baseTotal * priceAfter / basePrice;
    }

    return EstateDiscountInfo._(
      isLand: isLand,
      percent: (estate?.hasDiscount ?? false) ? (estate?.discountPercent ?? 0) : 0,
      basePrice: basePrice,
      priceAfter: priceAfter,
      baseTotal: baseTotal,
      totalAfter: totalAfter,
    );
  }

  final bool isLand;
  final double percent;

  /// في الأرض: سعر المتر. في غيرها: السعر الكامل.
  final num? basePrice;
  final num? priceAfter;

  /// إجمالي الأرض (قد يكون فارغًا لغير الأرض).
  final num? baseTotal;
  final num? totalAfter;

  bool get active => percent > 0 && priceAfter != null && priceAfter! > 0;

  bool get _hasTotal => isLand && baseTotal != null && baseTotal! > 0;

  /// المبلغ المعروض سعر متر (أرض بدون إجمالي معروف).
  bool get isPerMeter => isLand && !_hasTotal;

  String get percentLabel {
    final rounded = (percent * 10).roundToDouble() / 10;
    return rounded == rounded.roundToDouble() ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(1);
  }

  /// المبلغ الرئيسي في البطاقة، بنفس منطق البطاقة السابق: الأرض تعرض إجمالي
  /// سعرها، وإن لم يتوفر الإجمالي يُعرض سعر المتر.
  num? get headlineOld => _hasTotal ? baseTotal : basePrice;
  num? get headlineNew => _hasTotal ? totalAfter : priceAfter;

  num? get headlineSaving {
    final oldValue = headlineOld, newValue = headlineNew;
    if (oldValue == null || newValue == null) return null;
    return oldValue - newValue;
  }

  String headlineLabel({required bool discounted}) {
    final base = (isLand && !_hasTotal) ? 'price_per_meter'.tr : 'price'.tr;
    return discounted ? 'offer_after_discount'.trParams({'label': base}) : base;
  }
}

/// يفتح تفاصيل العرض من الأسفل. يمكن استدعاؤه من أي شاشة.
void showEstateOfferDetails(BuildContext context, Estate? estate) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(sheetContext).hintColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            EstateOfferDetails(estate: estate),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text('action_close'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// بطاقة تفاصيل العرض. تُستخدم في النافذة السفلية، ويمكن وضعها كما هي في
/// صفحة تفاصيل العقار: `EstateOfferDetails(estate: estate)`.
/// لا تعرض شيئًا إن لم يكن على العقار خصم.
class EstateOfferDetails extends StatelessWidget {
  const EstateOfferDetails({super.key, required this.estate});

  final Estate? estate;

  @override
  Widget build(BuildContext context) {
    final offer = EstateDiscountInfo.of(estate);
    if (!offer.active) return const SizedBox.shrink();

    final hint = Theme.of(context).hintColor;
    final ink = Theme.of(context).textTheme.bodyLarge?.color;
    final saving = offer.headlineSaving;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kOfferColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kOfferColor.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_offer_rounded, color: kOfferColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'offer_special_price_title'.tr,
                  style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: ink),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: kOfferColor, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  'offer_discount_badge'.trParams({'percent': offer.percentLabel}),
                  style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // المبلغ الرئيسي بعد الخصم وقبله
          Text(
            offer.headlineLabel(discounted: true),
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: hint),
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                formatFullAmount(offer.headlineNew),
                style: robotoBold.copyWith(fontSize: 22, color: kOfferColor),
              ),
              Text(
                formatFullAmount(offer.headlineOld),
                style: robotoRegular.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: hint,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: hint,
                ),
              ),
            ],
          ),
          if (saving != null && saving > 0) ...[
            const SizedBox(height: 4),
            Text(
              'offer_buyer_saves'.trParams({'amount': formatFullAmount(saving)}),
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: const Color(0xFF0E7A55)),
            ),
          ],

          // في الأرض: سعر المتر قبل وبعد، تحت الإجمالي
          if (offer.isLand && offer._hasTotal) ...[
            Divider(height: 28, color: hint.withOpacity(0.25)),
            _row(context, 'offer_price_per_meter_before'.tr, formatFullAmount(offer.basePrice), strike: true),
            _row(context, 'offer_price_per_meter_after'.tr, formatFullAmount(offer.priceAfter), highlight: true),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool strike = false, bool highlight = false}) {
    final hint = Theme.of(context).hintColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: hint)),
          ),
          Text(
            value,
            style: (highlight ? robotoBold : robotoMedium).copyWith(
              fontSize: Dimensions.fontSizeDefault,
              color: highlight ? kOfferColor : (strike ? hint : Theme.of(context).textTheme.bodyLarge?.color),
              decoration: strike ? TextDecoration.lineThrough : null,
              decorationColor: hint,
            ),
          ),
        ],
      ),
    );
  }
}

/// شارة "خصم 10%" الصغيرة. تُستخدم فوق صور العقارات.
class EstateDiscountBadge extends StatelessWidget {
  const EstateDiscountBadge({super.key, required this.offer, this.borderRadius});

  final EstateDiscountInfo offer;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    if (!offer.active) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: kOfferColor,
        borderRadius: borderRadius ?? BorderRadius.circular(6),
      ),
      child: Text(
        'offer_discount_badge'.trParams({'percent': offer.percentLabel}),
        style: robotoBold.copyWith(fontSize: 11, color: Colors.white),
      ),
    );
  }
}