// lib/features/estate_request/data/estate_request_model.dart
//
// طلب عقار كما يرجعه السيرفر (مع العلاقات region, city, category, districts).

import 'package:flutter/material.dart';
import 'package:get/get.dart';

int _int(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;
String _str(dynamic v) => v == null || '$v' == 'null' ? '' : '$v';
double? _num(dynamic v) => v == null ? null : double.tryParse('$v'.replaceAll(',', ''));

/// 1500000 => 1,500,000 (بدون كسور إذا كان الرقم صحيحًا).
String formatRequestNumber(double v) {
  final whole = v == v.roundToDouble();
  final raw = whole ? v.round().toString() : v.toStringAsFixed(2);
  final parts = raw.split('.');
  final buf = StringBuffer();
  final digits = parts[0];
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return parts.length > 1 ? '$buf.${parts[1]}' : buf.toString();
}

/// نص نطاق مثل "100 – 500" أو "من 100" أو "حتى 500"، وفارغ إذا لم يُحدد.
String formatRequestRange(double? min, double? max) {
  if (min == null && max == null) return '';
  if (min != null && max != null) {
    return min == max ? formatRequestNumber(min) : '${formatRequestNumber(min)} – ${formatRequestNumber(max)}';
  }
  if (min != null) return 'request_range_from'.trParams({'v': formatRequestNumber(min)});
  return 'request_range_to'.trParams({'v': formatRequestNumber(max!)});
}

class EstateRequestDistrict {
  final String id;
  final String nameAr;
  final String nameEn;
  const EstateRequestDistrict({required this.id, required this.nameAr, required this.nameEn});

  factory EstateRequestDistrict.fromJson(Map<String, dynamic> json) => EstateRequestDistrict(
    id: _str(json['district_id'] ?? json['id']),
    nameAr: _str(json['name_ar']),
    nameEn: _str(json['name_en']),
  );

  String get label => Get.locale?.languageCode == 'ar' || nameEn.isEmpty ? nameAr : nameEn;
}

/// الواجهات المتاحة (نفس قيم السيرفر).
const List<String> kRequestFacades = ['north', 'south', 'east', 'west'];

class EstateRequestModel {
  final int id;
  final int regionId;
  final int cityId;
  final int categoryId;
  final String status;
  final String notes;
  final String createdAt;

  /// sale | rent
  final String purpose;
  /// residential | commercial
  final String usageType;
  final double? areaMin;
  final double? areaMax;
  final double? priceMin;
  final double? priceMax;
  /// 9665XXXXXXXX
  final String contactPhone;
  /// call | call_whatsapp
  final String contactMethod;
  /// أقل عرض شارع مطلوب (م)
  final double? streetWidth;
  /// الواجهات المطلوبة: north | south | east | west
  final List<String> facades;

  final String regionNameAr;
  final String regionNameEn;
  final String cityNameAr;
  final String cityNameEn;
  final String categoryNameAr;
  final String categoryNameEn;
  final List<EstateRequestDistrict> districts;

  const EstateRequestModel({
    required this.id,
    required this.regionId,
    required this.cityId,
    required this.categoryId,
    required this.status,
    required this.notes,
    required this.createdAt,
    this.purpose = '',
    this.usageType = '',
    this.areaMin,
    this.areaMax,
    this.priceMin,
    this.priceMax,
    this.contactPhone = '',
    this.contactMethod = 'call',
    this.streetWidth,
    this.facades = const [],
    required this.regionNameAr,
    required this.regionNameEn,
    required this.cityNameAr,
    required this.cityNameEn,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.districts,
  });

  factory EstateRequestModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    final region = m(json['region']);
    final city = m(json['city']);
    final category = m(json['category']);
    final rawDistricts = json['districts'];
    return EstateRequestModel(
      id: _int(json['id']),
      regionId: _int(json['region_id']),
      cityId: _int(json['city_id']),
      categoryId: _int(json['category_id']),
      status: _str(json['status']),
      notes: _str(json['notes']),
      createdAt: _str(json['created_at']),
      purpose: _str(json['purpose']),
      usageType: _str(json['usage_type']),
      areaMin: _num(json['area_min']),
      areaMax: _num(json['area_max']),
      priceMin: _num(json['price_min']),
      priceMax: _num(json['price_max']),
      contactPhone: _str(json['contact_phone']),
      contactMethod: _str(json['contact_method']).isEmpty ? 'call' : _str(json['contact_method']),
      streetWidth: _num(json['street_width']),
      facades: json['facades'] is List
          ? (json['facades'] as List).map((e) => '$e').where(kRequestFacades.contains).toList()
          : const [],
      regionNameAr: _str(region['name_ar']),
      regionNameEn: _str(region['name_en']),
      cityNameAr: _str(city['name_ar']),
      cityNameEn: _str(city['name_en']),
      categoryNameAr: _str(category['name_ar']),
      categoryNameEn: _str(category['name']),
      districts: rawDistricts is List
          ? rawDistricts
          .whereType<Map>()
          .map((e) => EstateRequestDistrict.fromJson(Map<String, dynamic>.from(e)))
          .toList()
          : const [],
    );
  }

  bool get _ar => Get.locale?.languageCode == 'ar';
  String get regionLabel => _ar || regionNameEn.isEmpty ? regionNameAr : regionNameEn;
  String get cityLabel => _ar || cityNameEn.isEmpty ? cityNameAr : cityNameEn;
  String get categoryLabel => _ar || categoryNameEn.isEmpty ? categoryNameAr : categoryNameEn;

  String get purposeLabel => purpose.isEmpty ? '' : 'request_purpose_$purpose'.tr;
  String get facadesLabel => facades.map((f) => 'request_facade_$f'.tr).join('، ');
  String get usageLabel => usageType.isEmpty ? '' : 'request_usage_$usageType'.tr;
  bool get isRent => purpose == 'rent';
  bool get hasWhatsapp => contactMethod == 'call_whatsapp';
  String get areaLabel => formatRequestRange(areaMin, areaMax);
  String get priceLabel => formatRequestRange(priceMin, priceMax);

  /// الرقم بصيغة محلية للعرض: 050 123 4567
  String get phoneDisplay {
    final d = contactPhone.replaceAll(RegExp(r'\D'), '');
    final local = d.startsWith('966') ? '0${d.substring(3)}' : d;
    if (local.length != 10) return local;
    return '${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
  }

  /// السيرفر يسمح بالتعديل ما دام الطلب قيد الانتظار فقط.
  bool get isEditable => const {'', 'pending', '0'}.contains(status);

  /// التاريخ بصيغة 2026/11/04.
  String get dateLabel {
    final d = DateTime.tryParse(createdAt)?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}/${two(d.month)}/${two(d.day)}';
  }
}

/// لون ونص الحالة.
({Color color, String label, IconData icon}) estateRequestStatus(String status) {
  switch (status) {
    case 'pending':
    case '0':
    case '':
      return (color: const Color(0xFFD97706), label: 'request_status_pending'.tr, icon: Icons.schedule_rounded);
    case 'processing':
    case 'in_progress':
      return (color: const Color(0xFF2E6DA4), label: 'request_status_processing'.tr, icon: Icons.autorenew_rounded);
    case 'matched':
    case 'completed':
    case 'approved':
      return (color: const Color(0xFF16A34A), label: 'request_status_completed'.tr, icon: Icons.check_circle_rounded);
    case 'rejected':
    case 'cancelled':
    case 'canceled':
    case 'closed':
      return (color: const Color(0xFFE5484D), label: 'request_status_closed'.tr, icon: Icons.cancel_rounded);
    default:
      return (color: const Color(0xFF6B7280), label: status, icon: Icons.info_rounded);
  }
}

/// أيقونة حسب اسم التصنيف (عربي أو إنجليزي).
IconData estateCategoryIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('ارض') || n.contains('أرض') || n.contains('land')) return Icons.landscape_rounded;
  if (n.contains('فيلا') || n.contains('villa')) return Icons.villa_rounded;
  if (n.contains('شقة') || n.contains('شقه') || n.contains('apartment')) return Icons.apartment_rounded;
  if (n.contains('عمار') || n.contains('building')) return Icons.domain_rounded;
  if (n.contains('محل') || n.contains('shop') || n.contains('store')) return Icons.storefront_rounded;
  if (n.contains('مكتب') || n.contains('office')) return Icons.business_center_rounded;
  if (n.contains('مزرع') || n.contains('farm')) return Icons.agriculture_rounded;
  if (n.contains('استراح') || n.contains('rest') || n.contains('شاليه') || n.contains('chalet')) {
    return Icons.pool_rounded;
  }
  if (n.contains('مستودع') || n.contains('warehouse')) return Icons.warehouse_rounded;
  if (n.contains('دور') || n.contains('floor')) return Icons.layers_rounded;
  return Icons.home_work_rounded;
}
