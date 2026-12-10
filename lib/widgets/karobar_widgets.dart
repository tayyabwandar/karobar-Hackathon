import 'package:material_ui/material_ui.dart';

import '../theme/karobar_theme.dart';

/// Shared KPI metric card styled with Dark Violet Slate surface & subtle border.
class KarobarMetricTile extends StatelessWidget {
  const KarobarMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.accent = KarobarColors.textPrimary,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: KarobarColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KarobarColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: KarobarColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders text with automatic RTL direction when Urdu/Arabic script is present.
class RtlAwareText extends StatelessWidget {
  const RtlAwareText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final isRtl = KarobarTheme.containsRtl(text);
    return Text(
      text,
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Shows a themed floating snackbar.
void showKarobarSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: RtlAwareText(message)));
}
