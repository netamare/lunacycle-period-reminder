import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/backend_providers.dart';
import '../core/widgets/luna_chatbot_fab.dart';

const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);
const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);

const _options = <({String key, String label, IconData icon})>[
  (key: 'LAST_PERIOD', label: 'My Last Period', icon: Icons.water_drop_rounded),
  (key: 'NEXT_PERIOD_PREDICTION', label: 'Next Period Prediction', icon: Icons.event_rounded),
  (key: 'AVERAGE_CYCLE_LENGTH', label: 'Average Cycle Length', icon: Icons.loop_rounded),
  (key: 'AVERAGE_PERIOD_DURATION', label: 'Average Period Duration', icon: Icons.timelapse_rounded),
  (key: 'OVULATION_PREDICTION', label: 'Ovulation Prediction', icon: Icons.egg_rounded),
  (key: 'FERTILE_WINDOW', label: 'Fertile Window', icon: Icons.favorite_rounded),
  (key: 'CURRENT_CYCLE_PHASE', label: 'Current Cycle Phase', icon: Icons.brightness_6_rounded),
  (key: 'CYCLE_HISTORY', label: 'Cycle History', icon: Icons.history_rounded),
  (key: 'CYCLE_REGULARITY', label: 'Cycle Regularity', icon: Icons.insights_rounded),
  (key: 'LATE_PERIOD', label: 'Late or Missed Period', icon: Icons.schedule_rounded),
  (key: 'PERIOD_TRENDS', label: 'Period Trends', icon: Icons.trending_up_rounded),
  (key: 'PERIOD_SYMPTOMS', label: 'Period Symptoms', icon: Icons.healing_rounded),
  (key: 'GENERAL_PERIOD_QUESTION', label: 'Ask Luna AI', icon: Icons.chat_bubble_outline_rounded),
];

class PeriodSupportScreen extends ConsumerStatefulWidget {
  const PeriodSupportScreen({super.key});

  @override
  ConsumerState<PeriodSupportScreen> createState() => _PeriodSupportScreenState();
}

class _PeriodSupportScreenState extends ConsumerState<PeriodSupportScreen> {
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  Future<void> _run(String key) async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final api = ref.read(backendApiProvider);
      Map<String, dynamic> response;
      if (key == 'LAST_PERIOD' ||
          key == 'AVERAGE_CYCLE_LENGTH' ||
          key == 'AVERAGE_PERIOD_DURATION' ||
          key == 'CYCLE_REGULARITY' ||
          key == 'PERIOD_TRENDS' ||
          key == 'PERIOD_SYMPTOMS' ||
          key == 'CYCLE_HISTORY') {
        // Use summary/patterns/history endpoints where possible.
        if (key == 'PERIOD_TRENDS' || key == 'CYCLE_REGULARITY') {
          response = await api.periodSupportPatterns();
        } else if (key == 'PERIOD_SYMPTOMS') {
          response = await api.periodSupportSummary();
        } else {
          response = await api.periodSupportSummary();
        }
      } else if (key == 'NEXT_PERIOD_PREDICTION' ||
          key == 'OVULATION_PREDICTION' ||
          key == 'FERTILE_WINDOW' ||
          key == 'CURRENT_CYCLE_PHASE' ||
          key == 'LATE_PERIOD') {
        response = await api.periodSupportPredictions();
      } else {
        // GENERAL_PERIOD_QUESTION: open a session and send a generic message.
        final session = await api.createPeriodSupportSession();
        final sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
        response = await api.sendPeriodSupportMessage(
          sessionId,
          'Tell me about my period and cycle.',
        );
      }
      // Also call the unified message endpoint for a friendly message for known options.
      if (key != 'GENERAL_PERIOD_QUESTION') {
        final session = await api.createPeriodSupportSession();
        final sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
        final unified = await api.sendPeriodSupportMessage(
          sessionId,
          key,
          selectedOption: key,
        );
        response = unified;
      }
      setState(() => _result = response);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Period Support',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose a topic. Luna uses your recorded cycle data.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dark ? Colors.white70 : _muted,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in _options)
                    ActionChip(
                      avatar: Icon(opt.icon, size: 16, color: _plum),
                      label: Text(opt.label, style: const TextStyle(fontSize: 12)),
                      onPressed: _loading ? null : () => _run(opt.key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: _rose, strokeWidth: 2),
                  ),
                ),
              if (_error != null)
                Text(
                  'Could not load: $_error',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              if (_result != null) _ResultCard(result: _result!),
            ],
          ),
        ),
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final message = result['message']?.toString() ??
        (result['data'] is Map ? (result['data'] as Map)['message']?.toString() : null) ??
        'Done.';
    final data = result['data'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: .18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.4,
              color: dark ? Colors.white : _ink,
            ),
          ),
          if (data is Map && data.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              data.toString(),
              style: const TextStyle(fontSize: 10, color: _muted),
            ),
          ],
          if (result['followUpQuestion'] != null) ...[
            const SizedBox(height: 8),
            Text(
              'Follow-up: ${result['followUpQuestion']}',
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ],
      ),
    );
  }
}
