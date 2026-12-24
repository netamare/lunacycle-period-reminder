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

import '../auth/auth_repository.dart';
import '../routing/app_routes.dart';
import 'insights_screen.dart';
import 'home_repository.dart';
import 'backend_logging.dart';
import 'calendar_cycle_widget.dart';
import '../backend/backend_providers.dart';
import '../core/widgets/luna_chatbot_fab.dart';
import 'profile_screen.dart';
import 'app_preferences.dart';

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
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
      index: ref.watch(dashboardTabProvider),
      children: [
        const _HomeBody(),
        const _CalendarBody(),
        const _TrackingBody(),
        const InsightsScreen(),
        const ProfileScreen(),
      ],
    ),
    floatingActionButton: const LunaChatbotFab(),
    bottomNavigationBar: NavigationBar(
      selectedIndex: ref.watch(dashboardTabProvider),
      onDestinationSelected: (index) =>
          ref.read(dashboardTabProvider.notifier).state = index,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
      name =
          (metadata?['preferred_name'] ??
                  metadata?['full_name'] ??
                  metadata?['name'] ??
                  name)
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

class _CalendarBody extends ConsumerStatefulWidget {
  const _CalendarBody();
  @override
  ConsumerState<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends ConsumerState<_CalendarBody> {
  late DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime selected = DateUtils.dateOnly(DateTime.now());

  void moveMonth(int amount) {
    setState(() {
      month = DateTime(month.year, month.month + amount);
      final finalDay = DateTime(month.year, month.month + 1, 0).day;
      selected = DateTime(
        month.year,
        month.month,
        math.min(selected.day, finalDay),
      );
    });
  }

  void selectDay(DateTime date) {
    setState(() {
      selected = DateUtils.dateOnly(date);
      month = DateTime(date.year, date.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(homeDataProvider);
    return data.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: _rose)),
      error: (error, stack) => _HomeError(
        error: error,
        onRetry: () => ref.invalidate(homeDataProvider),
      ),
      data: (value) => _CalendarMonthView(
        data: value,
        month: month,
        selected: selected,
        onPrevious: () => moveMonth(-1),
        onNext: () => moveMonth(1),
        onSelect: selectDay,
      ),
    );
  }
}

class _TrackingBody extends ConsumerWidget {
  const _TrackingBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(homeDataProvider);
    if (result.hasValue) return _TrackingForm(data: result.requireValue);
    if (result.hasError) {
      return _TrackingLoadError(
        error: result.error!,
        onRetry: () => ref.invalidate(homeDataProvider),
      );
    }
    return const Center(child: CircularProgressIndicator(color: _rose));
  }
}

class _TrackingLoadError extends StatelessWidget {
  const _TrackingLoadError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final failure = error is HomeDataLoadFailure
        ? error as HomeDataLoadFailure
        : null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _WellnessCard(
          colors: const [Color(0xFFFFF1F5), Color(0xFFF3EDF9)],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 30, color: _plum),
              const SizedBox(height: 9),
              const Text(
                'Your check-in is resting for a moment',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                failure?.userMessage ??
                    'Your saved wellness details could not load. Please try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                children: [
                  FilledButton.tonal(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                  if (failure != null)
                    TextButton.icon(
                      onPressed: () =>
                          _copyDiagnostics(context, failure.diagnostics),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('Copy diagnostics'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackingForm extends ConsumerStatefulWidget {
  const _TrackingForm({required this.data});
  final HomeData data;
  @override
  ConsumerState<_TrackingForm> createState() => _TrackingFormState();
}

class _TrackingFormState extends ConsumerState<_TrackingForm> {
  static const _moodOptions = [
    ('Happy', 'Warm and bright'),
    ('Calm', 'Soft and steady'),
    ('Energetic', 'Ready to move'),
    ('Sad', 'A tender day'),
    ('Anxious', 'A little on edge'),
    ('Irritated', 'Feeling sensitive'),
    ('Tired', 'Needing a pause'),
  ];
  static const _symptomOptions = [
    (Icons.water_drop_outlined, 'Cramps'),
    (Icons.psychology_alt_outlined, 'Headache'),
    (Icons.air_rounded, 'Bloating'),
    (Icons.face_retouching_natural_rounded, 'Acne'),
    (Icons.favorite_border_rounded, 'Breast tenderness'),
    (Icons.battery_2_bar_rounded, 'Fatigue'),
    (Icons.accessibility_new_rounded, 'Back pain'),
    (Icons.sick_outlined, 'Nausea'),
    (Icons.add_circle_outline_rounded, 'Other'),
  ];

  late String? mood = widget.data.today?['mood']?.toString();
  late final List<String> _initialSymptoms =
      ((widget.data.today?['symptoms'] as List?) ?? const [])
          .map((value) => value.toString())
          .toList();
  late final Set<String> symptoms = _initialSymptoms
      .map((value) => value.startsWith('Other:') ? 'Other' : value)
      .toSet();
  late final TextEditingController _otherSymptoms = TextEditingController(
    text: _initialSymptoms
        .where((value) => value.startsWith('Other:'))
        .map((value) => value.substring(6).trim())
        .join(', '),
  );
  late final TextEditingController _journal = TextEditingController(
    text: widget.data.today?['journal']?.toString() ?? '',
  );
  late double sleepHours =
      (widget.data.today?['sleep_hours'] as num?)?.toDouble() ?? 7;
  late String sleepQuality =
      widget.data.today?['sleep_quality']?.toString() ?? 'Okay';
  late int energy = (widget.data.today?['energy_level'] as num?)?.toInt() ?? 3;
  late int water = (widget.data.today?['water_glasses'] as num?)?.toInt() ?? 0;
  late bool waterLogged = widget.data.today?['water_glasses'] != null;
  int waterGoal = 8;
  bool loadingGoal = true;
  bool sleepExpanded = false;
  bool saving = false;
  bool saved = false;
  bool journalTouched = false;
  bool waterTouched = false;
  bool sleepTouched = false;
  bool qualityTouched = false;
  bool energyTouched = false;
  bool symptomsTouched = false;

  @override
  void initState() {
    super.initState();
    _loadWaterGoal();
  }

  @override
  void dispose() {
    _journal.dispose();
    _otherSymptoms.dispose();
    super.dispose();
  }

  Future<void> _loadWaterGoal() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      waterGoal = preferences.getInt('luna_water_goal') ?? 8;
      loadingGoal = false;
    });
  }

  void _adjustWater(int delta) {
    setState(() {
      water = (water + delta).clamp(0, 30).toInt();
      waterLogged = true;
      waterTouched = true;
      saved = false;
    });
  }

  Future<void> _adjustGoal(int delta) async {
    final next = (waterGoal + delta).clamp(1, 20).toInt();
    if (next == waterGoal) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('luna_water_goal', next);
    if (mounted) setState(() => waterGoal = next);
  }

  Future<void> _save() async {
    final userId = widget.data.userId;
    if (userId == null) {
      return _notice(context, 'Sign in to save your private check-in.');
    }
    final hasContent =
        mood != null ||
        symptomsTouched ||
        journalTouched ||
        waterTouched ||
        sleepTouched ||
        qualityTouched ||
        energyTouched;
    if (!hasContent) {
      return _notice(context, 'Choose a mood or add a little detail first.');
    }
    setState(() {
      saving = true;
      saved = false;
    });
    try {
      await saveHomeLog(
        userId: userId,
        mood: mood,
        symptoms: [
          ...symptoms.where((value) => value != 'Other'),
          if (symptoms.contains('Other'))
            if (_otherSymptoms.text.trim().isEmpty)
              'Other'
            else
              'Other: ${_otherSymptoms.text.trim()}',
        ],
        journal: journalTouched ? _journal.text.trim() : null,
        waterGlasses: waterTouched ? water : null,
        sleepHours: sleepTouched ? sleepHours : null,
        sleepQuality: qualityTouched ? sleepQuality : null,
        energyLevel: energyTouched ? energy : null,
      );
      ref.invalidate(homeDataProvider);
      ref.invalidate(calendarMonthLogsProvider);
      if (mounted) {
        setState(() => saved = true);
        _notice(context, 'Your check-in is saved with care.');
      }
    } on Object {
      if (mounted) {
        _notice(context, 'Your check-in could not save. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previous = widget.data.logs
        .where((row) {
          final date = row['log_date']?.toString();
          final journal = row['journal']?.toString().trim();
          return date != _calendarKey(DateTime.now()) &&
              journal?.isNotEmpty == true;
        })
        .take(4)
        .toList();
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            // Extra bottom space keeps the save button clear of the Luna AI
            // floating button that sits above the navigation bar.
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 92),
            children: [
              const _TrackingHero(),
              const SizedBox(height: 17),
              _trackingSectionTitle(
                'A little mood check-in',
                'Choose what feels closest',
              ),
              const SizedBox(height: 9),
              _MoodSelectionCard(
                mood: mood,
                options: _moodOptions,
                onSelect: (value) => setState(() {
                  mood = value;
                  saved = false;
                }),
              ),
              const SizedBox(height: 12),
              _trackingSectionTitle('Body notes', 'Select any you notice'),
              const SizedBox(height: 9),
              _SymptomSelectionCard(
                symptoms: symptoms,
                options: _symptomOptions,
                onToggle: (label) => setState(() {
                  if (!symptoms.add(label)) symptoms.remove(label);
                  symptomsTouched = true;
                  saved = false;
                }),
              ),
              if (symptoms.contains('Other')) ...[
                const SizedBox(height: 7),
                TextField(
                  controller: _otherSymptoms,
                  onChanged: (_) => setState(() {
                    symptomsTouched = true;
                    saved = false;
                  }),
                  decoration: InputDecoration(
                    hintText: 'Add a little detail (optional)',
                    prefixIcon: const Icon(
                      Icons.edit_note_rounded,
                      color: _rose,
                      size: 19,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFFFBFD),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: _ink, fontSize: 12),
                ),
              ],
              const SizedBox(height: 12),
              _trackingSectionTitle(
                'Small daily rhythms',
                'Your pace, your way',
              ),
              const SizedBox(height: 9),
              _TrackingWaterCard(
                value: water,
                goal: waterGoal,
                logged: waterLogged,
                goalLoading: loadingGoal,
                onAdd: () => _adjustWater(1),
                onRemove: () => _adjustWater(-1),
                onGoalChange: _adjustGoal,
              ),
              const SizedBox(height: 10),
              _TrackingRestCard(
                hours: sleepHours,
                quality: sleepQuality,
                energy: energy,
                savedHours: widget.data.today?['sleep_hours'] as num?,
                savedEnergy: widget.data.today?['energy_level'] as num?,
                savedQuality: widget.data.today?['sleep_quality']?.toString(),
                hoursTouched: sleepTouched,
                qualityTouched: qualityTouched,
                energyTouched: energyTouched,
                expanded: sleepExpanded,
                onExpand: () => setState(() => sleepExpanded = !sleepExpanded),
                onHours: (value) => setState(() {
                  sleepHours = value;
                  sleepTouched = true;
                  saved = false;
                }),
                onQuality: (value) => setState(() {
                  sleepQuality = value;
                  qualityTouched = true;
                  saved = false;
                }),
                onEnergy: (value) => setState(() {
                  energy = value;
                  energyTouched = true;
                  saved = false;
                }),
              ),
              const SizedBox(height: 13),
              _trackingSectionTitle(
                'My Little Diary',
                'A private page for today',
              ),
              const SizedBox(height: 9),
              _TrackingDiaryCard(
                controller: _journal,
                onChanged: () => setState(() {
                  journalTouched = true;
                  saved = false;
                }),
              ),
              const SizedBox(height: 10),
              _PreviousDiaryEntries(entries: previous, data: widget.data),
              const SizedBox(height: 12),
              const BackendLoggingCard(),
              const SizedBox(height: 15),
              _TrackingSaveButton(
                saving: saving,
                saved: saved,
                onPressed: saving ? null : _save,
              ),
              const SizedBox(height: 9),
              const Text(
                'Your check-in is saved to your private account for today.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _trackingSectionTitle(String title, String subtitle) => Row(
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    Expanded(
      child: Text(
        title,
        style: const TextStyle(
          color: _ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    const SizedBox(width: 8),
    Flexible(
      child: Text(
        subtitle,
        textAlign: TextAlign.right,
        style: const TextStyle(color: _muted, fontSize: 9),
      ),
    ),
  ],
);

class _TrackingHero extends StatelessWidget {
  const _TrackingHero();
  static const _messages = [
    'A small pause can make room for a little more care.',
    'There is no perfect way to feel today. Just notice.',
    'One kind choice for yourself is enough to begin.',
    'Your feelings can be here without needing to be fixed.',
  ];
  @override
  Widget build(BuildContext context) {
    final index =
        DateUtils.dateOnly(DateTime.now()).difference(DateTime(2024)).inDays %
        _messages.length;
    return Container(
      height: 165,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE9F0), Color(0xFFF3EAFB), Color(0xFFE9ECFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .09),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TrackingHeroPainter()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 130, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat(
                    'EEEE · MMMM d',
                  ).format(DateTime.now()).toUpperCase(),
                  style: const TextStyle(
                    color: _plum,
                    fontSize: 8,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Daily\nCheck-in',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 25,
                    height: 1.03,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Take a moment for yourself.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _messages[index],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _plum,
                    fontSize: 9,
                    height: 1.25,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .78, size.height * .43);
    canvas.drawCircle(
      center,
      45,
      Paint()..color = Colors.white.withValues(alpha: .35),
    );
    canvas.drawCircle(
      center,
      27,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFEFF), Color(0xFFDCCBEF)],
        ).createShader(Rect.fromCircle(center: center, radius: 28)),
    );
    canvas.drawCircle(
      center.translate(10, -8),
      25,
      Paint()..color = const Color(0xFFF0ECF8),
    );
    final stars = Paint()
      ..color = const Color(0xFFB59ACB)
      ..strokeWidth = 1;
    for (final p in [
      Offset(size.width * .62, size.height * .2),
      Offset(size.width * .95, size.height * .21),
      Offset(size.width * .92, size.height * .62),
    ]) {
      canvas.drawCircle(p, 1.8, stars);
      canvas.drawLine(p.translate(-3, 0), p.translate(3, 0), stars);
      canvas.drawLine(p.translate(0, -3), p.translate(0, 3), stars);
    }
    final flower = Offset(size.width * .84, size.height * .83);
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(flower.dx, flower.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        const Rect.fromLTWH(-3.5, -13, 7, 11),
        Paint()..color = const Color(0xFFE8B0C7).withValues(alpha: .86),
      );
      canvas.restore();
    }
    canvas.drawCircle(flower, 3.5, Paint()..color = const Color(0xFFFFDEA3));
    final butterfly = Offset(size.width * .65, size.height * .78);
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(-4, -1), width: 7, height: 9),
      Paint()..color = const Color(0xFFE8B1CB),
    );
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(4, -1), width: 7, height: 9),
      Paint()..color = const Color(0xFFCCB9E2),
    );
    canvas.drawLine(
      butterfly.translate(0, -4),
      butterfly.translate(0, 5),
      Paint()
        ..color = _plum
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _TrackingHeroPainter oldDelegate) => false;
}

class _MoodSelectionCard extends StatelessWidget {
  const _MoodSelectionCard({
    required this.mood,
    required this.options,
    required this.onSelect,
  });
  final String? mood;
  final List<(String, String)> options;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFFFF1F5), Color(0xFFFFFCFD), Color(0xFFF4EFFA)],
    child: LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 500
            ? 4
            : constraints.maxWidth >= 280
            ? 3
            : 2;
        final gap = 8.0;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < options.length; i++)
              _MoodChoice(
                width: width,
                mood: options[i].$1,
                subtitle: options[i].$2,
                index: i,
                selected: mood == options[i].$1,
                onTap: () => onSelect(options[i].$1),
              ),
          ],
        );
      },
    ),
  );
}

class _MoodChoice extends StatelessWidget {
  const _MoodChoice({
    required this.width,
    required this.mood,
    required this.subtitle,
    required this.index,
    required this.selected,
    required this.onTap,
  });
  final double width;
  final String mood, subtitle;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$mood, $subtitle',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: width,
        height: 91,
        padding: const EdgeInsets.fromLTRB(5, 8, 5, 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? const [Color(0xFFFFE0EB), Color(0xFFECE0F5)]
                : const [Color(0xFFFFFCFD), Color(0xFFF8F3FA)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFFE0A5BE) : Colors.white,
            width: selected ? 1.4 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _rose.withValues(alpha: .14),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            CustomPaint(
              size: const Size(38, 38),
              painter: _ExpressiveMoodPainter(index: index, selected: selected),
            ),
            const SizedBox(height: 4),
            Text(
              mood,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? _plum : _ink,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 7.5),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ExpressiveMoodPainter extends CustomPainter {
  const _ExpressiveMoodPainter({required this.index, required this.selected});
  final int index;
  final bool selected;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final palettes = [
      const [Color(0xFFFFE2A7), Color(0xFFFFC9A8)],
      const [Color(0xFFE8DDF7), Color(0xFFD4C8EC)],
      const [Color(0xFFFFE8A6), Color(0xFFF7C978)],
      const [Color(0xFFD9D7EB), Color(0xFFC2C4DD)],
      const [Color(0xFFE5D8F3), Color(0xFFD6C6E9)],
      const [Color(0xFFFFDCE4), Color(0xFFF2B8C4)],
      const [Color(0xFFD8E4F1), Color(0xFFC5D3E6)],
    ];
    final radius = size.shortestSide * .42;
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
          colors: palettes[index % palettes.length],
        ).createShader(Offset.zero & size),
    );
    final ink = Paint()
      ..color = const Color(0xFF6F596D)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.55;
    final eyeY = center.dy - 2;
    if (index == 1 || index == 6) {
      for (final x in [center.dx - 5, center.dx + 5]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, eyeY), width: 5, height: 3),
          math.pi,
          math.pi,
          false,
          ink..style = PaintingStyle.stroke,
        );
      }
    } else {
      canvas.drawCircle(Offset(center.dx - 5, eyeY), 1.3, ink);
      canvas.drawCircle(Offset(center.dx + 5, eyeY), 1.3, ink);
    }
    final mouth = Paint()
      ..color = ink.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    if (index == 4) {
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(0, 5), width: 3, height: 5),
        Paint()..color = ink.color,
      );
    } else if (index == 5) {
      canvas.drawLine(center.translate(-3, 5), center.translate(3, 5), mouth);
      canvas.drawLine(
        center.translate(-7, -6),
        center.translate(-3, -5),
        mouth,
      );
      canvas.drawLine(center.translate(7, -6), center.translate(3, -5), mouth);
    } else if (index == 6) {
      canvas.drawLine(center.translate(-3, 5), center.translate(3, 5), mouth);
      canvas.drawArc(
        Rect.fromCenter(center: center.translate(10, -10), width: 4, height: 4),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: .8)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
    } else {
      final path = Path()
        ..moveTo(center.dx - 5, center.dy + 3)
        ..quadraticBezierTo(
          center.dx,
          center.dy + (index == 3 ? 2 : 10),
          center.dx + 5,
          center.dy + 3,
        );
      canvas.drawPath(path, mouth);
    }
    if (index == 2) {
      final star = Paint()..color = Colors.white;
      canvas.drawLine(
        center.translate(10, -10),
        center.translate(10, -5),
        star..strokeWidth = 1,
      );
      canvas.drawLine(
        center.translate(7.5, -7.5),
        center.translate(12.5, -7.5),
        star..strokeWidth = 1,
      );
    }
    final blush = Paint()
      ..color = const Color(0xFFE899AF).withValues(alpha: .54);
    canvas.drawCircle(center.translate(-8, 5), 2, blush);
    canvas.drawCircle(center.translate(8, 5), 2, blush);
  }

  @override
  bool shouldRepaint(covariant _ExpressiveMoodPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.selected != selected;
}

class _SymptomSelectionCard extends StatelessWidget {
  const _SymptomSelectionCard({
    required this.symptoms,
    required this.options,
    required this.onToggle,
  });
  final Set<String> symptoms;
  final List<(IconData, String)> options;
  final ValueChanged<String> onToggle;
  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFF5F0FA), Color(0xFFFFFCFD), Color(0xFFFFF3F6)],
    child: Wrap(
      spacing: 7,
      runSpacing: 8,
      children: [
        for (final option in options)
          FilterChip(
            avatar: Icon(
              option.$1,
              size: 15,
              color: symptoms.contains(option.$2) ? _plum : _rose,
            ),
            label: Text(
              option.$2,
              style: TextStyle(
                color: symptoms.contains(option.$2) ? _plum : _ink,
                fontSize: 10,
                fontWeight: symptoms.contains(option.$2)
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            selected: symptoms.contains(option.$2),
            showCheckmark: false,
            onSelected: (_) => onToggle(option.$2),
            selectedColor: const Color(0xFFE8DDF3),
            backgroundColor: Colors.white.withValues(alpha: .78),
            side: BorderSide(
              color: symptoms.contains(option.$2)
                  ? const Color(0xFFCBB5DE)
                  : const Color(0xFFF0E7F0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            visualDensity: VisualDensity.compact,
          ),
      ],
    ),
  );
}

class _TrackingWaterCard extends StatelessWidget {
  const _TrackingWaterCard({
    required this.value,
    required this.goal,
    required this.logged,
    required this.goalLoading,
    required this.onAdd,
    required this.onRemove,
    required this.onGoalChange,
  });
  final int value, goal;
  final bool logged, goalLoading;
  final VoidCallback onAdd, onRemove;
  final ValueChanged<int> onGoalChange;
  @override
  Widget build(BuildContext context) {
    final progress = goal == 0
        ? 0.0
        : (value / goal).clamp(0.0, 1.0).toDouble();
    return _WellnessCard(
      colors: const [Color(0xFFEFF8FB), Color(0xFFFFFCFE), Color(0xFFF1EDFA)],
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Water, gently',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      logged
                          ? '$value of $goal glasses today'
                          : 'A fresh start whenever you are ready',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: v,
                          strokeWidth: 5,
                          strokeCap: StrokeCap.round,
                          backgroundColor: const Color(0xFFDCECF1),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF89BFCB),
                          ),
                        ),
                      ),
                    ),
                    CustomPaint(
                      size: const Size(34, 38),
                      painter: _WaterBottlePainter(
                        progress: logged ? progress : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: logged ? progress : 0,
              minHeight: 6,
              backgroundColor: const Color(0xFFDCECF1),
              color: const Color(0xFF89BFCB),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                logged
                    ? '${(progress * 100).round()}% of your goal'
                    : 'Not logged yet',
                style: const TextStyle(color: _muted, fontSize: 9),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove one glass',
                visualDensity: VisualDensity.compact,
                onPressed: !logged || value == 0 ? null : onRemove,
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: _plum,
                  size: 21,
                ),
              ),
              Text(
                logged ? '$value' : '—',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                tooltip: 'Add one glass',
                visualDensity: VisualDensity.compact,
                onPressed: onAdd,
                icon: const Icon(
                  Icons.add_circle_rounded,
                  color: Color(0xFF74AEBB),
                  size: 22,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 2, 3, 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .7),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined, color: _muted, size: 15),
                const SizedBox(width: 5),
                const Text(
                  'Daily goal',
                  style: TextStyle(color: _muted, fontSize: 9),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Lower water goal',
                  visualDensity: VisualDensity.compact,
                  onPressed: goalLoading || goal <= 1
                      ? null
                      : () => onGoalChange(-1),
                  icon: const Icon(Icons.remove, size: 15, color: _plum),
                ),
                Text(
                  '$goal glasses',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: 'Raise water goal',
                  visualDensity: VisualDensity.compact,
                  onPressed: goalLoading || goal >= 20
                      ? null
                      : () => onGoalChange(1),
                  icon: const Icon(Icons.add, size: 15, color: _plum),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingRestCard extends StatelessWidget {
  const _TrackingRestCard({
    required this.hours,
    required this.quality,
    required this.energy,
    required this.savedHours,
    required this.savedEnergy,
    required this.savedQuality,
    required this.hoursTouched,
    required this.qualityTouched,
    required this.energyTouched,
    required this.expanded,
    required this.onExpand,
    required this.onHours,
    required this.onQuality,
    required this.onEnergy,
  });
  final double hours;
  final String quality;
  final int energy;
  final num? savedHours, savedEnergy;
  final String? savedQuality;
  final bool hoursTouched, qualityTouched, energyTouched;
  final bool expanded;
  final VoidCallback onExpand;
  final ValueChanged<double> onHours;
  final ValueChanged<String> onQuality;
  final ValueChanged<int> onEnergy;
  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFF3EFFA), Color(0xFFFFFCFD), Color(0xFFFFF2F5)],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onExpand,
          borderRadius: BorderRadius.circular(13),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rest & energy',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 14,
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
                color: _plum,
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _TrackingRestTile(
                kind: 'SLEEP',
                value: savedHours == null
                    ? 'Not logged'
                    : '${savedHours!.toStringAsFixed(1)} h',
                progress: savedHours == null
                    ? null
                    : (savedHours!.toDouble() / 8).clamp(0.0, 1.0).toDouble(),
                color: _plum,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TrackingRestTile(
                kind: 'ENERGY',
                value: savedEnergy == null
                    ? 'Not logged'
                    : '${savedEnergy!.toInt()} / 5',
                progress: savedEnergy == null
                    ? null
                    : (savedEnergy!.toDouble() / 5).clamp(0.0, 1.0).toDouble(),
                color: _rose,
              ),
            ),
          ],
        ),
        if (expanded) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Sleep duration',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
              const Spacer(),
              Text(
                hoursTouched || savedHours != null
                    ? '${hours.toStringAsFixed(1)} hours'
                    : 'Choose duration',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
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
            activeColor: _plum,
            onChanged: onHours,
          ),
          const Text(
            'Sleep quality',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final choice in ['Poor', 'Okay', 'Good', 'Restful'])
                ChoiceChip(
                  label: Text(choice, style: const TextStyle(fontSize: 9)),
                  selected:
                      quality == choice &&
                      (qualityTouched || savedQuality == choice),
                  onSelected: (_) => onQuality(choice),
                  selectedColor: const Color(0xFFE6DDF2),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Energy level',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var level = 1; level <= 5; level++)
                InkWell(
                  onTap: () => onEnergy(level),
                  borderRadius: BorderRadius.circular(15),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          (energyTouched || savedEnergy != null) &&
                              energy == level
                          ? const Color(0xFFFFE7EF)
                          : Colors.white.withValues(alpha: .65),
                      border: Border.all(
                        color:
                            (energyTouched || savedEnergy != null) &&
                                energy == level
                            ? _rose
                            : const Color(0xFFEDE5F0),
                      ),
                    ),
                    child: Icon(
                      Icons.wb_sunny_rounded,
                      size: 18,
                      color: energy == level ? _rose : const Color(0xFFC4B6C8),
                    ),
                  ),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              energyTouched || savedEnergy != null
                  ? 'Energy $energy of 5'
                  : 'Choose a level',
              style: const TextStyle(
                color: _plum,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _TrackingRestTile extends StatelessWidget {
  const _TrackingRestTile({
    required this.kind,
    required this.value,
    required this.progress,
    required this.color,
  });
  final String kind, value;
  final double? progress;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          color.withValues(alpha: .13),
          Colors.white.withValues(alpha: .78),
        ],
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        CustomPaint(
          size: const Size(34, 38),
          painter: _MiniWellnessPainter(
            kind: kind,
            color: color,
            progress: progress,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kind,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .5,
                ),
              ),
              const SizedBox(height: 3),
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
      ],
    ),
  );
}

class _TrackingDiaryCard extends StatelessWidget {
  const _TrackingDiaryCard({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFFFF0F4), Color(0xFFFFFCFD), Color(0xFFF2ECF9)],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .78),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: _rose,
                size: 18,
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Let it out, or let it be.',
                style: TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.lock_outline_rounded, size: 15, color: _plum),
          ],
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          minLines: 4,
          maxLines: 8,
          maxLength: 800,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'How has today felt? Write a little, or write a lot…',
            hintStyle: const TextStyle(color: Color(0xFFB2A2B4), fontSize: 11),
            filled: true,
            fillColor: Colors.white.withValues(alpha: .72),
            contentPadding: const EdgeInsets.all(13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: BorderSide.none,
            ),
            counterStyle: const TextStyle(color: _muted, fontSize: 8),
          ),
          style: const TextStyle(color: _ink, fontSize: 12, height: 1.45),
        ),
        const SizedBox(height: 2),
        const Text(
          'Only you can see this note in your account.',
          style: TextStyle(color: _muted, fontSize: 9),
        ),
      ],
    ),
  );
}

class _PreviousDiaryEntries extends StatelessWidget {
  const _PreviousDiaryEntries({required this.entries, required this.data});
  final List<Map<String, dynamic>> entries;
  final HomeData data;
  @override
  Widget build(BuildContext context) => _WellnessCard(
    colors: const [Color(0xFFF7F2FA), Color(0xFFFFFBFD)],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'A few pages back',
                style: TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${entries.length} recent',
                style: const TextStyle(
                  color: _plum,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          const Text(
            'Earlier diary notes will gather here as you write.',
            style: TextStyle(color: _muted, fontSize: 10),
          )
        else
          for (final entry in entries)
            Builder(
              builder: (context) {
                final date = DateTime.tryParse(
                  entry['log_date']?.toString() ?? '',
                );
                return InkWell(
                  onTap: data.userId == null || date == null
                      ? null
                      : () =>
                            _openCalendarDayEditor(context, data, date, entry),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.auto_stories_rounded,
                          size: 14,
                          color: _rose,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                date == null
                                    ? 'Earlier note'
                                    : DateFormat('EEE, MMM d').format(date),
                                style: const TextStyle(
                                  color: _plum,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                entry['journal'].toString().trim(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 9,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (data.userId != null)
                          const Icon(
                            Icons.edit_outlined,
                            color: _plum,
                            size: 14,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ],
    ),
  );
}

class _TrackingSaveButton extends StatelessWidget {
  const _TrackingSaveButton({
    required this.saving,
    required this.saved,
    required this.onPressed,
  });
  final bool saving, saved;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: saved
            ? const [Color(0xFFB79CCB), Color(0xFFD69AB1)]
            : const [Color(0xFFB69ACB), Color(0xFFD889A8)],
      ),
      borderRadius: BorderRadius.circular(19),
      boxShadow: [
        BoxShadow(
          color: _rose.withValues(alpha: .19),
          blurRadius: 15,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        shadowColor: Colors.transparent,
        minimumSize: const Size.fromHeight(51),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      ),
      icon: saving
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(
              saved ? Icons.check_circle_rounded : Icons.favorite_rounded,
              size: 18,
            ),
      label: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Text(
          saving
              ? 'Saving your check-in…'
              : saved
              ? 'Saved with care'
              : 'Save today’s check-in',
          key: ValueKey('$saving-$saved'),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

class _CalendarMonthView extends ConsumerWidget {
  const _CalendarMonthView({
    required this.data,
    required this.month,
    required this.selected,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
  });
  final HomeData data;
  final DateTime month;
  final DateTime selected;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(calendarMonthLogsProvider(month));
    final appearance = ref.watch(lunaAppearanceProvider);
    return logs.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: _rose)),
      error: (error, stack) => _HomeError(
        error: error,
        onRetry: () => ref.invalidate(calendarMonthLogsProvider(month)),
      ),
      data: (rows) {
        final periods = data.periods;
        final duration = _averageLoggedPeriodDuration(periods);
        final actualDays = _actualPeriodDays(periods, month);
        final predicted = _predictedCalendarDays(data, month, duration);
        final fertile = appearance.showFertileEstimate
            ? _fertileCalendarDays(data, month)
            : <String>{};
        final ovulation = appearance.showOvulationEstimate
            ? _ovulationCalendarDays(data, month)
            : <String>{};
        final logsByDate = {
          for (final row in rows) row['log_date']?.toString(): row,
        };
        final selectedKey = DateFormat('yyyy-MM-dd').format(selected);
        final selectedLog = logsByDate[selectedKey];
        return SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 34),
                children: [
                  const _CalendarHero(),
                  const SizedBox(height: 17),
                  _CalendarMonthCard(
                    month: month,
                    selected: selected,
                    actualDays: actualDays,
                    predictedDays: predicted,
                    fertileDays: fertile,
                    ovulationDays: ovulation,
                    loggedDates: logsByDate.keys.whereType<String>().toSet(),
                    onPrevious: onPrevious,
                    onNext: onNext,
                    onSelect: onSelect,
                  ),
                  const SizedBox(height: 13),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _clearAllCycles(context, ref, month),
                      icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                      label: const Text('Clear cycles'),
                    ),
                  ),
                  const SizedBox(height: 13),
                  CalendarCycleWidget(data: data, month: month),
                  const SizedBox(height: 13),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .035),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _CalendarDayDetails(
                      key: ValueKey(selectedKey),
                      date: selected,
                      data: data,
                      log: selectedLog,
                      actualPeriod: actualDays.contains(selectedKey),
                      predictedPeriod: predicted.contains(selectedKey),
                      fertile: fertile.contains(selectedKey),
                      ovulation: ovulation.contains(selectedKey),
                    ),
                  ),
                  const SizedBox(height: 13),
                  CycleHistoryCard(periods: data.periods),
                  const SizedBox(height: 13),
                  _CalendarInsights(data: data),
                  const SizedBox(height: 10),
                  const Text(
                    'Cycle phase and future dates are estimates based on your saved cycle history. They may vary and are not contraception advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 10, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> _clearAllCycles(
  BuildContext context,
  WidgetRef ref,
  DateTime month,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Clear all cycles?'),
      content: const Text(
        'This removes all saved period dates and cycle history. '
        'Predictions will reset until you log a new period.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Clear'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user != null) {
      await client.from('period_logs').delete().eq('user_id', user.id);
    }
    final api = ref.read(backendApiProvider);
    var page = 1;
    while (true) {
      final response = await api.cycleHistory(page: page, limit: 100);
      final items = response['data'];
      if (items is! List || items.isEmpty) break;
      for (final row in items) {
        if (row is! Map<String, dynamic>) continue;
        final id = (row['id'])?.toString();
        if (id == null || id.isEmpty) continue;
        try {
          await api.deleteCycle(id);
        } catch (_) {
          // Continue deleting the rest.
        }
      }
      if (items.length < 100) break;
      page++;
    }
    ref.invalidate(homeDataProvider);
    ref.invalidate(calendarMonthLogsProvider(month));
    ref.invalidate(cycleCurrentProvider);
    ref.invalidate(cyclePredictionsProvider);
    ref.invalidate(cycleHistoryProvider);
    ref.invalidate(cycleHistoryProvider((page: 1, limit: 50)));
    ref.invalidate(cycleHistoryProvider((page: 1, limit: 100)));
    try {
      await ref.read(homeDataProvider.future);
    } catch (_) {}
    try {
      await ref.read(cycleCurrentProvider.future);
    } catch (_) {}
    try {
      await ref.read(cyclePredictionsProvider.future);
    } catch (_) {}
    try {
      await ref.read(cycleHistoryProvider((page: 1, limit: 50)).future);
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All cycles cleared.')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not clear cycles: $e')),
      );
    }
  }
}

String _calendarKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

Set<String> _actualPeriodDays(
  List<Map<String, dynamic>> periods,
  DateTime month,
) {
  final result = <String>{};
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  for (final row in periods) {
    final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
    final end = DateTime.tryParse(row['end_date']?.toString() ?? '') ?? start;
    if (start == null || end == null) continue;
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(end.year, end.month, end.day);
    if (normalizedEnd.isBefore(normalizedStart)) continue;
    var cursor = normalizedStart.isBefore(first) ? first : normalizedStart;
    final finalDate = normalizedEnd.isAfter(last) ? last : normalizedEnd;
    while (!cursor.isAfter(finalDate) && !cursor.isAfter(last)) {
      if (!cursor.isBefore(first)) result.add(_calendarKey(cursor));
      cursor = cursor.add(const Duration(days: 1));
    }
  }
  return result;
}

int? _averageLoggedPeriodDuration(List<Map<String, dynamic>> periods) {
  final durations = <int>[];
  for (final row in periods) {
    final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
    final end = DateTime.tryParse(row['end_date']?.toString() ?? '');
    if (start == null || end == null) continue;
    final duration =
        DateTime(
          end.year,
          end.month,
          end.day,
        ).difference(DateTime(start.year, start.month, start.day)).inDays +
        1;
    if (duration > 0 && duration <= 20) durations.add(duration);
  }
  if (durations.isEmpty) return null;
  return (durations.reduce((a, b) => a + b) / durations.length).round();
}

Set<String> _predictedCalendarDays(
  HomeData data,
  DateTime month,
  int? periodDuration,
) {
  final last = data.lastPeriod;
  final length = data.cycleLength;
  if (last == null || length == null || length < 18) return {};
  final first = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 0);
  final today = DateUtils.dateOnly(DateTime.now());
  final result = <String>{};
  for (var cycle = 1; cycle <= 36; cycle++) {
    final start = DateTime(
      last.year,
      last.month,
      last.day,
    ).add(Duration(days: cycle * length));
    if (start.isAfter(end)) break;
    if (start.isBefore(today)) continue;
    final count = periodDuration ?? 1;
    for (var day = 0; day < count; day++) {
      final date = start.add(Duration(days: day));
      if (!date.isBefore(first) && !date.isAfter(end))
        result.add(_calendarKey(date));
    }
  }
  return result;
}

Set<String> _fertileCalendarDays(HomeData data, DateTime month) {
  final last = data.lastPeriod;
  final length = data.cycleLength;
  if (last == null || length == null || length < 18) return {};
  final first = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 0);
  final today = DateUtils.dateOnly(DateTime.now());
  final result = <String>{};
  for (var cycle = 0; cycle <= 36; cycle++) {
    final start = DateTime(
      last.year,
      last.month,
      last.day,
    ).add(Duration(days: cycle * length));
    final fertileStart = start.add(Duration(days: length - 20));
    final fertileEnd = start.add(Duration(days: length - 14));
    if (fertileStart.isAfter(end)) break;
    for (
      var day = 0;
      day <= fertileEnd.difference(fertileStart).inDays;
      day++
    ) {
      final date = fertileStart.add(Duration(days: day));
      if (!date.isBefore(first) && !date.isAfter(end) && !date.isBefore(today))
        result.add(_calendarKey(date));
    }
  }
  return result;
}

Set<String> _ovulationCalendarDays(HomeData data, DateTime month) {
  final last = data.lastPeriod;
  final length = data.cycleLength;
  if (last == null || length == null || length < 18) return {};
  final first = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 0);
  final today = DateUtils.dateOnly(DateTime.now());
  final result = <String>{};
  for (var cycle = 0; cycle <= 36; cycle++) {
    final start = DateTime(
      last.year,
      last.month,
      last.day,
    ).add(Duration(days: cycle * length));
    final date = start.add(Duration(days: length - 15));
    if (date.isAfter(end)) break;
    if (!date.isBefore(first) && !date.isBefore(today))
      result.add(_calendarKey(date));
  }
  return result;
}

class _CalendarHero extends StatelessWidget {
  const _CalendarHero();
  @override
  Widget build(BuildContext context) => Container(
    height: 142,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFEAF1), Color(0xFFF2E9FA), Color(0xFFE9ECFA)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .09),
          blurRadius: 20,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _CalendarHeroPainter()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 17, 122, 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A GENTLE LOOK AHEAD',
                style: TextStyle(
                  color: _plum,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'My Cycle\nCalendar',
                style: TextStyle(
                  color: _ink,
                  fontSize: 23,
                  height: 1.08,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.55,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                DateFormat('EEEE, MMMM d').format(DateTime.now()),
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CalendarHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final moonCenter = Offset(size.width * .79, size.height * .42);
    canvas.drawCircle(
      moonCenter,
      43,
      Paint()..color = Colors.white.withValues(alpha: .36),
    );
    final moon = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFFEFF), Color(0xFFDCCCEB)],
      ).createShader(Rect.fromCircle(center: moonCenter, radius: 27));
    canvas.drawCircle(moonCenter, 27, moon);
    canvas.drawCircle(
      moonCenter.translate(10, -8),
      25,
      Paint()..color = const Color(0xFFEFEAF8),
    );
    final sparkle = Paint()
      ..color = const Color(0xFFB49AC8)
      ..strokeWidth = 1;
    for (final p in [
      Offset(size.width * .62, .22 * size.height),
      Offset(.95 * size.width, .24 * size.height),
      Offset(.93 * size.width, .70 * size.height),
    ]) {
      canvas.drawCircle(p, 1.7, sparkle);
      canvas.drawLine(p.translate(-4, 0), p.translate(4, 0), sparkle);
      canvas.drawLine(p.translate(0, -4), p.translate(0, 4), sparkle);
    }
    final butterfly = Offset(size.width * .68, size.height * .70);
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: butterfly.translate(side * 4, 0),
          width: 7,
          height: 10,
        ),
        Paint()
          ..color = side < 0
              ? const Color(0xFFE8ADC4)
              : const Color(0xFFC7B2DF),
      );
    }
    canvas.drawLine(
      butterfly.translate(0, -4),
      butterfly.translate(0, 5),
      Paint()
        ..color = _plum
        ..strokeWidth = 1,
    );
    final flower = Offset(size.width * .86, size.height * .80);
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.translate(flower.dx, flower.dy);
      canvas.rotate(i * math.pi * 2 / 5);
      canvas.drawOval(
        const Rect.fromLTWH(-3.5, -14, 7, 12),
        Paint()..color = const Color(0xFFE7B3C8).withValues(alpha: .85),
      );
      canvas.restore();
    }
    canvas.drawCircle(flower, 3.5, Paint()..color = const Color(0xFFFFDDA3));
  }

  @override
  bool shouldRepaint(covariant _CalendarHeroPainter oldDelegate) => false;
}

class _CalendarMonthCard extends StatelessWidget {
  const _CalendarMonthCard({
    required this.month,
    required this.selected,
    required this.actualDays,
    required this.predictedDays,
    required this.fertileDays,
    required this.ovulationDays,
    required this.loggedDates,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
  });
  final DateTime month, selected;
  final Set<String> actualDays,
      predictedDays,
      fertileDays,
      ovulationDays,
      loggedDates;
  final VoidCallback onPrevious, onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday - 1;
    return _WellnessCard(
      colors: const [Color(0xFFFFFBFD), Color(0xFFF9F5FC), Color(0xFFFFF9FB)],
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 15),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                visualDensity: VisualDensity.compact,
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded, color: _plum),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    DateFormat('MMMM yyyy').format(month),
                    key: ValueKey('${month.year}-${month.month}'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                visualDensity: VisualDensity.compact,
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded, color: _plum),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              for (final label in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: GridView.builder(
              key: ValueKey('${month.year}-${month.month}'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 42,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 43,
              ),
              itemBuilder: (context, index) {
                final date = first.add(Duration(days: index - leading));
                final key = _calendarKey(date);
                return _CalendarDateCell(
                  date: date,
                  inMonth: date.month == month.month,
                  selected: DateUtils.isSameDay(date, selected),
                  today: DateUtils.isSameDay(date, DateTime.now()),
                  actualPeriod: actualDays.contains(key),
                  predictedPeriod: predictedDays.contains(key),
                  fertile: fertileDays.contains(key),
                  ovulation: ovulationDays.contains(key),
                  logged: loggedDates.contains(key),
                  onTap: () => onSelect(date),
                );
              },
            ),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _CalendarLegend(color: Color(0xFFD984A5), label: 'Logged period'),
              _CalendarLegend(color: Color(0xFFE4B7C9), label: 'Predicted'),
              _CalendarLegend(
                color: Color(0xFFC4AFE0),
                label: 'Fertile window',
              ),
              _CalendarLegend(color: Color(0xFFE7B55E), label: 'Ovulation'),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Predictions are estimates · your logged dates are shown as recorded',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _CalendarDateCell extends StatelessWidget {
  const _CalendarDateCell({
    required this.date,
    required this.inMonth,
    required this.selected,
    required this.today,
    required this.actualPeriod,
    required this.predictedPeriod,
    required this.fertile,
    required this.ovulation,
    required this.logged,
    required this.onTap,
  });
  final DateTime date;
  final bool inMonth,
      selected,
      today,
      actualPeriod,
      predictedPeriod,
      fertile,
      ovulation,
      logged;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fill = actualPeriod
        ? const Color(0xFFD984A5)
        : selected
        ? const Color(0xFFEDE2F5)
        : fertile
        ? const Color(0xFFF0E9F8)
        : Colors.transparent;
    final textColor = actualPeriod
        ? Colors.white
        : inMonth
        ? _ink
        : const Color(0xFFC6BAC8);
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${DateFormat('EEEE, MMMM d').format(date)}${actualPeriod
              ? ', logged period'
              : predictedPeriod
              ? ', predicted period estimate'
              : fertile
              ? ', fertile window estimate'
              : ''}${logged ? ', tracking entry saved' : ''}',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Center(
          child: SizedBox(
            width: 37,
            height: 37,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill,
                    border: today && !actualPeriod
                        ? Border.all(color: _rose, width: 1.4)
                        : null,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: _rose.withValues(alpha: .18),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
                if (predictedPeriod && !actualPeriod)
                  CustomPaint(
                    size: const Size(35, 35),
                    painter: _DashedCirclePainter(
                      color: const Color(0xFFD88CA8),
                    ),
                  ),
                if (ovulation)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: CustomPaint(
                      size: const Size(9, 9),
                      painter: _TinyBloomPainter(),
                    ),
                  ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: selected || today || actualPeriod
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                    if (logged && !selected)
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: actualPeriod ? Colors.white : _plum,
                        ),
                      ),
                  ],
                ),
                if (selected && !actualPeriod)
                  IgnorePointer(
                    child: CustomPaint(
                      size: const Size(37, 37),
                      painter: _SelectedDayPainter(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    for (var i = 0; i < 12; i++)
      canvas.drawArc(
        rect.deflate(1),
        i * math.pi / 6,
        math.pi / 14,
        false,
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SelectedDayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 - 1,
      Paint()
        ..color = _rose
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _SelectedDayPainter oldDelegate) => false;
}

class _TinyBloomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 5; i++) {
      final a = i * math.pi * 2 / 5;
      canvas.drawCircle(
        center + Offset(math.cos(a) * 2.2, math.sin(a) * 2.2),
        1.7,
        Paint()..color = const Color(0xFFE8B95F),
      );
    }
    canvas.drawCircle(center, 1.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TinyBloomPainter oldDelegate) => false;
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (label == 'Predicted')
        CustomPaint(
          size: const Size(13, 13),
          painter: _DashedCirclePainter(color: color),
        )
      else
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: .72),
          ),
        ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: _muted, fontSize: 9)),
    ],
  );
}

class _CalendarDayDetails extends StatelessWidget {
  const _CalendarDayDetails({
    super.key,
    required this.date,
    required this.data,
    required this.log,
    required this.actualPeriod,
    required this.predictedPeriod,
    required this.fertile,
    required this.ovulation,
  });
  final DateTime date;
  final HomeData data;
  final Map<String, dynamic>? log;
  final bool actualPeriod, predictedPeriod, fertile, ovulation;
  @override
  Widget build(BuildContext context) {
    final start = _cycleStartForDate(data.periods, date);
    final day = start == null
        ? null
        : DateTime(date.year, date.month, date.day)
                  .difference(DateTime(start.year, start.month, start.day))
                  .inDays +
              1;
    final phase = day != null && data.cycleLength != null
        ? _phase(day, data.cycleLength)
        : 'Cycle phase unavailable';
    final symptoms =
        (log?['symptoms'] as List?)
            ?.map((value) => value.toString())
            .toList() ??
        const <String>[];
    final journal = log?['journal']?.toString().trim();
    final isFuture = DateUtils.dateOnly(
      date,
    ).isAfter(DateUtils.dateOnly(DateTime.now()));
    final status = actualPeriod
        ? 'Logged period'
        : predictedPeriod
        ? 'Predicted period · estimate'
        : ovulation
        ? 'Ovulation estimate'
        : fertile
        ? 'Fertile window · estimate'
        : 'No cycle marker for this day';
    return _WellnessCard(
      colors: actualPeriod
          ? const [Color(0xFFFFEEF3), Color(0xFFFFFBFD)]
          : const [Color(0xFFF7F1FB), Color(0xFFFFFBFC), Color(0xFFFFF5F7)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE3EC), Color(0xFFEAE1F5)],
                  ),
                ),
                child: Center(
                  child: ovulation
                      ? const Icon(
                          Icons.local_florist_rounded,
                          color: Color(0xFFD09A42),
                          size: 20,
                        )
                      : Icon(
                          actualPeriod
                              ? Icons.water_drop_rounded
                              : Icons.nights_stay_rounded,
                          color: actualPeriod ? _rose : _plum,
                          size: 20,
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM d').format(date),
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      status,
                      style: const TextStyle(
                        color: _plum,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (day != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .76),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Day $day',
                    style: const TextStyle(
                      color: _plum,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _CalendarDetailLine(
            icon: Icons.brightness_2_rounded,
            label: 'Cycle phase',
            value: phase,
          ),
          _CalendarDetailLine(
            icon: Icons.mood_rounded,
            label: 'Mood',
            value: log?['mood']?.toString() ?? 'Not logged',
          ),
          _CalendarDetailLine(
            icon: Icons.favorite_border_rounded,
            label: 'Symptoms',
            value: symptoms.isEmpty ? 'None recorded' : symptoms.join(' · '),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .68),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_stories_rounded, color: _rose, size: 17),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    journal?.isNotEmpty == true
                        ? journal!
                        : 'No diary note saved for this day yet.',
                    maxLines: 3,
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
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: isFuture || data.userId == null
                  ? null
                  : () => _openCalendarDayEditor(context, data, date, log),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEDE4F5),
                foregroundColor: _plum,
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: Text(
                isFuture
                    ? 'Daily tracking opens on that day'
                    : data.userId == null
                    ? 'Sign in to add tracking'
                    : log == null
                    ? 'Add this day’s tracking'
                    : 'Update this day’s tracking',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

DateTime? _cycleStartForDate(
  List<Map<String, dynamic>> periods,
  DateTime date,
) {
  DateTime? best;
  for (final row in periods) {
    final parsed = DateTime.tryParse(row['start_date']?.toString() ?? '');
    if (parsed == null) continue;
    final start = DateTime(parsed.year, parsed.month, parsed.day);
    if (!start.isAfter(date) && (best == null || start.isAfter(best)))
      best = start;
  }
  return best;
}

void _openCalendarDayEditor(
  BuildContext context,
  HomeData data,
  DateTime date,
  Map<String, dynamic>? log,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .86,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
            children: [
              Center(
                child: Container(
                  width: 37,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCCFE1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                DateFormat('MMMM d · yyyy').format(date),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _DailyCheckIn(
                userId: data.userId,
                initial: log ?? const {},
                logDate: date,
              ),
              const SizedBox(height: 10),
              _JournalCard(
                userId: data.userId,
                initial: log?['journal']?.toString(),
                logDate: date,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CalendarDetailLine extends StatelessWidget {
  const _CalendarDetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, color: _rose, size: 15),
        const SizedBox(width: 7),
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CalendarInsights extends StatelessWidget {
  const _CalendarInsights({required this.data});
  final HomeData data;
  @override
  Widget build(BuildContext context) {
    final length = data.cycleLength;
    final last = data.lastPeriod;
    final next = last != null && length != null && length >= 18
        ? last.add(Duration(days: length))
        : null;
    final latestDuration = _averageLoggedPeriodDuration(data.periods);
    final latestStart = last;
    final currentDay = data.cycleDay;
    final cards = [
      (
        Icons.donut_large_rounded,
        'CURRENT CYCLE',
        currentDay == null ? 'Not available' : 'Day $currentDay',
        'From your latest period start',
      ),
      (
        Icons.event_rounded,
        'NEXT PERIOD',
        next == null ? 'Not estimated' : DateFormat('MMM d').format(next),
        'An estimate from your average',
      ),
      (
        Icons.autorenew_rounded,
        'AVERAGE LENGTH',
        length == null ? 'Not set' : '$length days',
        'From your cycle settings',
      ),
      (
        Icons.spa_rounded,
        'LAST PERIOD',
        latestStart == null
            ? 'No history yet'
            : DateFormat('MMM d').format(latestStart),
        latestDuration == null
            ? 'Dates as recorded'
            : '$latestDuration-day average duration',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 9),
          child: Text(
            'Your cycle at a glance',
            style: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 570 ? 4 : 2;
            return GridView.count(
              crossAxisCount: columns,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: columns == 4 ? 1.42 : 1.55,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < cards.length; i++)
                  _CalendarInsightCard(
                    icon: cards[i].$1,
                    label: cards[i].$2,
                    value: cards[i].$3,
                    hint: cards[i].$4,
                    index: i,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CalendarInsightCard extends StatelessWidget {
  const _CalendarInsightCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    required this.index,
  });
  final IconData icon;
  final String label, value, hint;
  final int index;
  @override
  Widget build(BuildContext context) {
    const gradients = [
      [Color(0xFFFFEEF3), Color(0xFFFFFBFC)],
      [Color(0xFFF1EAF8), Color(0xFFFFFBFD)],
      [Color(0xFFF6F0FA), Color(0xFFFFFCFD)],
      [Color(0xFFFFF1F3), Color(0xFFFFFBFA)],
    ];
    final color = index.isEven ? _rose : _plum;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradients[index],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 15),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 8),
          ),
        ],
      ),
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

class _HomeDashboard extends ConsumerWidget {
  const _HomeDashboard({required this.data, required this.name});
  final HomeData data;
  final String name;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(lunaAppearanceProvider);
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
    final visibleOvulation = appearance.showOvulationEstimate
        ? ovulation
        : null;
    final visibleFertileStart = appearance.showFertileEstimate
        ? fertileStart
        : null;
    final visibleFertileEnd = appearance.showFertileEstimate
        ? fertileEnd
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
              if (appearance.showFertileEstimate ||
                  appearance.showOvulationEstimate)
                _predictionRow(
                  visibleFertileStart,
                  visibleFertileEnd,
                  visibleOvulation,
                ),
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
              if (appearance.showWeeklyReport) ...[
                _WeeklyReport(logs: data.logs),
                const SizedBox(height: 12),
              ],
              _HistoryCard(data: data),
              const SizedBox(height: 12),
              _RemindersCard(nextPeriod: nextPeriod),
              const SizedBox(height: 12),
              if (appearance.showAffirmation) ...[
                _AffirmationCard(phase: phase),
                const SizedBox(height: 12),
              ],
              const _EducationCard(),
              const SizedBox(height: 12),
              _JournalCard(
                userId: data.userId,
                initial: today['journal']?.toString(),
              ),
              const SizedBox(height: 12),
              const _SexualHealthHomeCard(),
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
    child: Material(color: Colors.transparent, child: child),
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
  const _DailyCheckIn({
    required this.userId,
    required this.initial,
    this.logDate,
  });
  final String? userId;
  final Map<String, dynamic> initial;
  final DateTime? logDate;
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
        logDate: widget.logDate,
        mood: mood,
        symptoms: symptoms.toList(),
      );
      ref.invalidate(homeDataProvider);
      ref.invalidate(calendarMonthLogsProvider);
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
  const _JournalCard({required this.userId, this.initial, this.logDate});
  final String? userId;
  final String? initial;
  final DateTime? logDate;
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
        logDate: widget.logDate,
        journal: controller.text.trim(),
      );
      ref.invalidate(homeDataProvider);
      ref.invalidate(calendarMonthLogsProvider);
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
  'fertile': 'Fertile window',
  'water': 'Hydration',
  'sleep': 'Sleep',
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
    ref.read(reminderSettingsRevisionProvider.notifier).state++;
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
  Widget build(BuildContext context) {
    ref.listen(reminderSettingsRevisionProvider, (previous, next) {
      if (previous != next) _load();
    });
    return _Card(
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
                  child: Text(
                    times[key]!,
                    style: const TextStyle(color: _plum),
                  ),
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

Future<void> _copyDiagnostics(BuildContext context, String diagnostics) async {
  try {
    await Clipboard.setData(ClipboardData(text: diagnostics));
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Safe diagnostics copied.')));
    }
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not copy diagnostics.')),
      );
    }
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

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

class _SexualHealthHomeCard extends ConsumerWidget {
  const _SexualHealthHomeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(sexualHealthTodayProvider);
    final has = today.valueOrNull?['hasCheckIn'] == true;
    final date = (today.valueOrNull?['data'] as Map?)?['date']?.toString();
    return GestureDetector(
      onTap: () => context.push(AppRoutes.sexualHealth),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF0F4), Color(0xFFFFFCFD)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF755B88).withValues(alpha: .12)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF755B88).withValues(alpha: .04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF4ECF8),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.favorite_border,
                color: Color(0xFF755B88),
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sexual health',
                    style: TextStyle(
                      color: Color(0xFF49364F),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    has ? 'Last check-in: ${date ?? 'today'}' : 'Add a private check-in',
                    style: const TextStyle(
                      color: Color(0xFF8C7C90),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF8C7C90),
            ),
          ],
        ),
      ),
    );
  }
}
