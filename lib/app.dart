import 'package:flutter/material.dart';

const _rose = Color(0xFFE889A8);
const _lavender = Color(0xFFEDE7F6);
const _ink = Color(0xFF392E46);

class LunaCycleApp extends StatelessWidget {
  const LunaCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LunaCycle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFF9FC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: _rose,
          primary: _rose,
          secondary: const Color(0xFF9A83B8),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFF9FC),
          foregroundColor: _ink,
          elevation: 0,
        ),
      ),
      home: const LunaCycleHome(),
    );
  }
}

class LunaCycleHome extends StatefulWidget {
  const LunaCycleHome({super.key});

  @override
  State<LunaCycleHome> createState() => _LunaCycleHomeState();
}

class _LunaCycleHomeState extends State<LunaCycleHome> {
  int _selectedIndex = 0;

  static const _tabs = <_TabInfo>[
    _TabInfo('Dashboard', Icons.home_rounded),
    _TabInfo('Calendar', Icons.calendar_month_rounded),
    _TabInfo('Tracking', Icons.favorite_rounded),
    _TabInfo('Insights', Icons.insights_rounded),
    _TabInfo('Profile', Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LunaCycle', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: false,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _DashboardScreen(),
          _PlaceholderScreen(title: 'Calendar', icon: Icons.calendar_month_rounded),
          _PlaceholderScreen(title: 'Tracking', icon: Icons.favorite_rounded),
          _PlaceholderScreen(title: 'Insights', icon: Icons.insights_rounded),
          _PlaceholderScreen(title: 'Profile', icon: Icons.person_rounded),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: _lavender,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}

class _TabInfo {
  const _TabInfo(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _DashboardScreen extends StatelessWidget {
  const _DashboardScreen();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text('Your cycle, in rhythm', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: _ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('A little space to check in with yourself.', style: TextStyle(color: _ink.withValues(alpha: 0.65))),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_rose, Color(0xFFB99AD5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.nightlight_round, color: Colors.white, size: 30),
              SizedBox(height: 16),
              Text('Welcome back', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('Your personal cycle dashboard is ready.', style: TextStyle(color: Colors.white)),
            ]),
          ),
          const SizedBox(height: 18),
          const _InfoCard(icon: Icons.water_drop_rounded, title: 'Cycle overview', detail: 'Log your period to see your cycle day and upcoming predictions.'),
          const SizedBox(height: 12),
          const _InfoCard(icon: Icons.edit_note_rounded, title: 'Daily check-in', detail: 'Track symptoms, mood and notes to learn what feels typical for you.'),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFF1EAF5))),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(backgroundColor: _lavender, foregroundColor: const Color(0xFF80699B), child: Icon(icon)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 5),
            Text(detail, style: TextStyle(color: _ink.withValues(alpha: 0.7), height: 1.35)),
          ])),
        ]),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 38, backgroundColor: _lavender, foregroundColor: const Color(0xFF80699B), child: Icon(icon, size: 38)),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: _ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('$title is coming soon. Your LunaCycle tools will appear here.', textAlign: TextAlign.center, style: TextStyle(color: _ink.withValues(alpha: 0.7))),
        ]),
      ),
    );
  }
}
