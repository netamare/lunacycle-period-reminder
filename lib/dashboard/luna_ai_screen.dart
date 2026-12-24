import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/backend_providers.dart';
import '../core/widgets/luna_avatar.dart';
import '../routing/app_routes.dart';
import 'sexual_health_models.dart';
import 'sexual_health_widgets.dart';

const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

/// Entry screen for the Luna AI assistant.
class LunaAiScreen extends StatelessWidget {
  const LunaAiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Luna AI',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: const LunaAvatar(size: 96)),
              const SizedBox(height: 20),
              Text(
                "Hi, I'm Luna",
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                  color: dark ? Colors.white : _ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your private assistant for questions about your cycle, '
                'symptoms and wellbeing.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                  color: dark ? Colors.white70 : _muted,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: .18),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'The conversation view will appear here once the '
                        'Luna AI service is connected. The floating button '
                        'is ready on every page.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.4,
                          color: dark ? Colors.white70 : _muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.periodSupport),
                icon: const Icon(Icons.water_drop_rounded, size: 16),
                label: const Text('Open Period Support'),
              ),
              const SizedBox(height: 24),
              const _SexualHealthQuestions(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SexualHealthQuestions extends ConsumerStatefulWidget {
  const _SexualHealthQuestions();

  @override
  ConsumerState<_SexualHealthQuestions> createState() =>
      _SexualHealthQuestionsState();
}

class _SexualHealthQuestionsState
    extends ConsumerState<_SexualHealthQuestions> {
  String? _concern;

  @override
  Widget build(BuildContext context) {
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sexual health questions',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pick a topic. Luna asks one question at a time and never diagnoses.',
            style: TextStyle(color: shMuted, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in shConcerns.entries)
                ChoiceChip(
                  label: Text(entry.value, style: const TextStyle(fontSize: 10)),
                  selected: _concern == entry.key,
                  onSelected: (s) =>
                      setState(() => _concern = s ? entry.key : null),
                ),
            ],
          ),
          if (_concern != null) ...[
            const SizedBox(height: 12),
            _QuestionCard(concern: _concern!),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.sexualHealth),
            icon: const Icon(Icons.favorite_border, size: 16),
            label: const Text('Open sexual health check-in'),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends ConsumerWidget {
  const _QuestionCard({required this.concern});
  final String concern;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(sexualHealthQuestionProvider(concern));
    return q.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(8),
        child: CircularProgressIndicator(color: shRose, strokeWidth: 2),
      ),
      error: (e, _) => Text(
        'Could not load question: $e',
        style: const TextStyle(color: shMuted, fontSize: 10),
      ),
      data: (data) {
        final urgent = data['urgent'] == true;
        final support = data['stopRoutineQuestions'] == true &&
            data['message'] != null &&
            !urgent;
        final message = data['message']?.toString();
        final question = data['question']?.toString();
        final sensitive = data['sensitive'] == true;
        if (urgent) {
          return ShAlert(text: message ?? 'Urgent care may be needed.', urgent: true);
        }
        if (support) {
          return ShAlert(
            text: message ?? 'Your safety matters.',
            urgent: false,
            icon: Icons.favorite_border_rounded,
          );
        }
        if (question == null) {
          return ShEmpty(message ?? 'I have the details you shared so far.');
        }
        return ShCard(
          gradient: const [Color(0xFFFFF0F4), Color(0xFFFFFCFD)],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sensitive)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text(
                    'Sensitive question — you can skip it.',
                    style: TextStyle(color: shMuted, fontSize: 9),
                  ),
                ),
              Text(
                question,
                style: const TextStyle(
                  color: shInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton(
                    onPressed: () {},
                    child: const Text('Skip', style: TextStyle(fontSize: 11)),
                  ),
                  const Spacer(),
                  FilledButton.tonal(
                    onPressed: () => context.push(AppRoutes.sexualHealth),
                    child: const Text(
                      'Answer in check-in',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
