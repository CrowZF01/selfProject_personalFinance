import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import 'glass_card.dart';
import 'sticker_icon.dart';

/// Bilah navigasi bawah melayang bergaya kaca: Home, Analitik, [+], Pot, Profil.
/// Ikon memakai ikon stiker shiba (`nav_*` di `StickerArt`); tombol tengah berwarna aprikot
/// dengan tanda plus krem.
class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAddTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        child: SizedBox(
          height: 68,
          child: GlassCard(
            padding: EdgeInsets.zero,
            radius: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(
                  index: 0,
                  label: AppStrings.t('nav.home'),
                  iconKey: 'nav_home',
                ),
                _buildNavItem(
                  index: 1,
                  label: AppStrings.t('nav.analytics'),
                  iconKey: 'nav_analytics',
                ),
                _buildAddButton(),
                _buildNavItem(
                  index: 2,
                  label: AppStrings.t('nav.pots'),
                  iconKey: 'nav_pot',
                ),
                _buildNavItem(
                  index: 3,
                  label: AppStrings.t('nav.profile'),
                  iconKey: 'nav_profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required String iconKey,
  }) {
    final bool isSelected = currentIndex == index;
    final Color activeColor =
        AppColors.isDark ? AppColors.accent : AppColors.accentText;
    final Color inactiveColor = AppColors.textMuted;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onTap(index),
          borderRadius: BorderRadius.circular(30),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isSelected ? 1.0 : 0.55,
                  child: StickerIcon(iconKey, size: 28),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? activeColor : inactiveColor,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    final colors = AppColors.isDark
        ? const [Color(0xFFE8A062), Color(0xFFC98445)]
        : const [Color(0xFFFFDDB5), Color(0xFFF9B97A)];
    return Semantics(
      button: true,
      label: AppStrings.t('add.title'),
      excludeSemantics: true,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: AppColors.isDark ? 0.25 : 0.9),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE6AA6E).withValues(alpha: 0.5),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onAddTap,
            customBorder: const CircleBorder(),
            child: const Center(child: StickerIcon('nav_add', size: 32)),
          ),
        ),
      ),
    );
  }
}
