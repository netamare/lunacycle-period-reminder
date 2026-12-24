import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../backend/backend_providers.dart';

const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

const _moods = [
  'happy',
  'sad',
  'anxious',
  'angry',
  'calm',
  'irritable',
  'excited',
  'lonely',
  'sensitive',
  'neutral',
  'overwhelmed',
  'motivated',
];
const _emotions = _moods;
const _triggers = [
  'academic_pressure',
  'work',
  'relationships',
  'family',
  'financial_concerns',
  'health_concerns',
  'lack_of_sleep',
  'menstrual_discomfort',
  'social_pressure',
  'other',
];
const _activities = [
  'walking',
  'running',
  'gym',
  'cycling',
  'dancing',
  'yoga',
  'swimming',
  'other',
  'none',
];

class HealthPatternsSection extends ConsumerWidget {
  const HealthPatternsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(healthTodayProvider);
    final summary = ref.watch(healthSummaryProvider(const (startDate: null, endDate: null)));
    final cyclePatterns = ref.watch(healthCyclePatternsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Health and emotional patterns',
          style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        const Text(
          'Your daily check-ins, summarized with care.',
          style: TextStyle(color: _muted, fontSize: 9),
        ),
        const SizedBox(height: 9),
        _TodayCheckInCard(today: today, onLog: () => _openLogDialog(context, ref)),
        const SizedBox(height: 9),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) => Text('Health summary unavailable: $e',
              style: const TextStyle(color: _muted, fontSize: 9)),
          data: (data) => _HealthSummaryCard(data: data),
        ),
        const SizedBox(height: 9),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (data) => _EmotionFrequencyCard(data: data),
        ),
        const SizedBox(height: 9),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (data) => _TriggerFrequencyCard(data: data),
        ),
        const SizedBox(height: 9),
        const _HealthTrendsCard(),
        const SizedBox(height: 9),
        cyclePatterns.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) => Text('Cycle patterns unavailable: $e',
              style: const TextStyle(color: _muted, fontSize: 9)),
          data: (data) => _CyclePhasePatternsCard(data: data),
        ),
      ],
    );
  }

  Future<void> _openLogDialog(BuildContext context, WidgetRef ref) async {
    final today = ref.read(healthTodayProvider).valueOrNull;
    final existing = (today?['data'] as Map<String, dynamic>?);
    final id = existing?['id']?.toString();
    await showDialog<void>(
      context: context,
      builder: (context) => _HealthCheckInDialog(
        existingId: id,
        existing: existing,
        onSaved: () {
          ref.invalidate(healthTodayProvider);
          ref.invalidate(healthSummaryProvider(const (startDate: null, endDate: null)));
          ref.invalidate(healthTrendsProvider(const (period: 'weekly', startDate: null, endDate: null)));
          ref.invalidate(healthCyclePatternsProvider);
          ref.invalidate(healthHistoryProvider);
        },
      ),
    );
  }
}

class _TodayCheckInCard extends StatelessWidget {
  const _TodayCheckInCard({required this.today, required this.onLog});
  final AsyncValue<Map<String, dynamic>> today;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    return _card(
      gradient: const [Color(0xFFF3EFFA), Color(0xFFFFFCFD)],
      child: today.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: _rose, strokeWidth: 2)),
        error: (e, _) => Text('Could not load today: $e',
            style: const TextStyle(color: _muted, fontSize: 9)),
        data: (data) {
          final has = data['hasCheckIn'] == true;
          final rec = data['data'] as Map<String, dynamic>?;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text("Today's check-in",
                        style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  FilledButton.tonal(
                    onPressed: onLog,
                    child: Text(has ? 'Edit' : 'Log now'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (!has)
                const Text('No check-in yet today. Take a moment when you are ready.',
                    style: TextStyle(color: _muted, fontSize: 9))
              else ...[
                _row('Mood', (rec?['primaryMood'] ?? '—').toString()),
                _row('Stress', _num(rec?['stressLevel'])),
                _row('Anxiety', _num(rec?['anxietyLevel'])),
                _row('Wellbeing', _num(rec?['wellbeingScore'])),
                _row('Sleep', rec?['sleepHours'] == null ? '—' : '${rec?['sleepHours']} h'),
                _row('Energy', _num(rec?['energyLevel'])),
                if ((rec?['journal']?.toString() ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(rec!['journal'].toString(),
                        style: const TextStyle(color: _muted, fontSize: 9, height: 1.3)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _num(dynamic v) => v == null ? '—' : v.toString();
}

class _HealthSummaryCard extends StatelessWidget {
  const _HealthSummaryCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final total = data['totalCheckIns'] ?? 0;
    return _card(
      gradient: const [Color(0xFFF4EFFA), Color(0xFFFFFCFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Health summary',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _row('Check-ins', '$total'),
          _row('Avg stress', _fmt(data['averageStress'])),
          _row('Avg anxiety', _fmt(data['averageAnxiety'])),
          _row('Avg wellbeing', _fmt(data['averageWellbeing'])),
          _row('Avg sleep', _fmt(data['averageSleepHours'])),
          _row('Avg sleep quality', _fmt(data['averageSleepQuality'])),
          _row('Avg energy', _fmt(data['averageEnergy'])),
          _row('Avg fatigue', _fmt(data['averageFatigue'])),
          _row('Most frequent mood', (data['mostFrequentMood'] ?? 'None').toString()),
        ],
      ),
    );
  }

  String _fmt(dynamic v) => v == null ? '—' : v.toString();
}

class _EmotionFrequencyCard extends StatelessWidget {
  const _EmotionFrequencyCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['emotionFrequency'];
    final list = raw is List ? raw : const [];
    return _card(
      gradient: const [Color(0xFFFFF0F4), Color(0xFFFFFCFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Emotion frequency',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (list.isEmpty)
            _empty('No emotion notes yet.')
          else
            for (final item in list.take(8))
              _barRow(
                (item as Map)['emotion']?.toString() ?? '',
                (item['count'] as num?)?.toInt() ?? 0,
                list.map((e) => (e as Map)['count'] as num? ?? 0).reduce((a, b) => a > b ? a : b).toInt(),
                _rose,
              ),
        ],
      ),
    );
  }
}

class _TriggerFrequencyCard extends StatelessWidget {
  const _TriggerFrequencyCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['triggerFrequency'];
    final list = raw is List ? raw : const [];
    return _card(
      gradient: const [Color(0xFFF5F0FA), Color(0xFFFFFCFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Stress triggers',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (list.isEmpty)
            _empty('No stress triggers recorded yet.')
          else
            for (final item in list.take(8))
              _barRow(
                _triggerLabel((item as Map)['trigger']?.toString() ?? ''),
                (item['count'] as num?)?.toInt() ?? 0,
                list.map((e) => (e as Map)['count'] as num? ?? 0).reduce((a, b) => a > b ? a : b).toInt(),
                _plum,
              ),
        ],
      ),
    );
  }
}

class _HealthTrendsCard extends ConsumerStatefulWidget {
  const _HealthTrendsCard();

  @override
  ConsumerState<_HealthTrendsCard> createState() => _HealthTrendsCardState();
}

class _HealthTrendsCardState extends ConsumerState<_HealthTrendsCard> {
  String _period = 'weekly';

  @override
  Widget build(BuildContext context) {
    final trends = ref.watch(healthTrendsProvider((period: _period, startDate: null, endDate: null)));
    return trends.when(
      loading: () => _card(
        gradient: const [Color(0xFFEFF8FB), Color(0xFFFFFCFE)],
        child: const Center(child: CircularProgressIndicator(color: _rose, strokeWidth: 2)),
      ),
      error: (e, _) => _card(
        gradient: const [Color(0xFFEFF8FB), Color(0xFFFFFCFE)],
        child: Text('Trends unavailable: $e', style: const TextStyle(color: _muted, fontSize: 9)),
      ),
      data: (data) {
        final raw = data['data'];
        final list = raw is List ? raw : const [];
    return _card(
      gradient: const [Color(0xFFEFF8FB), Color(0xFFFFFCFE)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Health trends',
                    style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 9, fontWeight: FontWeight.w700)),
                ),
                segments: const [
                  ButtonSegment(value: 'daily', label: Text('Day')),
                  ButtonSegment(value: 'weekly', label: Text('Week')),
                  ButtonSegment(value: 'monthly', label: Text('Month')),
                ],
                selected: {_period},
                onSelectionChanged: (v) {
                  setState(() => _period = v.first);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            _empty('No trend data yet.')
          else
            for (final item in list.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text(
                        (item as Map)['period']?.toString() ??
                            (item['week'] ?? item['month'] ?? item['day'] ?? '').toString(),
                        style: const TextStyle(color: _muted, fontSize: 9),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Stress ${_fmt(item['averageStress'])} · Sleep ${_fmt(item['averageSleepHours'])}h · Energy ${_fmt(item['averageEnergy'])}',
                        style: const TextStyle(color: _ink, fontSize: 9, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('${item['checkIns'] ?? 0}',
                        style: const TextStyle(color: _plum, fontSize: 9, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
        ],
      ),
    );
      },
    );
  }

  String _fmt(dynamic v) => v == null ? '—' : v.toString();
}

class _CyclePhasePatternsCard extends StatelessWidget {
  const _CyclePhasePatternsCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['data'];
    final list = raw is List ? raw : const [];
    final insufficient = data['insufficientData'] == true;
    return _card(
      gradient: const [Color(0xFFF3EFFA), Color(0xFFFFFCFD)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cycle phase patterns',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (insufficient)
            _empty('More cycle and check-in history needed to see phase patterns.')
          else if (list.isEmpty)
            _empty('No phase patterns yet.')
          else
            for (final item in list)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item as Map)['phase']?.toString() ?? '',
                      style: const TextStyle(color: _plum, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Check-ins ${(item['checkIns'] ?? 0)} · Stress ${_fmt(item['averageStress'])} · Anxiety ${_fmt(item['averageAnxiety'])} · Energy ${_fmt(item['averageEnergy'])} · Sleep ${_fmt(item['averageSleepHours'])}h',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                    if (item['mostFrequentEmotions'] is List &&
                        (item['mostFrequentEmotions'] as List).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Top emotions: ${(item['mostFrequentEmotions'] as List).take(3).map((e) => (e as Map)['emotion']).join(', ')}',
                          style: const TextStyle(color: _ink, fontSize: 9, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _fmt(dynamic v) => v == null ? '—' : v.toString();
}

// ---------- logging dialog ----------

class _HealthCheckInDialog extends ConsumerStatefulWidget {
  const _HealthCheckInDialog({
    required this.existingId,
    required this.existing,
    required this.onSaved,
  });
  final String? existingId;
  final Map<String, dynamic>? existing;
  final VoidCallback onSaved;

  @override
  ConsumerState<_HealthCheckInDialog> createState() => _HealthCheckInDialogState();
}

class _HealthCheckInDialogState extends ConsumerState<_HealthCheckInDialog> {
  late String? mood = widget.existing?['primaryMood']?.toString();
  late final Set<String> emotions = ((widget.existing?['emotions'] as List?) ?? [])
      .map((e) => e.toString())
      .toSet();
  late int moodIntensity = (widget.existing?['moodIntensity'] as num?)?.toInt() ?? 5;
  late int wellbeing = (widget.existing?['wellbeingScore'] as num?)?.toInt() ?? 5;
  late int stress = (widget.existing?['stressLevel'] as num?)?.toInt() ?? 5;
  late int anxiety = (widget.existing?['anxietyLevel'] as num?)?.toInt() ?? 5;
  late double sleepHours = (widget.existing?['sleepHours'] as num?)?.toDouble() ?? 7;
  late int sleepQuality = (widget.existing?['sleepQuality'] as num?)?.toInt() ?? 5;
  late int energy = (widget.existing?['energyLevel'] as num?)?.toInt() ?? 3;
  late int fatigue = (widget.existing?['fatigueLevel'] as num?)?.toInt() ?? 3;
  late final Set<String> triggers = ((widget.existing?['stressTriggers'] as List?) ?? [])
      .map((e) => e.toString())
      .toSet();
  late int focus = (widget.existing?['focusLevel'] as num?)?.toInt() ?? 5;
  late int motivation = (widget.existing?['motivationLevel'] as num?)?.toInt() ?? 5;
  late double water = (widget.existing?['waterIntakeLiters'] as num?)?.toDouble() ?? 1.5;
  late String activityType = widget.existing?['activityType']?.toString() ?? 'none';
  late int activityMinutes = (widget.existing?['activityMinutes'] as num?)?.toInt() ?? 0;
  late final TextEditingController journal = TextEditingController(
    text: widget.existing?['journal']?.toString() ?? '',
  );
  bool saving = false;

  @override
  void dispose() {
    journal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final api = ref.read(backendApiProvider);
    final body = <String, dynamic>{
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      if (mood != null) 'primaryMood': mood,
      if (emotions.isNotEmpty) 'emotions': emotions.toList(),
      'moodIntensity': moodIntensity,
      'wellbeingScore': wellbeing,
      'stressLevel': stress,
      'anxietyLevel': anxiety,
      'sleepHours': sleepHours,
      'sleepQuality': sleepQuality,
      'energyLevel': energy,
      'fatigueLevel': fatigue,
      if (triggers.isNotEmpty) 'stressTriggers': triggers.toList(),
      'focusLevel': focus,
      'motivationLevel': motivation,
      'waterIntakeLiters': water,
      'activityType': activityType,
      'activityMinutes': activityMinutes,
      if (journal.text.trim().isNotEmpty) 'journal': journal.text.trim(),
    };
    setState(() => saving = true);
    try {
      if (widget.existingId != null) {
        await api.updateHealthPattern(widget.existingId!, body);
      } else {
        await api.createHealthPattern(body);
      }
      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Health check-in saved with care.')),
        );
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Health check-in'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Primary mood'),
              DropdownButtonFormField<String>(
                initialValue: mood,
                items: [for (final m in _moods) DropdownMenuItem(value: m, child: Text(m))],
                onChanged: (v) => setState(() => mood = v),
              ),
              const SizedBox(height: 8),
              _label('Emotions'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in _emotions)
                    FilterChip(
                      label: Text(e, style: const TextStyle(fontSize: 9)),
                      selected: emotions.contains(e),
                      onSelected: (s) => setState(() {
                        if (s) { emotions.add(e); } else { emotions.remove(e); }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _slider('Mood intensity', moodIntensity, 1, 10, (v) => setState(() => moodIntensity = v)),
              _slider('Wellbeing', wellbeing, 1, 10, (v) => setState(() => wellbeing = v)),
              _slider('Stress', stress, 1, 10, (v) => setState(() => stress = v)),
              _slider('Anxiety', anxiety, 1, 10, (v) => setState(() => anxiety = v)),
              _slider('Sleep quality', sleepQuality, 1, 10, (v) => setState(() => sleepQuality = v)),
              _slider('Energy', energy, 1, 10, (v) => setState(() => energy = v)),
              _slider('Fatigue', fatigue, 1, 10, (v) => setState(() => fatigue = v)),
              _slider('Focus', focus, 1, 10, (v) => setState(() => focus = v)),
              _slider('Motivation', motivation, 1, 10, (v) => setState(() => motivation = v)),
              const SizedBox(height: 8),
              _label('Sleep hours'),
              Slider(
                value: sleepHours,
                min: 0,
                max: 24,
                divisions: 48,
                label: sleepHours.toStringAsFixed(1),
                activeColor: _plum,
                onChanged: (v) => setState(() => sleepHours = v),
              ),
              _label('Water intake (liters)'),
              Slider(
                value: water,
                min: 0,
                max: 6,
                divisions: 12,
                label: water.toStringAsFixed(1),
                activeColor: _rose,
                onChanged: (v) => setState(() => water = v),
              ),
              const SizedBox(height: 8),
              _label('Stress triggers'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in _triggers)
                    FilterChip(
                      label: Text(_triggerLabel(t), style: const TextStyle(fontSize: 9)),
                      selected: triggers.contains(t),
                      onSelected: (s) => setState(() {
                        if (s) { triggers.add(t); } else { triggers.remove(t); }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _label('Activity type'),
              DropdownButtonFormField<String>(
                initialValue: activityType,
                items: [for (final a in _activities) DropdownMenuItem(value: a, child: Text(a))],
                onChanged: (v) => setState(() => activityType = v ?? 'none'),
              ),
              const SizedBox(height: 8),
              _label('Activity minutes'),
              Slider(
                value: activityMinutes.toDouble(),
                min: 0,
                max: 240,
                divisions: 24,
                label: '$activityMinutes',
                activeColor: _plum,
                onChanged: (v) => setState(() => activityMinutes = v.round()),
              ),
              const SizedBox(height: 8),
              _label('Journal'),
              TextField(
                controller: journal,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'A few words for today (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: saving ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: saving ? null : _save, child: Text(saving ? 'Saving...' : 'Save')),
      ],
    );
  }

  Widget _slider(String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
            const Spacer(),
            Text('$value', style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w700)),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          activeColor: _plum,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}

// ---------- helpers ----------

Widget _card({required Widget child, required List<Color> gradient}) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );

Widget _row(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: _muted, fontSize: 9)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(color: _ink, fontSize: 9, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

Widget _barRow(String label, int value, int max, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _ink, fontSize: 9)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : value / max,
                minHeight: 7,
                backgroundColor: const Color(0xFFF2ECF4),
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 7),
          SizedBox(
            width: 22,
            child: Text('$value', textAlign: TextAlign.end,
                style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

Widget _empty(String msg) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(msg, textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 9, height: 1.4)),
    );

Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(text, style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w600)),
    );

String _triggerLabel(String value) => value
    .split('_')
    .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
