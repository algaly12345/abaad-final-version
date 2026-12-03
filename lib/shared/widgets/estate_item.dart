import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/features/favourite/controller/wishlist_controller.dart';
import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/shared/utils/dimensions.dart';
import 'package:abaad_flutter/shared/utils/images.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:abaad_flutter/shared/widgets/confirmation_dialog.dart';
import 'package:abaad_flutter/shared/widgets/custom_image.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:abaad_flutter/shared/widgets/view_image_dilog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;


import '../../features/profile/view/screens/edit_estate_screen.dart';

/// لون العروض: يميّز العقار المخفّض في القائمة وفي تفاصيل العرض.
const Color kOfferColor = Color(0xFFC8372D);

class EstateItem extends StatelessWidget {
  final Estate? estate;
  final bool? fav;
  final int? isMyProfile;
  final void Function()? onPressed;

  const EstateItem({super.key, required this.estate, this.onPressed, this.fav = false, this.isMyProfile = 0});

  @override
  Widget build(BuildContext context) {
    final currentLocale = Get.locale;
    bool isArabic = currentLocale?.languageCode == 'ar';
    final EstateDiscountInfo offer = EstateDiscountInfo.of(estate);

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: context.width,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          // [تخفيض] إطار بلون العروض يميّز العقار المخفّض في القائمة.
          border: offer.active ? Border.all(color: kOfferColor.withOpacity(0.55), width: 1.3) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              spreadRadius: 0,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Estate Image
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    children: [
                      GetBuilder<SplashController>(
                        builder: (splashController) {
                          String baseUrl = Get.find<SplashController>().configModel?.baseUrls?.estateImageUrl ?? "";
                          return CustomImage(
                            image: (estate?.images != null && estate!.images!.isNotEmpty)
                                ? "$baseUrl/${estate!.images![0]}"
                                : Images.estate_type,
                            fit: BoxFit.cover,
                            placeholder: "assets/image/logo.png",
                            width: 120,
                            height: 120,
                          );
                        },
                      ),
                      // [تخفيض] شارة الخصم فوق الصورة
                      if (offer.active)
                        PositionedDirectional(
                          top: 8,
                          start: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: const BoxDecoration(
                              color: kOfferColor,
                              borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(8)),
                            ),
                            child: Text(
                              'خصم ${offer.percentLabel}%',
                              style: robotoBold.copyWith(fontSize: 11, color: Colors.white),
                            ),
                          ),
                        ),
                      // [تخفيض] زر تفاصيل العرض على أسفل الصورة، حتى لا يزيد
                      // ارتفاع البطاقة عن ارتفاعها السابق.
                      if (offer.active)
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: 0,
                          child: Material(
                            color: kOfferColor.withOpacity(0.92),
                            child: InkWell(
                              onTap: () => showEstateOfferDetails(context, estate),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'تفاصيل العرض',
                                      style: robotoBold.copyWith(fontSize: 11, color: Colors.white),
                                    ),
                                    const Icon(Icons.chevron_left_rounded, size: 16, color: Colors.white),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Estate Details - wrapped in Expanded to prevent overflow
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, // Important to prevent overflow
                  children: <Widget>[
                    // Header with price and actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Price
                        Flexible(child: _buildPrice(context, offer)),

                        // Action buttons
                        Row(
                          mainAxisSize: MainAxisSize.min, // Prevent overflow
                          children: [
                            // Favorite button
                            if (fav ?? false) ...[
                              const SizedBox(width: 8),
                              GetBuilder<WishListController>(
                                builder: (wishController) {
                                  bool isWished = wishController.wishRestIdList.contains(estate?.estate_id);
                                  return Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: InkWell(
                                      onTap: () {
                                        if (Get.find<AuthController>().isLoggedIn()) {
                                          isWished
                                              ? wishController.removeFromWishList(estate?.estate_id ?? 0)
                                              : wishController.addToWishList(estate!, true);
                                        } else {
                                          showCustomSnackBar('you_are_not_logged_in'.tr);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(16),
                                      child: Icon(
                                        isWished ? Icons.favorite : Icons.favorite_border,
                                        size: 18,
                                        color: isWished ? Colors.red : Theme.of(context).hintColor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Location and type
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: Theme.of(context).hintColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isArabic
                                ? "${estate?.categoryNameAr} - ${estate?.city} - ${estate?.districts ?? ''}"
                                : "${estate?.categoryName} - ${estate?.zoneName} - ${estate?.districts}",
                            style: robotoRegular.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: Theme.of(context).hintColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              estate?.advertisementType ?? "",
                              style: robotoMedium.copyWith(
                                fontSize: Dimensions.fontSizeExtraSmall,
                                color: Theme.of(context).primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // License number
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: Theme.of(context).hintColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "رقم ترخيص الإعلان".tr,
                          style: robotoRegular.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            "${estate?.adLicenseNumber}",
                            style: robotoMedium.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: Theme.of(context).primaryColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Property features or description - IMPROVED SECTION
                    Flexible(
                      child: estate?.category != "5"
                          ? estate?.property != null
                          ? SizedBox(
                        height: 20, // Reduced height
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: estate?.property?.length,
                          scrollDirection: Axis.horizontal,
                          itemBuilder: (context, index) {
                            return _buildPropertyFeature(context, index);
                          },
                        ),
                      )
                          : const SizedBox.shrink()
                          : Text(
                        estate?.shortDescription ?? "",
                        style: robotoRegular.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: Theme.of(context).hintColor,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // Profile actions (edit, delete, etc.)
              if (isMyProfile == 1)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min, // Important to prevent overflow
                    children: [
                      _buildActionButton(
                        context,
                        Icons.delete_forever,
                        Colors.red,
                            () {
                          Get.dialog(
                            ConfirmationDialog(
                              icon: Images.support,
                              title: 'do_you_really_want_to_delete_this_offer'.tr,
                              description: 'you_will_remove_all_your_information_from_the_offer'.tr,
                              isLogOut: true,
                              onYesPressed: () => Get.find<EstateController>().deleteEstate(estate?.id ?? 0),
                            ),
                            useSafeArea: false,
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildActionButton(
                        context,
                        Icons.edit_note_rounded,
                        Colors.orange,
                            () {
                          // [تعديل] يفتح شاشة التعديل الجديدة ويمرّر العقار كاملًا
                          // (الوصف، الجولة، التفاوض، التخفيض).
                          final Estate? current = estate;
                          if (current == null) return;
                          Get.to(() => EditEstateScreen(estate: current));
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildActionButton(
                        context,
                        Icons.image_sharp,
                        Colors.blue,
                            () async {
                          Get.find<EstateController>().currentIndex == 0;
                          Get.find<EstateController>().categoryIndex == 0;
                          await Get.dialog(ViewImageUploadScreen(estate!));
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// السعر: بدون خصم يُعرض كما كان. مع الخصم يُعرض السعر الجديد بلون العروض
  /// والسعر القديم مشطوبًا تحته.
  Widget _buildPrice(BuildContext context, EstateDiscountInfo offer) {
    final hint = Theme.of(context).hintColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          offer.headlineLabel(discounted: offer.active),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: hint),
        ),
        const SizedBox(height: 2),
        // السعر الجديد والقديم في سطر واحد، فلا يزيد ارتفاع البطاقة.
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              formatAmount(offer.active ? offer.headlineNew : offer.headlineOld),
              style: robotoBold.copyWith(
                fontSize: Dimensions.fontSizeLarge,
                color: offer.active ? kOfferColor : Theme.of(context).primaryColor,
              ),
            ),
            if (offer.active) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  formatAmount(offer.headlineOld),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: robotoRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: hint,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: hint,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPropertyFeature(BuildContext context, int index) {
    final property = estate?.property?[index];
    final propertyName = property?.name ?? "";

    // Define property type configurations
    final Map<String, Map<String, dynamic>> propertyConfigs = {
      "حمام": {
        "icon": Images.bathroom,
        "label": "bathroom".tr,
      },
      "مطبخ": {
        "icon": Images.kitchen,
        "label": "kitchen".tr,
      },
      "مطلبخ": {
        "icon": Images.kitchen,
        "label": "kitchen".tr,
      },
      "غرف نوم": {
        "icon": Images.bed,
        "label": "bedrooms".tr,
      },
      "صلات": {
        "icon": Images.setroom,
        "label": "lounges".tr,
      },
    };

    if (!propertyConfigs.containsKey(propertyName)) {
      return const SizedBox.shrink();
    }

    final config = propertyConfigs[propertyName]!;
    final icon = config["icon"] as String;
    final label = config["label"] as String;

    return Container(
      margin: const EdgeInsets.only(right: 6), // Reduced margin
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), // Reduced padding
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.08), // More subtle background
        borderRadius: BorderRadius.circular(15), // Adjusted border radius
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            icon,
            height: 14, // Reduced icon size
            width: 14,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 3), // Reduced spacing
          Text(
            "$label ${property?.number ?? 0}",
            style: robotoMedium.copyWith(
              fontSize: 10, // Smaller font size
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, IconData icon, Color color, VoidCallback onPressed) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Icon(
          icon,
          color: color,
          size: 20,
        ),
      ),
    );
  }

  /// نفس دالتك السابقة، مع قبول الأرقام التي فيها فواصل، وإرجاع "—" بدل
  /// كلمة "null" عند عدم وجود سعر.
  String formatPrice(String priceStr) => formatAmount(estateParseAmount(priceStr));
}

// ===========================================================================
// [تخفيض] حساب العرض وعرض تفاصيله
// ===========================================================================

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
    return "${(price / 1000000).toStringAsFixed(2)} مليون";
  } else if (price >= 1000) {
    return "${(price / 1000).toStringAsFixed(2)} ألف";
  }
  return NumberFormat('#,##0.##', 'en').format(price);
}

/// صيغة كاملة للتفاصيل: "1,350,000 ر.س".
String formatFullAmount(num? price) {
  if (price == null) return '—';
  return '${NumberFormat('#,##0.##', 'en').format(price)} ر.س';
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
    final base = (isLand && !_hasTotal) ? 'سعر المتر' : 'price'.tr;
    return discounted ? '$base بعد الخصم' : base;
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
                child: Text('إغلاق', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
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
                  'عرض خاص على السعر',
                  style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: ink),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: kOfferColor, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  'خصم ${offer.percentLabel}%',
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
              'يوفّر المشتري ${formatFullAmount(saving)}',
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: const Color(0xFF0E7A55)),
            ),
          ],

          // في الأرض: سعر المتر قبل وبعد، تحت الإجمالي
          if (offer.isLand && offer._hasTotal) ...[
            Divider(height: 28, color: hint.withOpacity(0.25)),
            _row(context, 'سعر المتر قبل الخصم', formatFullAmount(offer.basePrice), strike: true),
            _row(context, 'سعر المتر بعد الخصم', formatFullAmount(offer.priceAfter), highlight: true),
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