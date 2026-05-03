import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive.dart';

class AlertBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final String? tag;
  final Color bgColor;
  final Color borderColor;
  final Color iconBgColor;
  final Color textColor;
  final VoidCallback? onTap;

  const AlertBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    this.tag,
    this.bgColor = AppColors.redBg,
    this.borderColor = AppColors.redBorder,
    this.iconBgColor = const Color(0x1CD94040),
    this.textColor = const Color(0xFF991B1B),
    this.onTap,
  });

  factory AlertBanner.warning({
    required IconData icon,
    required String title,
    required String sub,
    String? tag,
    VoidCallback? onTap,
  }) =>
      AlertBanner(
        icon: icon,
        title: title,
        sub: sub,
        tag: tag,
        bgColor: const Color(0xFFFEFCE8),
        borderColor: AppColors.amberBorder,
        iconBgColor: const Color(0x80F6C990),
        textColor: const Color(0xFF92400E),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final iconBoxSize = context.r(30);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: context.r(7)),
        padding: EdgeInsets.all(context.r(12)),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: iconBoxSize, height: iconBoxSize,
              decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: context.r(15), color: textColor),
            ),
            SizedBox(width: context.r(10)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: textColor),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: context.sp(10), color: textColor.withOpacity(0.8)),
                  ),
                  if (tag != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      tag!,
                      style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w600, color: textColor),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
