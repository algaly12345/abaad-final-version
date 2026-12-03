// lib/features/vault/view/widgets/vault_ui.dart
//
// عناصر التصميم المشتركة لشاشات "خزنتي".

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

const String vaultFont = 'IBMPlexSansArabic';

/// ألوان "خزنتي": كحلي عميق مع لمسة ذهبية تميزها عن باقي التطبيق.
class VaultColors {
  static const navy = Color(0xFF0F2A44);
  static const navy2 = Color(0xFF1A3C5E);
  static const brand = Color(0xFF2E6DA4);
  static const gold = Color(0xFFE0A526);
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF16A34A);
  static const whatsapp = Color(0xFF128C7E);

  static bool get dark => Get.isDarkMode;
  static Color get canvas => dark ? const Color(0xFF101418) : const Color(0xFFF3F5F8);
  static Color get surface => dark ? const Color(0xFF1C2230) : Colors.white;
  static Color get field => dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF7F9FC);
  static Color get text => dark ? Colors.white : const Color(0xFF162132);
  static Color get sub => dark ? Colors.white60 : const Color(0xFF6B7280);
  static Color get border => dark ? Colors.white12 : const Color(0xFFE3E8EF);
}

TextStyle vts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: vaultFont, fontSize: size, fontWeight: weight, color: color, height: height);

/// بطاقة قسم بعنوان وأيقونة.
class VaultSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final bool optional;
  final bool error;
  final Color accent;

  const VaultSection({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.optional = false,
    this.error = false,
    this.accent = VaultColors.brand,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: error ? VaultColors.danger : VaultColors.border, width: error ? 1.4 : 1),
        boxShadow: [
          if (!VaultColors.dark)
            BoxShadow(color: VaultColors.navy.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(title, style: vts(15.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.3)),
                        ),
                        if (optional) ...[
                          const SizedBox(width: 6),
                          Text('(${'request_estate_optional'.tr})', style: vts(11.5, color: VaultColors.sub)),
                        ],
                      ],
                    ),
                    if (subtitle != null) Text(subtitle!, style: vts(12, color: VaultColors.sub, height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// شريحة اختيار.
class VaultChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Color color;
  final int? count;

  const VaultChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color = VaultColors.brand,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? color : VaultColors.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : VaultColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: selected ? Colors.white : color),
                const SizedBox(width: 6),
              ],
              Text(label, style: vts(13, weight: FontWeight.w600, color: selected ? Colors.white : VaultColors.text, height: 1.2)),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white.withValues(alpha: 0.25) : color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count', style: vts(11, weight: FontWeight.w700, color: selected ? Colors.white : color, height: 1.3)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// حقل اختيار يفتح قائمة.
class VaultSelectField extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final bool enabled;
  final bool loading;

  const VaultSelectField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
    this.enabled = true,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final String? v = value;
    final bool has = v != null && v.isNotEmpty;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled && !loading ? onTap : null,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: VaultColors.field,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: has ? VaultColors.brand.withValues(alpha: 0.45) : VaultColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: has ? VaultColors.brand : VaultColors.brand.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 19, color: has ? Colors.white : VaultColors.brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: vts(11.5, color: VaultColors.sub, height: 1.2)),
                      const SizedBox(height: 2),
                      Text(
                        has ? v! : hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: vts(14,
                            weight: has ? FontWeight.w700 : FontWeight.w500,
                            color: has ? VaultColors.text : VaultColors.sub,
                            height: 1.3),
                      ),
                    ],
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: VaultColors.brand)),
                  )
                else if (onClear != null && has)
                  IconButton(
                    onPressed: onClear,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: VaultColors.sub),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: VaultColors.sub),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// خيار في قائمة الاختيار.
class VaultOption {
  final String id;
  final String label;
  final IconData? icon;
  const VaultOption(this.id, this.label, [this.icon]);
}

/// قائمة اختيار (واحد أو متعدد) مع بحث اختياري.
Future<List<VaultOption>?> showVaultPicker(
    BuildContext context, {
      required String title,
      required List<VaultOption> options,
      List<String> selected = const [],
      bool multi = false,
      bool searchable = true,
      int? max,
    }) {
  final chosen = selected.toSet();
  String query = '';
  return showModalBottomSheet<List<VaultOption>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VaultColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
      final q = query.trim().toLowerCase();
      final list = q.isEmpty ? options : options.where((o) => o.label.toLowerCase().contains(q)).toList();
      final double maxH = MediaQuery.of(ctx).size.height * (searchable ? 0.75 : 0.6);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: VaultColors.border, borderRadius: BorderRadius.circular(4)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: vts(16.5, weight: FontWeight.w700, color: VaultColors.text, height: 1.3))),
                    if (multi && chosen.isNotEmpty)
                      TextButton(
                        onPressed: () => setSheet(chosen.clear),
                        child: Text('request_estate_clear'.tr, style: vts(13, weight: FontWeight.w600, color: VaultColors.danger)),
                      ),
                  ],
                ),
              ),
              if (searchable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    onChanged: (v) => setSheet(() => query = v),
                    style: vts(14, color: VaultColors.text),
                    cursorColor: VaultColors.brand,
                    decoration: InputDecoration(
                      hintText: 'request_estate_search'.tr,
                      hintStyle: vts(13.5, color: VaultColors.sub),
                      prefixIcon: Icon(Icons.search_rounded, color: VaultColors.sub),
                      filled: true,
                      fillColor: VaultColors.field,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: VaultColors.border)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: VaultColors.brand)),
                    ),
                  ),
                ),
              Flexible(
                child: list.isEmpty
                    ? Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text('request_estate_no_results'.tr, style: vts(13.5, color: VaultColors.sub)),
                )
                    : ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final o = list[i];
                    final on = chosen.contains(o.id);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Material(
                        color: on ? VaultColors.brand.withValues(alpha: 0.08) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            if (!multi) {
                              Navigator.of(ctx).pop([o]);
                              return;
                            }
                            if (!on && max != null && chosen.length >= max) return;
                            setSheet(() => on ? chosen.remove(o.id) : chosen.add(o.id));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                            child: Row(
                              children: [
                                if (o.icon != null) ...[
                                  Icon(o.icon, size: 19, color: on ? VaultColors.brand : VaultColors.sub),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: Text(
                                    o.label,
                                    style: vts(14.5,
                                        weight: on ? FontWeight.w700 : FontWeight.w500,
                                        color: on ? VaultColors.brand : VaultColors.text,
                                        height: 1.3),
                                  ),
                                ),
                                Icon(
                                  multi
                                      ? (on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded)
                                      : (on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded),
                                  color: on ? VaultColors.brand : VaultColors.sub,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (multi)
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 12 + MediaQuery.of(ctx).padding.bottom),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(options.where((o) => chosen.contains(o.id)).toList()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VaultColors.navy2,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        chosen.isEmpty
                            ? 'request_estate_confirm'.tr
                            : 'request_estate_confirm_count'.trParams({'count': '${chosen.length}'}),
                        style: vts(15, weight: FontWeight.w700, color: Colors.white, height: 1.2),
                      ),
                    ),
                  ),
                )
              else
                SizedBox(height: 8 + MediaQuery.of(ctx).padding.bottom),
            ],
          ),
        ),
      );
    }),
  );
}

/// أرقام فقط مع فواصل الآلاف (ويقبل الأرقام العربية).
class VaultThousandsFormatter extends TextInputFormatter {
  static const _arabic = '٠١٢٣٤٥٦٧٨٩';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final buf = StringBuffer();
    for (final ch in newValue.text.split('')) {
      final i = _arabic.indexOf(ch);
      if (i >= 0) {
        buf.write(i);
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        buf.write(ch);
      }
    }
    var digits = buf.toString().replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    if (digits.isEmpty) return const TextEditingValue();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    final text = out.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// حقل نص بتصميم "خزنتي".
InputDecoration vaultInput({
  String? hint,
  Widget? prefix,
  Widget? suffix,
  bool error = false,
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: vts(13.5, color: VaultColors.sub, height: 1.3),
    filled: true,
    fillColor: VaultColors.field,
    isDense: true,
    contentPadding: padding,
    prefixIcon: prefix,
    suffixIcon: suffix,
    counterText: '',
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: error ? VaultColors.danger : VaultColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: error ? VaultColors.danger : VaultColors.brand, width: 1.4),
    ),
  );
}
