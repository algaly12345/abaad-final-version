// عناصر نموذج العقار المشتركة بين شاشتي الإضافة والتعديل:
// الألوان، عرض التفاصيل، حقل الإدخال، العدّادات والشرائح، وبطاقة تخفيض السعر.
//
// المكان: lib/features/estate/view/widgets/estate_form_widgets.dart

import 'package:abaad_flutter/shared/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;

// ---------------------------------------------------------------------------
// الألوان
// ---------------------------------------------------------------------------

@immutable
class EstatePalette {
  const EstatePalette({
    required this.brand,
    required this.accent,
    required this.onBrand,
    required this.brandSoft,
    required this.canvas,
    required this.surface,
    required this.field,
    required this.line,
    required this.ink,
    required this.muted,
    required this.success,
    required this.successSoft,
    required this.sale,
    required this.saleSoft,
    required this.warn,
    required this.warnSoft,
  });

  final Color brand;
  final Color accent;
  final Color onBrand;
  final Color brandSoft;
  final Color canvas;
  final Color surface;
  final Color field;
  final Color line;
  final Color ink;
  final Color muted;
  final Color success;
  final Color successSoft;
  final Color sale;
  final Color saleSoft;
  final Color warn;
  final Color warnSoft;

  static const EstatePalette light = EstatePalette(
    brand: Color(0xFF114B89),
    accent: Color(0xFF0F5BD7),
    onBrand: Color(0xFFFFFFFF),
    brandSoft: Color(0xFFEAF2FB),
    canvas: Color(0xFFF4F6F9),
    surface: Color(0xFFFFFFFF),
    field: Color(0xFFF7F9FC),
    line: Color(0xFFE1E7EF),
    ink: Color(0xFF14233A),
    muted: Color(0xFF66758C),
    success: Color(0xFF0E7A55),
    successSoft: Color(0xFFE4F4EC),
    sale: Color(0xFFC8372D),
    saleSoft: Color(0xFFFDF0EE),
    warn: Color(0xFF9A6200),
    warnSoft: Color(0xFFFFF5DF),
  );

  static const EstatePalette dark = EstatePalette(
    brand: Color(0xFF8DB8F2),
    accent: Color(0xFF8DB8F2),
    onBrand: Color(0xFF0B1B30),
    brandSoft: Color(0xFF1A2B44),
    canvas: Color(0xFF0F1622),
    surface: Color(0xFF172132),
    field: Color(0xFF1C283B),
    line: Color(0xFF2A384F),
    ink: Color(0xFFE8EEF7),
    muted: Color(0xFF94A3B8),
    success: Color(0xFF5FD0A3),
    successSoft: Color(0xFF12352A),
    sale: Color(0xFFFF8A7E),
    saleSoft: Color(0xFF3A1D1B),
    warn: Color(0xFFF2C063),
    warnSoft: Color(0xFF3A2E12),
  );

  static EstatePalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

// ---------------------------------------------------------------------------
// المبالغ
// ---------------------------------------------------------------------------

class EstateAmount {
  EstateAmount._();

  static final NumberFormat _display = NumberFormat('#,##0.##', 'en');
  static final NumberFormat _integer = NumberFormat('#,##0', 'en');

  /// يُبقي الأرقام والفاصلة العشرية فقط، ويحوّل الأرقام العربية والفارسية
  /// إلى لاتينية. "١٬٢٥٠٬٠٠٠ ريال" تصبح "1250000".
  static String normalize(String raw) {
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.writeCharCode(rune);
      } else if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(rune - 0x0660 + 0x30);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(rune - 0x06F0 + 0x30);
      } else if (rune == 0x2E || rune == 0x066B) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  static double parse(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    return double.tryParse(normalize(raw)) ?? 0;
  }

  /// 1250000 تصبح "1,250,000"
  static String format(num value) => _display.format(value);

  static String formatInteger(int value) => _integer.format(value);

  static String withCurrency(num value) =>
      'amount_sar'.trParams({'amount': format(value)});

  /// صيغة الإرسال للخادم: بدون فواصل، وبدون أصفار عشرية زائدة.
  static String plain(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }

  /// يعرض نص السعر الخام القادم من الرخصة بشكل مقروء؛ وإن لم يكن رقمًا
  /// يُعاد كما هو.
  static String pretty(String raw) {
    final value = parse(raw);
    if (value <= 0) return raw.trim();
    return withCurrency(value);
  }
}

/// يضيف فواصل الآلاف أثناء الكتابة، ويسمح بخانتين عشريتين.
class EstateAmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    final normalized = EstateAmount.normalize(newValue.text);
    if (normalized.isEmpty) return const TextEditingValue();

    final dot = normalized.indexOf('.');
    var integerPart = dot == -1 ? normalized : normalized.substring(0, dot);
    final String? fraction =
    dot == -1 ? null : normalized.substring(dot + 1).replaceAll('.', '');

    if (integerPart.length > 12) integerPart = integerPart.substring(0, 12);

    var text = integerPart.isEmpty
        ? '0'
        : EstateAmount.formatInteger(int.parse(integerPart));
    if (fraction != null) {
      text += '.${fraction.length > 2 ? fraction.substring(0, 2) : fraction}';
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ---------------------------------------------------------------------------
// رأس الخطوات
// ---------------------------------------------------------------------------

class EstateStepHeader extends StatelessWidget {
  const EstateStepHeader({
    super.key,
    required this.currentStep,
    required this.titles,
  });

  /// يبدأ من 1
  final int currentStep;
  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final index = (currentStep - 1).clamp(0, titles.length - 1).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'form_step_of'.trParams({'current': '${index + 1}', 'total': '${titles.length}'}),
            style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
          ),
          const SizedBox(height: 2),
          Text(
            titles[index],
            style: robotoBold.copyWith(fontSize: 18, color: p.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < titles.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= index ? p.brand : p.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// بطاقة القسم
// ---------------------------------------------------------------------------

class EstateSectionCard extends StatelessWidget {
  const EstateSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: p.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: robotoBold.copyWith(fontSize: 15, color: p.ink),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: robotoRegular.copyWith(
                            fontSize: 12,
                            color: p.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// شارة توضّح أن بيانات القسم مأخوذة من رخصة الإعلان ولا تُعدَّل هنا.
class EstateLicenseBadge extends StatelessWidget {
  const EstateLicenseBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: p.successSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 13, color: p.success),
          const SizedBox(width: 4),
          Text(
            'form_from_license'.tr,
            style: robotoMedium.copyWith(fontSize: 11, color: p.success),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عرض التفاصيل (بديل الحقول المعطّلة)
// ---------------------------------------------------------------------------

class EstateInfoTile extends StatelessWidget {
  const EstateInfoTile({
    super.key,
    required this.label,
    required this.value,
    this.large = false,
  });

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final text = value.trim();
    final hasValue = text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
        ),
        const SizedBox(height: 4),
        Text(
          hasValue ? text : '—',
          style: (large ? robotoBold : robotoMedium).copyWith(
            fontSize: large ? 20 : 14.5,
            height: 1.35,
            color: hasValue ? p.ink : p.muted,
          ),
        ),
      ],
    );
  }
}

/// يرتّب عناصر التفاصيل في أعمدة متساوية يفصل بين صفوفها خط رفيع.
class EstateInfoGrid extends StatelessWidget {
  const EstateInfoGrid({super.key, required this.tiles, this.columns = 2});

  final List<Widget> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final rows = <Widget>[];

    for (int start = 0; start < tiles.length; start += columns) {
      if (start > 0) {
        rows.add(Divider(height: 24, thickness: 1, color: p.line));
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int col = 0; col < columns; col++) ...[
              if (col > 0) const SizedBox(width: 12),
              Expanded(
                child: start + col < tiles.length
                    ? tiles[start + col]
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

/// صف لأحد حدود العقار: أيقونة الاتجاه ثم الوصف.
class EstateBoundaryRow extends StatelessWidget {
  const EstateBoundaryRow({
    super.key,
    required this.direction,
    required this.icon,
    required this.value,
  });

  final String direction;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final text = value.trim();
    final hasValue = text.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: p.field, shape: BoxShape.circle),
          child: Icon(icon, size: 17, color: p.brand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                direction,
                style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
              ),
              const SizedBox(height: 2),
              Text(
                hasValue ? text : '—',
                style: robotoMedium.copyWith(
                  fontSize: 14.5,
                  height: 1.35,
                  color: hasValue ? p.ink : p.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// حقل الإدخال
// ---------------------------------------------------------------------------

class EstateInputField extends StatelessWidget {
  const EstateInputField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.focusNode,
    this.nextFocus,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.isRequired = false,
    this.suffix,
    this.suffixText,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? errorText;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final TextInputType keyboardType;
  final int maxLines;
  final bool isRequired;
  final Widget? suffix;
  final String? suffixText;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: robotoMedium.copyWith(fontSize: 13, color: p.ink),
            children: [
              if (isRequired)
                TextSpan(text: ' *', style: TextStyle(color: p.sale)),
            ],
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
          maxLines: maxLines,
          minLines: maxLines > 1 ? maxLines : null,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          textInputAction: maxLines > 1
              ? TextInputAction.newline
              : (nextFocus != null
              ? TextInputAction.next
              : TextInputAction.done),
          onSubmitted: (_) {
            if (nextFocus != null) {
              FocusScope.of(context).requestFocus(nextFocus);
            }
          },
          cursorColor: p.accent,
          style: robotoRegular.copyWith(
            fontSize: 15,
            height: 1.4,
            color: p.ink,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: robotoRegular.copyWith(fontSize: 14, color: p.muted),
            helperText: helper,
            helperMaxLines: 2,
            helperStyle: robotoRegular.copyWith(fontSize: 12, color: p.muted),
            errorText: errorText,
            errorMaxLines: 2,
            isDense: true,
            filled: true,
            fillColor: p.field,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            suffixIcon: suffix,
            suffixText: suffixText,
            suffixStyle: robotoMedium.copyWith(fontSize: 13, color: p.muted),
            border: border(p.line),
            enabledBorder: border(p.line),
            focusedBorder: border(p.accent, 1.5),
            errorBorder: border(p.sale),
            focusedErrorBorder: border(p.sale, 1.5),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// اختيار من خيارين أو أكثر
// ---------------------------------------------------------------------------

class EstateSegmented<T> extends StatelessWidget {
  const EstateSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  /// القيمة ثم النص الظاهر، بترتيب العرض.
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.field,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          for (final option in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: option.key == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(option.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: option.key == value
                          ? p.brand
                          : p.brand.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      option.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: robotoMedium.copyWith(
                        fontSize: 13.5,
                        color: option.key == value ? p.onBrand : p.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عدّاد (غرف، حمامات ...)
// ---------------------------------------------------------------------------

class EstateCounterTile extends StatelessWidget {
  const EstateCounterTile({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 8,
  });

  final String label;
  final IconData icon;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: p.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: robotoMedium.copyWith(fontSize: 14, color: p.ink),
          ),
        ),
        EstateRoundButton(
          icon: Icons.remove_rounded,
          semanticLabel: 'form_decrease'.trParams({'label': label}),
          onTap: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 38,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: robotoBold.copyWith(fontSize: 17, color: p.ink),
          ),
        ),
        EstateRoundButton(
          icon: Icons.add_rounded,
          semanticLabel: 'form_increase'.trParams({'label': label}),
          onTap: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class EstateRoundButton extends StatelessWidget {
  const EstateRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        color: enabled ? p.brandSoft : p.field,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled ? p.brand : p.muted.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريحة اختيار
// ---------------------------------------------------------------------------

class EstateSelectChip extends StatelessWidget {
  const EstateSelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.brand : p.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.brand : p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 6),
                ] else if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: p.onBrand),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: robotoMedium.copyWith(
                      fontSize: 13,
                      color: selected ? p.onBrand : p.ink,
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
}

// ---------------------------------------------------------------------------
// تنبيه داخل الصفحة
// ---------------------------------------------------------------------------

enum EstateNoticeTone { info, warning }

class EstateNotice extends StatelessWidget {
  const EstateNotice({
    super.key,
    required this.text,
    this.tone = EstateNoticeTone.info,
  });

  final String text;
  final EstateNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = EstatePalette.of(context);
    final isWarning = tone == EstateNoticeTone.warning;
    final foreground = isWarning ? p.warn : p.muted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isWarning ? p.warnSoft : p.field,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isWarning
                  ? Icons.warning_amber_rounded
                  : Icons.info_outline_rounded,
              size: 16,
              color: foreground,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: robotoRegular.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: isWarning ? p.warn : p.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// تخفيض السعر
// ===========================================================================

/// حالة التخفيض. تُحفظ في الشاشة الأم حتى لا تضيع عند التنقل بين الخطوات.
class PriceDiscount extends ChangeNotifier {
  static const double maxPercent = 90;
  static const double highPercent = 50;
  static const List<int> quickPercents = [5, 10, 15, 20, 25, 30];

  bool _enabled = false;
  double _percent = 0;

  /// السعر الذي كتبه المستخدم حرفيًا (إن وُجد) حتى لا يتغيّر بسبب التقريب.
  double? _exactFinal;

  bool get enabled => _enabled;

  /// النسبة الفعلية؛ صفر ما دام التخفيض غير مفعّل.
  double get percent => _enabled ? _percent : 0;

  bool get isActive => _enabled && _percent > 0;

  bool get isHigh => isActive && _percent >= highPercent;

  /// "10" أو "12.5" بدون أصفار زائدة.
  String get percentLabel {
    final value = percent;
    final rounded = (value * 10).roundToDouble() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
  }

  void setPercent(double value) {
    _percent = value.clamp(0, maxPercent).toDouble();
    _exactFinal = null;
    notifyListeners();
  }

  /// يضبط التخفيض انطلاقًا من السعر النهائي المطلوب.
  /// يعيد false إن لم يكن السعر صالحًا (ليس أقل من الأصلي، أو التخفيض
  /// يتجاوز الحد الأقصى) ولا يغيّر شيئًا في هذه الحالة.
  bool setFinalPrice(double finalPrice, double basePrice) {
    if (basePrice <= 0 || finalPrice <= 0 || finalPrice >= basePrice) {
      return false;
    }
    final percent = (1 - finalPrice / basePrice) * 100;
    if (percent > maxPercent) return false;

    _percent = percent;
    _exactFinal = finalPrice;
    notifyListeners();
    return true;
  }

  double priceAfter(double basePrice) {
    if (!isActive || basePrice <= 0) return basePrice;
    return _exactFinal ?? _round2(basePrice * (1 - _percent / 100));
  }

  /// يطبّق نفس نسبة التخفيض على مبلغ آخر (مثل إجمالي سعر الأرض).
  double scale(double amount, double basePrice) {
    if (!isActive || basePrice <= 0) return amount;
    return _round2(amount * priceAfter(basePrice) / basePrice);
  }

  double saving(double basePrice) => basePrice - priceAfter(basePrice);

  static double _round2(double value) => (value * 100).roundToDouble() / 100;
}

class PriceDiscountCard extends StatefulWidget {
  const PriceDiscountCard({
    super.key,
    required this.discount,
    required this.basePrice,
    required this.priceLabel,
    this.totalPrice,
    this.totalLabel,
  });

  final PriceDiscount discount;

  /// السعر الأصلي (أو سعر المتر في الأراضي).
  final double basePrice;

  /// "السعر" أو "سعر المتر".
  final String priceLabel;

  /// إجمالي سعر الأرض، يُعرض مع التخفيض نفسه إن وُجد.
  final double? totalPrice;
  final String? totalLabel;

  @override
  State<PriceDiscountCard> createState() => _PriceDiscountCardState();
}

class _PriceDiscountCardState extends State<PriceDiscountCard> {
  final TextEditingController _finalController = TextEditingController();
  final FocusNode _finalFocus = FocusNode();
  String? _finalError;

  @override
  void initState() {
    super.initState();
    widget.discount.addListener(_onDiscountChanged);
    _finalFocus.addListener(_onFocusChanged);
    _syncField();
  }

  @override
  void didUpdateWidget(covariant PriceDiscountCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.discount != widget.discount) {
      oldWidget.discount.removeListener(_onDiscountChanged);
      widget.discount.addListener(_onDiscountChanged);
    }
    if (oldWidget.basePrice != widget.basePrice) {
      // تغيير نص الحقل أثناء البناء غير مسموح، لذا يؤجَّل لما بعد الإطار.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_finalFocus.hasFocus) _syncField();
      });
    }
  }

  @override
  void dispose() {
    widget.discount.removeListener(_onDiscountChanged);
    _finalFocus.removeListener(_onFocusChanged);
    _finalFocus.dispose();
    _finalController.dispose();
    super.dispose();
  }

  /// يجعل حقل "السعر بعد التخفيض" مطابقًا للحالة الحالية.
  void _syncField() {
    final discount = widget.discount;
    final text = discount.isActive
        ? EstateAmount.format(discount.priceAfter(widget.basePrice))
        : '';
    if (_finalController.text != text) _finalController.text = text;
  }

  void _onDiscountChanged() {
    if (!mounted || _finalFocus.hasFocus) return;
    _syncField();
    if (_finalError != null) setState(() => _finalError = null);
  }

  void _onFocusChanged() {
    if (_finalFocus.hasFocus || !mounted) return;

    // عند مغادرة الحقل: إن كان المكتوب غير صالح نوضّح السبب ونعيد الحقل
    // إلى السعر المعتمد حاليًا.
    final typed = EstateAmount.parse(_finalController.text);
    final base = widget.basePrice;
    String? error;
    if (typed > 0 && base > 0) {
      if (typed >= base) {
        error = 'discount_error_below'.trParams({'amount': EstateAmount.withCurrency(base)});
      } else if ((1 - typed / base) * 100 > PriceDiscount.maxPercent) {
        error = 'discount_error_max'.trParams({'percent': PriceDiscount.maxPercent.toStringAsFixed(0)});
      }
    }
    _syncField();
    setState(() => _finalError = error);
  }

  void _onFinalTyped(String text) {
    if (_finalError != null) setState(() => _finalError = null);

    final typed = EstateAmount.parse(text);
    if (typed <= 0) {
      widget.discount.setPercent(0);
      return;
    }
    // القيم غير الصالحة أثناء الكتابة (كأول خانة من الرقم) تُتجاهل بصمت،
    // ويُعرض الخطأ فقط عند مغادرة الحقل.
    widget.discount.setFinalPrice(typed, widget.basePrice);
  }

  void _applyPercent(double value) {
    // إن كان المستخدم يكتب في الحقل ثم انتقل للشريط/الشرائح، نمسح ما كتبه
    // حتى لا يُعرض خطأ عن قيمة تخلّى عنها؛ الحقل يُملأ من جديد بعد المغادرة.
    if (_finalFocus.hasFocus) {
      _finalController.clear();
      _finalFocus.unfocus();
    }
    widget.discount.setPercent(value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.discount,
      builder: (context, _) => _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final p = EstatePalette.of(context);
    final discount = widget.discount;
    final hasPrice = widget.basePrice > 0;
    final open = discount.enabled && hasPrice;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: discount.isActive ? p.sale : p.line,
            width: discount.isActive ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: hasPrice
                  ? () => discount.setEnabled(!discount.enabled)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.saleSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.sell_outlined, size: 19, color: p.sale),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'discount_title'.tr,
                            style: robotoBold.copyWith(
                              fontSize: 15,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            discount.isActive
                                ? 'discount_active'.trParams({'percent': discount.percentLabel})
                                : 'discount_optional_hint'.tr,
                            style: robotoRegular.copyWith(
                              fontSize: 12,
                              color: discount.isActive ? p.sale : p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: open,
                      activeTrackColor: p.sale,
                      onChanged: hasPrice ? discount.setEnabled : null,
                    ),
                  ],
                ),
              ),
            ),
            if (!hasPrice)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: EstateNotice(
                  text: 'discount_no_price'.tr,
                ),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _buildBody(context, p),
              )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, EstatePalette p) {
    final discount = widget.discount;
    final percent = discount.percent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPreview(p),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'discount_percent_label'.tr,
                style: robotoMedium.copyWith(fontSize: 13, color: p.ink),
              ),
            ),
            Text(
              '${discount.percentLabel}%',
              style: robotoBold.copyWith(
                fontSize: 16,
                color: discount.isActive ? p.sale : p.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final quick in PriceDiscount.quickPercents)
              EstateSelectChip(
                label: '$quick%',
                selected: percent == quick,
                onTap: () => _applyPercent(quick.toDouble()),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            EstateRoundButton(
              icon: Icons.remove_rounded,
              semanticLabel: 'discount_decrease'.tr,
              onTap: percent > 0
                  ? () => _applyPercent((percent - 1).ceilToDouble())
                  : null,
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: p.sale,
                  inactiveTrackColor: p.line,
                  thumbColor: p.sale,
                  overlayColor: p.sale.withValues(alpha: 0.12),
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                ),
                child: Slider(
                  value: percent.clamp(0, PriceDiscount.maxPercent).toDouble(),
                  min: 0,
                  max: PriceDiscount.maxPercent,
                  divisions: PriceDiscount.maxPercent.toInt(),
                  semanticFormatterCallback: (value) =>
                      'discount_percent_semantic'.trParams({'value': '${value.round()}'}),
                  onChanged: (value) => _applyPercent(value.roundToDouble()),
                ),
              ),
            ),
            EstateRoundButton(
              icon: Icons.add_rounded,
              semanticLabel: 'discount_increase'.tr,
              onTap: percent < PriceDiscount.maxPercent
                  ? () => _applyPercent((percent + 1).floorToDouble())
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        EstateInputField(
          label: 'discount_type_price'.trParams({'label': widget.priceLabel}),
          hint: EstateAmount.format(widget.basePrice),
          helper: 'discount_type_price_helper'.tr,
          errorText: _finalError,
          controller: _finalController,
          focusNode: _finalFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [EstateAmountFormatter()],
          suffixText: 'currency_sar_short'.tr,
          onChanged: _onFinalTyped,
        ),
        if (discount.isHigh) ...[
          const SizedBox(height: 12),
          EstateNotice(
            tone: EstateNoticeTone.warning,
            text: 'discount_high_warning'.trParams({'percent': discount.percentLabel}),
          ),
        ],
        const SizedBox(height: 12),
        EstateNotice(
          text: 'discount_original_kept'.tr,
        ),
      ],
    );
  }

  /// معاينة مباشرة: السعر القديم مشطوبًا، السعر الجديد، ومقدار التوفير.
  Widget _buildPreview(EstatePalette p) {
    final discount = widget.discount;
    final base = widget.basePrice;
    final active = discount.isActive;
    final total = widget.totalPrice ?? 0;

    final struck = robotoRegular.copyWith(
      fontSize: 13,
      color: p.muted,
      decoration: TextDecoration.lineThrough,
      decorationColor: p.muted,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: active ? p.saleSoft : p.field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  active
                      ? 'offer_after_discount'.trParams({'label': widget.priceLabel})
                      : widget.priceLabel,
                  style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
                ),
              ),
              if (active)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.sale,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'offer_discount_badge'.trParams({'percent': discount.percentLabel}),
                    style: robotoBold.copyWith(fontSize: 12, color: p.surface),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (active) Text(EstateAmount.withCurrency(base), style: struck),
          Text(
            EstateAmount.withCurrency(discount.priceAfter(base)),
            style: robotoBold.copyWith(fontSize: 24, height: 1.3, color: p.ink),
          ),
          const SizedBox(height: 4),
          Text(
            active
                ? 'offer_buyer_saves'.trParams({'amount': EstateAmount.withCurrency(discount.saving(base))})
                : 'discount_pick_hint'.tr,
            style: active
                ? robotoMedium.copyWith(fontSize: 12.5, color: p.success)
                : robotoRegular.copyWith(fontSize: 12.5, color: p.muted),
          ),
          if (total > 0) ...[
            Divider(height: 24, thickness: 1, color: p.line),
            Text(
              widget.totalLabel ?? 'discount_total'.tr,
              style: robotoRegular.copyWith(fontSize: 12, color: p.muted),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  EstateAmount.withCurrency(discount.scale(total, base)),
                  style: robotoBold.copyWith(fontSize: 15, color: p.ink),
                ),
                if (active) Text(EstateAmount.withCurrency(total), style: struck),
              ],
            ),
          ],
        ],
      ),
    );
  }
}