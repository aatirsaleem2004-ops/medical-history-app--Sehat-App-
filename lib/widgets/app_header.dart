import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'chips.dart';

/// Top app bar shared by all tabs: logo, title, live connection status,
/// and a tappable avatar that opens Profile & Settings.
class AppHeader extends StatelessWidget {
  final String subtitle;
  final bool connected;
  final String avatarLabel;
  final VoidCallback onProfileTap;

  const AppHeader({
    super.key,
    required this.subtitle,
    required this.connected,
    required this.avatarLabel,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.medical_services_outlined,
                color: AppColors.deepBlue,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      'My Medical History',
                      style: AppText.titleSm.copyWith(fontSize: 17),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  StatusChip(
                    label: connected ? 'SYNCED' : 'NOT CONNECTED',
                    tone: connected ? ChipTone.sage : ChipTone.warning,
                    fontSize: 9,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onProfileTap,
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.deepBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  avatarLabel,
                  style: AppText.titleSm.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 48, top: 2),
          child: Text(
            subtitle,
            style: AppText.bodySm,
          ),
        ),
      ],
    );
  }
}

/// Section title row with an optional trailing action link.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppText.titleMd.copyWith(fontSize: 19)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: AppText.labelLg.copyWith(
                color: AppColors.deepBlue,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}

/// Real search field with an optional filter action.
class SearchField extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onFilterPressed;
  final String? filterLabel;

  const SearchField({
    super.key,
    required this.hint,
    required this.controller,
    required this.onChanged,
    this.onFilterPressed,
    this.filterLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 50,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: hint,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          color: AppColors.textSecondary,
                          onPressed: () {
                            controller.clear();
                            onChanged('');
                          },
                        ),
                ),
              ),
            ),
          ),
        ),
        if (onFilterPressed != null) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 50,
            height: 50,
            child: OutlinedButton(
              onPressed: onFilterPressed,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Icon(Icons.tune,
                  color: AppColors.textPrimary, size: 20),
            ),
          ),
        ],
      ],
    );
  }
}
