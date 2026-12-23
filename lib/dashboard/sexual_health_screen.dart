import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/backend_api.dart';
import '../backend/backend_providers.dart';
import '../core/widgets/luna_chatbot_fab.dart';
import '../routing/app_routes.dart';
import 'sexual_health_checkin_form.dart';
import 'sexual_health_models.dart';
import 'sexual_health_widgets.dart';

class SexualHealthScreen extends ConsumerStatefulWidget {
  const SexualHealthScreen({super.key});

  @override
  ConsumerState<SexualHealthScreen> createState() =>
      _SexualHealthScreenState();
}

class _SexualHealthScreenState extends ConsumerState<SexualHealthScreen>
    with TickerProviderStateMixin {
  late final TabController _tabs;
  SexualHealthCheckIn? _editing;
  SexualHealthFilters _filters = shNoFilters;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _onSaved() {
    _revision++;
    ref.invalidate(sexualHealthTodayProvider);
    ref.invalidate(sexualHealthHistoryProvider(_filters));
    ref.invalidate(sexualHealthSummaryProvider(shNoFilters));
    ref.invalidate(sexualHealthPatternsProvider(shNoFilters));
    ref.invalidate(sexualHealthPreferencesProvider);
    if (mounted) {
      setState(() => _editing = null);
      _tabs.animateTo(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sexual health',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4),
        ),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Check-in', icon: Icon(Icons.favorite_border)),
            Tab(text: 'History', icon: Icon(Icons.history_rounded)),
            Tab(text: 'Patterns', icon: Icon(Icons.insights_outlined)),
            Tab(text: 'Settings', icon: Icon(Icons.tune_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          SexualHealthCheckInForm(
            key: ValueKey(_editing?.id ?? 'new-$_revision'),
            initial: _editing,
            onSaved: _onSaved,
          ),
          _HistoryTab(
            key: ValueKey('hist-$_revision'),
            filters: _filters,
            onFiltersChanged: (f) => setState(() => _filters = f),
            onEdit: (record) {
              setState(() {
                _editing = record;
                _tabs.animateTo(0);
              });
            },
          ),
          const _PatternsTab(),
          const _SettingsTab(),
        ],
      ),
      floatingActionButton: const LunaChatbotFab(),
    );
  }
}

class _HistoryTab extends ConsumerStatefulWidget {
  const _HistoryTab({
    super.key,
    required this.filters,
    required this.onFiltersChanged,
    required this.onEdit,
  });
  final SexualHealthFilters filters;
  final ValueChanged<SexualHealthFilters> onFiltersChanged;
  final ValueChanged<SexualHealthCheckIn> onEdit;

  @override
  ConsumerState<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<_HistoryTab> {
  int _page = 1;
  final List<SexualHealthCheckIn> _items = [];
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadFirst();
  }

  @override
  void didUpdateWidget(covariant _HistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filters != widget.filters) {
      _items.clear();
      _page = 1;
      _hasMore = true;
      _loaded = false;
      _loadFirst();
    }
  }

  Future<void> _loadFirst() async {
    try {
      final api = ref.read(backendApiProvider);
      final response = await api.historySexualHealth(
        page: 1,
        limit: 20,
        query: shFilterQuery(widget.filters),
      );
      final data = response['data'];
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(
            data is List
                ? data
                    .whereType<Map<String, dynamic>>()
                    .map(SexualHealthCheckIn.new)
                : const [],
          );
        _page = 1;
        _hasMore = (data is List && data.length == 20);
        _loaded = true;
      });
    } on Object catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final api = ref.read(backendApiProvider);
      final response = await api.historySexualHealth(
        page: _page + 1,
        limit: 20,
        query: shFilterQuery(widget.filters),
      );
      final data = response['data'];
      if (!mounted) return;
      setState(() {
        final next = data is List
            ? data
                .whereType<Map<String, dynamic>>()
                .map(SexualHealthCheckIn.new)
            : const Iterable<SexualHealthCheckIn>.empty();
        _items.addAll(next);
        _page += 1;
        _hasMore = data is List && data.length == 20;
      });
    } on Object catch (_) {
      // keep current list
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _delete(SexualHealthCheckIn record) async {
    final id = record.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete check-in?'),
        content: const Text(
          'This removes the check-in permanently. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(backendApiProvider).deleteSexualHealthCheckIn(id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Check-in deleted.')));
        _items.removeWhere((e) => e.id == id);
        setState(() {});
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 96),
      children: [
        _FilterRow(
          filters: widget.filters,
          onChanged: widget.onFiltersChanged,
        ),
        const SizedBox(height: 10),
        if (!_loaded)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: shRose),
            ),
          )
        else if (_items.isEmpty)
          const ShEmpty('No check-ins yet. Add one on the Check-in tab.')
        else ...[
          for (final record in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ShCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            record.date,
                            style: const TextStyle(
                              color: shInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => widget.onEdit(record),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          onPressed: () => _delete(record),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (record.activityOccurred != null)
                      ShRow(
                        'Activity',
                        record.activityOccurred! ? 'Yes' : 'No',
                      ),
                    if (record.pregnancyConcern == true)
                      const ShRow('Pregnancy concern', 'Yes'),
                    if (record.painExperienced == true)
                      ShRow(
                        'Pain',
                        '${record.painSeverity ?? '?'} / 10'
                            '${record.painLocation == null ? '' : ' · ${shLabel(shPainLocations, record.painLocation)}'}',
                      ),
                    if (record.symptoms.isNotEmpty)
                      ShRow(
                        'Symptoms',
                        shListText(record.symptoms, shSymptoms),
                      ),
                    if (record.desireLevel != null)
                      ShRow('Desire', '${record.desireLevel} / 10'),
                    if (record.emotionalComfort != null)
                      ShRow('Comfort', '${record.emotionalComfort} / 10'),
                    if (record.consentStatus != null)
                      ShRow(
                        'Consent',
                        shLabel(shConsentStatuses, record.consentStatus),
                      ),
                    if (record.safetyConcern == true)
                      const ShRow('Safety concern', 'Yes'),
                  ],
                ),
              ),
            ),
          if (_hasMore)
            Center(
              child: TextButton(
                onPressed: _loadingMore ? null : _loadMore,
                child: Text(_loadingMore ? 'Loading...' : 'Load more'),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.filters, required this.onChanged});
  final SexualHealthFilters filters;
  final ValueChanged<SexualHealthFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    return ShCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filters',
            style: TextStyle(
              color: shInk,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: filters.activityOccurred == null &&
                    filters.hasSymptoms == null &&
                    filters.pregnancyConcern == null &&
                    filters.consentStatus == null,
                onSelected: (_) => onChanged(shNoFilters),
              ),
              ChoiceChip(
                label: const Text('Activity'),
                selected: filters.activityOccurred == true,
                onSelected: (s) => onChanged(
                  (
                    startDate: filters.startDate,
                    endDate: filters.endDate,
                    activityOccurred: s ? true : null,
                    hasSymptoms: filters.hasSymptoms,
                    pregnancyConcern: filters.pregnancyConcern,
                    consentStatus: filters.consentStatus,
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text('Symptoms'),
                selected: filters.hasSymptoms == true,
                onSelected: (s) => onChanged(
                  (
                    startDate: filters.startDate,
                    endDate: filters.endDate,
                    activityOccurred: filters.activityOccurred,
                    hasSymptoms: s ? true : null,
                    pregnancyConcern: filters.pregnancyConcern,
                    consentStatus: filters.consentStatus,
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text('Pregnancy concern'),
                selected: filters.pregnancyConcern == true,
                onSelected: (s) => onChanged(
                  (
                    startDate: filters.startDate,
                    endDate: filters.endDate,
                    activityOccurred: filters.activityOccurred,
                    hasSymptoms: filters.hasSymptoms,
                    pregnancyConcern: s ? true : null,
                    consentStatus: filters.consentStatus,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: filters.consentStatus,
            decoration: const InputDecoration(
              labelText: 'Consent status',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any')),
              for (final e in shConsentStatuses.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => onChanged(
              (
                startDate: filters.startDate,
                endDate: filters.endDate,
                activityOccurred: filters.activityOccurred,
                hasSymptoms: filters.hasSymptoms,
                pregnancyConcern: filters.pregnancyConcern,
                consentStatus: v,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatternsTab extends ConsumerWidget {
  const _PatternsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(sexualHealthSummaryProvider(shNoFilters));
    final patterns = ref.watch(sexualHealthPatternsProvider(shNoFilters));
    final prefs = ref.watch(sexualHealthPreferencesProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 96),
      children: [
        ShNote(
          'Patterns are observations, not causes. Cycle phase is estimated, not confirmed ovulation. Nothing here is a diagnosis.',
          icon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: 10),
        summary.when(
          loading: () => const ShEmpty('Loading summary...'),
          error: (e, _) => ShError('Summary unavailable: $e'),
          data: (data) => _SummaryCard(data: data),
        ),
        const SizedBox(height: 10),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (data) => _CommonSymptomsCard(data: data),
        ),
        const SizedBox(height: 10),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (data) => _EmotionalPatternsCard(data: data),
        ),
        const SizedBox(height: 10),
        patterns.when(
          loading: () => const ShEmpty('Loading patterns...'),
          error: (e, _) => ShError('Patterns unavailable: $e'),
          data: (data) => _DesireTrendCard(data: data),
        ),
        const SizedBox(height: 10),
        patterns.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (data) => _CyclePhaseCard(data: data),
        ),
        const SizedBox(height: 10),
        patterns.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (data) => _AssociationsCard(data: data),
        ),
        const SizedBox(height: 10),
        prefs.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (data) {
            final enabled = data['aiPersonalizationEnabled'] == true;
            return ShCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI personalization',
                    style: TextStyle(
                      color: shInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    enabled
                        ? 'On. The assistant may use your sexual health data within your chosen window.'
                        : 'Off. The assistant does not use your sexual health data.',
                    style: const TextStyle(color: shMuted, fontSize: 10),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.lunaAi),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: const Text('Open Luna AI'),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final total = data['totalCheckIns'] ?? 0;
    final activity = data['totalActivityCheckIns'] ?? 0;
    final desire = data['averageDesireLevel'];
    final comfort = data['averageEmotionalComfort'];
    final pain = data['averagePainSeverity'];
    final painFreq = data['painFrequency'];
    final counts = data['observationCounts'] as Map? ?? const {};
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Summary',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ShRow('Check-ins', '$total'),
          ShRow('Activity check-ins', '$activity'),
          ShRow('Avg desire', desire == null ? '—' : '$desire'),
          ShRow('Avg comfort', comfort == null ? '—' : '$comfort'),
          ShRow('Avg pain', pain == null ? '—' : '$pain'),
          ShRow('Pain frequency', painFreq == null ? '—' : '$painFreq'),
          const SizedBox(height: 4),
          Text(
            'Sample sizes — desire ${counts['desire'] ?? 0}, comfort ${counts['emotionalComfort'] ?? 0}, pain ${counts['pain'] ?? 0}, symptoms ${counts['symptoms'] ?? 0}, activity ${counts['activity'] ?? 0}, contraception ${counts['contraception'] ?? 0}',
            style: const TextStyle(color: shMuted, fontSize: 9, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _CommonSymptomsCard extends StatelessWidget {
  const _CommonSymptomsCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['commonSymptoms'];
    final list = raw is List ? raw : const [];
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Common symptoms',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          if (list.isEmpty)
            const ShEmpty('No symptoms recorded yet.')
          else
            for (final item in list.take(8))
              ShBarRow(
                label: shLabel(shSymptoms, (item as Map)['symptom']),
                value: (item['count'] as num?)?.toInt() ?? 0,
                max: list
                    .map((e) => (e as Map)['count'] as num? ?? 0)
                    .fold<num>(0, (a, b) => a > b ? a : b)
                    .toInt(),
                color: shPlum,
              ),
        ],
      ),
    );
  }
}

class _EmotionalPatternsCard extends StatelessWidget {
  const _EmotionalPatternsCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final patterns = data['emotionalPatterns'] as Map? ?? const {};
    final raw = patterns['emotionFrequency'];
    final list = raw is List ? raw : const [];
    final comfort = patterns['averageComfort'];
    final anxiety = patterns['averageAnxiety'];
    final safety = patterns['safetyConcernCount'] ?? 0;
    final max = list
        .map((e) => (e as Map)['count'] as num? ?? 0)
        .fold<num>(0, (a, b) => a > b ? a : b)
        .toInt();
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emotional patterns',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ShRow('Avg comfort', comfort == null ? '—' : '$comfort'),
          ShRow('Avg anxiety', anxiety == null ? '—' : '$anxiety'),
          ShRow('Safety concerns', '$safety'),
          const SizedBox(height: 6),
          if (list.isEmpty)
            const ShEmpty('No emotions recorded yet.')
          else
            for (final item in list.take(8))
              ShBarRow(
                label: shLabel(shEmotions, (item as Map)['emotion']),
                value: (item['count'] as num?)?.toInt() ?? 0,
                max: max,
                color: shRose,
              ),
        ],
      ),
    );
  }
}

class _DesireTrendCard extends StatelessWidget {
  const _DesireTrendCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['desireTrends'];
    final list = raw is List ? raw : const [];
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Desire and comfort trend',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          if (list.isEmpty)
            const ShEmpty('No trend data yet.')
          else
            for (final item in list.take(12))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        (item as Map)['period']?.toString() ?? '',
                        style: const TextStyle(color: shMuted, fontSize: 9),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Desire ${item['averageDesireLevel'] ?? '—'} · '
                        'Comfort ${item['averageEmotionalComfort'] ?? '—'}',
                        style: const TextStyle(
                          color: shInk,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${item['checkIns'] ?? 0}',
                      style: const TextStyle(
                        color: shPlum,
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
}

class _CyclePhaseCard extends StatelessWidget {
  const _CyclePhaseCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final raw = data['cyclePhasePatterns'];
    final list = raw is List ? raw : const [];
    final source = data['cyclePhaseSource']?.toString() ?? 'unavailable';
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cycle phase (estimated)',
                  style: TextStyle(
                    color: shInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                source,
                style: const TextStyle(color: shMuted, fontSize: 9),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (list.isEmpty)
            const ShEmpty('No cycle-linked patterns yet.')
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
                      style: const TextStyle(
                        color: shPlum,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Check-ins ${item['checkIns'] ?? 0} · '
                      'Desire ${item['averageDesireLevel'] ?? '—'} · '
                      'Comfort ${item['averageEmotionalComfort'] ?? '—'}',
                      style: const TextStyle(color: shMuted, fontSize: 9),
                    ),
                    if (item['mostFrequentSymptoms'] is List &&
                        (item['mostFrequentSymptoms'] as List).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Top symptoms: ${(item['mostFrequentSymptoms'] as List).take(3).map((e) => shLabel(shSymptoms, (e as Map)['symptom'])).join(', ')}',
                          style: const TextStyle(
                            color: shInk,
                            fontSize: 9,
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
}

class _AssociationsCard extends StatelessWidget {
  const _AssociationsCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final assoc = data['associations'] as Map? ?? const {};
    final stress = assoc['stress'] as List? ?? const [];
    final fatigue = assoc['fatigue'] as List? ?? const [];
    final sleep = assoc['sleep'] as List? ?? const [];
    Widget block(String title, List list) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: shPlum,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        if (list.isEmpty)
          const ShEmpty('Not enough data yet.')
        else
          for (final item in list.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${item['factor']} ${item['factorValue']}: '
                'desire ${item['averageDesireLevel'] ?? '—'} · '
                'comfort ${item['averageEmotionalComfort'] ?? '—'} '
                '(${item['observations'] ?? 0} obs.)',
                style: const TextStyle(color: shInk, fontSize: 9),
              ),
            ),
      ],
    );
    return ShCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Associations (not causes)',
            style: TextStyle(
              color: shInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          block('Stress', stress),
          const SizedBox(height: 8),
          block('Fatigue', fatigue),
          const SizedBox(height: 8),
          block('Sleep', sleep),
        ],
      ),
    );
  }
}

class _SettingsTab extends ConsumerStatefulWidget {
  const _SettingsTab();

  @override
  ConsumerState<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<_SettingsTab> {
  String? _intention;
  bool _personalization = false;
  int _windowDays = 30;
  bool _includeNotes = false;
  bool _screeningReminders = false;
  bool _saving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(sexualHealthPreferencesProvider.future);
      if (!mounted) return;
      setState(() {
        _intention = data['pregnancyIntention']?.toString();
        _personalization = data['aiPersonalizationEnabled'] == true;
        _windowDays = (data['aiContextWindowDays'] as num?)?.toInt() ?? 30;
        _includeNotes = data['aiIncludePrivateNotes'] == true;
        _screeningReminders = data['screeningRemindersEnabled'] == true;
        _loaded = true;
      });
    } on Object catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(backendApiProvider).updateSexualHealthPreferences({
        'pregnancyIntention': _intention,
        'aiPersonalizationEnabled': _personalization,
        'aiContextWindowDays': _windowDays,
        'aiIncludePrivateNotes': _includeNotes,
        'screeningRemindersEnabled': _screeningReminders,
      });
      ref.invalidate(sexualHealthPreferencesProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Preferences saved.')));
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: shRose),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 96),
      children: [
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pregnancy intention',
                style: TextStyle(
                  color: shInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _intention,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  for (final e in shPregnancyIntentions.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _intention = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI personalization',
                style: TextStyle(
                  color: shInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const ShNote(
                'Off by default. When on, the assistant may use recent sexual health data. Private notes and safety notes stay out unless you also enable the switch below.',
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow personalization'),
                value: _personalization,
                onChanged: (v) => setState(() => _personalization = v),
              ),
              const Text(
                'Context window',
                style: TextStyle(color: shMuted, fontSize: 10),
              ),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 7, label: Text('7')),
                  ButtonSegment(value: 14, label: Text('14')),
                  ButtonSegment(value: 30, label: Text('30')),
                  ButtonSegment(value: 60, label: Text('60')),
                  ButtonSegment(value: 90, label: Text('90')),
                ],
                selected: {_windowDays},
                onSelectionChanged: (v) =>
                    setState(() => _windowDays = v.first),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include private notes'),
                subtitle: const Text(
                  'Also send private and safety notes to the assistant.',
                ),
                value: _includeNotes,
                onChanged: (v) => setState(() => _includeNotes = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reminders',
                style: TextStyle(
                  color: shInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Screening reminders'),
                value: _screeningReminders,
                onChanged: (v) => setState(() => _screeningReminders = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save preferences'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
