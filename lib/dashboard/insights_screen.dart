import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_repository.dart';
import 'backend_insights_section.dart';
import 'health_patterns_section.dart';
import '../backend/backend_providers.dart';
import '../routing/app_routes.dart';
import 'package:go_router/go_router.dart';

const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

final _insightsWaterGoalProvider = FutureProvider<int>((ref) async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getInt('luna_water_goal') ?? 8;
});

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _days = 7;
  int _phaseIndex = 0;

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(homeDataProvider);
    if (result.hasError && !result.hasValue) {
      return _InsightsError(
        message: result.error is HomeDataLoadFailure
            ? (result.error! as HomeDataLoadFailure).userMessage
            : 'Your saved wellness details could not load. Please try again.',
        onRetry: () => ref.invalidate(homeDataProvider),
      );
    }
    if (!result.hasValue) {
      return const Center(child: CircularProgressIndicator(color: _rose));
    }
    final data = result.requireValue;
    final goal = ref.watch(_insightsWaterGoalProvider);
    return goal.when(
      loading: () => _InsightsContent(
        data: data,
        days: _days,
        phaseIndex: _phaseIndex,
        onDaysChanged: (value) => setState(() => _days = value),
        onPhaseChanged: (value) => setState(() => _phaseIndex = value),
        waterGoal: 8,
      ),
      error: (_, _) => _InsightsContent(
        data: data,
        days: _days,
        phaseIndex: _phaseIndex,
        onDaysChanged: (value) => setState(() => _days = value),
        onPhaseChanged: (value) => setState(() => _phaseIndex = value),
        waterGoal: 8,
      ),
      data: (value) => _InsightsContent(
        data: data,
        days: _days,
        phaseIndex: _phaseIndex,
        onDaysChanged: (value) => setState(() => _days = value),
        onPhaseChanged: (value) => setState(() => _phaseIndex = value),
        waterGoal: value,
      ),
    );
  }
}

class _InsightsContent extends StatelessWidget {
  const _InsightsContent({
    required this.data,
    required this.days,
    required this.phaseIndex,
    required this.onDaysChanged,
    required this.onPhaseChanged,
    required this.waterGoal,
  });
  final HomeData data;
  final int days;
  final int phaseIndex;
  final ValueChanged<int> onDaysChanged;
  final ValueChanged<int> onPhaseChanged;
  final int waterGoal;

  @override
  Widget build(BuildContext context) {
    final windowLogs = _logsInWindow(data.logs, days);
    final previous = _previousStarts(data.periods);
    final moodCounts = _moodCounts(windowLogs);
    final symptomCounts = _symptomCounts(windowLogs);
    final sleepLogs = _numberSeries(windowLogs, 'sleep_hours');
    final energyLogs = _numberSeries(windowLogs, 'energy_level');
    final waterLogs = _numberSeries(windowLogs, 'water_glasses');
    final qualityCounts = _valueCounts(windowLogs, 'sleep_quality');
    final periodName = days == 7 ? 'This week' : 'This month';

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
            children: [
              const _InsightsHero(),
              const SizedBox(height: 17),
              const BackendInsightsSection(),
              const SizedBox(height: 16),
              const HealthPatternsSection(),
              const SizedBox(height: 16),
              const PeriodSupportInsightsSection(),
              const SizedBox(height: 16),
              _RangeSelector(days: days, onChanged: onDaysChanged),
              const SizedBox(height: 13),
              _MoodInsightsCard(
                counts: moodCounts,
                recentLogs: data.logs,
                periodName: periodName,
              ),
              const SizedBox(height: 10),
              _SymptomsInsightsCard(
                counts: symptomCounts,
                periodName: periodName,
              ),
              const SizedBox(height: 16),
              _SectionHeading(
                title: 'Gentle wellness patterns',
                trailing: periodName,
              ),
              const SizedBox(height: 9),
              _WellnessAnalyticsCard(
                days: days,
                water: waterLogs,
                sleep: sleepLogs,
                energy: energyLogs,
                qualities: qualityCounts,
                goal: waterGoal,
              ),
              const SizedBox(height: 15),
              _MonthlyReportCard(
                days: days,
                logs: windowLogs,
                moodCounts: moodCounts,
                sleep: sleepLogs,
                water: waterLogs,
                waterGoal: waterGoal,
                periodName: periodName,
              ),
              const SizedBox(height: 15),
              _CycleEducationCard(
                phaseIndex: phaseIndex,
                onChanged: onPhaseChanged,
                currentPhase: _currentPhase(data.cycleDay, data.cycleLength),
              ),
              const SizedBox(height: 14),
              _PreviousCycleCard(starts: previous),
              const SizedBox(height: 10),
              const Text(
                'Cycle projections are estimates from your saved history. They can vary and are not contraception advice.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 9, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CyclePoint {
  const _CyclePoint(this.start, this.days);
  final DateTime start;
  final int days;
}

class _WellnessPoint {
  const _WellnessPoint(this.date, this.value);
  final DateTime date;
  final double value;
}

List<DateTime> _previousStarts(List<Map<String, dynamic>> periods) {
  final starts =
      periods
          .map((row) => DateTime.tryParse(row['start_date']?.toString() ?? ''))
          .whereType<DateTime>()
          .map((date) => DateTime(date.year, date.month, date.day))
          .toSet()
          .toList()
        ..sort();
  return starts;
}

List<_CyclePoint> _cycleLengthSeries(List<Map<String, dynamic>> periods) {
  final starts = _previousStarts(periods);
  final points = <_CyclePoint>[];
  for (var i = 1; i < starts.length; i++) {
    final days = starts[i].difference(starts[i - 1]).inDays;
    if (days > 0) points.add(_CyclePoint(starts[i], days));
  }
  return points;
}

List<_CyclePoint> _periodLengthSeries(List<Map<String, dynamic>> periods) {
  final points = <_CyclePoint>[];
  for (final row in periods) {
    final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
    final end = DateTime.tryParse(row['end_date']?.toString() ?? '');
    if (start == null || end == null) continue;
    final days =
        DateTime(
          end.year,
          end.month,
          end.day,
        ).difference(DateTime(start.year, start.month, start.day)).inDays +
        1;
    if (days > 0) points.add(_CyclePoint(start, days));
  }
  points.sort((a, b) => a.start.compareTo(b.start));
  return points;
}

List<Map<String, dynamic>> _logsInWindow(
  List<Map<String, dynamic>> logs,
  int days,
) {
  final start = DateUtils.dateOnly(
    DateTime.now().subtract(Duration(days: days - 1)),
  );
  return logs.where((row) {
    final date = DateTime.tryParse(row['log_date']?.toString() ?? '');
    return date != null && !DateUtils.dateOnly(date).isBefore(start);
  }).toList();
}

double _average(List<num> values) => values.isEmpty
    ? 0
    : values.fold<double>(0, (sum, value) => sum + value) / values.length;

Map<String, int> _moodCounts(List<Map<String, dynamic>> logs) =>
    _valueCounts(logs, 'mood');

Map<String, int> _valueCounts(List<Map<String, dynamic>> logs, String key) {
  final counts = <String, int>{};
  for (final row in logs) {
    final value = row[key]?.toString().trim();
    if (value != null && value.isNotEmpty)
      counts.update(value, (n) => n + 1, ifAbsent: () => 1);
  }
  return counts;
}

Map<String, int> _symptomCounts(List<Map<String, dynamic>> logs) {
  final counts = <String, int>{};
  for (final row in logs) {
    final symptoms = row['symptoms'];
    if (symptoms is! List) continue;
    for (final item in symptoms) {
      final value = item.toString().trim();
      if (value.isNotEmpty)
        counts.update(value, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return counts;
}

List<_WellnessPoint> _numberSeries(
  List<Map<String, dynamic>> logs,
  String key,
) {
  final points = <_WellnessPoint>[];
  for (final row in logs) {
    final date = DateTime.tryParse(row['log_date']?.toString() ?? '');
    final value = row[key];
    if (date != null && value is num) {
      points.add(_WellnessPoint(date, value.toDouble()));
    }
  }
  points.sort((a, b) => a.date.compareTo(b.date));
  return points;
}

String? _currentPhase(int? day, int? length) {
  if (day == null || length == null || day < 1 || day > length) return null;
  if (day <= 5) return 'Menstrual';
  if (day < length - 14) return 'Follicular';
  if (day <= length - 12) return 'Ovulation';
  return 'Luteal';
}

class _InsightsHero extends StatelessWidget {
  const _InsightsHero();
  @override
  Widget build(BuildContext context) => Container(
    height: 156,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFE8F0), Color(0xFFF2E9FB), Color(0xFFE9ECFA)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .09),
          blurRadius: 21,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _InsightsHeroPainter()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(19, 16, 137, 15),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR PATTERNS, GENTLY',
                style: TextStyle(
                  color: _plum,
                  fontSize: 8,
                  letterSpacing: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Your Wellness\nJourney',
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  height: 1.08,
                  letterSpacing: -.55,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Discover your body’s patterns.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _insightMessage(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _plum,
                  fontSize: 9,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  String _insightMessage() {
    const messages = [
      'Every note helps you understand your rhythm.',
      'Curiosity can be a gentle kind of care.',
      'Patterns grow one check-in at a time.',
    ];
    return messages[DateUtils.dateOnly(
          DateTime.now(),
        ).difference(DateTime(2024)).inDays %
        messages.length];
  }
}

class _InsightsHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final moon = Offset(size.width * .78, size.height * .42);
    canvas.drawCircle(
      moon,
      43,
      Paint()..color = Colors.white.withValues(alpha: .35),
    );
    canvas.drawCircle(
      moon,
      26,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFEFF), Color(0xFFD9C7EC)],
        ).createShader(Rect.fromCircle(center: moon, radius: 26)),
    );
    canvas.drawCircle(
      moon.translate(10, -8),
      24,
      Paint()..color = const Color(0xFFEFEAF8),
    );
    final sparkle = Paint()
      ..color = const Color(0xFFB99ACF)
      ..strokeWidth = 1;
    for (final point in [
      Offset(size.width * .60, size.height * .20),
      Offset(size.width * .95, size.height * .21),
      Offset(size.width * .93, size.height * .64),
    ]) {
      canvas.drawCircle(point, 1.7, sparkle);
      canvas.drawLine(point.translate(-3, 0), point.translate(3, 0), sparkle);
      canvas.drawLine(point.translate(0, -3), point.translate(0, 3), sparkle);
    }
    final butterfly = Offset(size.width * .67, size.height * .78);
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(-4, -1), width: 7, height: 9),
      Paint()..color = const Color(0xFFE4AFC4),
    );
    canvas.drawOval(
      Rect.fromCenter(center: butterfly.translate(4, -1), width: 7, height: 9),
      Paint()..color = const Color(0xFFCAB9E0),
    );
    canvas.drawLine(
      butterfly.translate(0, -4),
      butterfly.translate(0, 5),
      Paint()
        ..color = _plum
        ..strokeWidth = 1,
    );
    final flower = Offset(size.width * .86, size.height * .82);
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(flower.dx, flower.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        const Rect.fromLTWH(-3.5, -13, 7, 11),
        Paint()..color = const Color(0xFFE8B1C7).withValues(alpha: .84),
      );
      canvas.restore();
    }
    canvas.drawCircle(flower, 3.5, Paint()..color = const Color(0xFFFFD99B));
  }

  @override
  bool shouldRepaint(covariant _InsightsHeroPainter oldDelegate) => false;
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.trailing});
  final String title, trailing;
  @override
  Widget build(BuildContext context) => Row(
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
          trailing,
          textAlign: TextAlign.right,
          style: const TextStyle(color: _muted, fontSize: 9),
        ),
      ),
    ],
  );
}

class CycleHistoryCard extends StatelessWidget {
  const CycleHistoryCard({super.key, required this.periods});
  final List<Map<String, dynamic>> periods;
  @override
  Widget build(BuildContext context) {
    final cycleLengths = _cycleLengthSeries(periods);
    final periodLengths = _periodLengthSeries(periods);
    return _InsightsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cycle length',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Days between your saved period starts',
            style: TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 9),
          if (cycleLengths.isEmpty)
            const _InsightsEmptyState(
              message:
                  'Cycle history will appear when you have more saved period starts.',
            )
          else
            _CycleTrendChart(points: cycleLengths, color: _plum, unit: 'days'),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1EAF2)),
          const SizedBox(height: 10),
          const Text(
            'Period duration',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Length from recorded start and end dates',
            style: TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 9),
          if (periodLengths.length < 2)
            const _InsightsEmptyState(
              message:
                  'Duration trends need at least two saved periods with end dates.',
            )
          else
            _CycleTrendChart(points: periodLengths, color: _rose, unit: 'days'),
        ],
      ),
    );
  }
}

class _CycleTrendChart extends StatelessWidget {
  const _CycleTrendChart({
    required this.points,
    required this.color,
    required this.unit,
  });
  final List<_CyclePoint> points;
  final Color color;
  final String unit;
  @override
  Widget build(BuildContext context) {
    final visible = points.length > 8
        ? points.sublist(points.length - 8)
        : points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${visible.last.days} $unit most recently recorded',
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => SizedBox(
            height: 102,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(
                values: visible.map((p) => p.days.toDouble()).toList(),
                color: color,
                progress: progress,
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final point in visible)
              Text(
                DateFormat('MMM d').format(point.start),
                style: const TextStyle(color: _muted, fontSize: 7.5),
              ),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.values,
    required this.color,
    required this.progress,
  });
  final List<double> values;
  final Color color;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final span = math.max(1.0, high - low);
    final left = 10.0,
        right = size.width - 10,
        top = 10.0,
        bottom = size.height - 12;
    final line = Paint()
      ..color = const Color(0xFFEFE8F0)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = top + (bottom - top) * i / 2;
      canvas.drawLine(Offset(left, y), Offset(right, y), line);
    }
    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? (left + right) / 2
          : left + (right - left) * i / (values.length - 1);
      final y = bottom - (values[i] - low) / span * (bottom - top - 8) - 4;
      pts.add(Offset(x, y));
    }
    final shown = (pts.length * progress).ceil().clamp(1, pts.length);
    final visible = pts.take(shown).toList();
    final path = Path()..moveTo(visible.first.dx, visible.first.dy);
    for (var i = 1; i < visible.length; i++) {
      final prev = visible[i - 1], current = visible[i];
      final middle = (prev.dx + current.dx) / 2;
      path.cubicTo(middle, prev.dy, middle, current.dy, current.dx, current.dy);
    }
    if (visible.length > 1) {
      final area = Path.from(path)
        ..lineTo(visible.last.dx, bottom)
        ..lineTo(visible.first.dx, bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: .17),
              color.withValues(alpha: .01),
            ],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round,
    );
    for (final point in visible) {
      canvas.drawCircle(point, 4, Paint()..color = Colors.white);
      canvas.drawCircle(point, 2.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.progress != progress;
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.days, required this.onChanged});
  final int days;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wellness patterns',
              style: TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'A view of what you’ve logged',
              style: TextStyle(color: _muted, fontSize: 9),
            ),
          ],
        ),
      ),
      SegmentedButton<int>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 9),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? _plum : _muted,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? const Color(0xFFEDE3F5)
                : Colors.white,
          ),
        ),
        segments: const [
          ButtonSegment(value: 7, label: Text('Week')),
          ButtonSegment(value: 30, label: Text('Month')),
        ],
        selected: {days},
        onSelectionChanged: (values) => onChanged(values.first),
      ),
    ],
  );
}

class _MoodInsightsCard extends StatelessWidget {
  const _MoodInsightsCard({
    required this.counts,
    required this.recentLogs,
    required this.periodName,
  });
  final Map<String, int> counts;
  final List<Map<String, dynamic>> recentLogs;
  final String periodName;
  @override
  Widget build(BuildContext context) {
    final moodTotal = counts.values.fold<int>(0, (sum, count) => sum + count);
    final week = _logsInWindow(recentLogs, 7);
    final byDay = {
      for (final row in week)
        row['log_date']?.toString(): row['mood']?.toString(),
    };
    final dates = List.generate(
      7,
      (i) => DateUtils.dateOnly(DateTime.now().subtract(Duration(days: 6 - i))),
    );
    return _InsightsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Mood, with room for every feeling',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                periodName,
                style: const TextStyle(color: _muted, fontSize: 8),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Only moods you chose are included.',
            style: TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 10),
          if (moodTotal == 0)
            const _InsightsEmptyState(
              message:
                  'Mood patterns will appear after you save a few check-ins.',
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 105,
                  height: 105,
                  child: CustomPaint(
                    painter: _DonutPainter(
                      values: counts.values.toList(),
                      colors: counts.keys.map(_moodColor).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      for (final item
                          in counts.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                        _CountLegend(
                          color: _moodColor(item.key),
                          label: item.key,
                          count: item.value,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 13),
          const Text(
            'Your last seven days',
            style: TextStyle(
              color: _ink,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final date in dates)
                _MoodDayDot(date: date, mood: byDay[_dateKey(date)]),
            ],
          ),
        ],
      ),
    );
  }
}

String _dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

Color _moodColor(String mood) => switch (mood.toLowerCase()) {
  'happy' || 'great' || 'energetic' => const Color(0xFFE2A95F),
  'good' || 'calm' => const Color(0xFFD887A6),
  'okay' => const Color(0xFFAA8BC6),
  'sad' || 'low' || 'tired' => const Color(0xFF9C9BC5),
  'anxious' || 'uneasy' => const Color(0xFFB9A6CF),
  'irritated' => const Color(0xFFD57E95),
  _ => const Color(0xFFC8B7CD),
};

class _MoodDayDot extends StatelessWidget {
  const _MoodDayDot({required this.date, required this.mood});
  final DateTime date;
  final String? mood;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        DateFormat('E').format(date),
        style: const TextStyle(color: _muted, fontSize: 7.5),
      ),
      const SizedBox(height: 4),
      Container(
        width: 29,
        height: 29,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: mood == null
              ? const Color(0xFFF6F1F6)
              : _moodColor(mood!).withValues(alpha: .18),
          border: Border.all(
            color: mood == null
                ? const Color(0xFFECE4ED)
                : _moodColor(mood!).withValues(alpha: .5),
          ),
        ),
        child: Center(
          child: mood == null
              ? const Text('·', style: TextStyle(color: _muted))
              : CustomPaint(
                  size: const Size(21, 21),
                  painter: _MiniMoodPainter(color: _moodColor(mood!)),
                ),
        ),
      ),
    ],
  );
}

class _MiniMoodPainter extends CustomPainter {
  const _MiniMoodPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 8, Paint()..color = color);
    final eye = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c.translate(-3, -1), 1, eye);
    canvas.drawCircle(c.translate(3, -1), 1, eye);
    canvas.drawArc(
      Rect.fromCenter(center: c.translate(0, 2), width: 6, height: 4),
      .1,
      math.pi - .2,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniMoodPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});
  final List<int> values;
  final List<Color> colors;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    final rect = Offset.zero & size;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = math.pi * 2 * values[i] / total;
      canvas.drawArc(
        rect.deflate(8),
        start,
        sweep,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.round,
      );
      start += sweep + .025;
    }
    final text = TextPainter(
      text: TextSpan(
        text: '$total',
        style: const TextStyle(
          color: _ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      size.center(Offset.zero) - Offset(text.width / 2, text.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class _CountLegend extends StatelessWidget {
  const _CountLegend({
    required this.color,
    required this.label,
    required this.count,
  });
  final Color color;
  final String label;
  final int count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            color: _ink,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _SymptomsInsightsCard extends StatelessWidget {
  const _SymptomsInsightsCard({required this.counts, required this.periodName});
  final Map<String, int> counts;
  final String periodName;
  @override
  Widget build(BuildContext context) {
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final visible = sorted.take(5).toList();
    final maxCount = visible.isEmpty ? 0 : visible.first.value;
    return _InsightsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Body notes you’ve recorded',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                periodName,
                style: const TextStyle(color: _muted, fontSize: 8),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'These are check-ins, not a diagnosis.',
            style: TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const _InsightsEmptyState(
              message: 'There are no symptom notes in this view yet.',
            )
          else
            for (final item in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: 94,
                      child: Text(
                        item.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _ink, fontSize: 9),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: maxCount == 0 ? 0 : item.value / maxCount,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFF2ECF4),
                          color: const Color(0xFFB89CCC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 18,
                      child: Text(
                        '${item.value}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: _plum,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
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
}

class _WellnessAnalyticsCard extends StatelessWidget {
  const _WellnessAnalyticsCard({
    required this.days,
    required this.water,
    required this.sleep,
    required this.energy,
    required this.qualities,
    required this.goal,
  });
  final int days, goal;
  final List<_WellnessPoint> water, sleep, energy;
  final Map<String, int> qualities;

  @override
  Widget build(BuildContext context) {
    final waterAvg = _average(water.map((v) => v.value).toList());
    final sleepAvg = _average(sleep.map((v) => v.value).toList());
    final energyAvg = _average(energy.map((v) => v.value).toList());
    final waterProgress = water.isEmpty || goal < 1
        ? 0.0
        : (waterAvg / goal).clamp(0.0, 1.0).toDouble();
    final qualityTotal = qualities.values.fold<int>(0, (a, b) => a + b);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _WellnessMetricCard(
                title: 'Water',
                subtitle: water.isEmpty
                    ? 'No water entries in this view'
                    : '${water.length} days logged · avg ${waterAvg.toStringAsFixed(1)} glasses',
                icon: Icons.water_drop_rounded,
                color: const Color(0xFF78AFBC),
                progress: waterProgress,
                ringLabel: water.isEmpty ? '—' : waterAvg.toStringAsFixed(1),
                body: water.isEmpty
                    ? null
                    : _TinyTrend(
                        values: water.map((v) => v.value).toList(),
                        color: const Color(0xFF78AFBC),
                      ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _WellnessMetricCard(
                title: 'Sleep',
                subtitle: sleep.isEmpty
                    ? 'No sleep entries in this view'
                    : '${sleep.length} nights · avg ${sleepAvg.toStringAsFixed(1)} h',
                icon: Icons.nights_stay_rounded,
                color: _plum,
                progress: sleep.isEmpty
                    ? 0.0
                    : (sleepAvg / 8).clamp(0.0, 1.0).toDouble(),
                ringLabel: sleep.isEmpty ? '—' : sleepAvg.toStringAsFixed(1),
                body: sleep.isEmpty
                    ? null
                    : _TinyTrend(
                        values: sleep.map((v) => v.value).toList(),
                        color: _plum,
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _WellnessMetricCard(
                title: 'Energy',
                subtitle: energy.isEmpty
                    ? 'No energy entries in this view'
                    : '${energy.length} days logged · avg ${energyAvg.toStringAsFixed(1)} / 5',
                icon: Icons.wb_sunny_rounded,
                color: _rose,
                progress: energy.isEmpty
                    ? 0.0
                    : (energyAvg / 5).clamp(0.0, 1.0).toDouble(),
                ringLabel: energy.isEmpty ? '—' : energyAvg.toStringAsFixed(1),
                body: energy.isEmpty
                    ? null
                    : _TinyTrend(
                        values: energy.map((v) => v.value).toList(),
                        color: _rose,
                      ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _SleepQualityCard(
                qualities: qualities,
                total: qualityTotal,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WellnessMetricCard extends StatelessWidget {
  const _WellnessMetricCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.progress,
    required this.ringLabel,
    required this.body,
  });
  final String title, subtitle, ringLabel;
  final IconData icon;
  final Color color;
  final double progress;
  final Widget? body;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [color.withValues(alpha: .10), Colors.white],
      ),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 46,
          child: Row(
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3.2,
                      strokeCap: StrokeCap.round,
                      backgroundColor: color.withValues(alpha: .12),
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                    Text(
                      ringLabel,
                      style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 8,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (body != null) ...[
          const SizedBox(height: 5),
          SizedBox(height: 30, child: body),
        ],
      ],
    ),
  );
}

class _TinyTrend extends StatelessWidget {
  const _TinyTrend({required this.values, required this.color});
  final List<double> values;
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 500),
    builder: (context, value, _) => CustomPaint(
      painter: _TrendPainter(values: values, color: color, progress: value),
    ),
  );
}

class _SleepQualityCard extends StatelessWidget {
  const _SleepQualityCard({required this.qualities, required this.total});
  final Map<String, int> qualities;
  final int total;
  @override
  Widget build(BuildContext context) {
    final sorted = qualities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final colors = [
      const Color(0xFF9B82B4),
      const Color(0xFFD18EAA),
      const Color(0xFF91AFC0),
      const Color(0xFFE6B66E),
    ];
    return Container(
      height: 137,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF4EFFA), Colors.white],
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bedtime_rounded, color: _plum, size: 15),
              SizedBox(width: 5),
              Text(
                'Sleep quality',
                style: TextStyle(
                  color: _plum,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (sorted.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  'No quality notes yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 8),
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < sorted.length && i < 3; i++)
                    _CountLegend(
                      color: colors[i],
                      label: sorted[i].key,
                      count: sorted[i].value,
                    ),
                ],
              ),
            ),
          if (total > 0)
            Text(
              '$total saved ratings',
              style: const TextStyle(color: _muted, fontSize: 7.5),
            ),
        ],
      ),
    );
  }
}

class _MonthlyReportCard extends StatelessWidget {
  const _MonthlyReportCard({
    required this.days,
    required this.logs,
    required this.moodCounts,
    required this.sleep,
    required this.water,
    required this.waterGoal,
    required this.periodName,
  });
  final int days, waterGoal;
  final List<Map<String, dynamic>> logs;
  final Map<String, int> moodCounts;
  final List<_WellnessPoint> sleep, water;
  final String periodName;
  @override
  Widget build(BuildContext context) {
    final mostMood = moodCounts.entries.isEmpty
        ? null
        : (moodCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first;
    final meanSleep = _average(sleep.map((p) => p.value).toList());
    final trackedWater = water.length;
    final entries = logs.where(_hasTrackingContent).length;
    final rangeDays = days;
    return _InsightsCard(
      gradient: const [Color(0xFFFFEDF3), Color(0xFFF1EAF9), Color(0xFFFFFBFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: _rose, size: 17),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'A little look at your journey',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                periodName,
                style: const TextStyle(
                  color: _plum,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'A reflection of the details you chose to save.',
            style: TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ReportPill(
                icon: Icons.check_circle_outline_rounded,
                label: 'Check-ins',
                value: '$entries',
              ),
              _ReportPill(
                icon: Icons.mood_rounded,
                label: 'Most logged mood',
                value: mostMood?.key ?? 'No mood yet',
              ),
              _ReportPill(
                icon: Icons.nights_stay_rounded,
                label: 'Average sleep',
                value: sleep.isEmpty
                    ? 'Not recorded'
                    : '${meanSleep.toStringAsFixed(1)} h',
              ),
              _ReportPill(
                icon: Icons.water_drop_outlined,
                label: 'Water tracking',
                value: '$trackedWater of $rangeDays days',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _wellnessHighlight(
                entries: entries,
                mood: mostMood?.key,
                waterDays: trackedWater,
                rangeDays: rangeDays,
                waterGoal: waterGoal,
              ),
              style: const TextStyle(
                color: _plum,
                fontSize: 9,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _hasTrackingContent(Map<String, dynamic> row) {
  if (row['mood'] != null ||
      row['water_glasses'] != null ||
      row['sleep_hours'] != null ||
      row['sleep_quality'] != null ||
      row['energy_level'] != null)
    return true;
  if (row['journal']?.toString().trim().isNotEmpty == true) return true;
  final symptoms = row['symptoms'];
  return symptoms is List && symptoms.isNotEmpty;
}

String _wellnessHighlight({
  required int entries,
  required String? mood,
  required int waterDays,
  required int rangeDays,
  required int waterGoal,
}) {
  if (entries == 0 && waterDays == 0)
    return 'Your personal highlights will appear here as you add check-ins.';
  if (mood != null && waterDays > 0)
    return 'You recorded $mood most often and logged water on $waterDays of $rangeDays days.';
  if (mood != null)
    return 'You recorded $mood most often in this view. Thank you for noticing how you feel.';
  if (waterDays > 0)
    return 'You logged water on $waterDays of $rangeDays days. Your $waterGoal-glass goal is here whenever it helps.';
  return 'You saved details on $entries days in this view.';
}

class _ReportPill extends StatelessWidget {
  const _ReportPill({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
    width: 145,
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .75),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Icon(icon, color: _rose, size: 15),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 7.5),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 9,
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

class _CycleEducationCard extends StatelessWidget {
  const _CycleEducationCard({
    required this.phaseIndex,
    required this.onChanged,
    required this.currentPhase,
  });
  final int phaseIndex;
  final ValueChanged<int> onChanged;
  final String? currentPhase;
  static const _phases = [
    (
      'Menstrual',
      'A time when bleeding occurs as the uterine lining sheds.',
      'Warmth, a slower pace, and rest may feel supportive.',
    ),
    (
      'Follicular',
      'Hormones begin to shift as an egg develops in a follicle.',
      'Try a gentle new activity if it feels good to you.',
    ),
    (
      'Ovulation',
      'An ovary may release an egg around the middle of a cycle.',
      'Notice your energy and make space for movement or quiet.',
    ),
    (
      'Luteal',
      'The body moves through the days after ovulation toward the next period.',
      'Regular meals, a calmer evening, and soft boundaries can help.',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final selected = _phases[phaseIndex];
    return _InsightsCard(
      gradient: const [Color(0xFFF6F1FA), Color(0xFFFFFBFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'A gentle cycle guide',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            currentPhase == null
                ? 'Explore the phases at your own pace.'
                : 'Your current phase estimate: $currentPhase',
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              for (var i = 0; i < _phases.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        vertical: 7,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: phaseIndex == i
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: phaseIndex == i
                              ? const Color(0xFFE8D9EF)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        children: [
                          CustomPaint(
                            size: const Size(31, 31),
                            painter: _PhaseEmblemPainter(index: i),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _phases[i].$1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: phaseIndex == i ? _plum : _muted,
                              fontSize: 7.5,
                              fontWeight: phaseIndex == i
                                  ? FontWeight.w800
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
          const SizedBox(height: 11),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Container(
              key: ValueKey(phaseIndex),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .75),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selected.$2,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 10,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.spa_rounded, size: 14, color: _rose),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          selected.$3,
                          style: const TextStyle(
                            color: _plum,
                            fontSize: 9,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Cycle experiences vary from person to person.',
            style: TextStyle(color: _muted, fontSize: 8),
          ),
        ],
      ),
    );
  }
}

class _PhaseEmblemPainter extends CustomPainter {
  const _PhaseEmblemPainter({required this.index});
  final int index;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final light = Paint()..color = const Color(0xFFFFF8FC);
    if (index == 0) {
      final p = Path()
        ..moveTo(c.dx, c.dy + 9)
        ..cubicTo(c.dx - 2, c.dy + 5, c.dx - 7, c.dy, c.dx - 5, c.dy - 4)
        ..cubicTo(c.dx - 3, c.dy - 9, c.dx + 3, c.dy - 9, c.dx + 5, c.dy - 4)
        ..cubicTo(c.dx + 7, c.dy, c.dx + 2, c.dy + 5, c.dx, c.dy + 9);
      canvas.drawPath(p, Paint()..color = const Color(0xFFE6A5BB));
    } else if (index == 1) {
      canvas.drawLine(
        c.translate(0, 9),
        c.translate(0, -4),
        Paint()
          ..color = _plum
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(-4, 1), width: 8, height: 4),
        Paint()..color = const Color(0xFFB9A6D0),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(4, -3), width: 8, height: 4),
        Paint()..color = const Color(0xFFE4B2C8),
      );
      canvas.drawCircle(
        c.translate(0, -7),
        2,
        Paint()..color = const Color(0xFFFFD997),
      );
    } else if (index == 2) {
      canvas.drawCircle(c, 5, Paint()..color = const Color(0xFFFFD890));
      final ray = Paint()
        ..color = light.color
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        canvas.drawLine(
          c + Offset(math.cos(a) * 7, math.sin(a) * 7),
          c + Offset(math.cos(a) * 10, math.sin(a) * 10),
          ray,
        );
      }
    } else {
      canvas.drawCircle(c.translate(-1, 1), 9, light);
      canvas.drawCircle(
        c.translate(3, -3),
        8,
        Paint()..color = const Color(0xFFAF99C9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PhaseEmblemPainter oldDelegate) =>
      oldDelegate.index != index;
}

class _PreviousCycleCard extends StatelessWidget {
  const _PreviousCycleCard({required this.starts});
  final List<DateTime> starts;
  @override
  Widget build(BuildContext context) => _InsightsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Previous cycle highlights',
          style: TextStyle(
            color: _ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Period starts saved to your account',
          style: TextStyle(color: _muted, fontSize: 9),
        ),
        const SizedBox(height: 8),
        if (starts.isEmpty)
          const _InsightsEmptyState(
            message: 'Saved cycle history will appear here.',
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final start in starts.reversed.take(6))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5EFF8),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    DateFormat('MMM d, yyyy').format(start),
                    style: const TextStyle(
                      color: _plum,
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({
    required this.child,
    this.gradient = const [Colors.white, Color(0xFFFFFBFD)],
  });
  final Widget child;
  final List<Color> gradient;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradient,
      ),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: _plum.withValues(alpha: .055),
          blurRadius: 17,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class _InsightsEmptyState extends StatelessWidget {
  const _InsightsEmptyState({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F4F9),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: _muted, fontSize: 9, height: 1.4),
    ),
  );
}

class _InsightsError extends StatelessWidget {
  const _InsightsError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(25),
      child: _InsightsCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _plum, size: 32),
            const SizedBox(height: 9),
            const Text(
              'Your journey could not load just now',
              textAlign: TextAlign.center,
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
            const SizedBox(height: 9),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class PeriodSupportInsightsSection extends ConsumerWidget {
  const PeriodSupportInsightsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final predictions = ref.watch(periodSupportPredictionsProvider);
    final summary = ref.watch(periodSupportSummaryProvider);
    final patterns = ref.watch(periodSupportPatternsProvider);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF0F4), Color(0xFFF3EFFA), Color(0xFFFFFCFD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: _rose, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Period support insights',
                  style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.periodSupport),
                child: const Text('Open', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          predictions.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(color: _rose, strokeWidth: 2),
            ),
            error: (e, _) => Text(
              'Period predictions unavailable: $e',
              style: const TextStyle(color: _muted, fontSize: 9),
            ),
            data: (data) {
              final p = (data['prediction'] is Map)
                  ? Map<String, dynamic>.from(data['prediction'] as Map)
                  : data;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InsightPill(
                    label: 'Next period',
                    value: (p['estimatedNextPeriod'] ?? p['predictedNextPeriodStart'] ?? '—').toString(),
                    color: _rose,
                  ),
                  _InsightPill(
                    label: 'Avg cycle',
                    value: '${p['averageCycleLength'] ?? '—'} days',
                    color: _plum,
                  ),
                  _InsightPill(
                    label: 'Ovulation',
                    value: (p['estimatedOvulationDate'] ?? '—').toString(),
                    color: const Color(0xFFE2A95F),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          summary.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (data) {
              final analytics = data['analytics'];
              final a = analytics is Map ? Map<String, dynamic>.from(analytics) : <String, dynamic>{};
              final last = data['lastPeriod'];
              final lp = last is Map ? Map<String, dynamic>.from(last) : <String, dynamic>{};
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lp['startDate'] != null)
                    Text(
                      'Last period started ${lp['startDate']}',
                      style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  if (a['averageCycleLength'] != null)
                    Text(
                      'Average cycle ${ (a['averageCycleLength'] as num).round()} days · ${a['validCycleCount'] ?? 0} cycles',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          patterns.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (data) {
              final ps = data['patterns'];
              final list = ps is List ? ps : const [];
              if (list.isEmpty) return const SizedBox.shrink();
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in list.take(4))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(p.toString(), style: const TextStyle(color: _plum, fontSize: 9)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InsightPill extends StatelessWidget {
  const _InsightPill({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w700)),
          Text(value, style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
