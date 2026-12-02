import 'package:flutter/material.dart';

class CustomizableTileWidget extends StatelessWidget {
  final String moduleKey;
  final String title;
  final IconData defaultIcon;
  final String currentStyleCode;
  final String? customIconUrl;
  final VoidCallback onTap;

  const CustomizableTileWidget({
    Key? key,
    required this.moduleKey,
    required this.title,
    required this.defaultIcon,
    required this.currentStyleCode,
    this.customIconUrl,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Color backgroundColor = theme.cardColor;
    BorderRadius borderRadius = BorderRadius.circular(16);
    List<BoxShadow> shadows = [
      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4)),
    ];
    if (currentStyleCode == 'modern_flat') {
      backgroundColor = theme.colorScheme.surfaceContainerHighest;
      shadows = [];
    } else if (currentStyleCode == 'gradient_border') {
      borderRadius = BorderRadius.circular(24);
    }
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          boxShadow: shadows,
          border: currentStyleCode == 'gradient_border' ? Border.all(color: theme.colorScheme.primary, width: 1.5) : null,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          customIconUrl != null && customIconUrl!.isNotEmpty
              ? Image.network(customIconUrl!, width: 36, height: 36,
                  errorBuilder: (context, error, stackTrace) => Icon(defaultIcon, size: 36, color: theme.colorScheme.primary))
              : Icon(defaultIcon, size: 36, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
