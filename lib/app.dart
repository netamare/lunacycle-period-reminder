import 'package:flutter/material.dart';

class LunaCycleApp extends StatelessWidget {
  const LunaCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PunaCycle2',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const _HomePage(),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LunaCycle')),
      body: const Center(child: Text('Welcome to LunaCycle')),
    );
  }
}
