import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Large touch target for the dashboard: readable and easy to hit while driving.
class BigTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? badgeColor;

  const BigTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: G5Theme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 44, color: Colors.white),
                  const SizedBox(height: 10),
                  Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (badgeColor != null)
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
