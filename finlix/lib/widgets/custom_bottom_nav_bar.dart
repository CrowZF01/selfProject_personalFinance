import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/haptics.dart';
import 'glass_card.dart';
import 'sticker_icon.dart';

/// Bilah navigasi bawah melayang bergaya kaca: Home, Analitik, [+], Pot, Profil.
/// Ikon memakai ikon stiker shiba (`nav_*` di `StickerArt`); tombol tengah berwarna aprikot
/// dengan tanda plus krem.
///
/// Gerak: ikon tab yang baru dipilih membal; tombol plus mengecil saat ditekan, tanda plusnya
/// berputar 90 derajat, dan sebuah cincin tipis menyebar.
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
                _NavItem(
                  selected: currentIndex == 0,
                  label: AppStrings.t('nav.home'),
                  iconKey: 'nav_home',
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  selected: currentIndex == 1,
                  label: AppStrings.t('nav.analytics'),
                  iconKey: 'nav_analytics',
                  onTap: () => onTap(1),
                ),
                _AddButton(onTap: onAddTap),
                _NavItem(
                  selected: currentIndex == 2,
                  label: AppStrings.t('nav.pots'),
                  iconKey: 'nav_pot',
                  onTap: () => onTap(2),
                ),
                _NavItem(
                  selected: currentIndex == 3,
                  label: AppStrings.t('nav.profile'),
                  iconKey: 'nav_profile',
                  onTap: () => onTap(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.selected,
    required this.label,
    required this.iconKey,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final String iconKey;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  static final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.32), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.32, end: 0.94), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0), weight: 35),
  ]);

  @override
  void didUpdateWidget(covariant _NavItem old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected = widget.selected;
    final Color activeColor =
        AppColors.isDark ? AppColors.accent : AppColors.accentText;
    final Color inactiveColor = AppColors.textMuted;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: widget.label,
        excludeSemantics: true,
        child: InkWell(
          onTap: () {
            Haptics.tap();
            widget.onTap();
          },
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
                  child: AnimatedBuilder(
                    animation: _pop,
                    builder: (context, child) {
                      final t = _pop.value;
                      return Transform.translate(
                        offset: Offset(0, -5 * math.sin(t * math.pi)),
                        child: Transform.scale(
                          scale: _pop.isAnimating ? _scale.transform(t) : 1.0,
                          child: child,
                        ),
                      );
                    },
                    child: StickerIcon(widget.iconKey, size: 28),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.label,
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
}

class _AddButton extends StatefulWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _halo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool _pressed = false;
  bool _opening = false;
  double _turns = 0;

  @override
  void dispose() {
    _halo.dispose();
    super.dispose();
  }

  void _handleTap() {
    // Ketukan ganda tidak boleh membuka dua halaman Catat.
    if (_opening) return;
    _opening = true;
    Haptics.tap();
    setState(() => _turns += 0.25);
    _halo.forward(from: 0);
    // Beri waktu plus berputar sebentar sebelum halaman Catat naik.
    Future.delayed(const Duration(milliseconds: 160), () {
      _opening = false;
      if (mounted) widget.onTap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.isDark
        ? const [Color(0xFFE8A062), Color(0xFFC98445)]
        : const [Color(0xFFFFDDB5), Color(0xFFF9B97A)];
    return Semantics(
      button: true,
      label: AppStrings.t('add.title'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: SizedBox(
          width: 54,
          height: 54,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _halo,
                builder: (context, _) {
                  if (!_halo.isAnimating) return const SizedBox.shrink();
                  final t = Curves.easeOut.transform(_halo.value);
                  return IgnorePointer(
                    child: Container(
                      width: 54 * (1 + 0.9 * t),
                      height: 54 * (1 + 0.9 * t),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFF9B97A)
                              .withValues(alpha: 0.65 * (1 - t)),
                          width: 3,
                        ),
                      ),
                    ),
                  );
                },
              ),
              AnimatedScale(
                scale: _pressed ? 0.88 : 1.0,
                duration: const Duration(milliseconds: 110),
                curve: Curves.easeOut,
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
                      color: Colors.white
                          .withValues(alpha: AppColors.isDark ? 0.25 : 0.9),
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
                  child: Center(
                    child: AnimatedRotation(
                      turns: _turns,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: const StickerIcon('nav_add', size: 32),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
