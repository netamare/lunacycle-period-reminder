import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../auth/auth_repository.dart';
import '../routing/app_routes.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;
  static const _tabs = <(String, IconData)>[
    ('Dashboard', Icons.home_rounded),
    ('Calendar', Icons.calendar_month_rounded),
    ('Tracking', Icons.favorite_rounded),
    ('Insights', Icons.insights_rounded),
    ('Profile', Icons.person_rounded),
  ];

  Future<void> _signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) context.go(AppRoutes.welcome);
    } on AuthFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'LunaCycle',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    ),
    body: IndexedStack(
      index: _selectedIndex,
      children: const [
        _DashboardBody(),
        _Placeholder(title: 'Calendar', icon: Icons.calendar_month_rounded),
        _Placeholder(title: 'Tracking', icon: Icons.favorite_rounded),
        _Placeholder(title: 'Insights', icon: Icons.insights_rounded),
        _Placeholder(title: 'Profile', icon: Icons.person_rounded),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFEDE7F6),
      destinations: [
        for (final tab in _tabs)
          NavigationDestination(icon: Icon(tab.$2), label: tab.$1),
      ],
    ),
  );
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody();
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          'Your cycle, in rhythm',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: lunaText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'A little space to check in with yourself.',
          style: TextStyle(color: lunaText.withValues(alpha: .65)),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE889A8), Color(0xFFB99AD5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.nightlight_round, color: Colors.white, size: 30),
              SizedBox(height: 16),
              Text(
                'Welcome back',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Your personal cycle dashboard is ready.',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _InfoCard(
          icon: Icons.water_drop_rounded,
          title: 'Cycle overview',
          detail:
              'Log your period to see your cycle day and upcoming predictions.',
        ),
        const SizedBox(height: 12),
        const _InfoCard(
          icon: Icons.edit_note_rounded,
          title: 'Daily check-in',
          detail:
              'Track symptoms, mood and notes to learn what feels typical for you.',
        ),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFFF1EAF5)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEDE7F6),
            foregroundColor: const Color(0xFF80699B),
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: lunaText,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  detail,
                  style: TextStyle(
                    color: lunaText.withValues(alpha: .7),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title, required this.icon});
  final String title;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: const Color(0xFFEDE7F6),
            foregroundColor: const Color(0xFF80699B),
            child: Icon(icon, size: 38),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: lunaText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$title is coming soon. Your LunaCycle tools will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: lunaText.withValues(alpha: .7)),
          ),
        ],
      ),
    ),
  );
}
