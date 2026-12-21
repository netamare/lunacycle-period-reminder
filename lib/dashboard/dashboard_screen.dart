import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app.dart';
import '../auth/auth_repository.dart';
import '../routing/app_routes.dart';
import 'home_repository.dart';

const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);
const _line = Color(0xFFF0E7F0);
const _moods = [
  (Icons.sentiment_very_dissatisfied_rounded, 'Low'),
  (Icons.sentiment_dissatisfied_rounded, 'Uneasy'),
  (Icons.sentiment_neutral_rounded, 'Okay'),
  (Icons.sentiment_satisfied_alt_rounded, 'Good'),
  (Icons.sentiment_very_satisfied_rounded, 'Great'),
];
const _symptoms = [
  'Cramps',
  'Headache',
  'Acne',
  'Bloating',
  'Low energy',
  'Sleep changes',
];

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;
  static const _tabs = <(String, IconData)>[
    ('Home', Icons.home_rounded),
    ('Calendar', Icons.calendar_month_rounded),
    ('Tracking', Icons.favorite_rounded),
    ('Insights', Icons.insights_rounded),
    ('Profile', Icons.person_rounded),
  ];
  Future<void> _signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) context.go(AppRoutes.login);
    } on AuthFailure catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFFFAFC),
    appBar: AppBar(
      title: const Text(
        'LunaCycle',
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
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
      children: [
        const _HomeBody(),
        for (final item in _tabs.skip(1))
          _Placeholder(title: item.$1, icon: item.$2),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFF3EAF7),
      destinations: [
        for (final tab in _tabs)
          NavigationDestination(icon: Icon(tab.$2), label: tab.$1),
      ],
    ),
  );
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeDataProvider);
    final auth = ref.watch(authRepositoryProvider).currentUser;
    String name = auth?.email?.split('@').first ?? 'there';
    try {
      final metadata = Supabase.instance.client.auth.currentUser?.userMetadata;
      name = (metadata?['full_name'] ?? metadata?['name'] ?? name)
          .toString()
          .split(' ')
          .first;
    } on Object {
      /* Auth-only fallback for unconfigured Supabase. */
    }
    return data.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: _rose)),
      error: (error, stack) => _HomeError(
        error: error,
        onRetry: () => ref.invalidate(homeDataProvider),
      ),
      data: (value) => _HomeDashboard(data: value, name: name),
    );
  }
}

class _DailyHero extends StatefulWidget {
  const _DailyHero({required this.name});
  final String name;

  @override
  State<_DailyHero> createState() => _DailyHeroState();
}

class _DailyHeroState extends State<_DailyHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat(reverse: true);

  static const _notes = [
    'Small moments of care add up.',
    'You can move through today at your own pace.',
    'Your body deserves kindness in every season.',
    'A gentle pause can be a powerful reset.',
    'You are allowed to make space for yourself.',
  ];

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = DateUtils.dateOnly(
      DateTime.now(),
    ).difference(DateTime(2024)).inDays;
    final note = _notes[day % _notes.length];
    return AnimatedBuilder(
      animation: _twinkle,
      builder: (context, child) => Container(
        height: 190,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE7EF), Color(0xFFF0E8FA), Color(0xFFE8E9FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: .8)),
          boxShadow: [
            BoxShadow(
              color: _rose.withValues(alpha: .10),
              blurRadius: 22,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _HeroArtworkPainter(twinkle: _twinkle.value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 145, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: _rose, size: 15),
                      SizedBox(width: 6),
                      Text(
                        'A LITTLE NOTE · ${DateFormat('EEE, MMM d').format(DateTime.now())}',
                        style: TextStyle(
                          color: _plum,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .75,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A softer pace\nfor your day.',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 20,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Good ${DateTime.now().hour < 12
                        ? 'morning'
                        : DateTime.now().hour < 17
                        ? 'afternoon'
                        : 'evening'}, ${widget.name}.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _plum,
                      fontSize: 10,
                      height: 1.25,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 3,
              top: 0,
              bottom: 0,
              width: 150,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeroArtworkPainter(
                    detail: true,
                    twinkle: _twinkle.value,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroArtworkPainter extends CustomPainter {
  const _HeroArtworkPainter({this.detail = false, this.twinkle = 0});
  final bool detail;
  final double twinkle;
  @override
  void paint(Canvas canvas, Size size) {
    if (!detail) {
      final wash = Paint()..color = Colors.white.withValues(alpha: .18);
      canvas.drawCircle(Offset(size.width * .85, size.height * .08), 42, wash);
      canvas.drawCircle(Offset(size.width * .12, size.height * .95), 30, wash);
      return;
    }
    final center = Offset(size.width * .56, size.height * .48);
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFE8D8F4), Color(0xFFD7C9EE)],
      ).createShader(Rect.fromCircle(center: center, radius: 51));
    canvas.drawCircle(center, 54 + twinkle * 3, glow);
    final moon = Paint()..color = const Color(0xFFFFFCFE);
    canvas.drawCircle(center.translate(4, -2), 25, moon);
    final crescent = Paint()..color = const Color(0xFFDCC9ED);
    canvas.drawCircle(center.translate(14, -8), 23, crescent);
    // Soft cloud banks make the moon feel nestled into a little night sky.
    final cloud = Paint()..color = Colors.white.withValues(alpha: .62);
    for (final offset in [
      Offset(.27, .77),
      Offset(.42, .80),
      Offset(.62, .78),
    ]) {
      canvas.drawCircle(
        Offset(size.width * offset.dx, size.height * offset.dy),
        10,
        cloud,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .24,
          size.height * .78,
          size.width * .43,
          14,
        ),
        const Radius.circular(8),
      ),
      cloud,
    );
    final dot = Paint()
      ..color = Color.lerp(
        const Color(0xFFB58BCB),
        Colors.white,
        twinkle * .55,
      )!;
    for (final point in [
      Offset(.18, .22),
      Offset(.82, .28),
      Offset(.15, .76),
      Offset(.88, .78),
    ]) {
      canvas.drawCircle(
        Offset(size.width * point.dx, size.height * point.dy),
        2.2,
        dot,
      );
      final p = Offset(size.width * point.dx, size.height * point.dy);
      canvas.drawLine(
        p.translate(-3, 0),
        p.translate(3, 0),
        Paint()
          ..color = dot.color.withValues(alpha: .65)
          ..strokeWidth = 1,
      );
      canvas.drawLine(
        p.translate(0, -3),
        p.translate(0, 3),
        Paint()
          ..color = dot.color.withValues(alpha: .65)
          ..strokeWidth = 1,
      );
    }
    final petal = Paint()
      ..color = const Color(0xFFE8AFC6).withValues(alpha: .82);
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.translate(size.width * .52, size.height * .83);
      canvas.rotate(i * math.pi * 2 / 5);
      canvas.drawOval(const Rect.fromLTWH(-4, -19, 8, 17), petal);
      canvas.restore();
    }
    canvas.drawCircle(
      Offset(size.width * .52, size.height * .83),
      4,
      Paint()..color = const Color(0xFFF9D7A8),
    );
  }

  @override
  bool shouldRepaint(covariant _HeroArtworkPainter oldDelegate) =>
      oldDelegate.detail != detail || oldDelegate.twinkle != twinkle;
}

class _HomeDashboard extends StatelessWidget {
  const _HomeDashboard({required this.data, required this.name});
  final HomeData data;
  final String name;
  @override
  Widget build(BuildContext context) {
    final today = data.today ?? const <String, dynamic>{};
    final cycleDay = data.cycleDay;
    final length = data.cycleLength;
    final validCycle =
        cycleDay != null && cycleDay > 0 && length != null && length >= 18;
    final phase = _phase(cycleDay, length);
    final nextPeriod = validCycle
        ? data.lastPeriod!.add(Duration(days: length))
        : null;
    final daysLeft = nextPeriod == null
        ? null
        : DateTime(
            nextPeriod.year,
            nextPeriod.month,
            nextPeriod.day,
          ).difference(DateTime.now()).inDays;
    final ovulation = validCycle
        ? data.lastPeriod!.add(Duration(days: length - 15))
        : null;
    final fertileStart = validCycle
        ? data.lastPeriod!.add(Duration(days: length - 20))
        : null;
    final fertileEnd = validCycle
        ? data.lastPeriod!.add(Duration(days: length - 14))
        : null;
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
            children: [
              _header(name),
              const SizedBox(height: 14),
              _DailyHero(name: name),
              const SizedBox(height: 18),
              _cycleOverview(
                data,
                cycleDay,
                length,
                phase,
                nextPeriod,
                daysLeft,
              ),
              const SizedBox(height: 12),
              _predictionRow(fertileStart, fertileEnd, ovulation),
              const SizedBox(height: 18),
              _sectionTitle(
                'Your daily wellness',
                DateFormat('EEE, MMM d').format(DateTime.now()),
              ),
              const SizedBox(height: 9),
              _DailyCheckIn(userId: data.userId, initial: today),
              const SizedBox(height: 12),
              _WaterTracker(
                userId: data.userId,
                initial: (today['water_glasses'] as num?)?.toInt(),
              ),
              const SizedBox(height: 12),
              _SleepEnergy(
                userId: data.userId,
                initialHours: (today['sleep_hours'] as num?)?.toDouble(),
                initialQuality: today['sleep_quality']?.toString(),
                initialEnergy: (today['energy_level'] as num?)?.toInt(),
              ),
              const SizedBox(height: 12),
              _SelfCareCorner(phase: phase),
              const SizedBox(height: 18),
              _WeeklyReport(logs: data.logs),
              const SizedBox(height: 12),
              _HistoryCard(data: data),
              const SizedBox(height: 12),
              _RemindersCard(nextPeriod: nextPeriod),
              const SizedBox(height: 12),
              _AffirmationCard(phase: phase),
              const SizedBox(height: 12),
              const _EducationCard(),
              const SizedBox(height: 12),
              _JournalCard(
                userId: data.userId,
                initial: today['journal']?.toString(),
              ),
              const SizedBox(height: 12),
              const Text(
                'Cycle, ovulation, and fertile-window dates are estimates based on the information you log. They can vary and are not contraception advice.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 10, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _header(String name) {
  final hour = DateTime.now().hour;
  final greeting = hour < 12
      ? 'GOOD MORNING'
      : hour < 17
      ? 'GOOD AFTERNOON'
      : 'GOOD EVENING';
  return Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: const TextStyle(
                color: _rose,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              style: const TextStyle(
                color: _ink,
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -.7,
              ),
            ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFE8A9C0), Color(0xFFC4AFE2)],
          ),
          boxShadow: [
            BoxShadow(
              color: _plum.withValues(alpha: .15),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFFFF8FB),
          child: Text(
            name.isEmpty ? 'L' : name[0].toUpperCase(),
            style: const TextStyle(
              color: _plum,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ],
  );
}

Widget _sectionTitle(String title, String trailing) => Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text(
      title,
      style: const TextStyle(
        color: _ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    Text(trailing, style: const TextStyle(color: _muted, fontSize: 10)),
  ],
);
String _phase(int? day, int? length) {
  if (day == null || length == null || day < 1 || day > length)
    return 'Cycle overview';
  if (day <= 5) return 'Menstrual phase';
  if (day < length - 14) return 'Follicular phase';
  if (day <= length - 12) return 'Around ovulation';
  return 'Luteal phase';
}

Widget _cycleOverview(
  HomeData data,
  int? day,
  int? length,
  String phase,
  DateTime? next,
  int? daysLeft,
) {
  final progress = day == null || length == null
      ? 0.0
      : (day / length).clamp(0.0, 1.0).toDouble();
  final phaseIcon = switch (phase) {
    'Menstrual phase' => Icons.water_drop_rounded,
    'Follicular phase' => Icons.spa_rounded,
    'Around ovulation' => Icons.wb_sunny_rounded,
    'Luteal phase' => Icons.nights_stay_rounded,
    _ => Icons.brightness_2_rounded,
  };
  final countdown = next == null
      ? 'Add a period start and cycle length for an estimate.'
      : daysLeft == 0
      ? 'Your estimate is today'
      : daysLeft! < 0
      ? 'Estimated date passed · log a period to refresh'
      : 'About $daysLeft days away';
  return Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF966F9E), Color(0xFFD28EAA), Color(0xFFB6A1CF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(27),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .19),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFFFFE3EE),
              size: 15,
            ),
            SizedBox(width: 7),
            Text(
              'CYCLE OVERVIEW',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 10,
                letterSpacing: 1.45,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day == null ? 'Your rhythm' : 'Day $day',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 31,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          phaseIcon,
                          color: const Color(0xFFFFE3EE),
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            phase,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    length == null
                        ? 'Cycle length not saved yet'
                        : 'Based on your $length-day average',
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 128,
              height: 128,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => CustomPaint(
                      size: const Size(128, 128),
                      painter: _RingPainter(value),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        day == null ? '—' : '$day',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'CYCLE DAY',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 8,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        _CyclePhaseRibbon(phase: phase),
        const SizedBox(height: 15),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .15)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .17),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NEXT PERIOD · ESTIMATE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 8,
                        letterSpacing: .8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      countdown,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (next != null)
                Text(
                  DateFormat('MMM d').format(next),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cycle timing is an estimate and may vary.',
          style: TextStyle(color: Colors.white70, fontSize: 9),
        ),
      ],
    ),
  );
}

class _CyclePhaseRibbon extends StatelessWidget {
  const _CyclePhaseRibbon({required this.phase});
  final String phase;
  static const _labels = ['Flow', 'Bloom', 'Glow', 'Restore'];
  @override
  Widget build(BuildContext context) {
    final active = phase == 'Menstrual phase'
        ? 0
        : phase == 'Follicular phase'
        ? 1
        : phase == 'Around ovulation'
        ? 2
        : phase == 'Luteal phase'
        ? 3
        : -1;
    return Row(
      children: [
        for (var i = 0; i < _labels.length; i++)
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(
                      alpha: i == active ? .34 : .13,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: i == active ? .82 : .30,
                      ),
                      width: i == active ? 1.5 : 1,
                    ),
                    boxShadow: i == active
                        ? [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: .16),
                              blurRadius: 11,
                            ),
                          ]
                        : null,
                  ),
                  child: CustomPaint(painter: _CyclePhasePainter(index: i)),
                ),
                const SizedBox(height: 4),
                Text(
                  _labels[i],
                  style: TextStyle(
                    color: Colors.white.withValues(
                      alpha: i == active ? 1 : .76,
                    ),
                    fontSize: 9,
                    fontWeight: i == active ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CyclePhasePainter extends CustomPainter {
  const _CyclePhasePainter({required this.index});
  final int index;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final pale = Paint()..color = const Color(0xFFFFF5F9);
    final accent = Paint()..color = const Color(0xFFFFD5E3);
    if (index == 0) {
      final p = Path()
        ..moveTo(c.dx, c.dy + 11)
        ..cubicTo(c.dx - 3, c.dy + 5, c.dx - 8, c.dy + 1, c.dx - 6, c.dy - 4)
        ..cubicTo(c.dx - 4, c.dy - 10, c.dx + 4, c.dy - 10, c.dx + 6, c.dy - 4)
        ..cubicTo(c.dx + 8, c.dy + 1, c.dx + 3, c.dy + 5, c.dx, c.dy + 11);
      canvas.drawPath(p, accent);
    } else if (index == 1) {
      canvas.drawLine(
        c.translate(0, 10),
        c.translate(0, -2),
        Paint()
          ..color = pale.color
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(-4, 2), width: 8, height: 4),
        accent,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(4, -2), width: 8, height: 4),
        pale,
      );
      canvas.drawCircle(c.translate(0, -7), 2, accent);
    } else if (index == 2) {
      canvas.drawCircle(c, 6, Paint()..color = const Color(0xFFFFE8A9));
      final rays = Paint()
        ..color = pale.color
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        canvas.drawLine(
          c + Offset(math.cos(a) * 9, math.sin(a) * 9),
          c + Offset(math.cos(a) * 12, math.sin(a) * 12),
          rays,
        );
      }
    } else {
      canvas.drawCircle(c.translate(-1, 1), 9, pale);
      canvas.drawCircle(
        c.translate(3, -3),
        8,
        Paint()..color = const Color(0xFFB59DCB),
      );
      canvas.drawCircle(c.translate(8, -7), 1.4, accent);
    }
  }

  @override
  bool shouldRepaint(covariant _CyclePhasePainter oldDelegate) =>
      oldDelegate.index != index;
}

Widget _predictionRow(
  DateTime? fertileStart,
  DateTime? fertileEnd,
  DateTime? ovulation,
) => Row(
  children: [
    Expanded(
      child: _metric(
        Icons.spa_rounded,
        _plum,
        'FERTILE WINDOW',
        fertileStart == null
            ? 'Not estimated'
            : '${DateFormat('MMM d').format(fertileStart)} – ${DateFormat('d').format(fertileEnd!)}',
        'Estimate only',
      ),
    ),
    const SizedBox(width: 10),
    Expanded(
      child: _metric(
        Icons.wb_twilight_rounded,
        _rose,
        'OVULATION',
        ovulation == null
            ? 'Not estimated'
            : DateFormat('MMM d').format(ovulation),
        'Estimate only',
      ),
    ),
  ],
);

Widget _metric(
  IconData icon,
  Color color,
  String label,
  String value,
  String hint,
) => _Card(
  padding: const EdgeInsets.all(14),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 37,
        height: 37,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: color, size: 19),
      ),
      const SizedBox(height: 11),
      Text(
        label,
        style: const TextStyle(
          color: _muted,
          fontSize: 8,
          letterSpacing: .65,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _ink,
          fontSize: 13,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 3),
      Text(hint, style: const TextStyle(color: _muted, fontSize: 9)),
    ],
  ),
);

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      border: Border.all(color: const Color(0xFFF3EAF1)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF745882).withValues(alpha: .055),
          blurRadius: 20,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: child,
  );
}

class _WellnessCard extends StatelessWidget {
  const _WellnessCard({
    required this.child,
    required this.colors,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final List<Color> colors;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: .95)),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .07),
          blurRadius: 20,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _BotanicalWashPainter()),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    ),
  );
}

class _BotanicalWashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wash = Paint()..color = Colors.white.withValues(alpha: .28);
    canvas.drawCircle(Offset(size.width - 6, 7), 37, wash);
    canvas.drawCircle(
      Offset(size.width - 20, size.height - 4),
      19,
      Paint()..color = const Color(0xFFFFDDE8).withValues(alpha: .24),
    );
    final petal = Paint()
      ..color = const Color(0xFFD7C0E9).withValues(alpha: .25);
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(size.width - 23, 25);
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -9), width: 7, height: 13),
        petal,
      );
      canvas.restore();
    }
    final sparkle = Paint()
      ..color = Colors.white.withValues(alpha: .78)
      ..strokeWidth = 1;
    for (final p in [
      Offset(size.width - 58, 19),
      Offset(size.width - 13, 67),
    ]) {
      canvas.drawLine(p.translate(-3, 0), p.translate(3, 0), sparkle);
      canvas.drawLine(p.translate(0, -3), p.translate(0, 3), sparkle);
    }
  }

  @override
  bool shouldRepaint(covariant _BotanicalWashPainter oldDelegate) => false;
}

class _DailyCheckIn extends ConsumerStatefulWidget {
  const _DailyCheckIn({required this.userId, required this.initial});
  final String? userId;
  final Map<String, dynamic> initial;
  @override
  ConsumerState<_DailyCheckIn> createState() => _DailyCheckInState();
}

class _DailyCheckInState extends ConsumerState<_DailyCheckIn> {
  late String? mood = widget.initial['mood']?.toString();
  late Set<String> symptoms =
      ((widget.initial['symptoms'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
  bool saving = false;

  Future<void> save() async {
    if (widget.userId == null)
      return _notice(context, 'Sign in to save your daily check-in.');
    setState(() => saving = true);
    try {
      await saveHomeLog(
        userId: widget.userId!,
        mood: mood,
        symptoms: symptoms.toList(),
      );
      ref.invalidate(homeDataProvider);
      _notice(context, 'Check-in saved.');
    } on Object {
      _notice(context, 'Could not save. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFFFF2F5), Color(0xFFFFFBFC), Color(0xFFF5EFFA)],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFF4),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.favorite_rounded, color: _rose, size: 19),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How are you feeling?',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'A quick check-in, just for you.',
                    style: TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final value in _moods)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      onTap: () => setState(() => mood = value.$2),
                      borderRadius: BorderRadius.circular(17),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        decoration: BoxDecoration(
                          color: mood == value.$2
                              ? const Color(0xFFFFEEF4)
                              : const Color(0xFFFCF9FC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: mood == value.$2
                                ? const Color(0xFFE8B6CA)
                                : const Color(0xFFF4EEF4),
                          ),
                        ),
                        child: Column(
                          children: [
                            CustomPaint(
                              size: const Size(35, 35),
                              painter: _MoodFacePainter(
                                mood: _moods.indexOf(value),
                                selected: mood == value.$2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              value.$2,
                              style: TextStyle(
                                color: mood == value.$2 ? _plum : _muted,
                                fontSize: 9,
                                fontWeight: mood == value.$2
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        const Text(
          'Anything else you notice?',
          style: TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          children: [
            for (final item in _symptoms)
              FilterChip(
                label: Text(item, style: const TextStyle(fontSize: 10)),
                selected: symptoms.contains(item),
                showCheckmark: false,
                onSelected: (selected) => setState(
                  () => selected ? symptoms.add(item) : symptoms.remove(item),
                ),
                selectedColor: const Color(0xFFF1EAF7),
                side: const BorderSide(color: _line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: saving ? null : save,
            style: FilledButton.styleFrom(
              backgroundColor: _plum,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            ),
            icon: saving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 16),
            label: const Text('Save check-in'),
          ),
        ),
      ],
    ),
  );
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter({required this.mood, required this.selected});
  final int mood;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .46;
    final colors = selected
        ? const [Color(0xFFFFE4ED), Color(0xFFEBCDF1)]
        : const [Color(0xFFFFF3F6), Color(0xFFF1EAF8)];
    canvas.drawCircle(
      center.translate(0, 1.5),
      radius,
      Paint()..color = _plum.withValues(alpha: .10),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(Offset.zero & size),
    );
    final ink = Paint()
      ..color = selected ? _plum : const Color(0xFF967D9D)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    final eyeY = center.dy - 2;
    for (final x in [center.dx - 5, center.dx + 5]) {
      canvas.drawCircle(Offset(x, eyeY), 1.25, ink);
    }
    final path = Path();
    final smile = (mood - 2) * 1.25;
    path.moveTo(center.dx - 5, center.dy + 4);
    path.quadraticBezierTo(
      center.dx,
      center.dy + 7 + smile,
      center.dx + 5,
      center.dy + 4,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = ink.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    final blush = Paint()
      ..color = const Color(0xFFE99AB7).withValues(alpha: .55);
    canvas.drawCircle(center.translate(-8, 4), 2, blush);
    canvas.drawCircle(center.translate(8, 4), 2, blush);
  }

  @override
  bool shouldRepaint(covariant _MoodFacePainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.selected != selected;
}

class _JournalCard extends ConsumerStatefulWidget {
  const _JournalCard({required this.userId, this.initial});
  final String? userId;
  final String? initial;
  @override
  ConsumerState<_JournalCard> createState() => _JournalCardState();
}

class _JournalCardState extends ConsumerState<_JournalCard> {
  late final controller = TextEditingController(text: widget.initial ?? '');
  bool saving = false;
  bool expanded = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (widget.userId == null)
      return _notice(context, 'Sign in to save your private diary.');
    setState(() => saving = true);
    try {
      await saveHomeLog(
        userId: widget.userId!,
        journal: controller.text.trim(),
      );
      ref.invalidate(homeDataProvider);
      _notice(context, 'Diary entry saved privately to your account.');
    } on Object {
      _notice(context, 'Could not save your entry. Try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => expanded = !expanded),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EAF7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: _plum,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Personal cycle diary',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'A private page for your thoughts',
                      style: TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                color: _muted,
              ),
            ],
          ),
        ),
        if (!expanded) ...[
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FB),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_stories_rounded, color: _rose, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.initial?.trim().isNotEmpty == true
                        ? widget.initial!.trim()
                        : 'Your latest entry will appear here. Take a moment to write something for yourself.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => expanded = true),
              icon: const Icon(Icons.edit_note_rounded, size: 16),
              label: Text(
                widget.initial?.trim().isNotEmpty == true
                    ? 'Continue writing'
                    : 'Add a journal entry',
              ),
            ),
          ),
        ],
        if (expanded) ...[
          const SizedBox(height: 10),
          const Text(
            'Your entries are saved to your signed-in account and protected by Supabase row-level security.',
            style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Feelings, symptoms, or anything you want to remember…',
              filled: true,
              fillColor: const Color(0xFFFFFAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: _line),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: saving ? null : save,
              style: FilledButton.styleFrom(backgroundColor: _plum),
              child: Text(saving ? 'Saving…' : 'Save diary entry'),
            ),
          ),
        ],
      ],
    ),
  );
}

class _WaterBottlePainter extends CustomPainter {
  const _WaterBottlePainter({this.progress});
  final double? progress;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      size.width * .22,
      size.height * .19,
      size.width * .56,
      size.height * .74,
    );
    final outline = Paint()
      ..color = const Color(0xFF8EBAC8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final body = RRect.fromRectAndRadius(rect, const Radius.circular(9));
    canvas.drawRRect(
      body,
      Paint()..color = Colors.white.withValues(alpha: .68),
    );
    if (progress != null && progress! > 0) {
      final fillHeight = rect.height * progress!;
      canvas.save();
      canvas.clipRRect(body);
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left,
          rect.bottom - fillHeight,
          rect.width,
          fillHeight,
        ),
        Paint()..color = const Color(0xFF9CD6E1).withValues(alpha: .78),
      );
      canvas.restore();
    }
    canvas.drawRRect(body, outline);
    final neck = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * .36,
        size.height * .08,
        size.width * .28,
        size.height * .14,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(neck, Paint()..color = const Color(0xFFB6D7DF));
    canvas.drawRRect(neck, outline);
    final shine = Paint()
      ..color = Colors.white.withValues(alpha: .85)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * .34, size.height * .42),
      Offset(size.width * .34, size.height * .68),
      shine,
    );
    canvas.drawCircle(
      Offset(size.width * .57, size.height * .52),
      2,
      Paint()..color = Colors.white.withValues(alpha: .8),
    );
  }

  @override
  bool shouldRepaint(covariant _WaterBottlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _WaterTracker extends ConsumerStatefulWidget {
  const _WaterTracker({required this.userId, required this.initial});
  final String? userId;
  final int? initial;
  @override
  ConsumerState<_WaterTracker> createState() => _WaterTrackerState();
}

class _WaterTrackerState extends ConsumerState<_WaterTracker> {
  late int glasses = widget.initial ?? 0;
  late bool hasLogged = widget.initial != null;
  int goal = 8;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  Future<void> _loadGoal() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted)
      setState(() {
        goal = preferences.getInt('luna_water_goal') ?? 8;
        loading = false;
      });
  }

  Future<void> _update(int value) async {
    if (widget.userId == null)
      return _notice(context, 'Sign in to save hydration.');
    setState(() {
      glasses = value.clamp(0, 30).toInt();
      hasLogged = true;
    });
    try {
      await saveHomeLog(userId: widget.userId!, waterGlasses: glasses);
      ref.invalidate(homeDataProvider);
    } on Object {
      _notice(context, 'Could not save water intake. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (glasses / goal).clamp(0.0, 1.0).toDouble();
    return _WellnessCard(
      colors: const [Color(0xFFEFF8FC), Color(0xFFFFFCFE), Color(0xFFF5F0FB)],
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hydration',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'A little sip, a little reset.',
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xFFF3EAF2),
                        valueColor: const AlwaysStoppedAnimation(_rose),
                      ),
                    ),
                    CustomPaint(
                      size: const Size(34, 38),
                      painter: _WaterBottlePainter(
                        progress: hasLogged ? progress : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasLogged ? '$glasses' : '—',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 22,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    hasLogged ? 'of $goal glasses' : 'not logged',
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: hasLogged ? progress : 0,
              minHeight: 7,
              backgroundColor: const Color(0xFFF5EDF4),
              color: _rose,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  glasses >= goal
                      ? 'Your daily goal is reached'
                      : 'One glass at a time, at your own pace.',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: !hasLogged || glasses == 0
                    ? null
                    : () => _update(glasses - 1),
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: _muted,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _update(glasses + 1),
                icon: const Icon(Icons.add_circle_rounded, color: _plum),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 3, 4, 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FB),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined, size: 15, color: _muted),
                const SizedBox(width: 6),
                const Text(
                  'Daily goal',
                  style: TextStyle(color: _muted, fontSize: 10),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: loading || goal <= 1
                      ? null
                      : () async {
                          final p = await SharedPreferences.getInstance();
                          await p.setInt('luna_water_goal', goal - 1);
                          setState(() => goal--);
                        },
                  icon: const Icon(Icons.remove, size: 15),
                ),
                Text(
                  '$goal',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: loading || goal >= 20
                      ? null
                      : () async {
                          final p = await SharedPreferences.getInstance();
                          await p.setInt('luna_water_goal', goal + 1);
                          setState(() => goal++);
                        },
                  icon: const Icon(Icons.add, size: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SleepEnergy extends ConsumerStatefulWidget {
  const _SleepEnergy({
    required this.userId,
    this.initialHours,
    this.initialQuality,
    this.initialEnergy,
  });
  final String? userId;
  final double? initialHours;
  final String? initialQuality;
  final int? initialEnergy;
  @override
  ConsumerState<_SleepEnergy> createState() => _SleepEnergyState();
}

class _SleepEnergyState extends ConsumerState<_SleepEnergy> {
  late double hours = widget.initialHours ?? 7;
  late String quality = widget.initialQuality ?? 'Okay';
  late int energy = widget.initialEnergy ?? 3;
  bool saving = false;
  bool expanded = false;

  Future<void> save() async {
    if (widget.userId == null)
      return _notice(context, 'Sign in to save sleep and energy.');
    setState(() => saving = true);
    try {
      await saveHomeLog(
        userId: widget.userId!,
        sleepHours: hours,
        sleepQuality: quality,
        energyLevel: energy,
      );
      ref.invalidate(homeDataProvider);
      _notice(context, 'Sleep and energy saved.');
    } on Object {
      _notice(context, 'Could not save sleep and energy. Try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFF2EEFA), Color(0xFFFFFBFD), Color(0xFFFFF1F4)],
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => expanded = !expanded),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0EAF7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.bedtime_rounded,
                    color: _plum,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rest & energy',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Notice what helps you feel restored.',
                        style: TextStyle(color: _muted, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: _muted,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: _wellnessMini(
                Icons.nights_stay_rounded,
                _plum,
                'SLEEP',
                widget.initialHours == null
                    ? 'Not logged'
                    : '${widget.initialHours!.toStringAsFixed(1)} h',
                progress: widget.initialHours == null
                    ? null
                    : (widget.initialHours! / 8).clamp(0.0, 1.0).toDouble(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _wellnessMini(
                Icons.bolt_rounded,
                _rose,
                'ENERGY',
                widget.initialEnergy == null
                    ? 'Not logged'
                    : '${widget.initialEnergy} / 5',
                progress: widget.initialEnergy == null
                    ? null
                    : (widget.initialEnergy! / 5).clamp(0.0, 1.0).toDouble(),
              ),
            ),
          ],
        ),
        if (expanded) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Hours slept',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const Spacer(),
              Text(
                '${hours.toStringAsFixed(1)} h',
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: hours,
            min: 0,
            max: 14,
            divisions: 28,
            activeColor: _rose,
            onChanged: (v) => setState(() => hours = v),
          ),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sleep quality',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final item in ['Poor', 'Okay', 'Good', 'Restful'])
                ChoiceChip(
                  label: Text(item),
                  selected: quality == item,
                  onSelected: (_) => setState(() => quality = item),
                ),
            ],
          ),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Energy level',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Slider(
            value: energy.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$energy / 5',
            activeColor: _plum,
            onChanged: (v) => setState(() => energy = v.round()),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: saving ? null : save,
              style: FilledButton.styleFrom(backgroundColor: _plum),
              child: Text(saving ? 'Saving…' : 'Save sleep & energy'),
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _wellnessMini(
  IconData icon,
  Color color,
  String label,
  String value, {
  double? progress,
}) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        color.withValues(alpha: .12),
        Colors.white.withValues(alpha: .84),
      ],
    ),
    borderRadius: BorderRadius.circular(15),
  ),
  child: Row(
    children: [
      CustomPaint(
        size: const Size(34, 38),
        painter: _MiniWellnessPainter(
          kind: label,
          color: color,
          progress: progress,
        ),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 8,
                letterSpacing: .65,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      if (progress != null) ...[
        const SizedBox(width: 5),
        SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 3,
            strokeCap: StrokeCap.round,
            backgroundColor: color.withValues(alpha: .12),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    ],
  ),
);

class _MiniWellnessPainter extends CustomPainter {
  const _MiniWellnessPainter({
    required this.kind,
    required this.color,
    this.progress,
  });
  final String kind;
  final Color color;
  final double? progress;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final halo = Paint()..color = color.withValues(alpha: .14);
    canvas.drawCircle(center, 16, halo);
    if (kind == 'SLEEP') {
      canvas.drawCircle(
        center.translate(-1, 0),
        10,
        Paint()..color = const Color(0xFF8977A9),
      );
      canvas.drawCircle(
        center.translate(4, -4),
        9,
        Paint()..color = const Color(0xFFF5EFFA),
      );
      for (final p in [center.translate(10, -9), center.translate(-10, -10)]) {
        canvas.drawCircle(p, 1.2, Paint()..color = const Color(0xFFC1A7D7));
      }
    } else {
      final ray = Paint()
        ..color = const Color(0xFFDDA15E)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final a = center + Offset(math.cos(angle) * 11, math.sin(angle) * 11);
        final b = center + Offset(math.cos(angle) * 14, math.sin(angle) * 14);
        canvas.drawLine(a, b, ray);
      }
      canvas.drawCircle(
        center,
        8.5,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFF4BA), Color(0xFFF3BE78)],
          ).createShader(Rect.fromCircle(center: center, radius: 9)),
      );
      canvas.drawCircle(
        center.translate(-2, -1),
        1,
        Paint()..color = const Color(0xFF966B63),
      );
      canvas.drawCircle(
        center.translate(2, -1),
        1,
        Paint()..color = const Color(0xFF966B63),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center.translate(0, 1), radius: 3),
        .2,
        math.pi - .4,
        false,
        Paint()
          ..color = const Color(0xFF966B63)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniWellnessPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color;
}

class _SelfCareCorner extends StatefulWidget {
  const _SelfCareCorner({required this.phase});
  final String phase;

  @override
  State<_SelfCareCorner> createState() => _SelfCareCornerState();
}

class _SelfCareCornerState extends State<_SelfCareCorner> {
  int selected = 0;
  static const _activities = [
    (Icons.menu_book_rounded, 'Journal'),
    (Icons.self_improvement_rounded, 'Stretch'),
    (Icons.water_drop_rounded, 'Sip water'),
    (Icons.bedtime_rounded, 'Rest'),
  ];

  List<String> get suggestions => switch (widget.phase) {
    'Menstrual phase' => [
      'Name one thing you need today.',
      'Try a soft, unhurried stretch.',
      'Keep a comforting drink close by.',
      'Let a cozy pause count as care.',
    ],
    'Follicular phase' => [
      'Capture a fresh thought in your diary.',
      'Wake up your body with a gentle stretch.',
      'Pause for a slow, refreshing sip.',
      'Make room for a calm evening.',
    ],
    'Around ovulation' => [
      'Notice what is giving you energy.',
      'Move in a way that feels joyful.',
      'Take a water break between plans.',
      'Take a quiet break between plans.',
    ],
    'Luteal phase' => [
      'Write down what can wait until tomorrow.',
      'Unwind with a few slow breaths.',
      'Let a glass of water be a gentle reset.',
      'Choose an earlier, softer bedtime.',
    ],
    _ => [
      'Check in with what you need.',
      'Ease into a few gentle movements.',
      'Take a sip and soften your shoulders.',
      'Give yourself a peaceful pause.',
    ],
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF2F4), Color(0xFFF2EDF9)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MY SELF-CARE CORNER',
                    style: TextStyle(
                      color: _plum,
                      fontSize: 9,
                      letterSpacing: 1.05,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'What would feel kind today?',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A gentle idea for your ${widget.phase == 'Cycle overview' ? 'day' : widget.phase.toLowerCase()}.',
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 76,
              height: 75,
              child: CustomPaint(painter: _SelfCareFlowerPainter()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < _activities.length; i++)
              Semantics(
                button: true,
                selected: selected == i,
                label: '${_activities[i].$2} self-care suggestion',
                child: InkWell(
                  onTap: () => setState(() => selected = i),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected == i
                          ? Colors.white
                          : Colors.white.withValues(alpha: .52),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected == i
                            ? const Color(0xFFE6CADF)
                            : Colors.white,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _activities[i].$1,
                          size: 15,
                          color: selected == i ? _rose : _plum,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _activities[i].$2,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 10,
                            fontWeight: selected == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Row(
            key: ValueKey('$selected-${widget.phase}'),
            children: [
              const Icon(Icons.spa_rounded, color: _rose, size: 16),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  suggestions[selected],
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SelfCareFlowerPainter extends CustomPainter {
  const _SelfCareFlowerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .54, size.height * .48);
    final petal = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD7E3), Color(0xFFE9CFF0)],
      ).createShader(Rect.fromCircle(center: center, radius: 28));
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -15), width: 13, height: 22),
        petal,
      );
      canvas.restore();
    }
    canvas.drawCircle(center, 8, Paint()..color = const Color(0xFFFFD98F));
    final leaf = Paint()..color = const Color(0xFFD0C1DE);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .18, size.height * .72),
        width: 13,
        height: 23,
      ),
      leaf,
    );
    canvas.drawCircle(
      Offset(size.width * .88, size.height * .18),
      2,
      Paint()..color = _rose.withValues(alpha: .8),
    );
    canvas.drawLine(
      Offset(size.width * .82, size.height * .37),
      Offset(size.width * .92, size.height * .37),
      Paint()
        ..color = _rose.withValues(alpha: .55)
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(size.width * .87, size.height * .32),
      Offset(size.width * .87, size.height * .42),
      Paint()
        ..color = _rose.withValues(alpha: .55)
        ..strokeWidth = 1.2,
    );
    final butterfly = Offset(size.width * .79, size.height * .36);
    final wing = Paint()..color = const Color(0xFFD6B1DF).withValues(alpha: .9);
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(-4, -2), width: 7, height: 9),
      wing,
    );
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(4, -2), width: 7, height: 9),
      Paint()..color = const Color(0xFFF0B7CC),
    );
    canvas.drawLine(
      butterfly.translate(0, -5),
      butterfly.translate(0, 5),
      Paint()
        ..color = _plum
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      butterfly.translate(0, -4),
      butterfly.translate(-3, -7),
      Paint()
        ..color = _plum
        ..strokeWidth = .8,
    );
    canvas.drawLine(
      butterfly.translate(0, -4),
      butterfly.translate(3, -7),
      Paint()
        ..color = _plum
        ..strokeWidth = .8,
    );
  }

  @override
  bool shouldRepaint(covariant _SelfCareFlowerPainter oldDelegate) => false;
}

class _WeeklyReport extends StatelessWidget {
  const _WeeklyReport({required this.logs});
  final List<Map<String, dynamic>> logs;

  @override
  Widget build(BuildContext context) {
    final dates = List.generate(
      7,
      (i) => DateTime.now().subtract(Duration(days: 6 - i)),
    );
    final days = dates.map((date) {
      final key = DateFormat('yyyy-MM-dd').format(date);
      for (final log in logs) {
        if (log['log_date']?.toString() == key) return log;
      }
      return null;
    }).toList();
    final tracked = days.whereType<Map<String, dynamic>>().length;
    final mood = days
        .map((row) => _moodScore(row?['mood']?.toString()))
        .toList();
    final energy = days
        .map((row) => (row?['energy_level'] as num?)?.toDouble() ?? 0)
        .toList();
    final sleep = days
        .map((row) => ((row?['sleep_hours'] as num?)?.toDouble() ?? 0) / 2.4)
        .toList();
    final symptoms = days.map((row) {
      final count = (row?['symptoms'] as List?)?.length ?? 0;
      return count == 0 ? 0.0 : count / 6 * 5;
    }).toList();
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EAF7),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: _plum,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Your week in wellness',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$tracked / 7',
                style: const TextStyle(
                  color: _plum,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Trends from your saved check-ins',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
          if (tracked == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Your chart will grow as you log check-ins.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),
            )
          else ...[
            const SizedBox(height: 15),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) =>
                  Opacity(opacity: value, child: child),
              child: SizedBox(
                height: 106,
                child: CustomPaint(
                  size: const Size(double.infinity, 106),
                  painter: _WeeklyPainter(
                    mood: mood,
                    energy: energy,
                    sleep: sleep,
                    symptoms: symptoms,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final date in dates)
                  Text(
                    DateFormat('E').format(date),
                    style: const TextStyle(color: _muted, fontSize: 8),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 12,
              runSpacing: 7,
              children: [
                _Legend(color: _rose, text: 'Mood'),
                _Legend(color: _plum, text: 'Energy'),
                _Legend(color: Color(0xFFB9A0DC), text: 'Sleep'),
                _Legend(color: Color(0xFFE9B8CA), text: 'Symptoms'),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: tracked / 7,
                minHeight: 6,
                backgroundColor: const Color(0xFFF3EDF4),
                color: _rose,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '$tracked of 7 days tracked · ${((tracked / 7) * 100).round()}% consistency',
              style: const TextStyle(color: _muted, fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }
}

double _moodScore(String? mood) => switch (mood) {
  'Low' => 1.0,
  'Uneasy' => 2.0,
  'Okay' => 3.0,
  'Good' => 4.0,
  'Great' => 5.0,
  _ => 0.0,
};

class _WeeklyPainter extends CustomPainter {
  const _WeeklyPainter({
    required this.mood,
    required this.energy,
    required this.sleep,
    required this.symptoms,
  });
  final List<double> mood, energy, sleep, symptoms;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 6.0;
    const bottom = 8.0;
    final chartHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = const Color(0xFFEFE8F0)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = top + chartHeight * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final series = [
      (mood, _rose),
      (energy, _plum),
      (sleep, const Color(0xFFB9A0DC)),
      (
        symptoms.map((v) => v == 0 ? 0 : 6 - v).toList(),
        const Color(0xFFE9B8CA),
      ),
    ];
    for (final (values, color) in series) {
      final points = <Offset>[];
      for (var i = 0; i < values.length; i++) {
        final value = values[i];
        if (value <= 0) {
          if (points.length > 1) _drawSmoothLine(canvas, points, color);
          points.clear();
          continue;
        }
        points.add(
          Offset(
            size.width * i / 6,
            top + chartHeight * (1 - value.clamp(1.0, 5.0).toDouble() / 5),
          ),
        );
      }
      if (points.length > 1) _drawSmoothLine(canvas, points, color);
      for (final point in points) {
        canvas.drawCircle(
          point,
          3.3,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(point, 2.2, Paint()..color = color);
      }
    }
  }

  void _drawSmoothLine(Canvas canvas, List<Offset> points, Color color) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final middleX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        middleX,
        previous.dy,
        middleX,
        current.dy,
        current.dx,
        current.dy,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: .13)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _WeeklyPainter old) =>
      old.mood != mood ||
      old.energy != energy ||
      old.sleep != sleep ||
      old.symptoms != symptoms;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(color: _muted, fontSize: 9)),
    ],
  );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.data});
  final HomeData data;
  @override
  Widget build(BuildContext context) {
    final starts = data.periods
        .map((x) => DateTime.tryParse(x['start_date']?.toString() ?? ''))
        .whereType<DateTime>()
        .toList();
    final intervals = <int>[];
    for (int i = 0; i + 1 < starts.length; i++) {
      final n = starts[i].difference(starts[i + 1]).inDays;
      if (n > 0 && n < 100) intervals.add(n);
    }
    final average = intervals.isEmpty
        ? null
        : (intervals.reduce((a, b) => a + b) / intervals.length).round();
    final durations = data.periods
        .map((x) {
          final a = DateTime.tryParse(x['start_date']?.toString() ?? '');
          final b = DateTime.tryParse(x['end_date']?.toString() ?? '');
          return a == null || b == null ? null : b.difference(a).inDays + 1;
        })
        .whereType<int>()
        .toList();
    final duration = durations.isEmpty
        ? null
        : (durations.reduce((a, b) => a + b) / durations.length).round();
    final streak = _streak(data.logs);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cycle history highlights',
            style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _historyStat(
                'Average cycle',
                average == null ? 'Need 2 periods' : '$average days',
              ),
              _historyStat(
                'Period duration',
                duration == null ? 'Not recorded' : '$duration days',
              ),
              _historyStat(
                'Tracking streak',
                streak == 0 ? 'No current streak' : '$streak days',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            intervals.length < 2
                ? 'More logged periods will reveal cycle-to-cycle changes.'
                : 'Recent cycle lengths: ${intervals.take(4).join(' · ')} days',
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

Widget _historyStat(String title, String value) => Container(
  width: 130,
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: const Color(0xFFFFF8FB),
    borderRadius: BorderRadius.circular(13),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(color: _muted, fontSize: 9)),
      const SizedBox(height: 3),
      Text(
        value,
        style: const TextStyle(
          color: _ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);
int _streak(List<Map<String, dynamic>> logs) {
  final dates = logs
      .map((x) => DateTime.tryParse(x['log_date']?.toString() ?? ''))
      .whereType<DateTime>()
      .map((d) => DateTime(d.year, d.month, d.day))
      .toSet();
  var streak = 0;
  var cursor = DateTime.now();
  for (int i = 0; i < 366; i++) {
    final d = DateTime(cursor.year, cursor.month, cursor.day);
    if (!dates.contains(d)) {
      if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      break;
    }
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

class _EducationCard extends StatelessWidget {
  const _EducationCard();
  static const _articles = [
    (
      'Hormones across the cycle',
      'Estrogen and progesterone change throughout the cycle. These hormones are part of a normal pattern, and individual experiences differ.',
    ),
    (
      'Understanding the phases',
      'The menstrual, follicular, ovulatory, and luteal phases describe common parts of a cycle. Their timing can vary between people and between cycles.',
    ),
    (
      'When to seek support',
      'Severe pain, very heavy bleeding, or a sudden change from your usual pattern is worth discussing with a qualified health professional.',
    ),
  ];
  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.menu_book_outlined, color: _plum),
            SizedBox(width: 8),
            Text(
              'Cycle education',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 5),
        for (final article in _articles)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              article.$1,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: _muted),
            onTap: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(article.$1),
                content: Text(article.$2),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _AffirmationCard extends StatefulWidget {
  const _AffirmationCard({required this.phase});
  final String phase;
  @override
  State<_AffirmationCard> createState() => _AffirmationCardState();
}

class _AffirmationCardState extends State<_AffirmationCard> {
  static const _affirmations = [
    'I can meet this day one moment at a time.',
    'My body deserves patience and care.',
    'Rest is a meaningful part of progress.',
    'I am allowed to listen to what I need.',
  ];

  late int index =
      DateTime.now().difference(DateTime(2024)).inDays % _affirmations.length;
  late final Timer _rotation;

  @override
  void initState() {
    super.initState();
    _rotation = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) setState(() => index = (index + 1) % _affirmations.length);
    });
  }

  @override
  void dispose() {
    _rotation.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final advice = switch (widget.phase) {
      'Menstrual phase' =>
        'Try warmth, gentle movement, or extra rest if it feels good.',
      'Follicular phase' =>
        'A light walk or a new activity may feel refreshing.',
      'Around ovulation' =>
        'Make room for movement and keep checking in with your energy.',
      'Luteal phase' =>
        'A calmer evening and regular meals can support your routine.',
      _ => 'Take a slow breath and choose one kind thing for yourself.',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 9, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFEAF1), Color(0xFFF1EAF9), Color(0xFFEAEAF8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _rose.withValues(alpha: .09),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.favorite_rounded, color: _rose, size: 16),
                    SizedBox(width: 7),
                    Text(
                      'A KIND REMINDER',
                      style: TextStyle(
                        color: _plum,
                        fontSize: 9,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    '“${_affirmations[index]}”',
                    key: ValueKey(index),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  advice,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          SizedBox(
            width: 83,
            height: 94,
            child: CustomPaint(painter: _AffirmationArtworkPainter()),
          ),
        ],
      ),
    );
  }
}

class _AffirmationArtworkPainter extends CustomPainter {
  const _AffirmationArtworkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .52, size.height * .43);
    canvas.drawCircle(
      center,
      31,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .52),
    );
    canvas.drawCircle(
      center,
      22,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFDFE), Color(0xFFE7CDE0)],
        ).createShader(Rect.fromCircle(center: center, radius: 22)),
    );
    canvas.drawCircle(
      center.translate(8, -5),
      18,
      Paint()..color = const Color(0xFFF0E9F8),
    );
    final star = Paint()..color = const Color(0xFFC19BD1);
    for (final point in [
      Offset(size.width * .12, size.height * .22),
      Offset(size.width * .88, size.height * .16),
      Offset(size.width * .83, size.height * .68),
      Offset(size.width * .20, size.height * .77),
    ]) {
      canvas.drawCircle(point, 2, star);
      canvas.drawLine(
        point.translate(-4, 0),
        point.translate(4, 0),
        star..strokeWidth = .7,
      );
      canvas.drawLine(
        point.translate(0, -4),
        point.translate(0, 4),
        star..strokeWidth = .7,
      );
    }
    final leaf = Paint()..color = const Color(0xFFD497B0).withValues(alpha: .8);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .50, size.height * .87),
        width: 10,
        height: 24,
      ),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .66, size.height * .84),
        width: 9,
        height: 21,
      ),
      leaf..color = const Color(0xFFB9A5D5),
    );
  }

  @override
  bool shouldRepaint(covariant _AffirmationArtworkPainter oldDelegate) => false;
}

const _reminderLabels = {
  'period': 'Period',
  'water': 'Hydration',
  'medication': 'Medication',
  'checkin': 'Daily tracking',
};

class _RemindersCard extends ConsumerStatefulWidget {
  const _RemindersCard({this.nextPeriod});
  final DateTime? nextPeriod;
  @override
  ConsumerState<_RemindersCard> createState() => _RemindersCardState();
}

class _RemindersCardState extends ConsumerState<_RemindersCard>
    with WidgetsBindingObserver {
  Map<String, bool> enabled = {for (final k in _reminderLabels.keys) k: false};
  Map<String, String> times = {
    for (final k in _reminderLabels.keys) k: '09:00',
  };
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => _check());
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('luna_reminders');
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        if (mounted)
          setState(() {
            for (final k in _reminderLabels.keys) {
              enabled[k] = map['${k}_on'] == true;
              times[k] = map['${k}_time']?.toString() ?? '09:00';
            }
          });
      } on Object {
        /* Ignore malformed local preferences. */
      }
    }
  }

  Future<void> _store() async {
    final p = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final k in _reminderLabels.keys) {
      map['${k}_on'] = enabled[k];
      map['${k}_time'] = times[k];
    }
    await p.setString('luna_reminders', jsonEncode(map));
  }

  Future<void> _check() async {
    if (!mounted) return;
    final now = DateTime.now();
    final key = '${now.year}-${now.month}-${now.day}-${now.hour}:${now.minute}';
    for (final k in _reminderLabels.keys) {
      final t = times[k]!.split(':');
      if (enabled[k] == true &&
          now.hour == int.parse(t[0]) &&
          now.minute == int.parse(t[1])) {
        final p = await SharedPreferences.getInstance();
        final previous = p.getString('luna_reminder_last_$k');
        if (previous != key) {
          await p.setString('luna_reminder_last_$k', key);
          if (mounted)
            _notice(
              context,
              '${_reminderLabels[k]} reminder: take a moment for yourself.',
            );
        }
      }
    }
  }

  Future<void> _edit(String key) async {
    final parts = times[key]!.split(':');
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
    );
    if (selected != null) {
      setState(
        () => times[key] =
            '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}',
      );
      await _store();
    }
  }

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.notifications_active_outlined, color: _plum),
            SizedBox(width: 8),
            Text(
              'Smart reminders',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Reminders alert while LunaCycle is open.',
          style: TextStyle(color: _muted, fontSize: 10),
        ),
        for (final key in _reminderLabels.keys)
          Row(
            children: [
              Expanded(
                child: Text(
                  _reminderLabels[key]!,
                  style: const TextStyle(color: _ink, fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () => _edit(key),
                child: Text(times[key]!, style: const TextStyle(color: _plum)),
              ),
              Switch.adaptive(
                value: enabled[key]!,
                activeColor: _rose,
                onChanged: (v) async {
                  setState(() => enabled[key] = v);
                  await _store();
                },
              ),
            ],
          ),
      ],
    ),
  );
}

void _notice(BuildContext context, String text) {
  if (context.mounted)
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(5),
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    final paint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFF8FC), Color(0xFFFFD6E6)],
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect.deflate(5),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  Future<void> _copyDiagnostics(
    BuildContext context,
    String diagnostics,
  ) async {
    try {
      await Clipboard.setData(ClipboardData(text: diagnostics));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Safe diagnostics copied.')),
        );
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not copy diagnostics.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = error is HomeDataLoadFailure
        ? error as HomeDataLoadFailure
        : null;
    final description =
        failure?.userMessage ??
        'Check your connection and try again. If this continues, review the Flutter console for the Home query error.';
    final reference = failure == null
        ? null
        : '${failure.operation}${failure.code == null ? '' : ' · ${failure.code}'}';
    final diagnostics =
        failure?.diagnostics ??
        'LunaCycle Home data diagnostics\nException type: ${error.runtimeType}\nMessage: A non-query Home load error occurred. Check the Flutter debug console.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _plum, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Your cycle data could not load',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted),
            ),
            if (reference != null) ...[
              const SizedBox(height: 8),
              Text(
                'Query: $reference',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                TextButton(onPressed: onRetry, child: const Text('Retry')),
                OutlinedButton.icon(
                  onPressed: () => _copyDiagnostics(context, diagnostics),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy Diagnostics'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
