import 'dart:math' as math;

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

class _PSMessage {
  _PSMessage({required this.isUser, required this.text, this.data, this.followUp});
  final bool isUser;
  final String text;
  final Map<String, dynamic>? data;
  final Map<String, dynamic>? followUp;
}

class PeriodSupportScreen extends ConsumerStatefulWidget {
  const PeriodSupportScreen({super.key});

  @override
  ConsumerState<PeriodSupportScreen> createState() => _PeriodSupportScreenState();
}

class _PeriodSupportScreenState extends ConsumerState<PeriodSupportScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final TextEditingController _answerController = TextEditingController();
  final List<_PSMessage> _messages = [];
  String? _sessionId;
  Map<String, dynamic>? _pendingFollowUp;
  String? _pendingQuestionId;
  bool _loading = false;
  bool _submittingAnswer = false;

  @override
  void initState() {
    super.initState();
    _messages.add(_PSMessage(
      isUser: false,
      text: "Hi, I'm Luna. I can help with your period and cycle questions. "
          "Choose a topic below or type a question. I use your saved records and never diagnose.",
    ));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _createSessionIfNeeded() async {
    if (_sessionId != null) return;
    final api = ref.read(backendApiProvider);
    final session = await api.createPeriodSupportSession();
    _sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
  }

  Future<void> _handleResponse(Map<String, dynamic> response) async {
    final msg = response['message']?.toString() ?? 'Done.';
    final data = response['data'];
    final dataMap = data is Map<String, dynamic>
        ? data
        : (data is Map ? Map<String, dynamic>.from(data) : null);
    final fq = response['followUpQuestion'];
    Map<String, dynamic>? followUp;
    if (fq is Map<String, dynamic>) {
      followUp = fq;
    } else if (fq is Map) {
      followUp = Map<String, dynamic>.from(fq);
    }
    setState(() {
      _messages.add(_PSMessage(isUser: false, text: msg, data: dataMap, followUp: followUp));
      _pendingFollowUp = followUp;
      _pendingQuestionId = followUp?['id']?.toString();
    });
  }

  Future<void> _sendOption(String key, String label) async {
    if (_loading) return;
    setState(() {
      _messages.add(_PSMessage(isUser: true, text: label));
      _loading = true;
    });
    _scrollToBottom();
    try {
      await _createSessionIfNeeded();
      final api = ref.read(backendApiProvider);
      final response = await api.sendPeriodSupportMessage(
        _sessionId!,
        key,
        selectedOption: key,
      );
      await _handleResponse(response);
    } catch (e) {
      setState(() {
        _messages.add(_PSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
      });
    } finally {
      setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _input.text).trim();
    if (message.isEmpty || _loading) return;
    setState(() {
      _messages.add(_PSMessage(isUser: true, text: message));
      _loading = true;
    });
    _input.clear();
    _scrollToBottom();
    try {
      await _createSessionIfNeeded();
      final api = ref.read(backendApiProvider);
      final response = await api.sendPeriodSupportMessage(_sessionId!, message);
      await _handleResponse(response);
    } catch (e) {
      setState(() {
        _messages.add(_PSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
      });
    } finally {
      setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  Future<void> _submitAnswer() async {
    if (_sessionId == null || _pendingFollowUp == null) return;
    final answer = _answerController.text.trim();
    if (answer.isEmpty) return;
    setState(() => _submittingAnswer = true);
    try {
      final api = ref.read(backendApiProvider);
      final qid = _pendingQuestionId ?? (_pendingFollowUp!['id']?.toString() ?? '');
      final response = await api.submitPeriodSupportAnswer(_sessionId!, qid, answer);
      final msg = response['message']?.toString() ?? 'Thank you.';
      setState(() {
        _messages.add(_PSMessage(isUser: true, text: answer));
        _messages.add(_PSMessage(isUser: false, text: msg));
        _pendingFollowUp = null;
        _pendingQuestionId = null;
        _answerController.clear();
      });
    } catch (e) {
      setState(() {
        _messages.add(_PSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
      });
    } finally {
      setState(() => _submittingAnswer = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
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
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _messages.length + (_loading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const _TypingBubble();
                  }
                  final m = _messages[index];
                  final isLastAssistant = !m.isUser && index == _messages.length - 1;
                  if (m.isUser) {
                    return _UserBubble(text: m.text);
                  }
                  return _AssistantBubble(
                    text: m.text,
                    data: m.data,
                    followUp: isLastAssistant ? _pendingFollowUp : m.followUp,
                    answerController: _answerController,
                    submitting: _submittingAnswer,
                    onSubmitAnswer: _submitAnswer,
                  );
                },
              ),
            ),
            if (_pendingFollowUp == null)
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  itemCount: _options.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final opt = _options[i];
                    return ActionChip(
                      avatar: Icon(opt.icon, size: 14, color: opt.color),
                      label: Text(opt.label, style: const TextStyle(fontSize: 11)),
                      onPressed: _loading ? null : () => _sendOption(opt.key, opt.label),
                    );
                  },
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(top: BorderSide(color: const Color(0xFFF0E7F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask about your cycle...',
                        filled: true,
                        fillColor: dark ? Colors.white10 : const Color(0xFFF8F3FA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : () => _send(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _rose,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_rose, _plum]),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4)),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({
    required this.text,
    this.data,
    this.followUp,
    required this.answerController,
    required this.submitting,
    required this.onSubmitAnswer,
  });

  final String text;
  final Map<String, dynamic>? data;
  final Map<String, dynamic>? followUp;
  final TextEditingController answerController;
  final bool submitting;
  final VoidCallback onSubmitAnswer;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFF7FB), Color(0xFFF3EFFA)]),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(color: _plum.withValues(alpha: .06), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const LunaAvatar(size: 22),
                const SizedBox(width: 6),
                const Text('Luna', style: TextStyle(color: _plum, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(color: _ink, fontSize: 13, height: 1.45)),
            if (data != null && data!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _DataSection(data: data!),
            ],
            if (followUp != null) ...[
              const SizedBox(height: 10),
              _FollowUpCard(
                followUp: followUp!,
                controller: answerController,
                submitting: submitting,
                onSubmit: onSubmitAnswer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();
  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EFFA),
          borderRadius: BorderRadius.circular(18),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = (_c.value * 2 * math.pi) - (i * math.pi / 3);
                final scale = 0.6 + 0.4 * (0.5 + 0.5 * math.sin(phase));
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _plum,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

// Reused data section and helpers below (same as before)
class _DataSection extends StatelessWidget {
  const _DataSection({required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final widgets = <Widget>[];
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
    final prediction = data['prediction'];
    if (prediction is Map) {
      final p = Map<String, dynamic>.from(prediction);
      widgets.add(_InfoCard(
        title: 'Prediction',
        icon: Icons.event_rounded,
        color: _plum,
        rows: [
          if (p['estimatedNextPeriod'] != null) ('Next period', p['estimatedNextPeriod'].toString()),
          if (p['estimatedOvulationDate'] != null) ('Ovulation', p['estimatedOvulationDate'].toString()),
          if (p['fertileWindowStart'] != null) ('Fertile window', '${p['fertileWindowStart']} to ${p['fertileWindowEnd']}'),
          if (p['averageCycleLength'] != null) ('Avg cycle', '${p['averageCycleLength']} days'),
          if (p['daysRemaining'] != null) ('Days remaining', '${p['daysRemaining']}'),
          if (p['reliability'] != null) ('Reliability', p['reliability'].toString()),
          if (p['currentCycleDay'] != null) ('Cycle day', '${p['currentCycleDay']}'),
          if (p['phase'] != null) ('Phase', p['phase'].toString()),
        ],
      ));
    }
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
          if (a['cycleVariability'] != null) ('Variability', '${(a['cycleVariability'] as num).toStringAsFixed(1)} days'),
        ],
      ));
    }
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
    final patterns = data['patterns'];
    if (patterns is List && patterns.isNotEmpty) {
      widgets.add(_ChipSection(
        title: 'Patterns',
        icon: Icons.auto_graph_rounded,
        color: const Color(0xFFAA8BC6),
        items: patterns.map((e) => e.toString()).toList(),
      ));
    }
    final records = data['records'];
    if (records is List && records.isNotEmpty) {
      widgets.add(_RecordsSection(records: records));
    }
    final symptoms = data['symptoms'];
    if (symptoms is List && symptoms.isNotEmpty) {
      widgets.add(_SymptomsSection(symptoms: symptoms));
    }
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
  const _InfoCard({required this.title, required this.icon, required this.color, required this.rows});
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
              Text(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(width: 120, child: Text(row.$1, style: const TextStyle(color: _muted, fontSize: 10))),
                  Expanded(child: Text(row.$2, style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w700))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipSection extends StatelessWidget {
  const _ChipSection({required this.title, required this.icon, required this.color, required this.items});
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
                  decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(12)),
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
                    Expanded(child: Text('${r['startDate'] ?? ''}  →  ${r['endDate'] ?? 'ongoing'}', style: const TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w600))),
                    if (r['flow'] != null) Text(r['flow'].toString(), style: const TextStyle(color: _muted, fontSize: 9)),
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
                child: Text('${s['name'] ?? ''}  ·  ${s['date'] ?? ''}', style: const TextStyle(color: _ink, fontSize: 10)),
              ),
        ],
      ),
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  const _FollowUpCard({required this.followUp, required this.controller, required this.submitting, required this.onSubmit});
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