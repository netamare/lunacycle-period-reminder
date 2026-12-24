import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../dashboard/app_preferences.dart';
import '../../routing/app_routes.dart';
import 'luna_avatar.dart';

/// Floating entry point to the Luna AI assistant.
///
/// Place it once in the authenticated layout, as the `Scaffold`'s
/// `floatingActionButton`. The `Scaffold` then keeps it above the bottom
/// navigation bar and inside the safe area on every screen size.
///
/// It hides itself when the keyboard is open, and it is not present on the
/// assistant screen because that screen is a separate route.
class LunaChatbotFab extends ConsumerStatefulWidget {
  const LunaChatbotFab({super.key});

  @override
  ConsumerState<LunaChatbotFab> createState() => _LunaChatbotFabState();
}

class _LunaChatbotFabState extends ConsumerState<LunaChatbotFab> {
  bool _pressed = false;
  bool _navigating = false;

  void _openAssistant() {
    if (_navigating) return;
    _navigating = true;
    HapticFeedback.lightImpact();
    context.push(AppRoutes.support);
    WidgetsBinding.instance.addPostFrameCallback((_) => _navigating = false);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ref.watch(lunaAppearanceProvider).reduceMotion;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardOpen) return const SizedBox.shrink();

    final narrow = MediaQuery.sizeOf(context).width < 360;
    final size = narrow ? 58.0 : 64.0;
    final animation = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return Tooltip(
      message: 'Luna AI Assistant',
      child: Semantics(
        label: 'Open Luna AI Assistant',
        button: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: animation,
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.scale(scale: .9 + .1 * value, child: child),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: _openAssistant,
            child: AnimatedScale(
              scale: _pressed ? .94 : 1,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              child: _FabSurface(size: size),
            ),
          ),
        ),
      ),
    );
  }
}

class _FabSurface extends StatelessWidget {
  const _FabSurface({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            scheme.primary.withValues(alpha: dark ? .85 : .9),
            scheme.secondary.withValues(alpha: dark ? .85 : .95),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? .22 : 1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: dark ? .35 : .28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: LunaAvatar(size: size - 6),
    );
  }
}
