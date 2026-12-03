// lib/features/estate_request/view/screens/market_requests_screen.dart
//
// "طلبات العملاء": الطلبات المعتمدة من الإدارة، للمسوقين وأصحاب العروض،
// مع بحث وفلتر كامل وزر "لدي عقار مناسب".

import 'dart:async';

import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/features/estate_request/controller/market_requests_controller.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/estate_request_specs.dart';
import '../../widgets/market_requests_filter_sheet.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _brandDark = Color(0xFF1A3C5E);
const Color _green = Color(0xFF0E9F6E);

TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

class MarketRequestsScreen extends StatefulWidget {
  const MarketRequestsScreen({super.key});

  @override
  State<MarketRequestsScreen> createState() => _MarketRequestsScreenState();
}

class _MarketRequestsScreenState extends State<MarketRequestsScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  bool get _dark => Get.isDarkMode;
  Color get _canvas => _dark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
  Color get _surface => _dark ? const Color(0xFF1E1E2C) : Colors.white;
  Color get _textMain => _dark ? Colors.white : const Color(0xFF1B2433);
  Color get _textSub => _dark ? Colors.white60 : const Color(0xFF6B7280);
  Color get _border => _dark ? Colors.white12 : const Color(0xFFE3E8EF);

  MarketRequestsController get _c => MarketRequestsController.to;

  @override
  void initState() {
    super.initState();
    final c = _c;
    _search.text = c.filter.q;
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load(reload: true));
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 250) c.load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _c.applyFilter(_c.filter.copyWith(q: v));
    });
    setState(() {});
  }

  Future<void> _openFilter() async {
    final f = await showMarketRequestsFilter(context, _c.filter.copyWith(q: _search.text));
    if (f != null) _c.applyFilter(f);
  }

  void _clearAll() {
    _search.clear();
    _c.applyFilter(const MarketRequestFilter());
  }

  /// "لدي عقار مناسب": يفتح إضافة عقار (شاشة الترخيص).
  void _offer(EstateRequestModel r) {
    Get.toNamed(RouteHelper.getAddLicenseRoute());
  }

  void _showDetails(EstateRequestModel r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => _RequestDetails(request: r, onOffer: () {
        Navigator.of(ctx).pop();
        _offer(r);
      }),
    );
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MarketRequestsController>(builder: (c) {
      return GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: _canvas,
          body: Column(
            children: [
              _header(context, c),
              _activeFilters(c),
              Expanded(child: _body(c)),
            ],
          ),
        ),
      );
    });
  }

  Widget _header(BuildContext context, MarketRequestsController c) {
    final top = MediaQuery.of(context).padding.top;
    final int active = c.filter.activeCount;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_brand, _brandDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _glassButton(Icons.arrow_back_ios_new_rounded, () => Get.back()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('market_title'.tr, style: _ts(19, weight: FontWeight.w700, color: Colors.white, height: 1.3)),
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        c.loaded ? 'market_count'.trParams({'count': '${c.total}'}) : 'market_subtitle'.tr,
                        key: ValueKey('${c.loaded}-${c.total}'),
                        style: _ts(12.5, color: Colors.white.withValues(alpha: 0.85)),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: _search,
                    onChanged: _onSearch,
                    textInputAction: TextInputAction.search,
                    style: _ts(14, color: _textMain, height: 1.3),
                    cursorColor: _brand,
                    decoration: InputDecoration(
                      hintText: 'market_search_hint'.tr,
                      hintStyle: _ts(13.5, color: _textSub, height: 1.3),
                      prefixIcon: const Icon(Icons.search_rounded, color: _brand),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                        onPressed: () {
                          _search.clear();
                          _onSearch('');
                        },
                        icon: Icon(Icons.close_rounded, size: 18, color: _textSub),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Material(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _openFilter,
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.tune_rounded, color: _brand),
                      ),
                    ),
                  ),
                  if (active > 0)
                    PositionedDirectional(
                      top: -6,
                      end: -6,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                          border: Border.all(color: _brandDark, width: 2),
                        ),
                        child: Text('$active', style: _ts(11, weight: FontWeight.w700, color: Colors.white, height: 1)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _glassButton(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white.withValues(alpha: 0.14),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 18)),
    ),
  );

  /// شرائح الفلاتر النشطة + الترتيب.
  Widget _activeFilters(MarketRequestsController c) {
    final f = c.filter;
    final chips = <(String, String, IconData)>[
      if (f.purpose != null)
        ('purpose', 'request_purpose_${f.purpose}'.tr, f.purpose == 'rent' ? Icons.vpn_key_rounded : Icons.sell_rounded),
      if (f.usageType != null)
        ('usage', 'request_usage_${f.usageType}'.tr, Icons.apartment_rounded),
      if (f.priceMin != null || f.priceMax != null)
        ('price', formatRequestRange(f.priceMin, f.priceMax), Icons.payments_rounded),
      if (f.areaMin != null || f.areaMax != null)
        ('area', '${formatRequestRange(f.areaMin, f.areaMax)} ${'request_unit_sqm'.tr}', Icons.square_foot_rounded),
      if (f.categoryId != null) ('category', f.categoryLabel, Icons.category_rounded),
      if (f.regionId != null) ('region', f.regionLabel, Icons.map_rounded),
      if (f.cityId != null) ('city', f.cityLabel, Icons.location_city_rounded),
      if (f.districtId != null) ('district', f.districtLabel, Icons.holiday_village_rounded),
      if (f.from != null || f.to != null) ('date', 'market_filter_date'.tr, Icons.event_rounded),
    ];
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        children: [
          _sortChip(c),
          for (final (key, label, icon) in chips) ...[
            const SizedBox(width: 8),
            _activeChip(label, icon, () => c.applyFilter(f.without(key))),
          ],
          if (chips.isNotEmpty) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: _clearAll,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5484D)),
              child: Text('market_clear_all'.tr, style: _ts(12.5, weight: FontWeight.w700, color: const Color(0xFFE5484D), height: 1.2)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sortChip(MarketRequestsController c) {
    final oldest = c.filter.oldestFirst;
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => c.applyFilter(c.filter.copyWith(oldestFirst: !oldest)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _border)),
          child: Row(
            children: [
              Icon(oldest ? Icons.north_rounded : Icons.south_rounded, size: 15, color: _brand),
              const SizedBox(width: 4),
              Text(
                (oldest ? 'market_sort_oldest' : 'market_sort_latest').tr,
                style: _ts(12.5, weight: FontWeight.w700, color: _textMain, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeChip(String label, IconData icon, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
      decoration: BoxDecoration(
        color: _brand.withValues(alpha: _dark ? 0.25 : 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: _brand),
          const SizedBox(width: 4),
          Text(label, style: _ts(12.5, weight: FontWeight.w700, color: _brand, height: 1.2)),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            icon: const Icon(Icons.close_rounded, size: 15, color: _brand),
          ),
        ],
      ),
    );
  }

  Widget _body(MarketRequestsController c) {
    if (!c.loaded) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => _skeleton(),
      );
    }
    if (c.items.isEmpty) return _empty(c);
    return RefreshIndicator(
      color: _brand,
      onRefresh: () => c.load(reload: true),
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: c.items.length + (c.hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          if (i >= c.items.length) {
            return const Padding(
              padding: EdgeInsets.all(14),
              child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _brand))),
            );
          }
          return _card(c.items[i]);
        },
      ),
    );
  }

  Widget _empty(MarketRequestsController c) {
    final bool filtered = !c.filter.isEmpty || _search.text.isNotEmpty;
    final bool error = c.error != null;
    return RefreshIndicator(
      color: _brand,
      onRefresh: () => c.load(reload: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 60, 32, 32),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _brand.withValues(alpha: 0.1)),
              child: Icon(
                error ? Icons.cloud_off_rounded : (filtered ? Icons.filter_alt_off_rounded : Icons.inbox_rounded),
                size: 46,
                color: _brand,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            error ? c.error! : (filtered ? 'market_empty_filtered'.tr : 'market_empty'.tr),
            textAlign: TextAlign.center,
            style: _ts(16.5, weight: FontWeight.w700, color: _textMain, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            error ? 'request_my_pull_retry'.tr : (filtered ? 'market_empty_filtered_desc'.tr : 'market_empty_desc'.tr),
            textAlign: TextAlign.center,
            style: _ts(13, color: _textSub, height: 1.7),
          ),
          if (filtered && !error) ...[
            const SizedBox(height: 20),
            Center(
              child: OutlinedButton.icon(
                onPressed: _clearAll,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _brand,
                  side: const BorderSide(color: _brand),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text('market_clear_all'.tr, style: _ts(14, weight: FontWeight.w700, color: _brand, height: 1.2)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _ago(EstateRequestModel r) {
    final d = DateTime.tryParse(r.createdAt)?.toLocal();
    if (d == null) return '';
    final days = DateUtils.dateOnly(DateTime.now()).difference(DateUtils.dateOnly(d)).inDays;
    if (days <= 0) return 'market_today'.tr;
    if (days == 1) return 'market_yesterday'.tr;
    if (days < 30) return 'market_days_ago'.trParams({'n': '$days'});
    return r.dateLabel;
  }

  Widget _card(EstateRequestModel r) {
    const int maxChips = 4;
    final extra = r.districts.length - maxChips;
    final bool isNew = (DateTime.tryParse(r.createdAt)?.toLocal() ?? DateTime(2000))
        .isAfter(DateTime.now().subtract(const Duration(days: 2)));
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _showDetails(r),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _border),
            boxShadow: [
              if (!_dark)
                BoxShadow(color: _brandDark.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_brand, _brandDark]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(estateCategoryIcon('${r.categoryNameAr} ${r.categoryNameEn}'), color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'market_wanted'.trParams({'type': r.categoryLabel}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(15.5, weight: FontWeight.w700, color: _textMain, height: 1.3),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.place_rounded, size: 14, color: _textSub),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  [r.cityLabel, r.regionLabel].where((e) => e.isNotEmpty).join('، '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _ts(12.5, color: _textSub, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('market_new'.tr, style: _ts(11, weight: FontWeight.w700, color: const Color(0xFFD97706), height: 1.2)),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: EstateRequestSpecs(request: r),
              ),
              if (r.districts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final d in r.districts.take(maxChips)) _miniChip(d.label),
                      if (extra > 0) _miniChip('+$extra', strong: true),
                    ],
                  ),
                ),
              if (r.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Text(
                    r.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(13, color: _textMain.withValues(alpha: 0.85), height: 1.7),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: _dark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
                  border: Border(top: BorderSide(color: _border)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: _textSub),
                    const SizedBox(width: 4),
                    Text(_ago(r), style: _ts(12, color: _textSub, height: 1.2)),
                    const SizedBox(width: 10),
                    const Icon(Icons.verified_rounded, size: 14, color: _green),
                    const SizedBox(width: 3),
                    Text('market_approved'.tr, style: _ts(12, weight: FontWeight.w600, color: _green, height: 1.2)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _offer(r),
                      style: TextButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add_home_work_rounded, size: 17),
                      label: Text('market_have_offer'.tr, style: _ts(12.5, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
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

  Widget _miniChip(String text, {bool strong = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: strong ? _brand : _brand.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(text, style: _ts(12, weight: FontWeight.w600, color: strong ? Colors.white : _brand, height: 1.2)),
  );

  Widget _skeleton() {
    final Color b = _dark ? Colors.white10 : const Color(0xFFE9EDF3);
    Widget bar(double w, double h) =>
        Container(width: w, height: h, decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(8)));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: _border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 50, height: 50, decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(16))),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(140, 14), const SizedBox(height: 8), bar(90, 10)],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [bar(60, 22), const SizedBox(width: 6), bar(70, 22), const SizedBox(width: 6), bar(50, 22)]),
          const SizedBox(height: 12),
          bar(double.infinity, 10),
        ],
      ),
    );
  }
}

/// تفاصيل الطلب كاملة (كل الأحياء والملاحظات).
class _RequestDetails extends StatelessWidget {
  final EstateRequestModel request;
  final VoidCallback onOffer;
  const _RequestDetails({required this.request, required this.onOffer});

  @override
  Widget build(BuildContext context) {
    final dark = Get.isDarkMode;
    final textMain = dark ? Colors.white : const Color(0xFF1B2433);
    final textSub = dark ? Colors.white60 : const Color(0xFF6B7280);
    final field = dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF7F9FC);
    final r = request;

    Widget row(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: _brand.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 18, color: _brand),
          ),
          const SizedBox(width: 10),
          Text(label, style: _ts(13, color: textSub)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: _ts(13.5, weight: FontWeight.w700, color: textMain),
            ),
          ),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + MediaQuery.of(context).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: textSub.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_brand, _brandDark]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(estateCategoryIcon('${r.categoryNameAr} ${r.categoryNameEn}'), color: Colors.white, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('market_wanted'.trParams({'type': r.categoryLabel}),
                          style: _ts(17, weight: FontWeight.w700, color: textMain, height: 1.3)),
                      const SizedBox(height: 2),
                      Text('#${r.id}', textDirection: TextDirection.ltr, style: _ts(12, color: textSub)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            row(Icons.map_rounded, 'request_estate_region'.tr, r.regionLabel),
            row(Icons.location_city_rounded, 'request_estate_city'.tr, r.cityLabel),
            row(Icons.event_rounded, 'market_request_date'.tr, r.dateLabel),
            const SizedBox(height: 6),
            EstateRequestSpecs(request: r),
            const SizedBox(height: 18),
            Text('request_estate_districts'.tr, style: _ts(14.5, weight: FontWeight.w700, color: textMain)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in r.districts)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: _brand.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                    child: Text(d.label, style: _ts(12.5, weight: FontWeight.w600, color: _brand, height: 1.2)),
                  ),
              ],
            ),
            if (r.notes.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('request_estate_notes'.tr, style: _ts(14.5, weight: FontWeight.w700, color: textMain)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: field, borderRadius: BorderRadius.circular(14)),
                child: Text(r.notes, style: _ts(13.5, color: textMain, height: 1.8)),
              ),
            ],
            const SizedBox(height: 22),
            EstateRequestContactButtons(request: r),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: onOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.add_home_work_rounded),
                label: Text('market_have_offer_full'.tr, style: _ts(15, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}