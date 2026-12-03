import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/features/estate/data/bodies/estate_body.dart';

import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../estate/view/screens/add_estate_screen.dart';

/// تعديل العقار.
///
/// القابل للتعديل: الوصف المختصر والمفصّل، رابط الجولة الافتراضية، التفاوض،
/// والتخفيض. باقي البيانات من رخصة الإعلان، فتُعرض للقراءة فقط.
///
/// الفتح: `Get.to(() => EditEstateScreen(estate: estate));`
class EditEstateScreen extends StatefulWidget {
  const EditEstateScreen({super.key, required this.estate});

  final Estate estate;

  @override
  State<EditEstateScreen> createState() => _EditEstateScreenState();
}

class _EditEstateScreenState extends State<EditEstateScreen> {
  static const Set<String> _landTypes = {'ارض', 'أرض'};
  static const String _negotiableValue = 'قابل للتفاوض';
  static const String _nonNegotiableValue = 'غير قابل للتفاوض';

  late final TextEditingController _shortDesc;
  late final TextEditingController _longDesc;
  late final TextEditingController _arPath;
  final FocusNode _shortDescFocus = FocusNode();
  final FocusNode _longDescFocus = FocusNode();

  final PriceDiscount _discount = PriceDiscount();
  late bool _isNegotiable;

  /// صورة البيانات عند الفتح، لمعرفة إن كان هناك تعديل لم يُحفظ.
  late final String _initialSnapshot;

  Estate get _estate => widget.estate;

  bool get _isLand =>
      _landTypes.contains((_estate.categoryName ?? '').trim()) ||
          _landTypes.contains((_estate.property_type ?? '').trim());

  String get _priceLabel => _isLand ? 'price_per_meter'.tr : 'price'.tr;
  double get _basePrice => EstateAmount.parse(_estate.price);
  double get _baseTotal => EstateAmount.parse(_estate.totalPrice);

  @override
  void initState() {
    super.initState();
    _shortDesc = TextEditingController(text: (_estate.shortDescription ?? '').trim());
    _longDesc = TextEditingController(text: _estate.longDescription ?? '');
    _arPath = TextEditingController(text: _estate.hasVirtualTour ? (_estate.arPath ?? '').trim() : '');
    _isNegotiable = _estate.priceNegotiation == _negotiableValue;

    // التخفيض الحالي: السعر المحفوظ هو المرجع، فإن تعذّر نستخدم النسبة.
    if (_estate.hasDiscount && _basePrice > 0) {
      _discount.setEnabled(true);
      final double after = EstateAmount.parse(_estate.priceAfterDiscount);
      if (!_discount.setFinalPrice(after, _basePrice)) {
        _discount.setPercent(_estate.discountPercent ?? 0);
      }
    }

    _initialSnapshot = _snapshot();
  }

  @override
  void dispose() {
    _shortDesc.dispose();
    _longDesc.dispose();
    _arPath.dispose();
    _shortDescFocus.dispose();
    _longDescFocus.dispose();
    _discount.dispose();
    super.dispose();
  }

  String _snapshot() => [
    _shortDesc.text.trim(),
    _longDesc.text.trim(),
    _arPath.text.trim(),
    _isNegotiable,
    _discount.isActive,
    _discount.percent.toStringAsFixed(2),
    EstateAmount.plain(_discount.priceAfter(_basePrice)),
  ].join('|');

  bool get _hasChanges => _snapshot() != _initialSnapshot;

  // ---------------------------------------------------------------------
  // الحفظ
  // ---------------------------------------------------------------------

  void _save(EstateController controller) {
    FocusScope.of(context).unfocus();

    if (_shortDesc.text.trim().isEmpty) {
      showCustomSnackBar('enter_short_desc'.tr);
      _shortDescFocus.requestFocus();
      return;
    }

    final String link = _arPath.text.trim();
    if (link.isNotEmpty && !link.contains('.')) {
      showCustomSnackBar('edit_invalid_tour_link'.tr);
      return;
    }

    final bool hasDiscount = _discount.isActive && _basePrice > 0;

    controller.updatEstate(EstateBody(
      id: '${_estate.id}',
      shortDescription: _shortDesc.text.trim(),
      longDescription: _longDesc.text.trim(),
      arPath: link,
      priceNegotiation: _isNegotiable ? _negotiableValue : _nonNegotiableValue,
      // فارغان = إلغاء التخفيض على الخادم.
      discountPercent: hasDiscount ? _discount.percent.toStringAsFixed(2) : '',
      priceAfterDiscount:
      hasDiscount ? EstateAmount.plain(_discount.priceAfter(_basePrice)) : '',
    ));
  }

  Future<bool> _confirmDiscard() async {
    if (!_hasChanges) return true;
    final bool? discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('edit_discard_title'.tr),
        content: Text('edit_discard_body'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('edit_keep_editing'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('edit_discard'.tr, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        appBar: _buildAppBar(),
        body: GetBuilder<EstateController>(builder: (controller) {
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _buildLicenseSection(p),
                    _buildDescriptionSection(),
                    _buildPriceSection(p),
                    PriceDiscountCard(
                      discount: _discount,
                      basePrice: _basePrice,
                      priceLabel: _priceLabel,
                      totalPrice: _isLand ? _baseTotal : null,
                      totalLabel: 'details_total_price'.tr,
                    ),
                    _buildTourSection(),
                  ],
                ),
              ),
              _buildSaveBar(p, controller),
            ],
          );
        }),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF114B89),
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      titleSpacing: 4,
      leading: Padding(
        padding: const EdgeInsets.all(10),
        child: Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              if (await _confirmDiscard() && mounted) Navigator.of(context).pop();
            },
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          ),
        ),
      ),
      title: Text(
        'edit_estate_title'.tr,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          fontFamily: 'Tajawal',
        ),
      ),
    );
  }

  /// بيانات الرخصة: للقراءة فقط.
  Widget _buildLicenseSection(EstatePalette p) {
    final String place = [_estate.city, _estate.districts]
        .where((v) => (v ?? '').trim().isNotEmpty)
        .join('، ');
    final String total =
    _isLand && _baseTotal > 0 ? EstateAmount.withCurrency(_baseTotal) : '';

    return EstateSectionCard(
      title: 'edit_locked_section'.tr,
      subtitle: 'edit_locked_note'.tr,
      icon: Icons.lock_outline_rounded,
      trailing: const EstateLicenseBadge(),
      child: EstateInfoGrid(
        tiles: [
          EstateInfoTile(label: 'details_property_type'.tr, value: _estate.categoryName ?? ''),
          EstateInfoTile(label: 'advertisement_type'.tr, value: _estate.advertisementType ?? ''),
          EstateInfoTile(label: _priceLabel, value: EstateAmount.pretty(_estate.price ?? '')),
          if (_isLand) EstateInfoTile(label: 'details_total_price'.tr, value: total),
          EstateInfoTile(
            label: 'space'.tr,
            value: (_estate.space ?? '').trim().isEmpty
                ? ''
                : 'area_sqm'.trParams({'value': _estate.space!.trim()}),
          ),
          EstateInfoTile(label: 'details_city'.tr, value: place),
          EstateInfoTile(label: 'license_ad_number'.tr, value: _estate.adLicenseNumber ?? ''),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection() {
    return EstateSectionCard(
      title: 'edit_description_section'.tr,
      icon: Icons.edit_note_rounded,
      child: Column(
        children: [
          EstateInputField(
            label: 'shot_description'.tr,
            hint: 'enter_shot_description'.tr,
            controller: _shortDesc,
            focusNode: _shortDescFocus,
            nextFocus: _longDescFocus,
            isRequired: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          EstateInputField(
            label: 'long_description'.tr,
            hint: 'enter_long_desc'.tr,
            controller: _longDesc,
            focusNode: _longDescFocus,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSection(EstatePalette p) {
    return EstateSectionCard(
      title: 'edit_negotiation'.tr,
      icon: Icons.handshake_outlined,
      child: EstateSegmented<bool>(
        options: {true: 'negotiate'.tr, false: 'non_negotiable'.tr},
        value: _isNegotiable,
        onChanged: (v) => setState(() => _isNegotiable = v),
      ),
    );
  }

  Widget _buildTourSection() {
    return EstateSectionCard(
      title: 'edit_tour_section'.tr,
      subtitle: 'edit_optional'.tr,
      icon: Icons.view_in_ar_outlined,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _arPath,
        builder: (context, value, _) => EstateInputField(
          label: 'edit_tour_label'.tr,
          hint: 'enter_virtual_tour_link'.tr,
          controller: _arPath,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          suffix: value.text.isEmpty
              ? null
              : IconButton(
            tooltip: 'edit_remove_tour'.tr,
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => setState(() => _arPath.clear()),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveBar(EstatePalette p, EstateController controller) {
    final bool loading = controller.isLoading;
    return AnimatedBuilder(
      animation: _discount,
      builder: (context, _) {
        final bool canSave = _hasChanges && !loading;
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: canSave ? () => _save(controller) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  foregroundColor: p.onBrand,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: loading
                    ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: p.brand),
                )
                    : Text(
                  'edit_save'.tr,
                  style: robotoBold.copyWith(fontSize: 15, color: canSave ? p.onBrand : null),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}