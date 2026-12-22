import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../dashboard/app_preferences.dart';
import '../dashboard/home_repository.dart';
import '../routing/app_routes.dart';

const _bg = Color(0xFFFFF8FB);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF897A8D);
const _primary = Color(0xFFC9A7EB);
const _secondary = Color(0xFFF4BFD0);
const _lavender = Color(0xFFE6D9FA);
const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);

const _goalOptions = [
  'Understand my menstrual cycle',
  'Improve my daily wellness',
  'Manage period symptoms',
  'Improve my sleep and energy',
  'Build healthy habits',
  'Learn more about my body',
  'Other',
];
const _activityOptions = [
  'Not very active',
  'Lightly active',
  'Moderately active',
  'Very active',
];
const _durationOptions = [
  '1–2 days',
  '3–5 days',
  '6–7 days',
  'More than 7 days',
  'Not sure',
];
const _cycleOptions = [
  '21–24 days',
  '25–28 days',
  '29–32 days',
  '33–35 days',
  'More than 35 days',
  'Not sure',
];
const _regularityOptions = [
  'Usually regular',
  'Sometimes irregular',
  'Usually irregular',
  'Not sure',
];
const _flowOptions = ['Light', 'Medium', 'Heavy', 'It varies', 'Not sure'];
const _painOptions = ['Never', 'Mild', 'Moderate', 'Severe'];
const _symptomOptions = [
  'Cramps',
  'Headache',
  'Bloating',
  'Fatigue',
  'Acne',
  'Breast tenderness',
  'Back pain',
  'Mood changes',
  'Nausea',
  'Other',
  'None',
];
const _waterOptions = [
  'Less than 2 glasses',
  '2–4 glasses',
  '5–7 glasses',
  '8 or more glasses',
  'Not sure',
];
const _stressOptions = ['Very low', 'Low', 'Moderate', 'High', 'Very high'];
const _selfCareOptions = [
  'Meditation',
  'Walking or exercise',
  'Reading',
  'Journaling',
  'Listening to music',
  'Skincare',
  'Resting',
  'Other',
];
const _reminderOptions = ['Yes', 'No'];
const _reminderTimeOptions = [
  'Morning',
  'Afternoon',
  'Evening',
  'Custom time',
];
const _notificationOptions = [
  'Upcoming period',
  'Fertile-window estimates',
  'Daily wellness check-ins',
  'Water reminders',
  'Sleep reminders',
  'Self-care encouragement',
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.fromProfile = false});
  final bool fromProfile;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _sectionTitles = [
    "Let's Get to Know You",
    'Understand Your Cycle',
    'Your Wellness Lifestyle',
    'Make LunaCycle Yours',
  ];
  static const _sectionSubtitles = [
    'A few gentle questions help LunaCycle feel more like yours.',
    'Share only what you know. You can change any answer later.',
    'Small daily habits shape how you feel.',
    'Choose how LunaCycle can gently support you.',
  ];

  int _step = 0;
  bool _saving = false;
  bool _loading = true;
  bool get _isReview => _step == _sectionTitles.length;

  final _nameController = TextEditingController();

  Set<String> _goals = {};
  String? _activity;
  DateTime? _lastPeriod;
  String? _lastPeriodChoice;
  String? _periodDuration;
  String? _cycleLength;
  String? _regularity;
  String? _flow;
  String? _pain;
  Set<String> _symptoms = {};
  String? _water;
  String? _stress;
  Set<String> _selfCare = {};
  String? _reminders;
  String? _reminderTime;
  TimeOfDay? _customTime;
  Set<String> _notifications = {};

  String get _userId {
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? 'local';
    } on Object {
      return 'local';
    }
  }

  String get _draftKey => 'luna_onboarding_draft_$_userId';

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draft = prefs.getString(_draftKey);
      Map<String, dynamic>? answers;
      try {
        final user = Supabase.instance.client.auth.currentUser;
        final raw = user?.userMetadata?['onboarding_answers'];
        if (raw is Map) answers = Map<String, dynamic>.from(raw);
        if (answers == null || answers.isEmpty) {
          final legacyName = user?.userMetadata?['preferred_name']?.toString();
          if (legacyName != null && legacyName.isNotEmpty) {
            _nameController.text = legacyName;
          }
        }
      } on Object {
        answers = null;
      }

      if (draft != null && answers == null) {
        final decoded = jsonDecode(draft);
        if (decoded is Map) {
          _applyAnswers(Map<String, dynamic>.from(decoded));
          if (!widget.fromProfile) {
            final savedStep = prefs.getInt('luna_onboarding_step_$_userId') ?? 0;
            _step = savedStep.clamp(0, _sectionTitles.length - 1);
          }
        }
      } else if (answers != null && answers.isNotEmpty) {
        _applyAnswers(answers);
      } else if (draft != null) {
        final decoded = jsonDecode(draft);
        if (decoded is Map && !widget.fromProfile) {
          _applyAnswers(Map<String, dynamic>.from(decoded));
          final savedStep = prefs.getInt('luna_onboarding_step_$_userId') ?? 0;
          _step = savedStep.clamp(0, _sectionTitles.length - 1);
        }
      }
    } on Object {
      // A missing or damaged draft should never block onboarding.
    }
    if (mounted) setState(() => _loading = false);
  }

  void _applyAnswers(Map<String, dynamic> data) {
    final name = data['preferred_name']?.toString();
    if (name != null && name.isNotEmpty) _nameController.text = name;
    _goals = _stringSet(data['wellness_goals']);
    _activity = _stringOrNull(data['activity']);
    final lastPeriod = DateTime.tryParse(
      data['last_period']?.toString() ?? '',
    );
    _lastPeriod = lastPeriod;
    _lastPeriodChoice = _stringOrNull(data['last_period_choice']);
    _periodDuration = _stringOrNull(data['period_duration']);
    _cycleLength = _stringOrNull(data['cycle_length']);
    _regularity = _stringOrNull(data['regularity']);
    _flow = _stringOrNull(data['flow']);
    _pain = _stringOrNull(data['period_pain']);
    _symptoms = _stringSet(data['symptoms']);
    _water = _stringOrNull(data['water_intake']);
    _stress = _stringOrNull(data['stress_level']);
    _selfCare = _stringSet(data['self_care']);
    _reminders = _stringOrNull(data['reminders']);
    _reminderTime = _stringOrNull(data['reminder_time']);
    final custom = data['custom_reminder_time']?.toString();
    if (custom != null && custom.contains(':')) {
      final parts = custom.split(':');
      _customTime = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
    _notifications = _stringSet(data['notification_types']);
  }

  Set<String> _stringSet(Object? value) {
    if (value is List) {
      return value.map((e) => e.toString()).toSet();
    }
    return {};
  }

  String? _stringOrNull(Object? value) {
    final text = value?.toString();
    return (text == null || text.isEmpty) ? null : text;
  }

  Map<String, dynamic> _answersMap() => {
    'preferred_name': _nameController.text.trim(),
    'wellness_goals': _goals.toList(),
    'activity': _activity,
    'last_period': _lastPeriod == null
        ? null
        : DateFormat('yyyy-MM-dd').format(_lastPeriod!),
    'last_period_choice': _lastPeriodChoice,
    'period_duration': _periodDuration,
    'cycle_length': _cycleLength,
    'regularity': _regularity,
    'flow': _flow,
    'period_pain': _pain,
    'symptoms': _symptoms.toList(),
    'water_intake': _water,
    'stress_level': _stress,
    'self_care': _selfCare.toList(),
    'reminders': _reminders,
    'reminder_time': _reminderTime,
    'custom_reminder_time': _customTime == null
        ? null
        : '${_customTime!.hour.toString().padLeft(2, '0')}:${_customTime!.minute.toString().padLeft(2, '0')}',
    'notification_types': _notifications.toList(),
  };

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode(_answersMap()));
      await prefs.setInt('luna_onboarding_step_$_userId', _step);
    } on Object {
      // Draft saving is a convenience only.
    }
  }

  void _update(VoidCallback change) {
    setState(change);
    _saveDraft();
  }

  Future<void> _pickLastPeriod() async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: _lastPeriod ?? now,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (value != null) {
      _update(() {
        _lastPeriod = value;
        _lastPeriodChoice = null;
      });
    }
  }

  Future<void> _pickCustomTime() async {
    final chosen = await showTimePicker(
      context: context,
      initialTime: _customTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (chosen != null) {
      _update(() => _customTime = chosen);
    }
  }

  int? _periodDaysValue() => switch (_periodDuration) {
    '1–2 days' => 2,
    '3–5 days' => 4,
    '6–7 days' => 7,
    'More than 7 days' => 8,
    _ => null,
  };

  int? _cycleDaysValue() => switch (_cycleLength) {
    '21–24 days' => 23,
    '25–28 days' => 27,
    '29–32 days' => 31,
    '33–35 days' => 34,
    'More than 35 days' => 36,
    _ => null,
  };

  String _reminderTimeValue() {
    if (_reminderTime == 'Custom time' && _customTime != null) {
      return '${_customTime!.hour.toString().padLeft(2, '0')}:${_customTime!.minute.toString().padLeft(2, '0')}';
    }
    return switch (_reminderTime) {
      'Morning' => '09:00',
      'Afternoon' => '14:00',
      'Evening' => '20:00',
      _ => '09:00',
    };
  }

  Future<void> _saveReminderPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> existing = {};
    try {
      final raw = prefs.getString('luna_reminders');
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) existing = Map<String, dynamic>.from(decoded);
      }
    } on Object {
      existing = {};
    }
    final enabled = _reminders == 'Yes';
    final time = _reminderTimeValue();
    const map = {
      'Upcoming period': 'period',
      'Fertile-window estimates': 'fertile',
      'Daily wellness check-ins': 'checkin',
      'Water reminders': 'water',
      'Sleep reminders': 'sleep',
    };
    for (final key in lunaReminderLabels.keys) {
      final selected = enabled &&
          map.entries.any(
            (e) => e.value == key && _notifications.contains(e.key),
          );
      existing['${key}_on'] = selected;
      if (selected) existing['${key}_time'] = time;
    }
    await prefs.setString('luna_reminders', jsonEncode(existing));
  }

  Future<void> _finish({bool skipped = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        throw StateError('Your session expired. Please sign in again.');
      }
      final existingAnswers = user.userMetadata?['onboarding_answers'];
      final mappedCycle = _cycleDaysValue();
      final mappedPeriod = _periodDaysValue();
      final metadata = <String, dynamic>{
        ...?user.userMetadata,
        'onboarding_completed': true,
        'onboarding_skipped': skipped,
      };
      if (!skipped) {
        final typedName = _nameController.text.trim();
        final fallbackName =
            user.userMetadata?['full_name']?.toString() ?? 'Luna friend';
        metadata['preferred_name'] = typedName.isEmpty
            ? (existingAnswers is Map &&
                      existingAnswers['preferred_name'] != null &&
                      existingAnswers['preferred_name'].toString().isNotEmpty
                  ? existingAnswers['preferred_name'].toString()
                  : fallbackName)
            : typedName;
        metadata['onboarding_answers'] = _answersMap();
        metadata['onboarding_updated_at'] = DateTime.now().toIso8601String();
        metadata['wellness_goals'] = _goals.toList();
        if (mappedCycle != null) metadata['cycle_length_preference'] = mappedCycle;
        if (mappedPeriod != null) {
          metadata['period_duration_preference'] = mappedPeriod;
        }
        if (_regularity != null) {
          metadata['cycle_regularity'] = _regularity!.toLowerCase();
        }
      } else if (_nameController.text.trim().isNotEmpty) {
        metadata['preferred_name'] = _nameController.text.trim();
      }
      await client.auth.updateUser(UserAttributes(data: metadata));

      if (!skipped) {
        if (_lastPeriod != null) {
          final date = DateFormat('yyyy-MM-dd').format(_lastPeriod!);
          final existing = await client
              .from('period_logs')
              .select('start_date')
              .eq('user_id', user.id)
              .eq('start_date', date)
              .maybeSingle();
          if (existing == null) {
            await client.from('period_logs').insert({
              'user_id': user.id,
              'start_date': date,
            });
          }
        }
        final prefs = await SharedPreferences.getInstance();
        final goalText = _goals.join(', ');
        if (goalText.isNotEmpty) {
          await prefs.setString('luna_wellness_goal', goalText);
        }
        await _saveReminderPreferences();
        ref.read(reminderSettingsRevisionProvider.notifier).state++;
        await prefs.remove(_draftKey);
        await prefs.remove('luna_onboarding_step_$_userId');
      }
      ref.invalidate(homeDataProvider);
      if (!mounted) return;
      if (skipped) {
        context.go(AppRoutes.dashboard);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Your onboarding answers are saved.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        if (widget.fromProfile) {
          ref.read(dashboardTabProvider.notifier).state = 4;
        }
        context.go(AppRoutes.dashboard);
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your answers: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _next() {
    if (_step < _sectionTitles.length) {
      _update(() => _step++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step > 0) _update(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8FB), Color(0xFFF9F3FD), Color(0xFFFFF1F6)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [_secondary, _primary],
                            ),
                          ),
                          child: const Icon(
                            Icons.nightlight_round,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'LunaCycle',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.4,
                          ),
                        ),
                        const Spacer(),
                        if (!_saving)
                          TextButton(
                            onPressed: widget.fromProfile
                                ? () => context.pop()
                                : () => _finish(skipped: true),
                            style: TextButton.styleFrom(
                              foregroundColor: _plum,
                            ),
                            child: Text(
                              widget.fromProfile ? 'Back to profile' : 'Skip',
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _isReview
                                  ? 'Review'
                                  : 'Step ${_step + 1} of ${_sectionTitles.length}',
                              style: const TextStyle(
                                color: _plum,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (_step > 0)
                              Text(
                                '${((_step) / _sectionTitles.length * 100).round()}% complete',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: _isReview
                                ? 1
                                : (_step + 1) / _sectionTitles.length,
                            minHeight: 5,
                            color: _rose,
                            backgroundColor: const Color(0xFFF1E5F2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                            child: _isReview
                                ? _buildReview(context)
                                : _buildStep(context),
                          ),
                  ),
                  _buildFooter(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: .92),
        border: const Border(top: BorderSide(color: Color(0xFFF0E7F0))),
      ),
      child: Row(
        children: [
          if (_step > 0)
            OutlinedButton(
              onPressed: _saving ? null : _back,
              style: OutlinedButton.styleFrom(
                foregroundColor: _plum,
                side: const BorderSide(color: Color(0xFFEADFEF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Text('Back'),
            ),
          const Spacer(),
          FilledButton(
            onPressed: _saving ? null : _next,
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(_isReview ? 'Finish' : 'Continue'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .82),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFF3E8F6)),
        boxShadow: [
          BoxShadow(
            color: _plum.withValues(alpha: .07),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('☾  ✦  ❀  ✧  🦋', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'All questions are optional',
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _sectionTitles[_step],
            style: const TextStyle(
              color: _ink,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _sectionSubtitles[_step],
            style: const TextStyle(color: _muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 18),
          ...switch (_step) {
            0 => _stepKnowYou(),
            1 => _stepCycle(),
            2 => _stepLifestyle(),
            _ => _stepReminders(),
          },
        ],
      ),
    );
  }

  List<Widget> _stepKnowYou() => [
    _question('1. What should we call you?'),
    TextField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      onChanged: (_) => _saveDraft(),
      decoration: InputDecoration(
        hintText: 'Your preferred name',
        prefixIcon: const Icon(Icons.favorite_border, color: _rose),
        filled: true,
        fillColor: const Color(0xFFFFF9FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFF0E7F1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFF0E7F1)),
        ),
      ),
    ),
    _question('2. What are your main wellness goals?'),
    _multiChoices(_goalOptions, _goals),
    _question('3. How physically active are you?'),
    _singleChoices(_activityOptions, _activity, (v) => _activity = v),
  ];

  List<Widget> _stepCycle() => [
    _question('4. When did your last period start?'),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFF0E7F1)),
        color: const Color(0xFFFFF9FC),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month, color: _plum),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _lastPeriod == null
                  ? 'Choose a date'
                  : DateFormat.yMMMMd().format(_lastPeriod!),
              style: const TextStyle(color: _ink, fontSize: 13),
            ),
          ),
          if (_lastPeriod != null)
            IconButton(
              tooltip: 'Clear date',
              onPressed: () => _update(() => _lastPeriod = null),
              icon: const Icon(Icons.close, size: 18),
            ),
          TextButton(
            onPressed: _pickLastPeriod,
            child: const Text('Pick'),
          ),
        ],
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        'I don\'t remember',
        'I haven\'t started menstruating',
      ].map((option) {
        return ChoiceChip(
          label: Text(option),
          selected: _lastPeriodChoice == option,
          onSelected: (_) => _update(() {
            _lastPeriodChoice = _lastPeriodChoice == option ? null : option;
            if (_lastPeriodChoice != null) _lastPeriod = null;
          }),
        );
      }).toList(),
    ),
    _question('5. How many days does your period usually last?'),
    _singleChoices(
      _durationOptions,
      _periodDuration,
      (v) => _periodDuration = v,
    ),
    _question('6. How long is your average menstrual cycle?'),
    _singleChoices(_cycleOptions, _cycleLength, (v) => _cycleLength = v),
    _question('7. Are your periods regular?'),
    _singleChoices(_regularityOptions, _regularity, (v) => _regularity = v),
    _question('8. How would you describe your menstrual flow?'),
    _singleChoices(_flowOptions, _flow, (v) => _flow = v),
    _question('9. Do you usually experience period pain?'),
    _singleChoices(_painOptions, _pain, (v) => _pain = v),
    _question('10. What symptoms do you usually experience before or during your period?'),
    _multiChoices(_symptomOptions, _symptoms),
  ];

  List<Widget> _stepLifestyle() => [
    _question('11. How much water do you usually drink daily?'),
    _singleChoices(_waterOptions, _water, (v) => _water = v),
    _question('12. How would you describe your usual stress level?'),
    _singleChoices(_stressOptions, _stress, (v) => _stress = v),
    _question('13. What kind of self-care activities do you enjoy?'),
    _multiChoices(_selfCareOptions, _selfCare),
  ];

  List<Widget> _stepReminders() => [
    _question('14. Would you like period and wellness reminders?'),
    _singleChoices(_reminderOptions, _reminders, (v) => _reminders = v),
    _question('15. What time would you prefer to receive reminders?'),
    _singleChoices(
      _reminderTimeOptions,
      _reminderTime,
      (v) => _reminderTime = v,
      allowClear: false,
    ),
    if (_reminderTime == 'Custom time')
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton.icon(
          onPressed: _pickCustomTime,
          icon: const Icon(Icons.schedule, size: 18),
          label: Text(
            _customTime == null
                ? 'Choose custom time'
                : 'Custom time: ${_customTime!.format(context)}',
          ),
        ),
      ),
    _question('16. Which notifications would you like to receive?'),
    _multiChoices(_notificationOptions, _notifications),
    const SizedBox(height: 8),
    const Text(
      'Reminders show as gentle in-app alerts while LunaCycle is open. You can change them later in Profile.',
      style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
    ),
  ];

  Widget _question(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: _ink,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
    ),
  );

  Widget _singleChoices(
    List<String> options,
    String? value,
    ValueChanged<String?> onChanged, {
    bool allowClear = true,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: options.map((option) {
      final selected = value == option;
      return ChoiceChip(
        label: Text(option),
        selected: selected,
        selectedColor: _lavender,
        onSelected: (_) => _update(
          () => onChanged(allowClear && selected ? null : option),
        ),
      );
    }).toList(),
  );

  Widget _multiChoices(List<String> options, Set<String> selected) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: options.map((option) {
      final isOn = selected.contains(option);
      return FilterChip(
        label: Text(option),
        selected: isOn,
        selectedColor: _lavender,
        onSelected: (yes) => _update(() {
          if (option == 'None' && yes) {
            selected
              ..clear()
              ..add('None');
          } else {
            if (yes) {
              selected.remove('None');
              selected.add(option);
            } else {
              selected.remove(option);
            }
          }
        }),
      );
    }).toList(),
  );

  Widget _buildReview(BuildContext context) {
    final answers = _answersMap();
    String valueOr(String key, String fallback) {
      final value = answers[key];
      if (value is List) {
        return value.isEmpty ? fallback : value.join(', ');
      }
      final text = value?.toString();
      return text == null || text.isEmpty ? fallback : text;
    }

    String lastPeriodText() {
      if (_lastPeriod != null) {
        return DateFormat.yMMMMd().format(_lastPeriod!);
      }
      return _lastPeriodChoice ?? 'Not answered';
    }

    String reminderText() {
      final parts = <String>[];
      if (_reminders != null) parts.add(_reminders!);
      if (_reminderTime != null) {
        parts.add(
          _reminderTime == 'Custom time' && _customTime != null
              ? 'Custom time ${_customTime!.format(context)}'
              : _reminderTime!,
        );
      }
      if (_notifications.isNotEmpty) parts.add(_notifications.join(', '));
      return parts.isEmpty ? 'Not answered' : parts.join(' · ');
    }

    final sections = [
      (
        "Let's Get to Know You",
        'Name: ${valueOr('preferred_name', 'Not answered')}\n'
            'Wellness goals: ${valueOr('wellness_goals', 'Not answered')}\n'
            'Activity: ${valueOr('activity', 'Not answered')}',
      ),
      (
        'Understand Your Cycle',
        'Last period start: ${lastPeriodText()}\n'
            'Period duration: ${valueOr('period_duration', 'Not answered')}\n'
            'Average cycle: ${valueOr('cycle_length', 'Not answered')}\n'
            'Regularity: ${valueOr('regularity', 'Not answered')}\n'
            'Flow: ${valueOr('flow', 'Not answered')}\n'
            'Period pain: ${valueOr('period_pain', 'Not answered')}\n'
            'Symptoms: ${valueOr('symptoms', 'Not answered')}',
      ),
      (
        'Your Wellness Lifestyle',
        'Water intake: ${valueOr('water_intake', 'Not answered')}\n'
            'Stress level: ${valueOr('stress_level', 'Not answered')}\n'
            'Self-care: ${valueOr('self_care', 'Not answered')}',
      ),
      (
        'Make LunaCycle Yours',
        'Reminders and notifications: ${reminderText()}',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'A quick look before you finish',
          style: TextStyle(
            color: _ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'You can edit any section now, or change your answers later from Profile.',
          style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < sections.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .86),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF3E8F6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sections[i].$1,
                        style: const TextStyle(
                          color: _plum,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => _update(() => _step = i),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  sections[i].$2,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
