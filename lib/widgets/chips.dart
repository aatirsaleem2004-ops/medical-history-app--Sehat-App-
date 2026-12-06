import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Semantic chip tones mapped onto the Clinical Blue + White palette.
/// Red ([ChipTone.blood]) is reserved for blood-related identity and
/// genuine alerts — never as a global accent.
enum ChipTone { success, warning, blood, info, sage, neutral }

extension ChipToneColors on ChipTone {
  Color get bg {
    switch (this) {
      case ChipTone.success:
        return AppColors.successBg;
      case ChipTone.warning:
        return AppColors.warningBg;
      case ChipTone.blood:
        return AppColors.bloodSoft;
      case ChipTone.info:
        return AppColors.infoBg;
      case ChipTone.sage:
        return AppColors.softBlue;
      case ChipTone.neutral:
        return AppColors.neutralBg;
    }
  }

  Color get fg {
    switch (this) {
      case ChipTone.success:
        return AppColors.success;
      case ChipTone.warning:
        return AppColors.warning;
      case ChipTone.blood:
        return AppColors.blood;
      case ChipTone.info:
        return AppColors.info;
      case ChipTone.sage:
        return AppColors.deepBlue;
      case ChipTone.neutral:
        return AppColors.textSecondary;
    }
  }
}

/// Pill-shaped status badge, e.g. "Resting", "Reviewed", "Taken".
class StatusChip extends StatelessWidget {
  final String label;
  final ChipTone tone;
  final double? fontSize;

  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppText.labelSm.copyWith(
          color: tone.fg,
          fontSize: fontSize ?? 10,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Small rounded icon tile used on cards (40x40, tinted fill).
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;

  const IconTile({
    super.key,
    required this.icon,
    required this.bg,
    required this.fg,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: fg, size: size * 0.52),
    );
  }
}

/// Circular icon button used in the Quick Actions row.
class QuickActionButton extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String label;
  final VoidCallback onTap;

  const QuickActionButton({
    super.key,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              boxShadow: AppColors.cardShadow,
            ),
            child: Icon(icon, color: fg, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label, style: AppText.labelMd),
        ],
      ),
    );
  }
}
