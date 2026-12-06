import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Floating pill bottom navigation shared by all tabs (mobile layout).
class FloatingBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    _NavEntry(
      Icons.grid_view_outlined,
      Icons.grid_view_rounded,
      'Overview',
      AppColors.deepBlue,
    ),
    _NavEntry(
      Icons.menu_book_outlined,
      Icons.menu_book_rounded,
      'Timeline',
      AppColors.deepBlue,
    ),
    _NavEntry(
      Icons.medication_outlined,
      Icons.medication_rounded,
      'Meds',
      AppColors.deepBlue,
    ),
    _NavEntry(
      Icons.description_outlined,
      Icons.description_rounded,
      'Labs',
      AppColors.deepBlue,
    ),
    _NavEntry(
      Icons.bloodtype_outlined,
      Icons.bloodtype,
      'Blood',
      AppColors.blood,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.navShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < _items.length; i++)
            _NavItem(
              entry: _items[i],
              active: i == currentIndex,
              onTap: () => onTap(i),
            ),
        ],
      ),
    );
  }
}

class _NavEntry {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color activeColor;

  const _NavEntry(this.icon, this.activeIcon, this.label, this.activeColor);
}

class _NavItem extends StatelessWidget {
  final _NavEntry entry;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.entry,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = entry.activeColor == AppColors.blood
        ? AppColors.bloodSoft
        : AppColors.softBlue;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          active ? entry.activeIcon : entry.icon,
          size: 22,
          color: active ? entry.activeColor : AppColors.textSecondary,
        ),
        const SizedBox(height: 3),
        Text(
          entry.label,
          style: AppText.labelSm.copyWith(
            fontSize: 10,
            color: active ? entry.activeColor : AppColors.textSecondary,
          ),
        ),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: content,
      ),
    );
  }
}
