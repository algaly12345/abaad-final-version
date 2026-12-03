// lib/features/estate_request/controller/estate_request_controller.dart
//
// طلبات العقار:
//   POST /api/v1/estate-requests            إنشاء
//   GET  /api/v1/estate-requests?page=1     طلباتي
//   POST /api/v1/estate-requests/{id}       تعديل (المسار يقبل PUT و POST)
// {"region_id":1,"city_id":3,"category_id":1,"district_ids":["10100003001"],
//  "purpose":"sale","usage_type":"residential","area_min":300,"area_max":600,
//  "price_min":800000,"price_max":1500000,"contact_phone":"966501234567",
//  "contact_method":"call_whatsapp","notes":"..."}

import 'package:abaad_flutter/core/api/api_checker.dart';
import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:get/get.dart';

const String kEstateRequestsUri = '/api/v1/estate-requests';

class EstateRequestBody {
  final int regionId;
  final int cityId;
  final int categoryId;
  final List<String> districtIds;
  final String notes;
  final String purpose; // sale | rent
  final String usageType; // residential | commercial | residential_commercial
  final double? areaMin;
  final double? areaMax;
  final double? priceMin;
  final double? priceMax;
  final String contactPhone; // 9665XXXXXXXX
  final String contactMethod; // call | call_whatsapp
  final double? streetWidth; // أقل عرض شارع مطلوب (م)
  final List<String> facades; // north | south | east | west

  const EstateRequestBody({
    required this.regionId,
    required this.cityId,
    required this.categoryId,
    required this.districtIds,
    required this.purpose,
    required this.usageType,
    required this.contactPhone,
    required this.contactMethod,
    this.areaMin,
    this.areaMax,
    this.priceMin,
    this.priceMax,
    this.notes = '',
    this.streetWidth,
    this.facades = const [],
  });

  /// [forUpdate]: ترسل notes حتى لو كانت فارغة حتى تُمسح عند التعديل.
  Map<String, dynamic> toJson({bool forUpdate = false}) => {
    'region_id': regionId,
    'city_id': cityId,
    'category_id': categoryId,
    'district_ids': districtIds,
    'purpose': purpose,
    'usage_type': usageType,
    'contact_phone': contactPhone,
    'contact_method': contactMethod,
    // عند التعديل تُرسل الحقول الفارغة null حتى تُمسح
    if (forUpdate || areaMin != null) 'area_min': areaMin,
    if (forUpdate || areaMax != null) 'area_max': areaMax,
    if (forUpdate || priceMin != null) 'price_min': priceMin,
    if (forUpdate || priceMax != null) 'price_max': priceMax,
    if (forUpdate || notes.trim().isNotEmpty) 'notes': notes.trim(),
    if (forUpdate || streetWidth != null) 'street_width': streetWidth,
    if (forUpdate || facades.isNotEmpty) 'facades': facades.isEmpty ? null : facades,
  };
}

class EstateRequestRepo {
  final ApiClient apiClient;
  EstateRequestRepo({required this.apiClient});

  Future<Response> createRequest(EstateRequestBody body) =>
      apiClient.postData(kEstateRequestsUri, body.toJson());

  Future<Response> updateRequest(int id, EstateRequestBody body) =>
      apiClient.postData('$kEstateRequestsUri/$id', body.toJson(forUpdate: true));

  Future<Response> getRequests(int page) =>
      apiClient.getData('$kEstateRequestsUri?page=$page&per_page=15');
}

class EstateRequestController extends GetxController {
  final EstateRequestRepo repo;
  EstateRequestController({required this.repo});

  /// يسجّل الكنترولر عند أول استخدام بدل تعديل ملف get_di.
  static EstateRequestController get to {
    if (!Get.isRegistered<EstateRequestController>()) {
      Get.put(EstateRequestController(
        repo: EstateRequestRepo(apiClient: Get.find<ApiClient>()),
      ));
    }
    return Get.find<EstateRequestController>();
  }

  // ---------------------------------------------------------------------
  // إنشاء / تعديل
  // ---------------------------------------------------------------------

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// يرجع null عند النجاح، أو رسالة الخطأ.
  Future<String?> submit(EstateRequestBody body) =>
      _send(() => repo.createRequest(body), reloadList: true);

  /// تعديل طلب موجود. يرجع null عند النجاح، أو رسالة الخطأ.
  Future<String?> updateRequest(int id, EstateRequestBody body) =>
      _send(() => repo.updateRequest(id, body), updatedId: id);

  Future<String?> _send(
      Future<Response> Function() call, {
        bool reloadList = false,
        int? updatedId,
      }) async {
    _isLoading = true;
    update();
    String? error;
    try {
      final Response response = await call();
      final code = response.statusCode ?? 0;
      if (code == 200 || code == 201) {
        error = null;
        final data = response.body is Map ? response.body['data'] : null;
        if (updatedId != null && data is Map) {
          // تحديث الطلب في القائمة مباشرة بدون إعادة تحميل
          final updated = EstateRequestModel.fromJson(Map<String, dynamic>.from(data));
          final i = _requests.indexWhere((r) => r.id == updatedId);
          if (i != -1) _requests[i] = updated;
        }
        if (reloadList && _requestsLoaded) getMyRequests(reload: true);
      } else if (code == 403 || code == 404 || code == 422) {
        // أخطاء التحقق من السيرفر (Helpers::error_processor يرجعها بـ 403)
        error = _firstError(response.body) ?? 'request_estate_failed'.tr;
      } else {
        ApiChecker.checkApi(response, showToaster: false);
        error = _firstError(response.body) ?? 'request_estate_failed'.tr;
      }
    } catch (e) {
      error = 'request_estate_failed'.tr;
    }
    _isLoading = false;
    update();
    return error;
  }

  // ---------------------------------------------------------------------
  // طلباتي
  // ---------------------------------------------------------------------

  final List<EstateRequestModel> _requests = [];
  List<EstateRequestModel> get requests => _requests;

  bool _requestsLoaded = false;
  bool get requestsLoaded => _requestsLoaded;

  bool _isListLoading = false;
  bool get isListLoading => _isListLoading;

  String? _listError;
  String? get listError => _listError;

  int _page = 0;
  int _lastPage = 1;
  bool get hasMore => _page < _lastPage;

  Future<void> getMyRequests({bool reload = false}) async {
    if (_isListLoading) return;
    if (!reload && _requestsLoaded && !hasMore) return;
    final int nextPage = reload ? 1 : _page + 1;
    _isListLoading = true;
    _listError = null;
    update();
    try {
      final Response response = await repo.getRequests(nextPage);
      if (response.statusCode == 200 && response.body is Map) {
        final body = response.body as Map;
        final items = (body['data'] is List ? body['data'] as List : const [])
            .whereType<Map>()
            .map((e) => EstateRequestModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final meta = body['meta'] is Map ? body['meta'] as Map : const {};
        if (reload) _requests.clear();
        _requests.addAll(items);
        _page = int.tryParse('${meta['current_page'] ?? nextPage}') ?? nextPage;
        _lastPage = int.tryParse('${meta['last_page'] ?? _page}') ?? _page;
        _requestsLoaded = true;
      } else {
        ApiChecker.checkApi(response, showToaster: false);
        _listError = _firstError(response.body) ?? 'request_list_failed'.tr;
      }
    } catch (e) {
      _listError = 'request_list_failed'.tr;
    }
    _isListLoading = false;
    update();
  }

  String? _firstError(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return '${first.first}';
      return '$first';
    }
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map && first['message'] != null) return '${first['message']}';
      return '$first';
    }
    if (body['message'] != null) return '${body['message']}';
    return null;
  }
}
