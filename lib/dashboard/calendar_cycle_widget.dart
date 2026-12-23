import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../backend/backend_providers.dart';
import 'home_repository.dart';

const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

class CalendarCycleWidget extends ConsumerWidget {
  const CalendarCycleWidget({super.key, required this.data, required this.month});

  final HomeData data;
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(cycleCurrentProvider);
    final predictions = ref.watch(cyclePredictionsProvider);
    final history = ref.watch(cycleHistoryProvider((page: 1, limit: 50)));

    // Combine backend periods with local Supabase periods.
    final backendPeriods = <Map<String, dynamic>>[];
    final historyData = history.asData?.value;
    final items = historyData?['data'];
    if (items is List) {
      for (final row in items) {
        if (row is Map<String, dynamic>) {
          backendPeriods.add({
            'start_date': row['startDate'] ?? row['start_date'],
            'end_date': row['endDate'] ?? row['end_date'],
            'flow': row['flow'],
            'notes': row['notes'],
          });
        }
      }
    }
    final periods = backendPeriods.isNotEmpty ? backendPeriods : data.periods;

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final periodKeys = _periodDayKeys(periods, month);
    final predictedKeys = _predictedPeriodKeys(predictions, month);

    String? periodStart;
    String? periodEnd;
    for (final row in periods) {
      final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
      if (start == null) continue;
      if (start.year != month.year || start.month != month.month) continue;
      periodStart = DateFormat('MMM d').format(start);
      final end = DateTime.tryParse(row['end_date']?.toString() ?? '');
      periodEnd = end == null ? 'ongoing' : DateFormat('MMM d').format(end);
      break;
    }

    final backendCurrent = current.asData?.value;
    final backendPredictions = predictions.asData?.value;

    final cycleDay = backendCurrent?['currentCycleDay'] as int? ?? data.cycleDay;
    final phase = backendCurrent?['phase']?.toString() ??
        _currentPhase(data.cycleDay, data.cycleLength);
    final avgCycle = (backendCurrent?['averageCycleLength'] as num?)?.toDouble() ??
        (data.cycleLength?.toDouble());
    final avgFlow = (backendCurrent?['averagePeriodDuration'] as num?)?.toDouble() ??
        (backendPredictions?['averagePeriodDuration'] as num?)?.toDouble() ??
        _averageLoggedPeriodDuration(periods)?.toDouble();
    // Local fallback predictions when backend is unavailable.
    final lastPeriodDate = data.lastPeriod ??
        (periods.isNotEmpty
            ? DateTime.tryParse(periods.first['start_date']?.toString() ?? '')
            : null);
    final cycleLength = data.cycleLength ?? 28;
    DateTime? localNextPeriod;
    DateTime? localOvulation;
    DateTime? localFertileStart;
    DateTime? localFertileEnd;
    if (lastPeriodDate != null && cycleLength >= 18) {
      localNextPeriod =
          DateTime(lastPeriodDate.year, lastPeriodDate.month, lastPeriodDate.day)
              .add(Duration(days: cycleLength));
      localOvulation = localNextPeriod.subtract(const Duration(days: 14));
      localFertileStart = localOvulation.subtract(const Duration(days: 5));
      localFertileEnd = localOvulation.add(const Duration(days: 1));
    }

    final nextPeriod = backendPredictions?['predictedNextPeriodStart']?.toString() ??
        (localNextPeriod == null ? null : DateFormat('yyyy-MM-dd').format(localNextPeriod));
    final ovulation = backendPredictions?['estimatedOvulationDate']?.toString() ??
        (localOvulation == null ? null : DateFormat('yyyy-MM-dd').format(localOvulation));
    final fertileStart = backendPredictions?['fertileWindowStart']?.toString() ??
        (localFertileStart == null
            ? null
            : DateFormat('yyyy-MM-dd').format(localFertileStart));
    final fertileEnd = backendPredictions?['fertileWindowEnd']?.toString() ??
        (localFertileEnd == null
            ? null
            : DateFormat('yyyy-MM-dd').format(localFertileEnd));
    final status = backendPredictions?['predictionStatus']?.toString() ??
        (lastPeriodDate == null ? 'insufficient_data' : 'estimated');
    final notice = backendPredictions?['notice']?.toString() ??
        (lastPeriodDate == null
            ? 'Log a period to get predictions.'
            : 'Estimates based on your saved cycle history.');

    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = constraints.maxWidth < 360 ? 170.0 : 200.0;
        return Card(
          elevation: 0,
          color: Colors.white.withValues(alpha: .82),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your cycle ring',
                        style: TextStyle(
                            color: _ink, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _logPeriod(context, ref),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Log period'),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Period days, flow and cycle features for this month',
                  style: TextStyle(color: _muted, fontSize: 9),
                ),
                const SizedBox(height: 12),
                Center(
                  child: SizedBox(
                    width: ringSize,
                    height: ringSize,
                    child: CustomPaint(
                      painter: _CycleRingPainter(
                        daysInMonth: daysInMonth,
                        periodKeys: periodKeys,
                        predictedKeys: predictedKeys,
                        today: DateTime.now(),
                        month: month,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    _LegendDot(color: _rose, label: 'Period'),
                    SizedBox(width: 12),
                    _LegendDot(color: Color(0xFFF3C6D8), label: 'Predicted'),
                    SizedBox(width: 12),
                    _LegendDot(color: Color(0xFFE6E0EA), label: 'Other days'),
                  ],
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label: 'Period this month',
                  value: periodStart == null
                      ? 'No period logged'
                      : '$periodStart – $periodEnd',
                ),
                _StatRow(
                  label: 'Average flow',
                  value: avgFlow == null
                      ? 'Not available'
                      : '${avgFlow.round()} days',
                ),
                _StatRow(
                  label: 'Current cycle day',
                  value: cycleDay == null ? 'Not available' : 'Day $cycleDay',
                ),
                _StatRow(
                  label: 'Phase',
                  value: phase == null ? 'Not available' : _capitalize(phase),
                ),
                _StatRow(
                  label: 'Average cycle length',
                  value: avgCycle == null ? 'Not set' : '${avgCycle.round()} days',
                ),
                _StatRow(
                  label: 'Next period (estimate)',
                  value: nextPeriod == null
                      ? 'Not estimated'
                      : _formatDate(nextPeriod),
                ),
                _StatRow(
                  label: 'Ovulation (estimate)',
                  value: ovulation == null
                      ? 'Not estimated'
                      : _formatDate(ovulation),
                ),
                _StatRow(
                  label: 'Fertile window (estimate)',
                  value: (fertileStart == null || fertileEnd == null)
                      ? 'Not estimated'
                      : '${_formatDate(fertileStart)} – ${_formatDate(fertileEnd)}',
                ),
                if (status.isNotEmpty)
                  _StatRow(label: 'Prediction status', value: _capitalize(status)),
                if (notice.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    notice,
                    style: const TextStyle(color: _muted, fontSize: 9, height: 1.3),
                  ),
                ],
                if (current.isLoading || predictions.isLoading || history.isLoading) ...[
                  const SizedBox(height: 8),
                  const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: _rose, strokeWidth: 2),
                    ),
                  ),
                ],
                if (current.hasError || predictions.hasError) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Backend data unavailable. Showing local data.',
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _logPeriod(BuildContext context, WidgetRef ref) async {
    // Pre-fill with the most recent saved period (if any) so the user edits
    // the previous dates instead of always starting from today.
    final existingPeriod = data.periods.isNotEmpty ? data.periods.first : null;
    DateTime? start = existingPeriod == null
        ? null
        : DateTime.tryParse(existingPeriod['start_date']?.toString() ?? '');
    DateTime? end = existingPeriod == null
        ? null
        : DateTime.tryParse(existingPeriod['end_date']?.toString() ?? '');
    final originalStart = existingPeriod?['start_date']?.toString();
    final existingSupabaseId = existingPeriod?['id']?.toString();

    // Find the matching backend cycle id (if any) for updating.
    String? existingCycleId;
    try {
      final history = ref.read(cycleHistoryProvider((page: 1, limit: 50)));
      final cached = history.asData?.value;
      final items = cached == null ? null : cached['data'];
      if (items is List) {
        for (final row in items) {
          if (row is! Map<String, dynamic>) continue;
          final rowStart = (row['startDate'] ?? row['start_date'])?.toString();
          if (originalStart != null && rowStart == originalStart) {
            existingCycleId = row['id']?.toString();
            break;
          }
        }
        if (existingCycleId == null && items.isNotEmpty) {
          final first = items.first;
          if (first is Map<String, dynamic>) {
            existingCycleId = first['id']?.toString();
          }
        }
      }
    } catch (_) {
      // Backend history unavailable; fall back to creating a new cycle.
    }

    String flow = 'medium';
    int cycleLength = data.cycleLength ?? 28;
    final cycleLengthController =
        TextEditingController(text: cycleLength.toString());
    List<int> painLevels = [0];
    String? mood;
    int periodDayCount() {
      if (start == null) return 1;
      if (end == null) return 1;
      final days = end!.difference(start!).inDays + 1;
      return days.clamp(1, 14);
    }
    void syncPainLevels() {
      final days = periodDayCount();
      if (painLevels.length != days) {
        final next = List<int>.filled(days, 0);
        for (var i = 0; i < painLevels.length && i < days; i++) {
          next[i] = painLevels[i];
        }
        painLevels = next;
      }
    }
    final notesController = TextEditingController();
    var controllersDisposed = false;
    void disposeControllers() {
      if (controllersDisposed) return;
      controllersDisposed = true;
      try {
        notesController.dispose();
      } catch (_) {}
      try {
        cycleLengthController.dispose();
      } catch (_) {}
    }

    syncPainLevels();
    final rootContext = context;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log a period'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  title: Text(start == null
                      ? 'Start date'
                      : DateFormat('MMM d, y').format(start!)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: start ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        start = picked;
                        syncPainLevels();
                      });
                    }
                  },
                ),
                ListTile(
                  title: Text(end == null
                      ? 'End date (optional)'
                      : DateFormat('MMM d, y').format(end!)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: end ?? start ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        end = picked;
                        syncPainLevels();
                      });
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: flow,
                  items: const [
                    DropdownMenuItem(value: 'spotting', child: Text('Spotting')),
                    DropdownMenuItem(value: 'light', child: Text('Light')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'heavy', child: Text('Heavy')),
                  ],
                  onChanged: (v) => setState(() => flow = v ?? 'medium'),
                  decoration: const InputDecoration(labelText: 'Flow'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Usual cycle length (days)',
                  style: TextStyle(
                      color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [21, 23, 25, 26, 28, 30, 32, 35].map((value) {
                    final selected = cycleLength == value;
                    return ChoiceChip(
                      label: Text('$value'),
                      selected: selected,
                      onSelected: (_) => setState(() {
                        cycleLength = value;
                        cycleLengthController.text = value.toString();
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: cycleLengthController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Or enter a custom number of days',
                    hintText: 'e.g. 28',
                  ),
                  onChanged: (v) {
                    final parsed = int.tryParse(v.trim());
                    if (parsed != null && parsed >= 18 && parsed <= 45) {
                      setState(() => cycleLength = parsed);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Pain level for each period day',
                  style: TextStyle(
                      color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ...List.generate(periodDayCount(), (i) {
                  final dayDate = start?.add(Duration(days: i));
                  final dayLabel = dayDate == null
                      ? 'Day ${i + 1}'
                      : 'Day ${i + 1} (${DateFormat('MMM d').format(dayDate)})';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$dayLabel: ${painLevels[i]} / 10',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: painLevels[i].toDouble(),
                        min: 0,
                        max: 10,
                        divisions: 10,
                        label: '${painLevels[i]}',
                        onChanged: (v) => setState(() => painLevels[i] = v.round()),
                      ),
                    ],
                  );
                }),
                DropdownButtonFormField<String>(
                  initialValue: mood,
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Mood (optional)')),
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'okay', child: Text('Okay')),
                    DropdownMenuItem(value: 'good', child: Text('Good')),
                    DropdownMenuItem(value: 'great', child: Text('Great')),
                  ],
                  onChanged: (v) => setState(() => mood = v),
                  decoration: const InputDecoration(labelText: 'Mood during period'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                      labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (start == null) return;
                try {
                  final client = Supabase.instance.client;
                  final user = client.auth.currentUser;
                  String? supabaseError;
                  if (user == null) {
                    supabaseError = 'You are not signed in. Please sign in and try again.';
                  } else {
                    try {
                      final payload = <String, dynamic>{
                        'start_date':
                            DateFormat('yyyy-MM-dd').format(start!),
                        'end_date': end == null
                            ? null
                            : DateFormat('yyyy-MM-dd').format(end!),
                      };
                      if (existingSupabaseId != null) {
                        await client
                            .from('period_logs')
                            .update(payload)
                            .eq('id', existingSupabaseId)
                            .eq('user_id', user.id);
                      } else {
                        await client.from('period_logs').insert({
                          'user_id': user.id,
                          ...payload,
                        });
                      }
                      // Save usual cycle length to user metadata.
                      await client.auth.updateUser(
                        UserAttributes(
                          data: {'cycle_length_preference': cycleLength},
                        ),
                      );
                    } catch (e) {
                      supabaseError = e.toString();
                    }
                  }
                  // Build combined notes for backend AI context.
                  final noteParts = <String>[];
                  if (notesController.text.trim().isNotEmpty) {
                    noteParts.add(notesController.text.trim());
                  }
                  noteParts.add('Usual cycle: $cycleLength days');
                  final painSummary = painLevels
                      .asMap()
                      .entries
                      .where((e) => e.value > 0)
                      .map((e) => 'Day ${e.key + 1}: ${e.value}/10')
                      .join(', ');
                  if (painSummary.isNotEmpty) {
                    noteParts.add('Period pain: $painSummary');
                  }
                  if (mood != null) {
                    noteParts.add('Mood: $mood');
                  }
                  final combinedNotes = noteParts.join('. ');
                  // Save to backend if available.
                  String? backendError;
                  bool backendOk = false;
                  try {
                    if (existingCycleId != null) {
                      await ref.read(backendApiProvider).updateCycle(
                        existingCycleId,
                        {
                          'startDate': DateFormat('yyyy-MM-dd').format(start!),
                          if (end != null)
                            'endDate': DateFormat('yyyy-MM-dd').format(end!),
                          'flow': flow,
                          'notes': combinedNotes,
                        },
                      );
                    } else {
                      await ref.read(backendApiProvider).createCycle({
                        'startDate': DateFormat('yyyy-MM-dd').format(start!),
                        if (end != null)
                          'endDate': DateFormat('yyyy-MM-dd').format(end!),
                        'flow': flow,
                        'notes': combinedNotes,
                      });
                    }
                    backendOk = true;
                    // Save per-day period pain as symptoms for AI insights.
                    for (var i = 0; i < painLevels.length; i++) {
                      final sev = painLevels[i];
                      if (sev <= 0) continue;
                      final dayDate = start!.add(Duration(days: i));
                      try {
                        await ref.read(backendApiProvider).createSymptom({
                          'name': 'Period pain',
                          'severity': sev,
                          'symptomDate':
                              DateFormat('yyyy-MM-dd').format(dayDate),
                          'notes': 'Logged with period (day ${i + 1})',
                        });
                      } catch (_) {
                        // Symptom save is best-effort; do not block period save.
                      }
                    }
                  } catch (e) {
                    backendError = e.toString();
                  }
                  // Close the dialog first so the UI stays on the Calendar tab.
                  if (context.mounted) Navigator.pop(context);
                  // Wait for the dialog's exit animation to finish before
                  // touching providers, to avoid "_dependents.isEmpty" and
                  // "used after disposed" assertion errors.
                  await Future.delayed(const Duration(milliseconds: 350));
                  disposeControllers();
                  if (!rootContext.mounted) return;
                  ref.invalidate(homeDataProvider);
                  ref.invalidate(calendarMonthLogsProvider(month));
                  ref.invalidate(cycleCurrentProvider);
                  ref.invalidate(cyclePredictionsProvider);
                  ref.invalidate(cycleHistoryProvider);
                  ref.invalidate(cycleHistoryProvider((page: 1, limit: 50)));
                  ref.invalidate(cycleHistoryProvider((page: 1, limit: 100)));
                  try {
                    await ref.read(cycleHistoryProvider((page: 1, limit: 50)).future);
                  } catch (_) {}
                  try {
                    await ref.read(homeDataProvider.future);
                  } catch (_) {}
                  if (!rootContext.mounted) return;
                  final messenger = ScaffoldMessenger.of(rootContext);
                  if (supabaseError == null && backendOk) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Period record saved.')),
                    );
                  } else if (supabaseError == null && !backendOk) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Period saved to daily log, but cycle sync failed: ${backendError ?? 'unknown'}',
                        ),
                      ),
                    );
                  } else if (supabaseError != null && backendOk) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Saved to cycle history, but daily log sync failed: $supabaseError',
                        ),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Could not save period: $supabaseError'
                          '${backendError != null ? ' (backend: $backendError)' : ''}',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (rootContext.mounted) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      SnackBar(content: Text('Could not save period: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    // Dispose controllers after the dialog's exit animation completes (covers
    // the cancel path, where Save is never pressed).
    Future.delayed(const Duration(milliseconds: 350), disposeControllers);
  }

  Set<String> _periodDayKeys(
      List<Map<String, dynamic>> periods, DateTime month) {
    final result = <String>{};
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    for (final row in periods) {
      final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
      if (start == null) continue;
      final end = DateTime.tryParse(row['end_date']?.toString() ?? '');
      final s = start.isBefore(first) ? first : start;
      final e = (end ?? start).isAfter(last) ? last : (end ?? start);
      if (e.isBefore(s)) continue;
      var d = s;
      while (!d.isAfter(e)) {
        result.add(DateFormat('yyyy-MM-dd').format(d));
        d = d.add(const Duration(days: 1));
      }
    }
    return result;
  }

  Set<String> _predictedPeriodKeys(
      AsyncValue<Map<String, dynamic>> predictions, DateTime month) {
    final data = predictions.asData?.value;
    final startStr = data?['predictedNextPeriodStart']?.toString();
    if (startStr == null) return <String>{};
    final start = DateTime.tryParse(startStr);
    if (start == null) return <String>{};
    final avgFlow = (data?['averagePeriodDuration'] as num?)?.toInt() ?? 5;
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final result = <String>{};
    var d = start;
    for (var i = 0; i < avgFlow; i++) {
      final day = d.add(Duration(days: i));
      if (day.isBefore(first) || day.isAfter(last)) continue;
      result.add(DateFormat('yyyy-MM-dd').format(day));
    }
    return result;
  }

  int? _averageLoggedPeriodDuration(List<Map<String, dynamic>> periods) {
    final durations = <int>[];
    for (final row in periods) {
      final start = DateTime.tryParse(row['start_date']?.toString() ?? '');
      final end = DateTime.tryParse(row['end_date']?.toString() ?? '');
      if (start == null || end == null) continue;
      final duration = DateTime(end.year, end.month, end.day)
              .difference(DateTime(start.year, start.month, start.day))
              .inDays +
          1;
      if (duration > 0 && duration <= 20) durations.add(duration);
    }
    if (durations.isEmpty) return null;
    return (durations.reduce((a, b) => a + b) / durations.length).round();
  }

  String? _currentPhase(int? day, int? length) {
    if (day == null || length == null || day < 1 || day > length) return null;
    if (day <= 5) return 'menstrual';
    if (day < length - 14) return 'follicular';
    if (day <= length - 12) return 'ovulation';
    return 'luteal';
  }

  String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return DateFormat('MMM d').format(date);
  }
}

class _CycleRingPainter extends CustomPainter {
  const _CycleRingPainter({
    required this.daysInMonth,
    required this.periodKeys,
    required this.predictedKeys,
    required this.today,
    required this.month,
  });

  final int daysInMonth;
  final Set<String> periodKeys;
  final Set<String> predictedKeys;
  final DateTime today;
  final DateTime month;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 10;
    const strokeWidth = 14.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (var i = 0; i < daysInMonth; i++) {
      final date = DateTime(month.year, month.month, i + 1);
      final key = DateFormat('yyyy-MM-dd').format(date);
      final isPeriod = periodKeys.contains(key);
      final isPredicted = predictedKeys.contains(key);
      final isToday = date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;

      final color = isPeriod
          ? _rose
          : isPredicted
              ? const Color(0xFFF3C6D8)
              : const Color(0xFFEDE7EF);

      final startAngle = -math.pi / 2 + (2 * math.pi * i / daysInMonth);
      final sweep = 2 * math.pi / daysInMonth - 0.04;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );

      if (isToday) {
        final angle = startAngle + sweep / 2;
        final x = center.dx + radius * math.cos(angle);
        final y = center.dy + radius * math.sin(angle);
        canvas.drawCircle(
          Offset(x, y),
          6,
          Paint()..color = _plum,
        );
        canvas.drawCircle(
          Offset(x, y),
          3,
          Paint()..color = Colors.white,
        );
      }
    }

    for (var i = 0; i < daysInMonth; i += 5) {
      final angle = -math.pi / 2 + (2 * math.pi * (i + 0.5) / daysInMonth);
      final x = center.dx + (radius - 26) * math.cos(angle);
      final y = center.dy + (radius - 26) * math.sin(angle);
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(color: _muted, fontSize: 8),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }

    final tp = TextPainter(
      text: TextSpan(
        text: DateFormat('MMM').format(month),
        style: const TextStyle(
          color: _ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter old) =>
      old.periodKeys != periodKeys ||
      old.predictedKeys != predictedKeys ||
      old.month != month;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: _muted, fontSize: 8)),
        ],
      );
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(label,
                  style: const TextStyle(color: _muted, fontSize: 9)),
            ),
            Expanded(
              flex: 4,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}