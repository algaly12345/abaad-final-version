// lib/features/vault/data/vault_item_model.dart
//
// عنصر "مذكرة الوسيط": طلب عميل أو عرض عقاري يحفظه المستخدم لنفسه فقط.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

int _int(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;
String _str(dynamic v) => v == null || '$v' == 'null' ? '' : '$v';
double? _num(dynamic v) => v == null ? null : double.tryParse('$v'.replaceAll(',', ''));

/// 1500000 => 1,500,000
String vaultNumber(double v) {
  final whole = v == v.roundToDouble();
  final raw = whole ? v.round().toString() : v.toStringAsFixed(2);
  final parts = raw.split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return parts.length > 1 ? '$buf.${parts[1]}' : buf.toString();
}

/// "100 – 500" / "من 100" / "حتى 500" / ""
String vaultRange(double? min, double? max) {
  if (min == null && max == null) return '';
  if (min != null && max != null) {
    return min == max ? vaultNumber(min) : '${vaultNumber(min)} – ${vaultNumber(max)}';
  }
  if (min != null) return 'request_range_from'.trParams({'v': vaultNumber(min)});
  return 'request_range_to'.trParams({'v': vaultNumber(max!)});
}

// ---------------------------------------------------------------------------
// القيم الثابتة (نفس قيم السيرفر)
// ---------------------------------------------------------------------------

class VaultKind {
  static const request = 'request';
  static const offer = 'offer';

  static String label(String k) => 'vault_kind_$k'.tr;
  static IconData icon(String k) => k == offer ? Icons.home_work_rounded : Icons.person_search_rounded;
  static Color color(String k) => k == offer ? const Color(0xFF0E9F6E) : const Color(0xFF2E6DA4);
}

class VaultStatus {
  static const all = ['new', 'active', 'negotiating', 'closed', 'archived'];

  static String label(String s) => 'vault_status_$s'.tr;

  static Color color(String s) {
    switch (s) {
      case 'new':
        return const Color(0xFF2E6DA4);
      case 'active':
        return const Color(0xFF0E9F6E);
      case 'negotiating':
        return const Color(0xFFD97706);
      case 'closed':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF6B7280);
    }
  }

  static IconData icon(String s) {
    switch (s) {
      case 'new':
        return Icons.fiber_new_rounded;
      case 'active':
        return Icons.bolt_rounded;
      case 'negotiating':
        return Icons.handshake_rounded;
      case 'closed':
        return Icons.verified_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }
}

class VaultClientRole {
  static const all = [
    'client', 'owner', 'owner_agent', 'broker', 'office',
    'marketing_company', 'developer', 'financier',
  ];
  static String label(String r) => 'vault_role_$r'.tr;
}

// ---------------------------------------------------------------------------
// الموديل
// ---------------------------------------------------------------------------

class VaultDistrict {
  final String id;
  final String nameAr;
  final String nameEn;
  const VaultDistrict(this.id, this.nameAr, this.nameEn);

  String get label => Get.locale?.languageCode == 'ar' || nameEn.isEmpty ? nameAr : nameEn;
}

/// شارع يطل عليه العقار: الاتجاه + العرض بالمتر.
class VaultStreet {
  final String direction; // north | south | east | west
  final double? width;
  const VaultStreet(this.direction, this.width);

  static const directions = ['north', 'south', 'east', 'west'];
  static String label(String d) => 'vault_street_$d'.tr;

  factory VaultStreet.fromJson(Map j) => VaultStreet(_str(j['direction']), _num(j['width']));
  Map<String, dynamic> toJson() => {'direction': direction, 'width': width};

  /// مثال: "شمال · 20 م"
  String get text => width == null
      ? label(direction)
      : '${label(direction)} · ${vaultNumber(width!)} ${'vault_street_m'.tr}';
}

class VaultItem {
  final int id;
  final String kind;
  final String status;
  final String purpose;
  final String usageType;
  final int categoryId;
  final int regionId;
  final int cityId;
  final List<VaultDistrict> districts;
  final double? areaMin;
  final double? areaMax;
  final double? priceMin;
  final double? priceMax;
  final String clientName;
  final String clientPhone;
  final String clientRole;
  final DateTime? followUpAt;
  final String notes;
  final bool? negotiable; // null = غير محدد
  final List<VaultStreet> streets;
  final List<String> facades; // north | south | east | west
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String regionNameAr, regionNameEn, cityNameAr, cityNameEn, categoryNameAr, categoryNameEn;

  const VaultItem({
    required this.id,
    required this.kind,
    required this.status,
    required this.purpose,
    required this.usageType,
    required this.categoryId,
    required this.regionId,
    required this.cityId,
    required this.districts,
    this.areaMin,
    this.areaMax,
    this.priceMin,
    this.priceMax,
    required this.clientName,
    required this.clientPhone,
    required this.clientRole,
    this.followUpAt,
    required this.notes,
    this.negotiable,
    this.streets = const [],
    this.facades = const [],
    this.createdAt,
    this.updatedAt,
    required this.regionNameAr,
    required this.regionNameEn,
    required this.cityNameAr,
    required this.cityNameEn,
    required this.categoryNameAr,
    required this.categoryNameEn,
  });

  factory VaultItem.fromJson(Map<String, dynamic> j) {
    final rawDistricts = j['districts'];
    return VaultItem(
      id: _int(j['id']),
      kind: _str(j['kind']).isEmpty ? VaultKind.offer : _str(j['kind']),
      status: _str(j['status']).isEmpty ? 'new' : _str(j['status']),
      purpose: _str(j['purpose']),
      usageType: _str(j['usage_type']),
      categoryId: _int(j['category_id']),
      regionId: _int(j['region_id']),
      cityId: _int(j['city_id']),
      districts: rawDistricts is List
          ? rawDistricts
          .whereType<Map>()
          .map((d) => VaultDistrict(_str(d['district_id']), _str(d['name_ar']), _str(d['name_en'])))
          .toList()
          : const [],
      areaMin: _num(j['area_min']),
      areaMax: _num(j['area_max']),
      priceMin: _num(j['price_min']),
      priceMax: _num(j['price_max']),
      clientName: _str(j['client_name']),
      clientPhone: _str(j['client_phone']),
      clientRole: _str(j['client_role']),
      followUpAt: DateTime.tryParse(_str(j['follow_up_at'])),
      notes: _str(j['notes']),
      negotiable: j['is_negotiable'] == null
          ? null
          : (j['is_negotiable'] == true || '${j['is_negotiable']}' == '1' || '${j['is_negotiable']}' == 'true'),
      streets: j['streets'] is List
          ? (j['streets'] as List).whereType<Map>().map(VaultStreet.fromJson).where((s) => s.direction.isNotEmpty).toList()
          : const [],
      facades: j['facades'] is List
          ? (j['facades'] as List).map((e) => _str(e)).where(VaultStreet.directions.contains).toList()
          : const [],
      createdAt: DateTime.tryParse(_str(j['created_at']))?.toLocal(),
      updatedAt: DateTime.tryParse(_str(j['updated_at']))?.toLocal(),
      regionNameAr: _str(j['region_name_ar']),
      regionNameEn: _str(j['region_name_en']),
      cityNameAr: _str(j['city_name_ar']),
      cityNameEn: _str(j['city_name_en']),
      categoryNameAr: _str(j['category_name_ar']),
      categoryNameEn: _str(j['category_name']),
    );
  }

  bool get _ar => Get.locale?.languageCode == 'ar';
  String get regionLabel => _ar || regionNameEn.isEmpty ? regionNameAr : regionNameEn;
  String get cityLabel => _ar || cityNameEn.isEmpty ? cityNameAr : cityNameEn;
  String get categoryLabel => _ar || categoryNameEn.isEmpty ? categoryNameAr : categoryNameEn;

  bool get isOffer => kind == VaultKind.offer;
  bool get isRent => purpose == 'rent';
  bool get isOpen => status != 'closed' && status != 'archived';

  String get areaLabel => vaultRange(areaMin, areaMax);
  String get priceLabel => vaultRange(priceMin, priceMax);

  /// "مطلوب فيلا للشراء" / "فيلا للبيع"
  String get title => 'vault_title_${kind}_$purpose'.trParams({'type': categoryLabel});

  String get locationLabel => [cityLabel, regionLabel].where((e) => e.isNotEmpty).join('، ');

  /// المتابعة: متأخرة (<0)، اليوم (0)، قادمة (>0)، أو null.
  int? get followUpInDays {
    if (followUpAt == null || !isOpen) return null;
    final today = DateUtils.dateOnly(DateTime.now());
    return DateUtils.dateOnly(followUpAt!).difference(today).inDays;
  }

  /// 050 123 4567
  String get phoneDisplay {
    final d = clientPhone.replaceAll(RegExp(r'\D'), '');
    final local = d.startsWith('966') ? '0${d.substring(3)}' : d;
    if (local.length != 10) return local;
    return '${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
  }
}

/// العدادات القادمة من السيرفر مع القائمة.
class VaultCounts {
  final int all, requests, offers, due;
  final Map<String, int> byStatus;
  const VaultCounts({this.all = 0, this.requests = 0, this.offers = 0, this.due = 0, this.byStatus = const {}});

  factory VaultCounts.fromJson(dynamic j) {
    if (j is! Map) return const VaultCounts();
    final s = j['status'] is Map ? Map<String, dynamic>.from(j['status']) : <String, dynamic>{};
    return VaultCounts(
      all: _int(j['all']),
      requests: _int(j['request']),
      offers: _int(j['offer']),
      due: _int(j['due']),
      byStatus: s.map((k, v) => MapEntry(k, _int(v))),
    );
  }

  int status(String s) => byStatus[s] ?? 0;
  int get statusTotal => byStatus.values.fold(0, (a, b) => a + b);
}
