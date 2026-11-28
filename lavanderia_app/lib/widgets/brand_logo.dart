import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showTitle;
  final String title;
  final String? subtitle;

  const BrandLogo({
    super.key,
    this.size = 42,
    this.showTitle = true,
    this.title = 'Lavanderia',
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final image = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.iceCyan,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppTheme.aquaLight, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.cover,
      ),
    );

    if (!showTitle) return image;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        image,
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
