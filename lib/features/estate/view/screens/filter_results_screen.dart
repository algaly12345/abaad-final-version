import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/features/filter/view/screens/fillter_estate_sheet.dart';
import 'package:abaad_flutter/features/home/view/widgets/estate_card.dart';
import 'package:abaad_flutter/shared/utils/dimensions.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// شاشة مستقلة تعرض العقارات المطابقة للفلتر.
///
/// تفتحها بعد أن تُعيد شاشة الفلتر الشروط المختارة:
/// ```dart
/// final filter = await Get.dialog<EstateFilter>(const FiltersScreen(returnResult: true));
/// if (filter != null) Get.to(() => FilterResultsScreen(filter: filter));
/// ```
/// قائمتها مستقلة عن قائمة الصفحة الرئيسية، فالرجوع لا يغيّر الرئيسية.
class FilterResultsScreen extends StatefulWidget {
  const FilterResultsScreen({super.key, required this.filter});

  final EstateFilter filter;

  @override
  State<FilterResultsScreen> createState() => _FilterResultsScreenState();
}

class _FilterResultsScreenState extends State<FilterResultsScreen> {
  final ScrollController _scroll = ScrollController();
  late EstateFilter _filter;

  CategoryController get _controller => Get.find<CategoryController>();

  @override
  void initState() {
    super.initState();
    _filter = widget.filter;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        _controller.getFilterResults(_filter);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() => _controller.getFilterResults(_filter, reload: true);

  void _replaceFilter(EstateFilter filter) {
    setState(() => _filter = filter);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
  }

  Future<void> _editFilter() async {
    final result = await Get.dialog<EstateFilter>(
      FiltersScreen(returnResult: true, initial: _filter),
    );
    if (result != null) _replaceFilter(result);
  }

  // ---------------------------------------------------------------------
  // الشروط الحالية كشرائح يمكن حذف كل منها
  // ---------------------------------------------------------------------

  List<_ActiveChip> _chips() {
    final f = _filter;
    final chips = <_ActiveChip>[];
    if (f.type.isNotEmpty) {
      chips.add(_ActiveChip(
        f.type == 'بيع' ? 'map_type_sale'.tr : 'map_type_rent'.tr,
            () => f.copyWith(type: ''),
      ));
    }
    if (f.hasCategory) {
      chips.add(_ActiveChip(
        f.categoryLabel,
            () => f.copyWith(categoryId: 0, categoryIndex: 0, categoryLabel: ''),
      ));
    }
    if (f.hasZone) {
      // حذف المنطقة يحذف معها المدينة والحي التابعين لها.
      chips.add(_ActiveChip(
        f.zoneLabel,
            () => f.copyWith(
          zoneId: 0, zoneIndex: 0, zoneLabel: '',
          city: '', cityLabel: '', district: '', districtLabel: '',
        ),
      ));
    }
    if (f.hasCity) {
      chips.add(_ActiveChip(
        f.cityLabel,
            () => f.copyWith(city: '', cityLabel: '', district: '', districtLabel: ''),
      ));
    }
    if (f.hasDistrict) {
      chips.add(_ActiveChip(
        f.districtLabel,
            () => f.copyWith(district: '', districtLabel: ''),
      ));
    }
    if (f.space > 0) {
      chips.add(_ActiveChip(
        'filter_chip_space'.trParams({'value': '${f.space}'}),
            () => f.copyWith(space: 0),
      ));
    }
    if (f.virtualTour) {
      chips.add(_ActiveChip('virtual_ture'.tr, () => f.copyWith(virtualTour: false)));
    }
    if (f.withOffers) {
      chips.add(_ActiveChip('it_includes_offers'.tr, () => f.copyWith(withOffers: false)));
    }
    return chips;
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final bool isDark = Get.isDarkMode;
    final Color canvas = isDark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
    final Color surface = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    return Scaffold(
      backgroundColor: canvas,
      body: GetBuilder<CategoryController>(builder: (controller) {
        final results = controller.filterResults;
        final bool firstLoad = controller.isFilterLoading && results.isEmpty;

        return Column(
          children: [
            _buildHeader(controller, surface, primary),
            Expanded(
              child: RefreshIndicator(
                color: primary,
                onRefresh: _load,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (firstLoad)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator(color: primary)),
                      )
                    else if (results.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmpty(primary),
                      )
                    else ...[
                        SliverPadding(
                          padding: const EdgeInsets.only(top: 4),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                                  (context, index) => PropertyCard(results[index]),
                              childCount: results.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: controller.isFilterPaginating
                                ? Center(child: CircularProgressIndicator(color: primary))
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildHeader(CategoryController controller, Color surface, Color primary) {
    final chips = _chips();
    final int? total = controller.filterTotal;
    final bool loading = controller.isFilterLoading;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                children: [
                  _roundButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    color: primary,
                    onTap: () => Get.back(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('filter_results_title'.tr,
                            style: robotoBold.copyWith(fontSize: 16, color: primary)),
                        const SizedBox(height: 2),
                        Text(
                          loading && total == null
                              ? 'map_loading'.tr
                              : 'filter_results_count'.trParams({
                            'count': '${total ?? controller.filterResults.length}',
                          }),
                          style: robotoRegular.copyWith(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _editFilter,
                    icon: Icon(Icons.tune_rounded, size: 18, color: primary),
                    label: Text(
                      'filter_edit'.tr,
                      style: robotoMedium.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (chips.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  children: [
                    for (final chip in chips)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: InputChip(
                          label: Text(chip.label,
                              style: robotoMedium.copyWith(fontSize: 12, color: primary)),
                          backgroundColor: primary.withOpacity(0.08),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          deleteIcon: Icon(Icons.close_rounded, size: 16, color: primary),
                          onDeleted: () => _replaceFilter(chip.remove()),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    if (chips.length > 1)
                      TextButton(
                        onPressed: () => _replaceFilter(const EstateFilter()),
                        child: Text(
                          'filter_clear_all'.tr,
                          style: robotoMedium.copyWith(fontSize: 12, color: Colors.grey[700]),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 15, color: color)),
      ),
    );
  }

  Widget _buildEmpty(Color primary) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 56, color: Colors.grey[400]),
          const SizedBox(height: 14),
          Text(
            'filter_no_results_title'.tr,
            textAlign: TextAlign.center,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
          const SizedBox(height: 6),
          Text(
            'filter_no_results_hint'.tr,
            textAlign: TextAlign.center,
            style: robotoRegular.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _editFilter,
            icon: Icon(Icons.tune_rounded, color: primary),
            label: Text('filter_edit'.tr, style: robotoMedium.copyWith(color: primary)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: primary.withOpacity(0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveChip {
  _ActiveChip(this.label, this.remove);

  final String label;

  /// يُعيد الفلتر بعد حذف هذا الشرط.
  final EstateFilter Function() remove;
}