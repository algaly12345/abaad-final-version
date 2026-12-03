// lib/features/vault/view/screens/vault_screen.dart
//
// "ذاكرة العقار": أرشيف خاص بالمستخدم لطلبات وعروض عملائه.

import 'dart:async';

import 'package:abaad_flutter/features/estate_request/data/estate_request_model.dart' show estateCategoryIcon;
import 'package:abaad_flutter/features/vault/controller/vault_controller.dart';
import 'package:abaad_flutter/features/vault/data/vault_item_model.dart';
import 'package:abaad_flutter/features/vault/screens/vault_form_screen.dart';

import 'package:abaad_flutter/features/vault/view/widgets/vault_ui.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  VaultController get _c => VaultController.to;

  @override
  void initState() {
    super.initState();
    final c = _c;
    _search.text = c.q;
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
    _debounce = Timer(const Duration(milliseconds: 500), () => _c.setQuery(v));
    setState(() {});
  }

  // ---------------------------------------------------------------------
  // إجراءات
  // ---------------------------------------------------------------------

  /// ذاكرة العقار للعقارات فقط: الإضافة تفتح نموذج العقار مباشرة بدون اختيار طلب/عقار.
  Future<void> _add() async {
    await Get.to(() => const VaultFormScreen(kind: VaultKind.offer));
  }

  void _edit(VaultItem it) => Get.to(() => VaultFormScreen(item: it));

  void _open(VaultItem it) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VaultColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => _ItemSheet(
        item: it,
        onEdit: () {
          Navigator.of(ctx).pop();
          _edit(it);
        },
        onDelete: () async {
          Navigator.of(ctx).pop();
          _confirmDelete(it);
        },
        onStatus: (s) async {
          Navigator.of(ctx).pop();
          final err = await _c.changeStatus(it.id, s);
          if (err != null) showCustomSnackBar(err);
        },
      ),
    );
  }

  Future<void> _confirmDelete(VaultItem it) async {
    final ok = await Get.dialog<bool>(AlertDialog(
      backgroundColor: VaultColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text('vault_delete_title'.tr, style: vts(16.5, weight: FontWeight.w700, color: VaultColors.text)),
      content: Text('vault_delete_desc'.tr, style: vts(13.5, color: VaultColors.sub)),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: Text('vault_cancel'.tr, style: vts(14, weight: FontWeight.w600, color: VaultColors.brand)),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text('vault_delete'.tr, style: vts(14, weight: FontWeight.w700, color: VaultColors.danger)),
        ),
      ],
    ));
    if (ok != true) return;
    final err = await _c.delete(it.id);
    showCustomSnackBar(err ?? 'vault_deleted'.tr, isError: err != null);
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return GetBuilder<VaultController>(builder: (c) {
      return GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: VaultColors.canvas,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _add,
            backgroundColor: VaultColors.navy2,
            foregroundColor: Colors.white,
            elevation: 3,
            icon: const Icon(Icons.add_rounded, color: VaultColors.gold),
            label: Text('vault_add_title'.tr, style: vts(14.5, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
          ),
          body: RefreshIndicator(
            color: VaultColors.navy2,
            onRefresh: () => c.load(reload: true),
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _header(context, c)),
                SliverToBoxAdapter(child: _toolbar(c)),
                ..._list(c),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _header(BuildContext context, VaultController c) {
    final top = MediaQuery.of(context).padding.top;
    final k = c.counts;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [VaultColors.navy, VaultColors.navy2],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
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
                child: Text('vault_title'.tr, style: vts(21, weight: FontWeight.w800, color: Colors.white, height: 1.25)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: VaultColors.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: VaultColors.gold.withValues(alpha: 0.5)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.lock_rounded, size: 13, color: VaultColors.gold),
                  const SizedBox(width: 4),
                  Text('vault_only_you'.tr, style: vts(11.5, weight: FontWeight.w700, color: VaultColors.gold, height: 1.2)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('vault_subtitle'.tr, style: vts(12.5, color: Colors.white.withValues(alpha: 0.75), height: 1.6)),
          const SizedBox(height: 16),
          // بطاقات الإحصاء: الضغط عليها يفلتر
          Row(children: [
            _stat(Icons.home_work_rounded, 'vault_stat_all'.tr, k.statusTotal, c.status == null,
                    () => c.setStatus(null)),
            const SizedBox(width: 8),
            _stat(VaultStatus.icon('negotiating'), 'vault_status_negotiating'.tr, k.status('negotiating'),
                c.status == 'negotiating', () => c.setStatus('negotiating')),
            const SizedBox(width: 8),
            _stat(VaultStatus.icon('closed'), 'vault_status_closed'.tr, k.status('closed'),
                c.status == 'closed', () => c.setStatus('closed')),
          ]),
          if (k.due > 0) ...[
            const SizedBox(height: 12),
            Material(
              color: VaultColors.gold.withValues(alpha: c.status == 'due' ? 0.35 : 0.18),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => c.setStatus(c.status == 'due' ? null : 'due'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    const Icon(Icons.notifications_active_rounded, size: 18, color: VaultColors.gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'vault_due_banner'.trParams({'count': '${k.due}'}),
                        style: vts(13, weight: FontWeight.w700, color: Colors.white, height: 1.3),
                      ),
                    ),
                    Icon(c.status == 'due' ? Icons.close_rounded : Icons.chevron_left_rounded,
                        size: 18, color: Colors.white70),
                  ]),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, int value, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: selected ? 0 : 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: selected ? VaultColors.navy2 : VaultColors.gold),
              const SizedBox(height: 8),
              Text('$value', style: vts(20, weight: FontWeight.w800, color: selected ? VaultColors.navy : Colors.white, height: 1.1)),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: vts(11.5, weight: FontWeight.w600, color: selected ? VaultColors.sub : Colors.white70, height: 1.2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolbar(VaultController c) {
    final k = c.counts;
    return Column(
      children: [
        // تبويبات (الكل / العقارات / الطلبات) مخفية: الذاكرة للعقارات فقط
        if (false) // ignore: dead_code
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _KindTabs(
              value: c.kind,
              all: k.all,
              offers: k.offers,
              requests: k.requests,
              onChanged: c.setKind,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  style: vts(14, color: VaultColors.text, height: 1.3),
                  cursorColor: VaultColors.brand,
                  decoration: vaultInput(
                    hint: 'vault_search_hint'.tr,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    prefix: Icon(Icons.search_rounded, color: VaultColors.sub),
                    suffix: _search.text.isEmpty
                        ? null
                        : IconButton(
                      onPressed: () {
                        _search.clear();
                        _onSearch('');
                      },
                      icon: Icon(Icons.close_rounded, size: 18, color: VaultColors.sub),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                initialValue: c.sort,
                onSelected: c.setSort,
                color: VaultColors.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                itemBuilder: (_) => [
                  for (final s in const ['latest', 'oldest', 'follow_up'])
                    PopupMenuItem(
                      value: s,
                      child: Row(children: [
                        Icon(c.sort == s ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                            size: 18, color: c.sort == s ? VaultColors.brand : VaultColors.sub),
                        const SizedBox(width: 8),
                        Text('vault_sort_$s'.tr, style: vts(13.5, color: VaultColors.text)),
                      ]),
                    ),
                ],
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: VaultColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VaultColors.border),
                  ),
                  child: const Icon(Icons.swap_vert_rounded, color: VaultColors.brand),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            children: [
              VaultChip(
                label: 'market_filter_all'.tr,
                selected: c.status == null,
                count: k.statusTotal,
                color: VaultColors.navy2,
                onTap: () => c.setStatus(null),
              ),
              for (final s in VaultStatus.all) ...[
                const SizedBox(width: 8),
                VaultChip(
                  label: VaultStatus.label(s),
                  icon: VaultStatus.icon(s),
                  selected: c.status == s,
                  count: k.status(s),
                  color: VaultStatus.color(s),
                  onTap: () => c.setStatus(s),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _list(VaultController c) {
    if (!c.loaded) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, __) => _skeleton(),
          ),
        ),
      ];
    }
    if (c.items.isEmpty) return [SliverToBoxAdapter(child: _empty(c))];
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        sliver: SliverList.separated(
          itemCount: c.items.length + (c.hasMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            if (i >= c.items.length) {
              return const Padding(
                padding: EdgeInsets.all(14),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: VaultColors.brand)),
              );
            }
            return _VaultCard(item: c.items[i], onTap: () => _open(c.items[i]));
          },
        ),
      ),
    ];
  }

  Widget _empty(VaultController c) {
    // kind دائمًا offer الآن، فلا يُعتبر فلترًا
    final filtered = c.status != null || c.q.isNotEmpty;
    if (c.error != null || filtered) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(32, 50, 32, 0),
        child: Column(children: [
          Icon(c.error != null ? Icons.cloud_off_rounded : Icons.search_off_rounded, size: 46, color: VaultColors.sub),
          const SizedBox(height: 12),
          Text(c.error ?? 'vault_empty_filtered'.tr,
              textAlign: TextAlign.center, style: vts(15, weight: FontWeight.w700, color: VaultColors.text)),
        ]),
      );
    }
    // أول استخدام: شرح مختصر للمذكرة
    Widget step(IconData icon, String title, String desc, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: vts(14.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.3)),
            const SizedBox(height: 2),
            Text(desc, style: vts(12.5, color: VaultColors.sub, height: 1.6)),
          ]),
        ),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: VaultColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: VaultColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [VaultColors.navy, VaultColors.navy2]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.shield_moon_rounded, color: VaultColors.gold, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('vault_intro_title'.tr, style: vts(17, weight: FontWeight.w800, color: VaultColors.text, height: 1.3)),
              ),
            ]),
            const SizedBox(height: 16),
            step(VaultKind.icon(VaultKind.offer), 'vault_intro_2_title'.tr, 'vault_intro_2_desc'.tr, VaultKind.color(VaultKind.offer)),
            step(Icons.notifications_active_rounded, 'vault_intro_3_title'.tr, 'vault_intro_3_desc'.tr, VaultColors.gold),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _add,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VaultColors.navy2,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add_rounded, color: VaultColors.gold),
                label: Text('vault_add_first'.tr, style: vts(14.5, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skeleton() {
    final b = VaultColors.dark ? Colors.white10 : const Color(0xFFE7ECF2);
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(8)));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: VaultColors.surface, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(15))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            bar(150, 14),
            const SizedBox(height: 8),
            bar(100, 10),
            const SizedBox(height: 10),
            bar(double.infinity, 10),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// بطاقة العنصر
// ---------------------------------------------------------------------------

class _VaultCard extends StatelessWidget {
  final VaultItem item;
  final VoidCallback onTap;
  const _VaultCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    final kindColor = VaultKind.color(it.kind);
    final statusColor = VaultStatus.color(it.status);
    final due = it.followUpInDays;
    return Material(
      color: VaultColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: VaultColors.border),
            boxShadow: [
              if (!VaultColors.dark)
                BoxShadow(color: VaultColors.navy.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // شريط جانبي بلون المرحلة
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(22)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: kindColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(estateCategoryIcon('${it.categoryNameAr} ${it.categoryNameEn}'),
                                color: kindColor, size: 24),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(it.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: vts(15, weight: FontWeight.w700, color: VaultColors.text, height: 1.3)),
                              const SizedBox(height: 3),
                              Row(children: [
                                Icon(Icons.place_rounded, size: 13, color: VaultColors.sub),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    [
                                      if (it.districts.isNotEmpty) it.districts.first.label,
                                      it.cityLabel,
                                    ].where((e) => e.isNotEmpty).join('، ') +
                                        (it.districts.length > 1 ? ' +${it.districts.length - 1}' : ''),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: vts(12, color: VaultColors.sub, height: 1.3),
                                  ),
                                ),
                              ]),
                            ]),
                          ),
                          _pill(VaultKind.label(it.kind), kindColor, icon: VaultKind.icon(it.kind)),
                        ]),
                        if (it.priceLabel.isNotEmpty || it.areaLabel.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(spacing: 14, runSpacing: 4, children: [
                            if (it.priceLabel.isNotEmpty)
                              _meta(Icons.payments_rounded, '${it.priceLabel} ${'request_unit_sar'.tr}'),
                            if (it.areaLabel.isNotEmpty)
                              _meta(Icons.square_foot_rounded, '${it.areaLabel} ${'request_unit_sqm'.tr}'),
                          ]),
                        ],
                        const SizedBox(height: 10),
                        Row(children: [
                          _pill(VaultStatus.label(it.status), statusColor, icon: VaultStatus.icon(it.status)),
                          if (it.clientName.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.person_rounded, size: 14, color: VaultColors.sub),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(it.clientName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: vts(12, weight: FontWeight.w600, color: VaultColors.sub, height: 1.2)),
                            ),
                          ] else
                            const Spacer(),
                          if (it.clientName.isNotEmpty) const Spacer(),
                          if (due != null) _dueBadge(due),
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _pill(String text, Color color, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 3)],
      Text(text, style: vts(11, weight: FontWeight.w700, color: color, height: 1.2)),
    ]),
  );

  static Widget _meta(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: VaultColors.brand),
    const SizedBox(width: 4),
    Text(text, style: vts(12.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.2)),
  ]);

  static Widget _dueBadge(int days) {
    final overdue = days < 0;
    final color = overdue ? VaultColors.danger : (days == 0 ? VaultColors.gold : VaultColors.sub);
    final text = overdue
        ? 'vault_due_overdue'.trParams({'n': '${-days}'})
        : (days == 0 ? 'vault_due_today'.tr : 'vault_due_in'.trParams({'n': '$days'}));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.alarm_rounded, size: 14, color: color),
      const SizedBox(width: 3),
      Text(text, style: vts(11.5, weight: FontWeight.w700, color: color, height: 1.2)),
    ]);
  }
}

// ---------------------------------------------------------------------------
// تبويبات النوع: الكل / عقاراتي / طلبات العملاء
// ---------------------------------------------------------------------------

class _KindTabs extends StatelessWidget {
  final String? value;
  final int all, offers, requests;
  final ValueChanged<String?> onChanged;

  const _KindTabs({
    required this.value,
    required this.all,
    required this.offers,
    required this.requests,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget tab(String? kind, String label, IconData icon, int count, Color color) {
      final on = value == kind;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(kind),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
            decoration: BoxDecoration(
              color: on ? VaultColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                if (on) BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: on ? color : VaultColors.sub),
                const SizedBox(width: 5),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        style: vts(13, weight: FontWeight.w700, color: on ? VaultColors.text : VaultColors.sub, height: 1.2)),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: on ? color.withValues(alpha: 0.12) : VaultColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count', style: vts(11, weight: FontWeight.w700, color: on ? color : VaultColors.sub, height: 1.3)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: VaultColors.dark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE6EBF1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        tab(null, 'market_filter_all'.tr, Icons.layers_rounded, all, VaultColors.navy2),
        tab(VaultKind.offer, 'vault_tab_offers'.tr, VaultKind.icon(VaultKind.offer), offers, VaultKind.color(VaultKind.offer)),
        tab(VaultKind.request, 'vault_tab_requests'.tr, VaultKind.icon(VaultKind.request), requests,
            VaultKind.color(VaultKind.request)),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// اختيار نوع الإضافة
// ---------------------------------------------------------------------------

class _KindChooser extends StatelessWidget {
  const _KindChooser();

  @override
  Widget build(BuildContext context) {
    Widget tile(String kind, String desc) {
      final color = VaultKind.color(kind);
      return Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => Navigator.of(context).pop(kind),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: VaultColors.dark ? 0.25 : 0.12),
                    color.withValues(alpha: VaultColors.dark ? 0.08 : 0.03),
                  ],
                ),
                border: Border.all(color: color.withValues(alpha: 0.35), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: Icon(VaultKind.icon(kind), color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 14),
                  Text(VaultKind.label(kind), style: vts(16, weight: FontWeight.w800, color: VaultColors.text, height: 1.3)),
                  const SizedBox(height: 4),
                  Text(desc, style: vts(12, color: VaultColors.sub, height: 1.55)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('vault_choose_start'.tr, style: vts(12.5, weight: FontWeight.w700, color: color, height: 1.2)),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 16, color: color),
                  ]),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: VaultColors.border, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          const SizedBox(height: 18),
          Text('vault_choose_kind'.tr, style: vts(18, weight: FontWeight.w800, color: VaultColors.text, height: 1.3)),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.lock_rounded, size: 14, color: VaultColors.gold),
            const SizedBox(width: 4),
            Expanded(child: Text('vault_choose_kind_desc'.tr, style: vts(12.5, color: VaultColors.sub, height: 1.6))),
          ]),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(VaultKind.offer, 'vault_kind_offer_desc'.tr),
                const SizedBox(width: 12),
                tile(VaultKind.request, 'vault_kind_request_desc'.tr),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// تفاصيل العنصر
// ---------------------------------------------------------------------------

class _ItemSheet extends StatelessWidget {
  final VaultItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onStatus;

  const _ItemSheet({required this.item, required this.onEdit, required this.onDelete, required this.onStatus});

  Future<void> _launch(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) showCustomSnackBar('request_contact_open_failed'.tr);
    } catch (_) {
      showCustomSnackBar('request_contact_open_failed'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = item;
    final kindColor = VaultKind.color(it.kind);
    final phone = it.clientPhone.replaceAll(RegExp(r'\D'), '');

    Widget row(IconData icon, String label, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icon, size: 18, color: VaultColors.sub),
        const SizedBox(width: 8),
        Text(label, style: vts(13, color: VaultColors.sub)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.end, style: vts(13.5, weight: FontWeight.w700, color: VaultColors.text)),
        ),
      ]),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + MediaQuery.of(context).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: VaultColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: kindColor, borderRadius: BorderRadius.circular(17)),
                child: Icon(estateCategoryIcon('${it.categoryNameAr} ${it.categoryNameEn}'), color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(it.title, style: vts(17, weight: FontWeight.w800, color: VaultColors.text, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(it.locationLabel, style: vts(12.5, color: VaultColors.sub)),
                ]),
              ),
              IconButton(
                onPressed: onEdit,
                style: IconButton.styleFrom(backgroundColor: VaultColors.brand.withValues(alpha: 0.1)),
                icon: const Icon(Icons.edit_rounded, color: VaultColors.brand, size: 20),
              ),
            ]),
            const SizedBox(height: 18),
            // تغيير المرحلة بلمسة
            Text('vault_stage'.tr, style: vts(13, weight: FontWeight.w700, color: VaultColors.sub)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in VaultStatus.all)
                VaultChip(
                  label: VaultStatus.label(s),
                  icon: VaultStatus.icon(s),
                  selected: it.status == s,
                  color: VaultStatus.color(s),
                  onTap: () {
                    if (it.status != s) onStatus(s);
                  },
                ),
            ]),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: VaultColors.field, borderRadius: BorderRadius.circular(18)),
              child: Column(children: [
                row(Icons.swap_horiz_rounded, 'request_purpose_label'.tr,
                    it.purpose.isEmpty ? '' : (it.isOffer && it.purpose == 'sale' ? 'vault_purpose_sale_offer' : 'request_purpose_${it.purpose}').tr),
                row(Icons.apartment_rounded, 'request_usage_label'.tr, it.usageType.isEmpty ? '' : 'request_usage_${it.usageType}'.tr),
                row(Icons.square_foot_rounded, 'request_area'.tr, it.areaLabel.isEmpty ? '' : '${it.areaLabel} ${'request_unit_sqm'.tr}'),
                row(Icons.payments_rounded, (it.isRent ? 'request_price_rent' : (it.isOffer ? 'vault_price_offer' : 'request_price_sale')).tr,
                    it.priceLabel.isEmpty ? '' : '${it.priceLabel} ${'request_unit_sar'.tr}'),
                row(Icons.crop_square_rounded, 'vault_facades_label'.tr,
                    it.facades.map((f) => 'vault_facade_$f'.tr).join('، ')),
                row(Icons.handshake_rounded, 'vault_negotiable_label'.tr,
                    it.negotiable == null ? '' : (it.negotiable! ? 'vault_negotiable_yes' : 'vault_negotiable_no').tr),
                row(Icons.add_road_rounded, 'vault_streets_label'.tr, it.streets.map((s) => s.text).join('\n')),
                row(Icons.alarm_rounded, 'vault_follow_date'.tr,
                    it.followUpAt == null ? '' : '${it.followUpAt!.year}/${it.followUpAt!.month.toString().padLeft(2, '0')}/${it.followUpAt!.day.toString().padLeft(2, '0')}'),
              ]),
            ),
            if (it.districts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final d in it.districts)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: kindColor.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                    child: Text(d.label, style: vts(12.5, weight: FontWeight.w600, color: kindColor, height: 1.2)),
                  ),
              ]),
            ],
            if (it.clientName.isNotEmpty || phone.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: VaultColors.border),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: kindColor.withValues(alpha: 0.12),
                      child: Text(
                        it.clientName.isEmpty ? '؟' : it.clientName.characters.first,
                        style: vts(16, weight: FontWeight.w800, color: kindColor, height: 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(it.clientName.isEmpty ? 'vault_no_name'.tr : it.clientName,
                            style: vts(14.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.3)),
                        if (it.clientRole.isNotEmpty)
                          Text(VaultClientRole.label(it.clientRole), style: vts(12, color: VaultColors.sub)),
                      ]),
                    ),
                    if (phone.isNotEmpty)
                      Text(it.phoneDisplay,
                          textDirection: TextDirection.ltr,
                          style: vts(13.5, weight: FontWeight.w700, color: VaultColors.text).copyWith(letterSpacing: 0.6)),
                  ]),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launch(Uri(scheme: 'tel', path: '+$phone')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VaultColors.brand,
                            side: const BorderSide(color: VaultColors.brand),
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: Text('request_contact_call'.tr, style: vts(14, weight: FontWeight.w700, color: VaultColors.brand)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _launch(Uri.https('wa.me', '/$phone')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: VaultColors.whatsapp,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 18),
                          label: Text('request_contact_whatsapp'.tr, style: vts(14, weight: FontWeight.w700, color: Colors.white)),
                        ),
                      ),
                    ]),
                  ],
                ]),
              ),
            ],
            if (it.notes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('request_estate_notes'.tr, style: vts(13, weight: FontWeight.w700, color: VaultColors.sub)),
              const SizedBox(height: 6),
              Text(it.notes, style: vts(13.5, color: VaultColors.text, height: 1.8)),
            ],
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: onDelete,
              style: TextButton.styleFrom(foregroundColor: VaultColors.danger),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              label: Text('vault_delete'.tr, style: vts(13.5, weight: FontWeight.w700, color: VaultColors.danger)),
            ),
          ],
        ),
      ),
    );
  }
}
