import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/backend_providers.dart';
import '../core/widgets/luna_chatbot_fab.dart';
import '../routing/app_routes.dart';

const _ink = Color(0xFF49364F);
const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);

const _options = <({String key, String label, IconData icon, Color color})>[
  (key: 'SEXUAL_HEALTH_CHECK_IN', label: 'Check-in', icon: Icons.favorite_border, color: Color(0xFFCE789D)),
  (key: 'SEXUAL_ACTIVITY_HISTORY', label: 'History', icon: Icons.history_rounded, color: Color(0xFF755B88)),
  (key: 'LIBIDO_SUPPORT', label: 'Libido', icon: Icons.trending_up_rounded, color: Color(0xFF89BFCB)),
  (key: 'SEXUAL_COMFORT', label: 'Comfort', icon: Icons.healing_rounded, color: Color(0xFFB89CCC)),
  (key: 'SEXUAL_SATISFACTION', label: 'Satisfaction', icon: Icons.sentiment_satisfied_rounded, color: Color(0xFFE2A95F)),
  (key: 'PREGNANCY_CONCERN', label: 'Pregnancy', icon: Icons.pregnant_woman_rounded, color: Color(0xFFD57E95)),
  (key: 'CONTRACEPTION_SUPPORT', label: 'Contraception', icon: Icons.shield_rounded, color: Color(0xFF9B82B4)),
  (key: 'STI_AWARENESS', label: 'STI Info', icon: Icons.health_and_safety_rounded, color: Color(0xFF78AFBC)),
  (key: 'CYCLE_SEXUAL_HEALTH', label: 'Cycle', icon: Icons.water_drop_rounded, color: Color(0xFFAA8BC6)),
  (key: 'EMOTIONAL_INTIMACY', label: 'Intimacy', icon: Icons.favorite_rounded, color: Color(0xFFD18EAA)),
  (key: 'SEXUAL_HEALTH_PATTERNS', label: 'Patterns', icon: Icons.insights_rounded, color: Color(0xFF91AFC0)),
];

class _SSMessage {
  _SSMessage({required this.isUser, required this.text, this.followUp});
  final bool isUser;
  final String text;
  final Map<String, dynamic>? followUp;
}

class SexualSupportScreen extends ConsumerStatefulWidget {
  const SexualSupportScreen({super.key});

  @override
  ConsumerState<SexualSupportScreen> createState() => _SexualSupportScreenState();
}

class _SexualSupportScreenState extends ConsumerState<SexualSupportScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final TextEditingController _answerController = TextEditingController();
  final List<_SSMessage> _messages = [];
  String? _sessionId;
  Map<String, dynamic>? _pendingFollowUp;
  String? _pendingQuestionId;
  bool _loading = false;
  bool _submittingAnswer = false;

  @override
  void initState() {
    super.initState();
    _messages.add(_SSMessage(
      isUser: false,
      text: "Hi, I'm Luna. I can support your sexual health questions. "
          "Choose a topic below or type a question. I use your saved records only with your consent and never diagnose.",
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
    final session = await api.createSexualSupportSession();
    _sessionId = (session['data'] as Map<String, dynamic>)['id'].toString();
  }

  Future<void> _handleResponse(Map<String, dynamic> response) async {
    final msg = response['message']?.toString() ?? 'Done.';
    final fq = response['followUpQuestion'];
    Map<String, dynamic>? followUp;
    if (fq is Map<String, dynamic>) {
      followUp = fq;
    } else if (fq is Map) {
      followUp = Map<String, dynamic>.from(fq);
    }
    setState(() {
      _messages.add(_SSMessage(isUser: false, text: msg, followUp: followUp));
      _pendingFollowUp = followUp;
      _pendingQuestionId = followUp?['id']?.toString();
    });
  }

  Future<void> _sendOption(String key, String label) async {
    if (_loading) return;
    setState(() {
      _messages.add(_SSMessage(isUser: true, text: label));
      _loading = true;
    });
    _scrollToBottom();
    try {
      await _createSessionIfNeeded();
      final api = ref.read(backendApiProvider);
      final response = await api.sendSexualSupportMessage(
        _sessionId!,
        key,
        selectedOption: key,
      );
      await _handleResponse(response);
    } catch (e) {
      setState(() {
        _messages.add(_SSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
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
      _messages.add(_SSMessage(isUser: true, text: message));
      _loading = true;
    });
    _input.clear();
    _scrollToBottom();
    try {
      await _createSessionIfNeeded();
      final api = ref.read(backendApiProvider);
      final response = await api.sendSexualSupportMessage(_sessionId!, message);
      await _handleResponse(response);
    } catch (e) {
      setState(() {
        _messages.add(_SSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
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
      final response = await api.submitSexualSupportAnswer(_sessionId!, qid, answer);
      final msg = response['message']?.toString() ?? 'Thank you.';
      final fq = response['followUpQuestion'];
      Map<String, dynamic>? followUp;
      if (fq is Map<String, dynamic>) followUp = fq;
      else if (fq is Map) followUp = Map<String, dynamic>.from(fq);
      setState(() {
        _messages.add(_SSMessage(isUser: true, text: answer));
        _messages.add(_SSMessage(isUser: false, text: msg, followUp: followUp));
        _pendingFollowUp = followUp;
        _pendingQuestionId = followUp?['id']?.toString();
        _answerController.clear();
      });
    } catch (e) {
      setState(() {
        _messages.add(_SSMessage(isUser: false, text: 'Sorry, I could not reach the server: $e'));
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
          'Sexual Support',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
        actions: [
          IconButton(
            tooltip: 'Sexual Health',
            icon: const Icon(Icons.favorite_border),
            onPressed: () => context.push(AppRoutes.sexualHealth),
          ),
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
                height: 42,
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
                        hintText: 'Ask about sexual health...',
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
    this.followUp,
    required this.answerController,
    required this.submitting,
    required this.onSubmitAnswer,
  });

  final String text;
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
              children: const [
                Icon(Icons.auto_awesome_rounded, color: _plum, size: 16),
                SizedBox(width: 6),
                Text('Luna', style: TextStyle(color: _plum, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(color: _ink, fontSize: 13, height: 1.45)),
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
