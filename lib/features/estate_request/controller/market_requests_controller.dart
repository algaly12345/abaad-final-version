// lib/features/estate_request/controller/market_requests_controller.dart
//
// طلبات العقار المعتمدة (للمسوقين وأصحاب العروض):
//   GET /api/v1/estate-requests/market?q=&region_id=&city_id=&category_id=&district_id=&from=&to=&sort=&page=

import 'package:abaad_flutter/core/api/api_checker.dart';
import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:get/get.dart';

const String kMarketRequestsUri = '/api/v1/estate-requests/market';

/// شروط الفلتر. الـ id للسيرفر، والـ label للعرض في الشاشة.
class MarketRequestFilter {
  final String q;
  final int? regionId;
  final String regionLabel;
  final int? cityId;
  final String cityLabel;
  final int? categoryId;
  final String categoryLabel;
  final String? districtId;
  final String districtLabel;
  final DateTime? from;
  final DateTime? to;
  final bool oldestFirst;
  final String? purpose; // sale | rent
  final String? usageType; // residential | commercial
  final double? priceMin;
  final double? priceMax;
  final double? areaMin;
  final double? areaMax;

  const MarketRequestFilter({
    this.purpose,
    this.usageType,
    this.priceMin,
    this.priceMax,
    this.areaMin,
    this.areaMax,
    this.q = '',
    this.regionId,
    this.regionLabel = '',
    this.cityId,
    this.cityLabel = '',
    this.categoryId,
    this.categoryLabel = '',
    this.districtId,
    this.districtLabel = '',
    this.from,
    this.to,
    this.oldestFirst = false,
  });

  /// عدد الشروط المفعّلة (بدون البحث النصي والترتيب).
  int get activeCount => [
    purpose != null,
    usageType != null,
    priceMin != null || priceMax != null,
    areaMin != null || areaMax != null,
    categoryId != null,
    regionId != null,
    cityId != null,
    districtId != null,
    from != null || to != null,
  ].where((e) => e).length;

  bool get isEmpty => activeCount == 0 && q.trim().isEmpty && !oldestFirst;

  MarketRequestFilter copyWith({String? q, bool? oldestFirst}) => MarketRequestFilter(
    q: q ?? this.q,
    purpose: purpose,
    usageType: usageType,
    priceMin: priceMin,
    priceMax: priceMax,
    areaMin: areaMin,
    areaMax: areaMax,
    regionId: regionId,
    regionLabel: regionLabel,
    cityId: cityId,
    cityLabel: cityLabel,
    categoryId: categoryId,
    categoryLabel: categoryLabel,
    districtId: districtId,
    districtLabel: districtLabel,
    from: from,
    to: to,
    oldestFirst: oldestFirst ?? this.oldestFirst,
  );

  /// يزيل شرطًا واحدًا (من شريحة الفلاتر النشطة). إزالة المنطقة تزيل المدينة والحي.
  MarketRequestFilter without(String key) => MarketRequestFilter(
    q: q,
    purpose: key == 'purpose' ? null : purpose,
    usageType: key == 'usage' ? null : usageType,
    priceMin: key == 'price' ? null : priceMin,
    priceMax: key == 'price' ? null : priceMax,
    areaMin: key == 'area' ? null : areaMin,
    areaMax: key == 'area' ? null : areaMax,
    regionId: key == 'region' ? null : regionId,
    regionLabel: key == 'region' ? '' : regionLabel,
    cityId: key == 'region' || key == 'city' ? null : cityId,
    cityLabel: key == 'region' || key == 'city' ? '' : cityLabel,
    categoryId: key == 'category' ? null : categoryId,
    categoryLabel: key == 'category' ? '' : categoryLabel,
    districtId: key == 'region' || key == 'city' || key == 'district' ? null : districtId,
    districtLabel: key == 'region' || key == 'city' || key == 'district' ? '' : districtLabel,
    from: key == 'date' ? null : from,
    to: key == 'date' ? null : to,
    oldestFirst: oldestFirst,
  );

  static String _d(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, String> toQuery(int page) => {
    'page': '$page',
    'per_page': '15',
    if (q.trim().isNotEmpty) 'q': q.trim(),
    if (regionId != null) 'region_id': '$regionId',
    if (cityId != null) 'city_id': '$cityId',
    if (categoryId != null) 'category_id': '$categoryId',
    if (districtId != null) 'district_id': districtId!,
    if (from != null) 'from': _d(from!),
    if (to != null) 'to': _d(to!),
    'sort': oldestFirst ? 'oldest' : 'latest',
    if (purpose != null) 'purpose': purpose!,
    if (usageType != null) 'usage_type': usageType!,
    if (priceMin != null) 'price_min': _n(priceMin!),
    if (priceMax != null) 'price_max': _n(priceMax!),
    if (areaMin != null) 'area_min': _n(areaMin!),
    if (areaMax != null) 'area_max': _n(areaMax!),
  };

  static String _n(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
}

class MarketRequestsController extends GetxController {
  final ApiClient apiClient;
  MarketRequestsController({required this.apiClient});

  static MarketRequestsController get to {
    if (!Get.isRegistered<MarketRequestsController>()) {
      Get.put(MarketRequestsController(apiClient: Get.find<ApiClient>()));
    }
    return Get.find<MarketRequestsController>();
  }

  MarketRequestFilter _filter = const MarketRequestFilter();
  MarketRequestFilter get filter => _filter;

  final List<EstateRequestModel> _items = [];
  List<EstateRequestModel> get items => _items;

  int _total = 0;
  int get total => _total;

  bool _loaded = false;
  bool get loaded => _loaded;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  int _page = 0;
  int _lastPage = 1;
  bool get hasMore => _page < _lastPage;

  /// رقم يزيد مع كل بحث جديد، حتى تُهمل ردود الطلبات القديمة.
  int _generation = 0;

  Future<void> applyFilter(MarketRequestFilter filter) {
    _filter = filter;
    return load(reload: true);
  }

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
      final uri = Uri(path: kMarketRequestsUri, queryParameters: _filter.toQuery(nextPage)).toString();
      final Response response = await apiClient.getData(uri);
      if (gen != _generation) return; // بحث أحدث بدأ
      if (response.statusCode == 200 && response.body is Map) {
        final body = response.body as Map;
        final list = (body['data'] is List ? body['data'] as List : const [])
            .whereType<Map>()
            .map((e) => EstateRequestModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final meta = body['meta'] is Map ? body['meta'] as Map : const {};
        _items.addAll(list);
        _page = int.tryParse('${meta['current_page'] ?? nextPage}') ?? nextPage;
        _lastPage = int.tryParse('${meta['last_page'] ?? _page}') ?? _page;
        _total = int.tryParse('${meta['total'] ?? _items.length}') ?? _items.length;
        _loaded = true;
      } else {
        ApiChecker.checkApi(response, showToaster: false);
        _error = _firstError(response.body) ?? 'market_load_failed'.tr;
        _loaded = true;
      }
    } catch (e) {
      if (gen != _generation) return;
      _error = 'market_load_failed'.tr;
      _loaded = true;
    }
    _isLoading = false;
    update();
  }

  String? _firstError(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map && first['message'] != null) return '${first['message']}';
    }
    if (errors is Map && errors.isNotEmpty) return '${errors.values.first}';
    if (body['message'] != null) return '${body['message']}';
    return null;
  }
}