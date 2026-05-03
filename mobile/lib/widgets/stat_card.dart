import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive.dart';

enum StatVariant { green, amber, red, plain }

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final StatVariant variant;
  final IconData icon;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.sub,
    this.variant = StatVariant.plain,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isGreen = variant == StatVariant.green;
    final isAmber = variant == StatVariant.amber;
    final isRed = variant == StatVariant.red;

    final bg = isGreen
        ? AppColors.primary
        : isAmber
            ? AppColors.amberBg
            : isRed
                ? AppColors.redBg
                : AppColors.white;

    final border = isGreen
        ? Colors.transparent
        : isAmber
            ? AppColors.amberBorder
            : isRed
                ? AppColors.redBorder
                : AppColors.n200;

    final labelColor = isGreen ? Colors.white.withOpacity(0.78) : AppColors.n400;
    final valueColor = isGreen
        ? Colors.white
        : isAmber
            ? AppColors.amber
            : isRed
                ? AppColors.red
                : AppColors.n900;
    final subColor = isGreen ? Colors.white.withOpacity(0.68) : AppColors.n500;
    final iconBg = isGreen
        ? Colors.white.withOpacity(0.2)
        : isAmber
            ? AppColors.amberBorder.withOpacity(0.5)
            : isRed
                ? AppColors.redBorder.withOpacity(0.5)
                : AppColors.n100;

    final iconSize = context.r(28);

    return Container(
      padding: EdgeInsets.fromLTRB(context.r(12), context.r(12), context.r(12), context.r(10)),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(14),
        boxShadow: isGreen
            ? null
            : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 5, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: iconSize, height: iconSize,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(9)),
                child: Icon(icon, size: context.r(14), color: valueColor),
              ),
              SizedBox(width: context.r(8)),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: context.sp(11), color: labelColor, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          SizedBox(height: context.r(7)),
          // FittedBox prevents large numbers from overflowing on narrow screens
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: context.sp(22),
                fontWeight: FontWeight.w800,
                color: valueColor,
                letterSpacing: -0.5,
                height: 1,
              ),
            ),
          ),
          SizedBox(height: context.r(4)),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: context.sp(10), color: subColor, height: 1.3),
          ),
        ],
      ),
    );
  }
}
