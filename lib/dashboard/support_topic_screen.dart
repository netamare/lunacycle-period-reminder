import 'package:flutter/material.dart';

import '../core/widgets/luna_chatbot_fab.dart';

const _muted = Color(0xFF8C7C90);

/// Empty placeholder page for a single support topic.
class SupportTopicScreen extends StatelessWidget {
  const SupportTopicScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'This page is coming soon.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dark ? Colors.white70 : _muted,
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}
