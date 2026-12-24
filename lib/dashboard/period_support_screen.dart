import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/backend_providers.dart';
import '../core/widgets/luna_avatar.dart';
import '../core/widgets/luna_chatbot_fab.dart';
import '../routing/app_routes.dart';

const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);
const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);

const _options = <({String key, String label, String desc, IconData icon, Color color})>[
  (key: 'LAST_PERIOD', label: 'My Last Period', desc: 'See your most recent period details.', icon: Icons.water_drop_rounded, color: Color(0xFFCE789D)),
  (key: 'NEXT_PERIOD_PREDICTION', label: 'Next Period', desc: 'Estimate your next period date.', icon: Icons.event_rounded, color: Color(0xFF755B88)),
  (key: 'AVERAGE_CYCLE_LENGTH', label: 'Cycle Length', desc: 'Your average cycle length.', icon: Icons.loop_rounded, color: Color(0xFF89BFCB)),
  (key: 'AVERAGE_PERIOD_DURATION', label: 'Period Duration', desc: 'Average bleeding days.', icon: Icons.timelapse_rounded, color: Color(0xFFB89CCC)),
  (key: 'OVULATION_PREDICTION', label: 'Ovulation', desc: 'Estimated ovulation date.', icon: Icons.egg_rounded, color: Color(0xFFE2A95F)),
  (key: 'FERTILE_WINDOW', label: 'Fertile Window', desc: 'Estimated fertile window.', icon: Icons.favorite_rounded, color: Color(0xFFD57E95)),
  (key: 'CURRENT_CYCLE_PHASE', label: 'Cycle Phase', desc: 'Your current cycle phase.', icon: Icons.brightness_6_rounded, color: Color(0xFF9B82B4)),
  (key: 'CYCLE_HISTORY', label: 'Cycle History', desc: 'Review previous cycles.', icon: Icons.history_rounded, color: Color(0xFF78AFBC)),
  (key: 'CYCLE_REGULARITY', label: 'Regularity', desc: 'How regular your cycles are.', icon: Icons.insights_rounded, color: Color(0xFFAA8BC6)),
  (key: 'LATE_PERIOD', label: 'Late Period', desc: 'Analyze a late period.', icon: Icons.schedule_rounded, color: Color(0xFFD18EAA)),
  (key: 'PERIOD_TRENDS', label: 'Trends', desc: 'Changes over time.', icon: Icons.trending_up_rounded, color: Color(0xFF91AFC0)),
  (key: 'PERIOD_SYMPTOMS', label: 'Symptoms', desc: 'Symptom patterns.', icon: Icons.healing_rounded, color: Color(0xFFE6B66E)),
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
  String? _sessionId;
  Map<String, dynamic>? _followUp;
  final TextEditingController _answerController = TextEditingController();
  bool _submittingAnswer = false;
  String? _selectedKey;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _run(String key) async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _followUp = null;
      _selectedKey = key;
      _answerController.clear();
    });
    try {
      final api = ref.read(backendApiProvider);
      final session = await api.createPeriodSupportSession();
      final sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
      final response = await api.sendPeriodSupportMessage(
        sessionId,
        key,
        selectedOption: key,
      );
      setState(() {
        _sessionId = sessionId;
        _result = response;
        final fq = response['followUpQuestion'];
        if (fq is Map<String, dynamic>) _followUp = fq;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _submitAnswer() async {
    if (_sessionId == null || _followUp == null) return;
    final answer = _answerController.text.trim();
    if (answer.isEmpty) return;
    setState(() => _submittingAnswer = true);
    try {
      final api = ref.read(backendApiProvider);
      final qid = (_followUp!['id'] ?? '').toString();
      final response = await api.submitPeriodSupportAnswer(_sessionId!, qid, answer);
      setState(() {
        _followUp = null;
        _answerController.clear();
        // Append confirmation to message.
        final msg = response['message']?.toString();
        if (msg != null && _result != null) {
          _result = Map<String, dynamic>.from(_result!)
            ..['message'] = '${_result!['message']}\n\n$msg';
        }
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _submittingAnswer = false);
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
        actions: [
          IconButton(
            tooltip: 'Luna AI',
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: () => context.push(AppRoutes.lunaAi),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroCard(),
              const SizedBox(height: 16),
              Text(
                'Choose a topic. Luna uses your recorded cycle data.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dark ? Colors.white70 : _muted,
                ),
              ),
              const SizedBox(height: 12),
              _OptionGrid(
                selected: _selectedKey,
                loading: _loading,
                onSelect: _run,
              ),
              const SizedBox(height: 16),
              if (_loading)
                const _LoadingCard()
              else if (_error != null)
                _ErrorCard(message: _error!, onRetry: _selectedKey == null ? null : () => _run(_selectedKey!))
              else if (_result != null)
                _ResultCard(
                  result: _result!,
                  followUp: _followUp,
                  answerController: _answerController,
                  submitting: _submittingAnswer,
                  onSubmitAnswer: _submitAnswer,
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE8F0), Color(0xFFF2E9FB), Color(0xFFE9ECFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .09),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const LunaAvatar(size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your cycle, understood',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Estimates from your saved history. Never a guarantee.',
                  style: TextStyle(color: _muted, fontSize: 10, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionGrid extends StatelessWidget {
  const _OptionGrid({
    required this.selected,
    required this.loading,
    required this.onSelect,
  });

  final String? selected;
  final bool loading;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        final gap = 10.0;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final opt in _options)
              _OptionCard(
                opt: opt,
                width: width,
                selected: selected == opt.key,
                disabled: loading,
                onTap: () => onSelect(opt.key),
              ),
          ],
        );
      },
    );
  }
}

class _OptionCard extends StatefulWidget {
  const _OptionCard({
    required this.opt,
    required this.width,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final ({String key, String label, String desc, IconData icon, Color color}) opt;
  final double width;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  State<_OptionCard> createState() => _OptionCardState();
}

class _OptionCardState extends State<_OptionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final opt = widget.opt;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: opt.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.disabled ? null : widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? .96 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: widget.width,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.selected
                    ? [opt.color.withValues(alpha: .18), Colors.white]
                    : [Colors.white, const Color(0xFFF8F3FA)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: widget.selected ? opt.color : const Color(0xFFF0E7F0),
                width: widget.selected ? 1.6 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _plum.withValues(alpha: widget.selected ? .12 : .04),
                  blurRadius: widget.selected ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [opt.color, opt.color.withValues(alpha: .7)],
                    ),
                  ),
                  child: Icon(opt.icon, color: Colors.white, size: 18),
                ),
                const SizedBox(height: 8),
                Text(
                  opt.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  opt.desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 9, height: 1.3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E7F0)),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(color: _rose, strokeWidth: 2),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Luna is reading your cycle data...',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F3),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _rose.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: _rose, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Could not load: $message',
                  style: const TextStyle(color: _ink, fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onRetry, child: const Text('Try again')),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.followUp,
    required this.answerController,
    required this.submitting,
    required this.onSubmitAnswer,
  });

  final Map<String, dynamic> result;
  final Map<String, dynamic>? followUp;
  final TextEditingController answerController;
  final bool submitting;
  final VoidCallback onSubmitAnswer;

  @override
  Widget build(BuildContext context) {
    final message = result['message']?.toString() ?? 'Done.';
    final data = result['data'];
    final dataMap = data is Map<String, dynamic>
        ? data
        : (data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{});

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF7FB), Color(0xFFF3EFFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const LunaAvatar(size: 28),
              const SizedBox(width: 8),
              const Text(
                'Luna',
                style: TextStyle(color: _plum, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: _ink, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 12),
          _DataSection(data: dataMap),
          if (followUp != null) ...[
            const SizedBox(height: 12),
            _FollowUpCard(
              followUp: followUp!,
              controller: answerController,
              submitting: submitting,
              onSubmit: onSubmitAnswer,
            ),
          ],
          if (result['suggestedActions'] is List &&
              (result['suggestedActions'] as List).isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in (result['suggestedActions'] as List))
                  ActionChip(
                    label: Text(
                      a.toString().replaceAll('_', ' ').toLowerCase(),
                      style: const TextStyle(fontSize: 10),
                    ),
                    onPressed: () {},
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DataSection extends StatelessWidget {
  const _DataSection({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final widgets = <Widget>[];

    // Last period
    final lastPeriod = data['lastPeriod'];
    if (lastPeriod is Map) {
      final lp = Map<String, dynamic>.from(lastPeriod);
      widgets.add(_InfoCard(
        title: 'Last period',
        icon: Icons.water_drop_rounded,
        color: _rose,
        rows: [
          ('Start', lp['startDate']?.toString() ?? '—'),
          ('End', lp['endDate']?.toString() ?? 'Ongoing'),
          ('Ongoing', (lp['periodOngoing'] == true) ? 'Yes' : 'No'),
        ],
      ));
    }

    // Prediction
    final prediction = data['prediction'];
    if (prediction is Map) {
      final p = Map<String, dynamic>.from(prediction);
      widgets.add(_InfoCard(
        title: 'Prediction',
        icon: Icons.event_rounded,
        color: _plum,
        rows: [
          if (p['estimatedNextPeriod'] != null)
            ('Next period', p['estimatedNextPeriod'].toString()),
          if (p['estimatedOvulationDate'] != null)
            ('Ovulation', p['estimatedOvulationDate'].toString()),
          if (p['fertileWindowStart'] != null)
            ('Fertile window', '${p['fertileWindowStart']} to ${p['fertileWindowEnd']}'),
          if (p['averageCycleLength'] != null)
            ('Avg cycle', '${p['averageCycleLength']} days'),
          if (p['daysRemaining'] != null)
            ('Days remaining', '${p['daysRemaining']}'),
          if (p['reliability'] != null)
            ('Reliability', p['reliability'].toString()),
          if (p['currentCycleDay'] != null)
            ('Cycle day', '${p['currentCycleDay']}'),
          if (p['phase'] != null)
            ('Phase', p['phase'].toString()),
        ],
      ));
    }

    // Analytics
    final analytics = data['analytics'];
    if (analytics is Map) {
      final a = Map<String, dynamic>.from(analytics);
      widgets.add(_InfoCard(
        title: 'Cycle statistics',
        icon: Icons.insights_rounded,
        color: const Color(0xFF89BFCB),
        rows: [
          ('Avg cycle length', '${a['averageCycleLength'] == null ? '—' : (a['averageCycleLength'] as num).round()} days'),
          ('Avg period duration', '${a['averagePeriodDuration'] == null ? '—' : (a['averagePeriodDuration'] as num).round()} days'),
          ('Cycles analyzed', '${a['validCycleCount'] ?? 0}'),
          if (a['cycleVariability'] != null)
            ('Variability', '${(a['cycleVariability'] as num).toStringAsFixed(1)} days'),
        ],
      ));
    }

    // Current cycle
    final currentCycle = data['currentCycle'];
    if (currentCycle is Map) {
      final c = Map<String, dynamic>.from(currentCycle);
      widgets.add(_InfoCard(
        title: 'Current cycle',
        icon: Icons.brightness_6_rounded,
        color: const Color(0xFF9B82B4),
        rows: [
          if (c['currentCycleDay'] != null) ('Cycle day', '${c['currentCycleDay']}'),
          if (c['phase'] != null) ('Phase', c['phase'].toString()),
        ],
      ));
    }

    // Patterns
    final patterns = data['patterns'];
    if (patterns is List && patterns.isNotEmpty) {
      widgets.add(_ChipSection(
        title: 'Patterns',
        icon: Icons.auto_graph_rounded,
        color: const Color(0xFFAA8BC6),
        items: patterns.map((e) => e.toString()).toList(),
      ));
    }

    // Records
    final records = data['records'];
    if (records is List && records.isNotEmpty) {
      widgets.add(_RecordsSection(records: records));
    }

    // Symptoms
    final symptoms = data['symptoms'];
    if (symptoms is List && symptoms.isNotEmpty) {
      widgets.add(_SymptomsSection(symptoms: symptoms));
    }

    // Variability standalone
    if (data['variability'] != null && analytics == null) {
      widgets.add(_InfoCard(
        title: 'Regularity',
        icon: Icons.insights_rounded,
        color: const Color(0xFFAA8BC6),
        rows: [
          ('Variability', '${(data['variability'] as num).toStringAsFixed(1)} days'),
          ('Records', '${data['recordsCount'] ?? 0}'),
        ],
      ));
    }

    // recordsCount
    if (data['recordsCount'] != null && records == null && analytics == null && lastPeriod == null && prediction == null) {
      widgets.add(_InfoCard(
        title: 'Records',
        icon: Icons.history_rounded,
        color: const Color(0xFF78AFBC),
        rows: [('Recorded periods', '${data['recordsCount']}')],
      ));
    }

    if (widgets.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < widgets.length; i++) ...[
          widgets[i],
          if (i < widgets.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final visible = rows.where((r) => r.$2.trim().isNotEmpty && r.$2 != '—' && r.$2 != 'null').toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(row.$1, style: const TextStyle(color: _muted, fontSize: 10)),
                  ),
                  Expanded(
                    child: Text(
                      row.$2,
                      style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w700),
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

class _ChipSection extends StatelessWidget {
  const _ChipSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in items)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(item, style: const TextStyle(color: _ink, fontSize: 10)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecordsSection extends StatelessWidget {
  const _RecordsSection({required this.records});

  final List<dynamic> records;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF78AFBC).withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, color: Color(0xFF78AFBC), size: 16),
              SizedBox(width: 6),
              Text('Cycle history', style: TextStyle(color: Color(0xFF78AFBC), fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          for (final r in records.take(10))
            if (r is Map)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.circle, size: 6, color: _rose),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${r['startDate'] ?? ''}  →  ${r['endDate'] ?? 'ongoing'}',
                        style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (r['flow'] != null)
                      Text(
                        r['flow'].toString(),
                        style: const TextStyle(color: _muted, fontSize: 9),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _SymptomsSection extends StatelessWidget {
  const _SymptomsSection({required this.symptoms});

  final List<dynamic> symptoms;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6B66E).withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.healing_rounded, color: Color(0xFFE6B66E), size: 16),
              SizedBox(width: 6),
              Text('Recent symptoms', style: TextStyle(color: Color(0xFFE6B66E), fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          for (final s in symptoms.take(12))
            if (s is Map)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${s['name'] ?? ''}  ·  ${s['date'] ?? ''}',
                  style: const TextStyle(color: _ink, fontSize: 10),
                ),
              ),
        ],
      ),
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  const _FollowUpCard({
    required this.followUp,
    required this.controller,
    required this.submitting,
    required this.onSubmit,
  });

  final Map<String, dynamic> followUp;
  final TextEditingController controller;
  final bool submitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final question = followUp['prompt']?.toString() ?? followUp['question']?.toString() ?? 'Please provide more details.';
    final options = followUp['options'];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rose.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded, color: _rose, size: 16),
              SizedBox(width: 6),
              Text('Follow-up question', style: TextStyle(color: _rose, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Text(question, style: const TextStyle(color: _ink, fontSize: 12, height: 1.4)),
          if (options is List && options.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in options)
                  ActionChip(
                    label: Text(o.toString(), style: const TextStyle(fontSize: 10)),
                    onPressed: () {
                      controller.text = o.toString();
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Your answer (optional to skip)',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: submitting ? null : onSubmit,
                style: FilledButton.styleFrom(backgroundColor: _rose),
                child: Text(submitting ? '...' : 'Send'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
