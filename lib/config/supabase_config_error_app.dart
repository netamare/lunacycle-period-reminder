import 'package:flutter/material.dart';

import '../app.dart';

/// Shown at startup when Supabase settings are missing or invalid.
class LunaCycleConfigErrorApp extends StatelessWidget {
  const LunaCycleConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LunaCycle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: lunaBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: lunaPrimary,
          primary: lunaPrimary,
          secondary: lunaSecondary,
        ),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 56,
                    color: lunaPrimary,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Supabase configuration needed',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: lunaText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: lunaText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
