import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/backend_api.dart';
import '../backend/backend_providers.dart';
import 'sexual_health_models.dart';
import 'sexual_health_widgets.dart';

class SexualHealthCheckInForm extends ConsumerStatefulWidget {
  const SexualHealthCheckInForm({
    super.key,
    required this.initial,
    required this.onSaved,
  });
  final SexualHealthCheckIn? initial;
  final VoidCallback onSaved;

  @override
  ConsumerState<SexualHealthCheckInForm> createState() =>
      _SexualHealthCheckInFormState();
}

class _SexualHealthCheckInFormState
    extends ConsumerState<SexualHealthCheckInForm> {
  late DateTime _date;
  bool? _activityOccurred;
  bool? _protectionUsed;
  late Set<String> _protectionMethods;
  late Set<String> _contraceptionMethods;
  bool? _missedDoses;
  bool? _protectionFailure;
  bool? _emergencyContraceptionUsed;
  bool? _pregnancyConcern;
  bool? _possibleSpermExposure;
  String? _pregnancyTestStatus;
  String? _pregnancyIntention;
  bool? _painExperienced;
  int? _painSeverity;
  String? _painLocation;
  String? _painTiming;
  int? _painDurationMinutes;
  bool? _bleedingAfterActivity;
  bool? _recurringDiscomfort;
  late Set<String> _symptoms;
  DateTime? _symptomOnsetDate;
  int? _symptomSeverity;
  int? _symptomDurationDays;
  int? _desireLevel;
  String? _desireChange;
  bool? _desireConcerns;
  late Set<String> _desireFactors;
  int? _emotionalComfort;
  late Set<String> _emotions;
  int? _anxietyLevel;
  bool? _feltSafe;
  bool? _relationshipConcerns;
  String? _consentStatus;
  bool? _safetyConcern;
  late final TextEditingController _safetyNotes;
  DateTime? _lastScreeningDate;
  bool? _screeningConcerns;
  bool? _interestedInTestingInfo;
  late final TextEditingController _privateNotes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _date = i?.dateValue ?? DateUtils.dateOnly(DateTime.now());
    _activityOccurred = i?.activityOccurred;
    _protectionUsed = i?.protectionUsed;
    _protectionMethods = Set<String>.from(i?.protectionMethods ?? const []);
    _contraceptionMethods = Set<String>.from(
      i?.contraceptionMethods ?? const [],
    );
    _missedDoses = i?.missedDoses;
    _protectionFailure = i?.protectionFailure;
    _emergencyContraceptionUsed = i?.emergencyContraceptionUsed;
    _pregnancyConcern = i?.pregnancyConcern;
    _possibleSpermExposure = i?.possibleSpermExposure;
    _pregnancyTestStatus = i?.pregnancyTestStatus;
    _pregnancyIntention = i?.pregnancyIntention;
    _painExperienced = i?.painExperienced;
    _painSeverity = i?.painSeverity;
    _painLocation = i?.painLocation;
    _painTiming = i?.painTiming;
    _painDurationMinutes = i?.painDurationMinutes;
    _bleedingAfterActivity = i?.bleedingAfterActivity;
    _recurringDiscomfort = i?.recurringDiscomfort;
    _symptoms = Set<String>.from(i?.symptoms ?? const []);
    final onset = i?.symptomOnsetDate;
    _symptomOnsetDate = onset == null ? null : DateTime.tryParse(onset);
    _symptomSeverity = i?.symptomSeverity;
    _symptomDurationDays = i?.symptomDurationDays;
    _desireLevel = i?.desireLevel;
    _desireChange = i?.desireChange;
    _desireConcerns = i?.desireConcerns;
    _desireFactors = Set<String>.from(i?.desireFactors ?? const []);
    _emotionalComfort = i?.emotionalComfort;
    _emotions = Set<String>.from(i?.emotions ?? const []);
    _anxietyLevel = i?.anxietyLevel;
    _feltSafe = i?.feltSafe;
    _relationshipConcerns = i?.relationshipConcerns;
    _consentStatus = i?.consentStatus;
    _safetyConcern = i?.safetyConcern;
    _safetyNotes = TextEditingController(text: i?.safetyNotes ?? '');
    final lastScreen = i?.lastScreeningDate;
    _lastScreeningDate = lastScreen == null ? null : DateTime.tryParse(lastScreen);
    _screeningConcerns = i?.screeningConcerns;
    _interestedInTestingInfo = i?.interestedInTestingInfo;
    _privateNotes = TextEditingController(text: i?.privateNotes ?? '');
  }

  @override
  void dispose() {
    _safetyNotes.dispose();
    _privateNotes.dispose();
    super.dispose();
  }

  bool get _hasUrgent =>
      (_painSeverity ?? 0) >= 8 || (_symptomSeverity ?? 0) >= 8;

  bool get _needsSupport =>
      _consentStatus == 'non_consensual' || _safetyConcern == true;

  SexualHealthCheckIn _buildCheckIn() {
    final raw = <String, dynamic>{
      'date': shDateOnly(_date),
      'activityOccurred': _activityOccurred,
      'protectionUsed': _protectionUsed,
      'protectionMethods': _protectionMethods.toList(),
      'contraceptionMethods': _contraceptionMethods.toList(),
      'missedDoses': _missedDoses,
      'protectionFailure': _protectionFailure,
      'emergencyContraceptionUsed': _emergencyContraceptionUsed,
      'pregnancyConcern': _pregnancyConcern,
      'possibleSpermExposure': _possibleSpermExposure,
      'pregnancyTestStatus': _pregnancyTestStatus,
      'pregnancyIntention': _pregnancyIntention,
      'painExperienced': _painExperienced,
      'painSeverity': _painSeverity,
      'painLocation': _painLocation,
      'painTiming': _painTiming,
      'painDurationMinutes': _painDurationMinutes,
      'bleedingAfterActivity': _bleedingAfterActivity,
      'recurringDiscomfort': _recurringDiscomfort,
      'symptoms': _symptoms.toList(),
      'symptomOnsetDate': shDateOnly(_symptomOnsetDate),
      'symptomSeverity': _symptomSeverity,
      'symptomDurationDays': _symptomDurationDays,
      'desireLevel': _desireLevel,
      'desireChange': _desireChange,
      'desireConcerns': _desireConcerns,
      'desireFactors': _desireFactors.toList(),
      'emotionalComfort': _emotionalComfort,
      'emotions': _emotions.toList(),
      'anxietyLevel': _anxietyLevel,
      'feltSafe': _feltSafe,
      'relationshipConcerns': _relationshipConcerns,
      'consentStatus': _consentStatus,
      'safetyConcern': _safetyConcern,
      'safetyNotes': _safetyNotes.text.trim().isEmpty
          ? null
          : _safetyNotes.text.trim(),
      'lastScreeningDate': shDateOnly(_lastScreeningDate),
      'screeningConcerns': _screeningConcerns,
      'interestedInTestingInfo': _interestedInTestingInfo,
      'privateNotes': _privateNotes.text.trim().isEmpty
          ? null
          : _privateNotes.text.trim(),
    };
    return SexualHealthCheckIn(raw);
  }

  Future<void> _save() async {
    final api = ref.read(backendApiProvider);
    final body = _buildCheckIn().toJson(original: widget.initial);
    setState(() => _saving = true);
    try {
      if (widget.initial?.id == null) {
        await api.createSexualHealthCheckIn(body);
      } else {
        await api.updateSexualHealthCheckIn(widget.initial!.id!, body);
      }
      widget.onSaved();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sexual health check-in saved.')),
        );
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

  Future<void> _delete() async {
    final id = widget.initial?.id;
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
    setState(() => _saving = true);
    try {
      await ref.read(backendApiProvider).deleteSexualHealthCheckIn(id);
      widget.onSaved();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Check-in deleted.')));
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 96),
      children: [
        if (_hasUrgent)
          const ShAlert(
            text:
                'Your symptoms could need urgent medical care. Please contact a doctor or an emergency service now. This assistant cannot diagnose you.',
            urgent: true,
          ),
        if (_needsSupport)
          const ShAlert(
            text:
                'Your safety matters. You do not have to share details. A trusted person or a local support service can help if you want support.',
            urgent: false,
            icon: Icons.favorite_border_rounded,
          ),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Check-in date',
                      style: TextStyle(
                        color: shInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    _date == null ? '' : _date.toIso8601String().split('T').first,
                    style: const TextStyle(
                      color: shInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(_date.year - 5),
                        lastDate: DateTime(_date.year + 2),
                      );
                      if (picked != null) {
                        setState(() => _date = DateUtils.dateOnly(picked));
                      }
                    },
                    icon: const Icon(Icons.event_outlined, size: 16),
                    label: const Text('Change date'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(
                      () => _date = DateUtils.dateOnly(DateTime.now()),
                    ),
                    child: const Text('Today'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ShSection(
          title: 'Activity and protection',
          subtitle: 'Optional · all answers are private',
          initiallyExpanded: true,
          children: [
            ShTriChoice(
              label: 'Did sexual activity occur?',
              value: _activityOccurred,
              onChanged: (v) => setState(() => _activityOccurred = v),
            ),
            ShTriChoice(
              label: 'Was protection used?',
              value: _protectionUsed,
              onChanged: (v) => setState(() => _protectionUsed = v),
            ),
            ShLabel('Protection methods'),
            ShChipSelect(
              options: shContraceptionMethods,
              selected: _protectionMethods,
              onChanged: (v) => setState(() => _protectionMethods = v),
            ),
            ShLabel('Contraception methods'),
            ShChipSelect(
              options: shContraceptionMethods,
              selected: _contraceptionMethods,
              onChanged: (v) => setState(() => _contraceptionMethods = v),
            ),
            ShTriChoice(
              label: 'Missed any doses?',
              value: _missedDoses,
              onChanged: (v) => setState(() => _missedDoses = v),
            ),
            ShTriChoice(
              label: 'Did protection fail?',
              value: _protectionFailure,
              onChanged: (v) => setState(() => _protectionFailure = v),
            ),
            ShTriChoice(
              label: 'Emergency contraception used?',
              value: _emergencyContraceptionUsed,
              onChanged: (v) => setState(() => _emergencyContraceptionUsed = v),
            ),
          ],
        ),
        ShSection(
          title: 'Pregnancy concern',
          children: [
            ShTriChoice(
              label: 'Pregnancy concern?',
              value: _pregnancyConcern,
              onChanged: (v) => setState(() => _pregnancyConcern = v),
            ),
            ShTriChoice(
              label: 'Possible sperm exposure?',
              value: _possibleSpermExposure,
              onChanged: (v) => setState(() => _possibleSpermExposure = v),
            ),
            ShLabel('Pregnancy test status'),
            DropdownButtonFormField<String>(
              initialValue: _pregnancyTestStatus,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final e in shPregnancyTestStatuses.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _pregnancyTestStatus = v),
            ),
            ShLabel('Pregnancy intention'),
            DropdownButtonFormField<String>(
              initialValue: _pregnancyIntention,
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
              onChanged: (v) => setState(() => _pregnancyIntention = v),
            ),
          ],
        ),
        ShSection(
          title: 'Pain and symptoms',
          children: [
            ShTriChoice(
              label: 'Pain or discomfort?',
              value: _painExperienced,
              onChanged: (v) => setState(() => _painExperienced = v),
            ),
            ShRating(
              label: 'Pain severity',
              value: _painSeverity,
              onChanged: (v) => setState(() => _painSeverity = v),
            ),
            ShLabel('Pain location'),
            DropdownButtonFormField<String>(
              initialValue: _painLocation,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final e in shPainLocations.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _painLocation = v),
            ),
            ShLabel('Pain timing'),
            DropdownButtonFormField<String>(
              initialValue: _painTiming,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final e in shPainTimings.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _painTiming = v),
            ),
            ShLabel('Pain duration (minutes)'),
            Slider(
              value: (_painDurationMinutes ?? 0).toDouble(),
              min: 0,
              max: 120,
              divisions: 24,
              label: '${_painDurationMinutes ?? 0}',
              activeColor: shPlum,
              onChanged: (v) => setState(() => _painDurationMinutes = v.round()),
            ),
            ShTriChoice(
              label: 'Bleeding after activity?',
              value: _bleedingAfterActivity,
              onChanged: (v) => setState(() => _bleedingAfterActivity = v),
            ),
            ShTriChoice(
              label: 'Recurring discomfort?',
              value: _recurringDiscomfort,
              onChanged: (v) => setState(() => _recurringDiscomfort = v),
            ),
            ShLabel('Symptoms'),
            ShChipSelect(
              options: shSymptoms,
              selected: _symptoms,
              onChanged: (v) => setState(() => _symptoms = v),
            ),
            ShDateField(
              label: 'Symptom onset date',
              value: _symptomOnsetDate,
              onChanged: (v) => setState(() => _symptomOnsetDate = v),
            ),
            ShRating(
              label: 'Symptom severity',
              value: _symptomSeverity,
              onChanged: (v) => setState(() => _symptomSeverity = v),
            ),
            ShLabel('Symptom duration (days)'),
            Slider(
              value: (_symptomDurationDays ?? 0).toDouble(),
              min: 0,
              max: 30,
              divisions: 30,
              label: '${_symptomDurationDays ?? 0}',
              activeColor: shPlum,
              onChanged: (v) => setState(() => _symptomDurationDays = v.round()),
            ),
          ],
        ),
        ShSection(
          title: 'Desire and emotional comfort',
          children: [
            ShRating(
              label: 'Desire level',
              value: _desireLevel,
              onChanged: (v) => setState(() => _desireLevel = v),
            ),
            ShLabel('Desire change'),
            DropdownButtonFormField<String>(
              initialValue: _desireChange,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final e in shDesireChanges.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _desireChange = v),
            ),
            ShTriChoice(
              label: 'Desire concerns?',
              value: _desireConcerns,
              onChanged: (v) => setState(() => _desireConcerns = v),
            ),
            ShLabel('Desire factors'),
            ShChipSelect(
              options: shDesireFactors,
              selected: _desireFactors,
              onChanged: (v) => setState(() => _desireFactors = v),
            ),
            ShRating(
              label: 'Emotional comfort',
              value: _emotionalComfort,
              onChanged: (v) => setState(() => _emotionalComfort = v),
            ),
            ShLabel('Emotions'),
            ShChipSelect(
              options: shEmotions,
              selected: _emotions,
              onChanged: (v) => setState(() => _emotions = v),
            ),
            ShRating(
              label: 'Anxiety level',
              value: _anxietyLevel,
              onChanged: (v) => setState(() => _anxietyLevel = v),
            ),
            ShTriChoice(
              label: 'Felt safe?',
              value: _feltSafe,
              onChanged: (v) => setState(() => _feltSafe = v),
            ),
            ShTriChoice(
              label: 'Relationship concerns?',
              value: _relationshipConcerns,
              onChanged: (v) => setState(() => _relationshipConcerns = v),
            ),
          ],
        ),
        ShSection(
          title: 'Consent and safety',
          children: [
            ShLabel('Consent status'),
            DropdownButtonFormField<String>(
              initialValue: _consentStatus,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final e in shConsentStatuses.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _consentStatus = v),
            ),
            ShTriChoice(
              label: 'Safety concern?',
              value: _safetyConcern,
              onChanged: (v) => setState(() => _safetyConcern = v),
            ),
            ShLabel('Safety notes (private)'),
            TextField(
              controller: _safetyNotes,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Optional. Not sent to the assistant by default.',
              ),
            ),
          ],
        ),
        ShSection(
          title: 'Screening',
          children: [
            ShDateField(
              label: 'Last screening date',
              value: _lastScreeningDate,
              onChanged: (v) => setState(() => _lastScreeningDate = v),
            ),
            ShTriChoice(
              label: 'Screening concerns?',
              value: _screeningConcerns,
              onChanged: (v) => setState(() => _screeningConcerns = v),
            ),
            ShTriChoice(
              label: 'Want testing information?',
              value: _interestedInTestingInfo,
              onChanged: (v) => setState(() => _interestedInTestingInfo = v),
            ),
          ],
        ),
        ShSection(
          title: 'Private notes',
          children: [
            TextField(
              controller: _privateNotes,
              minLines: 3,
              maxLines: 8,
              maxLength: 5000,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText:
                    'Optional. Excluded from the assistant by default.',
              ),
            ),
            const SizedBox(height: 6),
            const ShNote(
              'Private notes and safety notes never leave the backend. They reach the assistant only if you enable AI personalization and the include-private-notes switch.',
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save check-in'),
        ),
        if (widget.initial?.id != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _saving ? null : _delete,
            child: const Text('Delete this check-in'),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
