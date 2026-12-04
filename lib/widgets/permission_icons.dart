import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class PermissionBadgeIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const PermissionBadgeIcon({
    super.key,
    required this.icon,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF3E9E),
            Color(0xFFC70094),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPink.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          icon,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );
  }
}
