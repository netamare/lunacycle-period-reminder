import 'package:flutter/material.dart';

/// Avatar for the Luna AI assistant.
///
/// The image is a local asset, so the button also works offline. To change the
/// avatar later, replace `assets/images/chatbot/luna_ai_avatar.png` with a
/// square image of the same name; no code change is needed.
class LunaAvatar extends StatelessWidget {
  const LunaAvatar({super.key, this.size = 64});

  static const assetPath = 'assets/images/chatbot/luna_ai_avatar.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipOval(
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        // Keeps the button usable if the asset is ever missing.
        errorBuilder: (context, error, stackTrace) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Icon(
            Icons.auto_awesome_rounded,
            size: size * .42,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
