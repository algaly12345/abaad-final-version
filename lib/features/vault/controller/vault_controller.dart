// lib/features/vault/controller/vault_controller.dart

import 'package:abaad_flutter/core/api/api_checker.dart';
import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/features/vault/data/vault_item_model.dart';
import 'package:get/get.dart';

const String kVaultUri = '/api/v1/vault';

/// بيانات الإضافة/التعديل.
class VaultItemBody {
  final String kind; // request | offer
  final String status;
  final String purpose;
  final String? usageType;
  final int categoryId;
  final int regionId;
  final int cityId;
  final List<String> districtIds;
  final double? areaMin, areaMax, priceMin, priceMax;
  final String clientName;
  final String clientPhone; // 9665XXXXXXXX أو فارغ
  final String? clientRole;
  final DateTime? followUpAt;
  final String notes;
  final bool? negotiable;
  final List<VaultStreet> streets;
  final List<String> facades;

  const VaultItemBody({
    required this.kind,
    required this.status,
    required this.purpose,
    required this.usageType,
    required this.categoryId,
    required this.regionId,
    required this.cityId,
    required this.districtIds,
    this.areaMin,
    this.areaMax,
    this.priceMin,
    this.priceMax,
    this.clientName = '',
    this.clientPhone = '',
    this.clientRole,
    this.followUpAt,
    this.notes = '',
    this.negotiable,
    this.streets = const [],
    this.facades = const [],
  });

  static String? _date(DateTime? d) => d == null
      ? null
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// كل الحقول تُرسل (الفارغ null) حتى يعمل المسح عند التعديل.
  Map<String, dynamic> toJson() => {
    // أي قيمة غير 'request' تُرسل 'offer' حتى لا يرفضها السيرفر
    'kind': kind == 'request' ? 'request' : 'offer',
    'status': status,
    'purpose': purpose,
    'usage_type': usageType,
    'category_id': categoryId,
    'region_id': regionId,
    'city_id': cityId,
    'district_ids': districtIds,
    'area_min': areaMin,
    'area_max': areaMax,
    'price_min': priceMin,
    'price_max': priceMax,
    'client_name': clientName.trim().isEmpty ? null : clientName.trim(),
    'client_phone': clientPhone.isEmpty ? null : clientPhone,
    'client_role': clientRole,
    'follow_up_at': _date(followUpAt),
    'notes': notes.trim().isEmpty ? null : notes.trim(),
    'is_negotiable': negotiable,
    'streets': streets.isEmpty ? null : streets.map((s) => s.toJson()).toList(),
    'facades': facades.isEmpty ? null : facades,
  };
}

class VaultController extends GetxController {
  final ApiClient apiClient;
  VaultController({required this.apiClient});

  static VaultController get to {
    if (!Get.isRegistered<VaultController>()) {
      Get.put(VaultController(apiClient: Get.find<ApiClient>()));
    }
    return Get.find<VaultController>();
  }

  // ---------------------------------------------------------------------
  // الفلتر
  // ---------------------------------------------------------------------

  // الذاكرة للعقارات فقط حاليًا، فلا تظهر الطلبات القديمة في القائمة
  String? _kind = VaultKind.offer; // null = الكل، request = طلبات العملاء، offer = عقاراتي
  String? get kind => _kind;

  String? _status; // null = الكل، أو 'due' للمتابعات المستحقة
  String? get status => _status;

  String _q = '';
  String get q => _q;

  String _sort = 'latest'; // latest | oldest | follow_up
  String get sort => _sort;

  void setKind(String? k) {
    k ??= VaultKind.offer; // "الكل" = العقارات فقط
    if (k == VaultKind.request) return; // الطلبات غير متاحة في الذاكرة حاليًا
    if (_kind == k) return;
    _kind = k;
    _status = null;
    load(reload: true);
  }

  void setStatus(String? s) {
    if (_status == s) return;
    _status = s;
    load(reload: true);
  }

  void setQuery(String q) {
    if (_q == q.trim()) return;
    _q = q.trim();
    load(reload: true);
  }

  void setSort(String s) {
    if (_sort == s) return;
    _sort = s;
    load(reload: true);
  }

  // ---------------------------------------------------------------------
  // القائمة
  // ---------------------------------------------------------------------

  final List<VaultItem> _items = [];
  List<VaultItem> get items => _items;

  VaultCounts _counts = const VaultCounts();
  VaultCounts get counts => _counts;

  bool _loaded = false;
  bool get loaded => _loaded;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  int _page = 0;
  int _lastPage = 1;
  bool get hasMore => _page < _lastPage;

  int _generation = 0;

  Future<void> load({bool reload = false}) async {
    if (!reload && (_isLoading || !hasMore)) return;
    final int gen = reload ? ++_generation : _generation;
    final int nextPage = reload ? 1 : _page + 1;
    _isLoading = true;
    _error = null;
    if (reload) {
      _items.clear();
      _loaded = false;
    }
    update();
    try {
      final uri = Uri(path: kVaultUri, queryParameters: {
        'page': '$nextPage',
        'per_page': '15',
        'sort': _sort,
        if (_kind != null) 'kind': _kind!,
        if (_status != null) 'status': _status!,
        if (_q.length >= 2) 'q': _q,
      }).toString();
      final Response response = await apiClient.getData(uri);
      if (gen != _generation) return;
      if (response.statusCode == 200 && response.body is Map) {
        final body = response.body as Map;
        _items.addAll((body['data'] is List ? body['data'] as List : const [])
            .whereType<Map>()
            .map((e) => VaultItem.fromJson(Map<String, dynamic>.from(e))));
        final meta = body['meta'] is Map ? body['meta'] as Map : const {};
        _page = int.tryParse('${meta['current_page'] ?? nextPage}') ?? nextPage;
        _lastPage = int.tryParse('${meta['last_page'] ?? _page}') ?? _page;
        _counts = VaultCounts.fromJson(body['counts']);
      } else {
        ApiChecker.checkApi(response, showToaster: false);
        _error = _firstError(response.body) ?? 'vault_load_failed'.tr;
      }
    } catch (_) {
      if (gen != _generation) return;
      _error = 'vault_load_failed'.tr;
    }
    _loaded = true;
    _isLoading = false;
    update();
  }

  // ---------------------------------------------------------------------
  // إضافة / تعديل / حالة / حذف
  // ---------------------------------------------------------------------

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  /// يرجع null عند النجاح أو رسالة الخطأ.
  Future<String?> save(VaultItemBody body, {int? id}) =>
      _send(() => apiClient.postData(id == null ? kVaultUri : '$kVaultUri/$id', body.toJson()));

  Future<String?> changeStatus(int id, String status) async {
    final err = await _send(() => apiClient.postData('$kVaultUri/$id/status', {'status': status}), reload: false);
    if (err == null) {
      // تحديث محلي سريع ثم مزامنة العدادات
      load(reload: true);
    }
    return err;
  }

  Future<String?> delete(int id) async {
    final err = await _send(() => apiClient.postData('$kVaultUri/$id/delete', {}), reload: false);
    if (err == null) {
      _items.removeWhere((e) => e.id == id);
      update();
      load(reload: true);
    }
    return err;
  }

  Future<String?> _send(Future<Response> Function() call, {bool reload = true}) async {
    _isSaving = true;
    update();
    String? error;
    try {
      final Response response = await call();
      final code = response.statusCode ?? 0;
      if (code == 200 || code == 201) {
        if (reload) load(reload: true);
      } else if (code == 403 || code == 404 || code == 422) {
        error = _firstError(response.body) ?? 'vault_save_failed'.tr;
      } else {
        ApiChecker.checkApi(response, showToaster: false);
        error = _firstError(response.body) ?? 'vault_save_failed'.tr;
      }
    } catch (_) {
      error = 'vault_save_failed'.tr;
    }
    _isSaving = false;
    update();
    return error;
  }

  String? _firstError(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map && first['message'] != null) return '${first['message']}';
      return '$first';
    }
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      return first is List && first.isNotEmpty ? '${first.first}' : '$first';
    }
    if (body['message'] != null) return '${body['message']}';
    return null;
  }
}
