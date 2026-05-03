import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive.dart';

class KkSheet extends StatelessWidget {
  final String title;
  final String saveLabel;
  final VoidCallback onSave;
  final Widget child;

  const KkSheet({
    super.key,
    required this.title,
    required this.saveLabel,
    required this.onSave,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hPad = context.hPad;
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(color: AppColors.n200, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, context.r(12), context.r(8), 0),
              child: Row(
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: context.sp(16), fontWeight: FontWeight.w700, color: AppColors.n900),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.n500),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.n100),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(hPad, context.r(16), hPad, bottomInset == 0 ? 0 : bottomInset),
                child: child,
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(hPad, context.r(10), hPad, context.r(24)),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.n100)),
                color: AppColors.white,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onSave,
                  child: Text(saveLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KkFieldLabel extends StatelessWidget {
  final String label;
  const KkFieldLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: context.sp(11),
          fontWeight: FontWeight.w600,
          color: AppColors.n500,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class KkField extends StatelessWidget {
  final String label;
  final Widget child;
  const KkField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.r(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [KkFieldLabel(label), child],
      ),
    );
  }
}
