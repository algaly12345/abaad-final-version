// lib/features/estate_request/view/screens/my_estate_requests_screen.dart
//
// "طلباتي": قائمة طلبات العقار للمستخدم مع إمكانية التعديل ما دام الطلب قيد الانتظار.

import 'package:abaad_flutter/features/estate_request/controller/estate_request_controller.dart';
import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart';
import 'package:abaad_flutter/features/estate_request/view/screens/estate_request_screen.dart';

import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/estate_request_specs.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _brandDark = Color(0xFF1A3C5E);

TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

class MyEstateRequestsScreen extends StatefulWidget {
  const MyEstateRequestsScreen({super.key});

  @override
  State<MyEstateRequestsScreen> createState() => _MyEstateRequestsScreenState();
}

class _MyEstateRequestsScreenState extends State<MyEstateRequestsScreen> {
  final ScrollController _scroll = ScrollController();

  bool get _dark => Get.isDarkMode;
  Color get _canvas => _dark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
  Color get _surface => _dark ? const Color(0xFF1E1E2C) : Colors.white;
  Color get _textMain => _dark ? Colors.white : const Color(0xFF1B2433);
  Color get _textSub => _dark ? Colors.white60 : const Color(0xFF6B7280);
  Color get _border => _dark ? Colors.white12 : const Color(0xFFE3E8EF);

  @override
  void initState() {
    super.initState();
    final c = EstateRequestController.to;
    WidgetsBinding.instance.addPostFrameCallback((_) => c.getMyRequests(reload: true));
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
          c.hasMore &&
          !c.isListLoading) {
        c.getMyRequests();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openEdit(EstateRequestModel r) async {
    if (!r.isEditable) {
      showCustomSnackBar('request_edit_not_allowed'.tr);
    }
    final saved = await Get.to<bool>(() => EstateRequestScreen(request: r));
    // التعديل يحدّث العنصر داخل الكنترولر، وإعادة التحميل تضمن تطابقه مع السيرفر
    if (saved == true) EstateRequestController.to.getMyRequests(reload: true);
  }

  Future<void> _openNew() async {
    await Get.to(() => const EstateRequestScreen());
    EstateRequestController.to.getMyRequests(reload: true);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<EstateRequestController>(builder: (c) {
      return Scaffold(
        backgroundColor: _canvas,
        body: Column(
          children: [
            _header(context, c),
            Expanded(child: _body(c)),
          ],
        ),
        floatingActionButton: c.requests.isEmpty
            ? null
            : FloatingActionButton.extended(
          onPressed: _openNew,
          backgroundColor: _brand,
          foregroundColor: Colors.white,
          elevation: 2,
          icon: const Icon(Icons.add_rounded),
          label: Text('request_new'.tr, style: _ts(14, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
        ),
      );
    });
  }

  Widget _header(BuildContext context, EstateRequestController c) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_brand, _brandDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Material(
            color: Colors.white.withValues(alpha: 0.14),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Get.back(),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('request_my_title'.tr, style: _ts(19, weight: FontWeight.w700, color: Colors.white, height: 1.3)),
                const SizedBox(height: 2),
                Text(
                  c.requestsLoaded
                      ? 'request_my_count'.trParams({'count': '${c.requests.length}'})
                      : 'request_my_subtitle'.tr,
                  style: _ts(12.5, color: Colors.white.withValues(alpha: 0.85)),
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
            child: const Icon(Icons.assignment_rounded, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _body(EstateRequestController c) {
    if (!c.requestsLoaded && c.isListLoading) {
      return const Center(child: CircularProgressIndicator(color: _brand));
    }
    if (c.requests.isEmpty) {
      return _emptyState(error: c.listError);
    }
    return RefreshIndicator(
      color: _brand,
      onRefresh: () => c.getMyRequests(reload: true),
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: c.requests.length + (c.hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          if (i >= c.requests.length) {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _brand)),
              ),
            );
          }
          return _requestCard(c.requests[i]);
        },
      ),
    );
  }

  Widget _emptyState({String? error}) {
    return RefreshIndicator(
      color: _brand,
      onRefresh: () => EstateRequestController.to.getMyRequests(reload: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 80, 32, 32),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _brand.withValues(alpha: 0.1)),
              child: Icon(error != null ? Icons.cloud_off_rounded : Icons.manage_search_rounded, size: 48, color: _brand),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            error ?? 'request_my_empty_title'.tr,
            textAlign: TextAlign.center,
            style: _ts(16.5, weight: FontWeight.w700, color: _textMain, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            error != null ? 'request_my_pull_retry'.tr : 'request_my_empty_desc'.tr,
            textAlign: TextAlign.center,
            style: _ts(13, color: _textSub, height: 1.7),
          ),
          const SizedBox(height: 22),
          Center(
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _openNew,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add_rounded),
                label: Text('request_new'.tr, style: _ts(14.5, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestCard(EstateRequestModel r) {
    final status = estateRequestStatus(r.status);
    const int maxChips = 3;
    final extra = r.districts.length - maxChips;
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openEdit(r),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
            boxShadow: [
              if (!_dark)
                BoxShadow(
                  color: _brandDark.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _brand.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      estateCategoryIcon('${r.categoryNameAr} ${r.categoryNameEn}'),
                      color: _brand,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.categoryLabel.isEmpty ? 'request_estate_title'.tr : r.categoryLabel,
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, size: 13, color: status.color),
                        const SizedBox(width: 4),
                        Text(status.label, style: _ts(11.5, weight: FontWeight.w700, color: status.color, height: 1.2)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              EstateRequestSpecs(request: r),
              if (r.districts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in r.districts.take(maxChips)) _chip(d.label),
                    if (extra > 0) _chip('+$extra', highlight: true),
                  ],
                ),
              ],
              if (r.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _dark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF7F9FC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.sticky_note_2_outlined, size: 16, color: _textSub),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          r.notes,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(12.5, color: _textMain, height: 1.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(height: 1, color: _border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 13, color: _textSub),
                  const SizedBox(width: 4),
                  Text(r.dateLabel, textDirection: TextDirection.ltr, style: _ts(12, color: _textSub, height: 1.2)),
                  const SizedBox(width: 10),
                  Text('#${r.id}', textDirection: TextDirection.ltr, style: _ts(12, color: _textSub, height: 1.2)),
                  const Spacer(),
                  if (r.isEditable)
                    TextButton.icon(
                      onPressed: () => _openEdit(r),
                      style: TextButton.styleFrom(
                        foregroundColor: _brand,
                        backgroundColor: _brand.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: Text('request_edit'.tr, style: _ts(13, weight: FontWeight.w700, color: _brand, height: 1.2)),
                    )
                  else
                    Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, size: 14, color: _textSub),
                        const SizedBox(width: 4),
                        Text('request_locked'.tr, style: _ts(12, color: _textSub, height: 1.2)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlight ? _brand : _brand.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: _ts(12, weight: FontWeight.w600, color: highlight ? Colors.white : _brand, height: 1.2),
      ),
    );
  }
}