import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_repository.dart';
import '../routing/app_routes.dart';
import 'app_preferences.dart';
import 'home_repository.dart';

const _profileInk = Color(0xFF49364F);
const _profileMuted = Color(0xFF897A8D);
const _profilePink = Color(0xFFCE789D);
const _profilePlum = Color(0xFF80699B);

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _avatarPrefPrefix = 'luna_profile_picture_path';
  final ImagePicker _imagePicker = ImagePicker();
  String? _avatarPath;
  bool _saving = false;
  final Map<String, bool> _reminders = {
    for (final key in lunaReminderLabels.keys) key: false,
  };
  final Map<String, String> _reminderTimes = {
    for (final key in lunaReminderLabels.keys) key: '09:00',
  };
  int _waterGoal = 8;
  double _sleepGoal = 8;
  String _wellnessGoal = '';

  @override
  void initState() {
    super.initState();
    _loadLocalSettings();
    _loadProfilePicture();
    _recoverLostPicture();
  }

  Future<void> _loadLocalSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('luna_reminders');
    final decoded = raw == null ? <String, dynamic>{} : _decodeMap(raw);
    if (!mounted) return;
    setState(() {
      _waterGoal = prefs.getInt('luna_water_goal') ?? 8;
      _sleepGoal = prefs.getDouble('luna_sleep_goal_hours') ?? 8;
      _wellnessGoal = prefs.getString('luna_wellness_goal') ?? '';
      for (final key in lunaReminderLabels.keys) {
        _reminders[key] = decoded['${key}_on'] == true;
        _reminderTimes[key] = decoded['${key}_time']?.toString() ?? '09:00';
      }
    });
  }

  Map<String, dynamic> _decodeMap(String raw) {
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } on Object {
      return <String, dynamic>{};
    }
  }

  User? get _user {
    try {
      return Supabase.instance.client.auth.currentUser;
    } on Object {
      return null;
    }
  }

  String get _avatarPrefKey {
    final id = _user?.id;
    return id == null || id.isEmpty
        ? '${_avatarPrefPrefix}_local'
        : '${_avatarPrefPrefix}_$id';
  }

  Future<void> _loadProfilePicture() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_avatarPrefKey);
      if (saved == null || saved.isEmpty) {
        if (mounted) setState(() => _avatarPath = null);
        return;
      }
      if (!await File(saved).exists()) {
        await prefs.remove(_avatarPrefKey);
        if (mounted) setState(() => _avatarPath = null);
        return;
      }
      if (mounted) setState(() => _avatarPath = saved);
    } on Object {
      // Keep the default avatar when local settings cannot be read.
    }
  }

  Future<void> _recoverLostPicture() async {
    if (!Platform.isAndroid) return;
    try {
      final response = await _imagePicker.retrieveLostData();
      final file = response.file;
      if (response.isEmpty || file == null) return;
      await _savePickedImage(file);
    } on Object {
      // Ignore recovery errors; the user can pick the picture again.
    }
  }

  String _pictureExtension(XFile image) {
    final lower = '${image.path} ${image.name}'.toLowerCase();
    if (lower.contains('.png')) return '.png';
    return '.jpg';
  }

  Future<String?> _pickProfileImage({XFile? recoveredFile}) async {
    try {
      final picked =
          recoveredFile ??
          await _imagePicker.pickImage(
            source: ImageSource.gallery,
            maxWidth: 1024,
            maxHeight: 1024,
            imageQuality: 88,
            requestFullMetadata: false,
          );
      if (picked == null) return null;
      return await _savePickedImage(picked);
    } on Object {
      _message('Could not open the gallery. Please try again.');
      return null;
    }
  }

  Future<String?> _savePickedImage(XFile picked) async {
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        _message('That image is empty. Please choose another picture.');
        return null;
      }
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
      } on Object {
        _message(
          'That file is not a valid image. Please choose a JPG or PNG picture.',
        );
        return null;
      }
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(
        '${docs.path}${Platform.pathSeparator}profile_pictures',
      );
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = _pictureExtension(picked);
      final target = File(
        '${dir.path}${Platform.pathSeparator}avatar_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      await target.writeAsBytes(bytes, flush: true);
      final oldPath = _avatarPath;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarPrefKey, target.path);
      if (mounted) setState(() => _avatarPath = target.path);
      await _deleteSavedImage(oldPath, keepPath: target.path);
      _message('Profile picture updated.');
      return target.path;
    } on Object {
      _message('Could not save that picture. Please try again.');
      return null;
    }
  }

  Future<void> _deleteSavedImage(String? path, {String? keepPath}) async {
    if (path == null || path.isEmpty || path == keepPath) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final normalized = path.replaceAll('\\', '/');
      final docsNormalized = docs.path.replaceAll('\\', '/');
      if (!normalized.startsWith(docsNormalized)) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on Object {
      // Ignore cleanup errors; the new picture is already saved.
    }
  }

  Future<void> _removeProfileImage() async {
    try {
      final oldPath = _avatarPath;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_avatarPrefKey);
      await _deleteSavedImage(oldPath);
      if (mounted) setState(() => _avatarPath = null);
      final user = _user;
      if (user != null && _meta('avatar_url').isNotEmpty) {
        try {
          await Supabase.instance.client.auth.updateUser(
            UserAttributes(
              data: <String, dynamic>{
                ...?user.userMetadata,
                'avatar_url': '',
              },
            ),
          );
        } on Object {
          // The local picture is removed even if old URL metadata stays.
        }
      }
      _message('Profile picture removed.');
    } on Object {
      _message('Could not remove your profile picture. Please try again.');
    }
  }

  String _meta(String key, [String fallback = '']) =>
      _user?.userMetadata?[key]?.toString() ?? fallback;

  Future<void> _saveMetadata(Map<String, dynamic> changes) async {
    final user = _user;
    if (user == null) {
      _message('Your session has expired. Please sign in again.');
      return;
    }
    setState(() => _saving = true);
    try {
      final metadata = <String, dynamic>{...?user.userMetadata, ...changes};
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: metadata),
      );
      if (mounted) _message('Your profile has been saved.');
      ref.invalidate(homeDataProvider);
    } on AuthException catch (error) {
      if (mounted) _message(error.message);
    } on Object {
      if (mounted) _message('Could not save your profile. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;
    final name = TextEditingController(text: _meta('full_name', _meta('name')));
    final preferred = TextEditingController(text: _meta('preferred_name'));
    final dob = TextEditingController(text: _meta('date_of_birth'));
    var dialogAvatarPath = _avatarPath;
    var dialogRemoved = false;
    final result = await showDialog<Map<String, String>?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final initialName = preferred.text.trim().isNotEmpty
              ? preferred.text.trim()
              : name.text.trim();
          final initial = initialName.isEmpty
              ? 'L'
              : initialName[0].toUpperCase();
          final hasPicture =
              dialogAvatarPath != null ||
              (!dialogRemoved && _meta('avatar_url').isNotEmpty);
          return AlertDialog(
            title: const Text('Edit your profile'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _ProfileAvatar(
                        initial: initial,
                        localPath: dialogAvatarPath,
                        networkUrl: dialogRemoved ? null : _meta('avatar_url'),
                        radius: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final saved = await _pickProfileImage();
                                if (!dialogContext.mounted || saved == null) {
                                  return;
                                }
                                setDialogState(() {
                                  dialogAvatarPath = saved;
                                  dialogRemoved = false;
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                minimumSize: const Size(0, 40),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                Icons.photo_library_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Choose from gallery',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                            if (hasPicture)
                              TextButton.icon(
                                onPressed: () async {
                                  await _removeProfileImage();
                                  if (!dialogContext.mounted) return;
                                  setDialogState(() {
                                    dialogAvatarPath = null;
                                    dialogRemoved = true;
                                  });
                                },
                                icon: const Icon(Icons.delete_outline, size: 18),
                                label: const Text('Remove picture'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Your name'),
                  ),
                  TextField(
                    controller: preferred,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Preferred name',
                    ),
                  ),
                  TextField(
                    controller: dob,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Date of birth (optional)',
                      hintText: 'Choose a date',
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: dialogContext,
                        initialDate: DateTime(2000),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        dob.text = DateFormat('yyyy-MM-dd').format(date);
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, {
                    'full_name': name.text.trim(),
                    'preferred_name': preferred.text.trim(),
                    'date_of_birth': dob.text.trim(),
                  });
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null) {
      await _saveMetadata({
        'full_name': result['full_name'],
        'preferred_name': result['preferred_name'],
        'date_of_birth': result['date_of_birth'],
      });
    }
  }

  Future<void> _editWellness({int? cycleLength, int? periodDays}) async {
    final cycle = TextEditingController(text: cycleLength?.toString() ?? '');
    final period = TextEditingController(text: periodDays?.toString() ?? '');
    final goal = TextEditingController(text: _wellnessGoal);
    final result = await showDialog<(int, int, String)?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('My wellness profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cycle,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'My usual cycle length (days)',
                  helperText:
                      'Your personal estimate; used for LunaCycle predictions.',
                ),
              ),
              TextField(
                controller: period,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'My usual period duration (days)',
                ),
              ),
              TextField(
                controller: goal,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Personal wellness goal',
                  hintText: 'For example: make time to rest',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final cycleValue = int.tryParse(cycle.text);
              final periodValue = int.tryParse(period.text);
              if (cycleValue == null ||
                  cycleValue < 18 ||
                  cycleValue > 45 ||
                  periodValue == null ||
                  periodValue < 1 ||
                  periodValue > 15) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter a cycle length from 18–45 days and period duration from 1–15 days.',
                    ),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, (
                cycleValue,
                periodValue,
                goal.text.trim(),
              ));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      await _saveMetadata({
        'cycle_length_preference': result.$1,
        'period_duration_preference': result.$2,
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('luna_wellness_goal', result.$3);
      if (mounted) setState(() => _wellnessGoal = result.$3);
    }
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final values = <String, dynamic>{};
    for (final key in lunaReminderLabels.keys) {
      values['${key}_on'] = _reminders[key];
      values['${key}_time'] = _reminderTimes[key];
    }
    await prefs.setString('luna_reminders', jsonEncode(values));
    ref.read(reminderSettingsRevisionProvider.notifier).state++;
  }

  Future<void> _chooseReminderTime(String key) async {
    final parts = _reminderTimes[key]!.split(':');
    final chosen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
    );
    if (chosen == null) return;
    setState(
      () => _reminderTimes[key] =
          '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}',
    );
    await _saveReminders();
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final password = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String?>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var submitting = false;
        var showPassword = false;
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Change password'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: current,
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Current password',
                      ),
                      validator: (value) => (value ?? '').isEmpty
                          ? 'Enter your current password.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: password,
                      obscureText: !showPassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'New password',
                        suffixIcon: IconButton(
                          tooltip: showPassword
                              ? 'Hide password'
                              : 'Show password',
                          onPressed: () => setDialogState(
                            () => showPassword = !showPassword,
                          ),
                          icon: Icon(
                            showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final text = value ?? '';
                        if (text.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        if (text == current.text) {
                          return 'Choose a password different from the current one.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: confirm,
                      obscureText: !showPassword,
                      decoration: const InputDecoration(
                        labelText: 'Confirm new password',
                      ),
                      validator: (value) => value != password.text
                          ? 'Passwords do not match.'
                          : null,
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: Color(0xFFCC6685),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: submitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          submitting = true;
                          errorText = null;
                        });
                        try {
                          await ref
                              .read(authRepositoryProvider)
                              .changePassword(current.text, password.text);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, 'Password updated.');
                          }
                        } on AuthFailure catch (error) {
                          setDialogState(() {
                            submitting = false;
                            errorText = error.message;
                          });
                        } on Object {
                          setDialogState(() {
                            submitting = false;
                            errorText =
                                'Could not update your password. Please try again.';
                          });
                        }
                      },
                child: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Update'),
              ),
            ],
          ),
        );
      },
    );
    current.dispose();
    password.dispose();
    confirm.dispose();
    if (result != null) _message(result);
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on AuthFailure catch (error) {
      _message(error.message);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Account deletion'),
        content: const Text(
          'Deleting an account must also securely remove its Supabase data. LunaCycle does not have a configured server-side deletion service yet. No account or data will be deleted from this screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('I understand'),
          ),
        ],
      ),
    );
    if (confirmed == true)
      _message(
        'Account deletion is not available yet. Your data is unchanged.',
      );
  }

  Map<String, dynamic> _onboardingAnswers() {
    try {
      final raw = _user?.userMetadata?['onboarding_answers'];
      if (raw is Map) return Map<String, dynamic>.from(raw);
    } on Object {
      // Fall through to an empty answer set.
    }
    return {};
  }

  String _answerText(Object? value, [String fallback = 'Not answered']) {
    if (value is List) {
      final items = value.map((e) => e.toString()).toList();
      return items.isEmpty ? fallback : items.join(', ');
    }
    final text = value?.toString();
    return text == null || text.isEmpty ? fallback : text;
  }

  void _openOnboarding() {
    ref.read(dashboardTabProvider.notifier).state = 4;
    context.push('${AppRoutes.onboarding}?from=profile');
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final appearance = ref.watch(lunaAppearanceProvider);
    final homeAsync = ref.watch(homeDataProvider);
    final metaCycle = int.tryParse(_meta('cycle_length_preference'));
    final metaPeriod = int.tryParse(_meta('period_duration_preference'));
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
            children: [
              _ProfileHero(
                user: user,
                name: _meta(
                  'preferred_name',
                  _meta('full_name', 'Luna friend'),
                ),
                busy: _saving,
                onEdit: _editProfile,
                avatarPath: _avatarPath,
                onPickPicture: () {
                  _pickProfileImage();
                },
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'My Wellness Profile',
                'Your details, your way',
                Icons.spa_outlined,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  children: [
                    _ProfileValueRow(
                      icon: Icons.badge_outlined,
                      title: 'Preferred name',
                      value: _meta('preferred_name', 'Not set'),
                    ),
                    _ProfileValueRow(
                      icon: Icons.cake_outlined,
                      title: 'Date of birth',
                      value: _meta('date_of_birth', 'Optional · not set'),
                    ),
                    homeAsync.when(
                      data: (data) {
                        final cycleLength = metaCycle ?? data.cycleLength;
                        final periodDays =
                            metaPeriod ?? _observedPeriodDays(data.periods);
                        return Column(
                          children: [
                            _ProfileValueRow(
                              icon: Icons.sync_rounded,
                              title: 'Usual cycle length',
                              value: metaCycle != null
                                  ? '$cycleLength days · your preference'
                                  : data.cycleLength != null
                                  ? '$cycleLength days · saved cycle setting'
                                  : 'Not recorded',
                            ),
                            _ProfileValueRow(
                              icon: Icons.water_drop_outlined,
                              title: 'Usual period duration',
                              value: metaPeriod != null
                                  ? '$periodDays days · your preference'
                                  : _observedPeriodDays(data.periods) == null
                                  ? 'Not enough confirmed history'
                                  : '$periodDays days · average of saved periods',
                            ),
                            _ProfileValueRow(
                              icon: Icons.event_outlined,
                              title: 'Last period start',
                              value: data.lastPeriod == null
                                  ? 'No saved period date'
                                  : DateFormat.yMMMd().format(data.lastPeriod!),
                            ),
                            _ProfileValueRow(
                              icon: Icons.flag_outlined,
                              title: 'Wellness goal',
                              value: _wellnessGoal.isEmpty
                                  ? 'Add a personal goal'
                                  : _wellnessGoal,
                            ),
                            _profileAction(
                              'Edit wellness profile',
                              Icons.edit_outlined,
                              () => _editWellness(
                                cycleLength: cycleLength,
                                periodDays: periodDays,
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(14),
                        child: LinearProgressIndicator(),
                      ),
                      error: (_, __) => const _ProfileHint(
                        'Cycle profile details are unavailable right now.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Cycle preferences',
                'Personal settings and data sources',
                Icons.brightness_2_outlined,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  children: [
                    _ProfileHint(
                      'Your cycle length preference is saved to your authenticated Supabase profile and used as an estimate. Confirmed period dates are read from your owner-protected period history.',
                    ),
                    const SizedBox(height: 8),
                    _ProfileValueRow(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Fertile-window estimates',
                      value: 'Shown as estimates on Home and Calendar',
                    ),
                    _ProfileValueRow(
                      icon: Icons.local_florist_outlined,
                      title: 'Ovulation estimates',
                      value: 'Shown when saved cycle data is sufficient',
                    ),
                    _ProfileValueRow(
                      icon: Icons.edit_calendar_outlined,
                      title: 'Correct a saved period date',
                      value:
                          'Period history is currently read-only in this app',
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Fertile-window estimates'),
                      subtitle: const Text(
                        'Show estimates on Home and Calendar',
                      ),
                      value: appearance.showFertileEstimate,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setShowFertileEstimate(value),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Ovulation estimates'),
                      subtitle: const Text('Show estimated ovulation days'),
                      value: appearance.showOvulationEstimate,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setShowOvulationEstimate(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Private wellness',
                'Sexual health check-ins and patterns',
                Icons.favorite_border,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  children: [
                    const _ProfileHint(
                      'Everything here is optional and private. Nothing is shared with the assistant unless you turn on AI personalization in Settings.',
                    ),
                    const SizedBox(height: 8),
                    _profileAction(
                      'Open sexual health',
                      Icons.favorite_border,
                      () => context.push(AppRoutes.sexualHealth),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Onboarding answers',
                'Personalize your LunaCycle experience',
                Icons.auto_awesome_outlined,
              ),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final answers = _onboardingAnswers();
                  final meta = user?.userMetadata;
                  final completed = meta?['onboarding_completed'] == true;
                  final skipped = meta?['onboarding_skipped'] == true;
                  final hasAnswers = answers.isNotEmpty;
                  return _ProfileCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!hasAnswers)
                          const _ProfileHint(
                            'No onboarding answers saved yet. Complete the short onboarding to personalize your experience.',
                          )
                        else ...[
                          _ProfileValueRow(
                            icon: Icons.flag_outlined,
                            title: 'Wellness goals',
                            value: _answerText(answers['wellness_goals']),
                          ),
                          _ProfileValueRow(
                            icon: Icons.directions_walk_outlined,
                            title: 'Physical activity',
                            value: _answerText(answers['activity']),
                          ),
                          _ProfileValueRow(
                            icon: Icons.calendar_month_outlined,
                            title: 'Last period start',
                            value: answers['last_period'] != null
                                ? _answerText(answers['last_period'])
                                : _answerText(answers['last_period_choice']),
                          ),
                          _ProfileValueRow(
                            icon: Icons.sync_rounded,
                            title: 'Cycle details',
                            value:
                                '${_answerText(answers['cycle_length'], 'Cycle length not set')} · '
                                '${_answerText(answers['period_duration'], 'duration not set')} · '
                                '${_answerText(answers['flow'], 'flow not set')}',
                          ),
                          _ProfileValueRow(
                            icon: Icons.healing_outlined,
                            title: 'Period pain and symptoms',
                            value:
                                '${_answerText(answers['period_pain'], 'Pain not set')} · '
                                '${_answerText(answers['symptoms'], 'no symptoms selected')}',
                          ),
                          _ProfileValueRow(
                            icon: Icons.spa_outlined,
                            title: 'Lifestyle',
                            value:
                                'Water: ${_answerText(answers['water_intake'])} · '
                                'Stress: ${_answerText(answers['stress_level'])}',
                          ),
                          _ProfileValueRow(
                            icon: Icons.favorite_border,
                            title: 'Self-care',
                            value: _answerText(answers['self_care']),
                          ),
                          _ProfileValueRow(
                            icon: Icons.notifications_none,
                            title: 'Reminders',
                            value:
                                '${_answerText(answers['reminders'], 'Not set')} · '
                                '${_answerText(answers['reminder_time'], 'time not set')} · '
                                '${_answerText(answers['notification_types'], 'no notifications selected')}',
                          ),
                        ],
                        const SizedBox(height: 6),
                        _profileAction(
                          completed && !skipped
                              ? 'Update onboarding answers'
                              : 'Complete onboarding',
                          Icons.auto_awesome_outlined,
                          _openOnboarding,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Notifications & daily goals',
                'Gentle reminders while LunaCycle is open',
                Icons.notifications_none_rounded,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ProfileHint(
                      'Reminders are saved on this device and show in-app alerts while LunaCycle is open. System notifications and background delivery are not configured, so this app does not request notification permission.',
                    ),
                    for (final key in lunaReminderLabels.keys)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              lunaReminderLabels[key]!,
                              style: const TextStyle(
                                color: _profileInk,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _chooseReminderTime(key),
                            child: Text(
                              _reminderTimes[key]!,
                              style: const TextStyle(color: _profilePlum),
                            ),
                          ),
                          Switch.adaptive(
                            value: _reminders[key]!,
                            onChanged: (value) async {
                              setState(() => _reminders[key] = value);
                              await _saveReminders();
                            },
                          ),
                        ],
                      ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_drink_outlined,
                          color: _profilePlum,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Daily water goal',
                            style: TextStyle(color: _profileInk),
                          ),
                        ),
                        IconButton(
                          onPressed: _waterGoal > 1
                              ? () async {
                                  final p =
                                      await SharedPreferences.getInstance();
                                  setState(() => _waterGoal--);
                                  await p.setInt('luna_water_goal', _waterGoal);
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$_waterGoal glasses'),
                        IconButton(
                          onPressed: () async {
                            final p = await SharedPreferences.getInstance();
                            setState(() => _waterGoal++);
                            await p.setInt('luna_water_goal', _waterGoal);
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.nights_stay_outlined,
                          color: _profilePlum,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Sleep goal',
                            style: TextStyle(color: _profileInk),
                          ),
                        ),
                        IconButton(
                          onPressed: _sleepGoal > 1
                              ? () async {
                                  final p =
                                      await SharedPreferences.getInstance();
                                  setState(() => _sleepGoal--);
                                  await p.setDouble(
                                    'luna_sleep_goal_hours',
                                    _sleepGoal,
                                  );
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('${_sleepGoal.toStringAsFixed(0)} h'),
                        IconButton(
                          onPressed: () async {
                            final p = await SharedPreferences.getInstance();
                            setState(() => _sleepGoal++);
                            await p.setDouble(
                              'luna_sleep_goal_hours',
                              _sleepGoal,
                            );
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Privacy & security',
                'Your account remains in your hands',
                Icons.shield_outlined,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  children: [
                    _ProfileValueRow(
                      icon: Icons.alternate_email_rounded,
                      title: 'Account email',
                      value: user?.email ?? 'Unavailable',
                    ),
                    _profileAction(
                      'Change password',
                      Icons.lock_outline_rounded,
                      _changePassword,
                    ),
                    _profileAction(
                      'Privacy information',
                      Icons.privacy_tip_outlined,
                      _showPrivacy,
                    ),
                    _profileAction('Sign out', Icons.logout_rounded, _signOut),
                    _profileAction(
                      'Request account deletion',
                      Icons.delete_outline_rounded,
                      _confirmDelete,
                      danger: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Personalization',
                'Make LunaCycle feel like yours',
                Icons.palette_outlined,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Appearance',
                      style: TextStyle(
                        color: _profileInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.settings_suggest_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined),
                        ),
                      ],
                      selected: {appearance.themeMode},
                      onSelectionChanged: (selection) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setThemeMode(selection.first),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final palette in LunaPalette.values)
                          ChoiceChip(
                            label: Text(switch (palette) {
                              LunaPalette.pink => 'Blush',
                              LunaPalette.lavender => 'Lavender',
                              LunaPalette.rose => 'Rose',
                            }),
                            selected: appearance.palette == palette,
                            onSelected: (_) => ref
                                .read(lunaAppearanceProvider.notifier)
                                .setPalette(palette),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        const Expanded(child: Text('Text size')),
                        Text('${(appearance.textScale * 100).round()}%'),
                      ],
                    ),
                    Slider(
                      min: .9,
                      max: 1.25,
                      divisions: 7,
                      value: appearance.textScale,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setTextScale(value),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reduce motion'),
                      subtitle: const Text('Pause decorative animation'),
                      value: appearance.reduceMotion,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setReduceMotion(value),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show weekly report on Home'),
                      value: appearance.showWeeklyReport,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setShowWeeklyReport(value),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show daily affirmation on Home'),
                      value: appearance.showAffirmation,
                      onChanged: (value) => ref
                          .read(lunaAppearanceProvider.notifier)
                          .setShowAffirmation(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Your progress',
                'A gentle reflection from saved check-ins',
                Icons.auto_graph_rounded,
              ),
              const SizedBox(height: 8),
              homeAsync.when(
                data: (data) => _ProgressCard(logs: data.logs),
                loading: () =>
                    const _ProfileCard(child: LinearProgressIndicator()),
                error: (_, __) => const _ProfileCard(
                  child: _ProfileHint(
                    'Your saved tracking history could not load.',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _profileSectionTitle(
                'Help & about',
                'Support when you need it',
                Icons.favorite_border_rounded,
              ),
              const SizedBox(height: 8),
              _ProfileCard(
                child: Column(
                  children: [
                    _profileAction(
                      'Frequently asked questions',
                      Icons.quiz_outlined,
                      _showFaq,
                    ),
                    _profileAction(
                      'About LunaCycle',
                      Icons.info_outline_rounded,
                      () => _informationDialog(
                        'About LunaCycle',
                        'LunaCycle is a personal cycle and wellness journal. Version 1.0.0+1.',
                      ),
                    ),
                    _profileAction(
                      'Privacy policy',
                      Icons.policy_outlined,
                      _showPrivacy,
                    ),
                    _profileAction(
                      'Terms and conditions',
                      Icons.description_outlined,
                      () => _informationDialog(
                        'Terms and conditions',
                        'No terms document is configured in this project yet. Please contact the LunaCycle team before relying on external terms.',
                      ),
                    ),
                    _profileAction(
                      'Contact support',
                      Icons.support_agent_rounded,
                      () => _informationDialog(
                        'Contact support',
                        'A support email or contact URL is not configured in this project yet.',
                      ),
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'App version 1.0.0+1',
                          style: TextStyle(color: _profileMuted, fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Center(
                child: Column(
                  children: [
                    Text(
                      'Made with love by Netsanet & Menberemariam 💗',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _profileMuted,
                        letterSpacing: .2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '© 2026 LunaCycle',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: _profileMuted,
                        letterSpacing: .3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int? _observedPeriodDays(List<Map<String, dynamic>> periods) {
    final lengths = <int>[];
    for (final period in periods) {
      final start = DateTime.tryParse(period['start_date']?.toString() ?? '');
      final end = DateTime.tryParse(period['end_date']?.toString() ?? '');
      if (start != null && end != null && !end.isBefore(start))
        lengths.add(end.difference(start).inDays + 1);
    }
    if (lengths.isEmpty) return null;
    return (lengths.reduce((a, b) => a + b) / lengths.length).round();
  }

  Widget _profileAction(
    String title,
    IconData icon,
    VoidCallback onTap, {
    bool danger = false,
  }) => ListTile(
    leading: Icon(icon, color: danger ? Colors.redAccent : _profilePlum),
    title: Text(
      title,
      style: TextStyle(
        color: danger ? Colors.redAccent : _profileInk,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: _profileMuted),
    onTap: onTap,
    contentPadding: EdgeInsets.zero,
    dense: true,
  );

  void _showPrivacy() => _informationDialog(
    'Privacy & security',
    'Your cycle records and diary entries are stored in your Supabase account. The Flutter app queries records using the authenticated account and the database must enforce owner-only Row Level Security. Profile preferences are saved in your signed-in Supabase profile; appearance and reminder preferences are stored locally on this device. LunaCycle does not display or log your password, access token, or account identifier. Use a private device session and sign out when you are done.',
  );

  void _showFaq() => _informationDialog(
    'Frequently asked questions',
    'How are cycle dates estimated? LunaCycle uses the period dates and cycle length saved to your account; estimates can vary and are not contraception advice.\n\nWhere are reminders delivered? Current reminders show in the app while it is open; background notifications are not configured.\n\nCan I delete my account here? Not yet. Secure server-side account deletion is not configured, and no data is deleted by this app.',
  );

  void _informationDialog(String title, String message) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.initial,
    this.localPath,
    this.networkUrl,
    this.radius = 34,
  });

  final String initial;
  final String? localPath;
  final String? networkUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: Colors.white.withValues(alpha: .85),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * .72,
          fontWeight: FontWeight.w700,
          color: _profilePlum,
        ),
      ),
    );
    Widget? image;
    if (localPath != null && localPath!.isNotEmpty) {
      image = Image.file(
        File(localPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else if (networkUrl != null && networkUrl!.startsWith('https://')) {
      image = Image.network(
        networkUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .85),
        border: Border.all(color: Colors.white.withValues(alpha: .9), width: 2),
        boxShadow: [
          BoxShadow(
            color: _profilePlum.withValues(alpha: .15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: SizedBox(width: size, height: size, child: image ?? fallback),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.user,
    required this.name,
    required this.busy,
    required this.onEdit,
    required this.avatarPath,
    required this.onPickPicture,
  });
  final User? user;
  final String name;
  final bool busy;
  final VoidCallback onEdit;
  final String? avatarPath;
  final VoidCallback onPickPicture;
  @override
  Widget build(BuildContext context) {
    final email = user?.email;
    final url = user?.userMetadata?['avatar_url']?.toString();
    final first = name.trim().isEmpty ? 'L' : name.trim()[0].toUpperCase();
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFEAF2), Color(0xFFEDE5FA), Color(0xFFFFF3ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _profilePink.withValues(alpha: .12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: 20,
            top: 12,
            child: Icon(
              Icons.nightlight_round,
              color: Color(0xFF9C83B8),
              size: 34,
            ),
          ),
          const Positioned(
            right: 66,
            top: 28,
            child: Icon(Icons.auto_awesome, color: Colors.white, size: 16),
          ),
          const Positioned(
            right: 34,
            bottom: 30,
            child: Icon(
              Icons.local_florist_outlined,
              color: Color(0xFFD995B2),
              size: 28,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR PERSONAL WELLNESS SPACE',
                  style: TextStyle(
                    color: _profilePlum.withValues(alpha: .86),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Change profile picture',
                      child: GestureDetector(
                        onTap: busy ? null : onPickPicture,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _ProfileAvatar(
                              initial: first,
                              localPath: avatarPath,
                              networkUrl: url,
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _profilePlum,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, $name',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _profileInk,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email ?? 'Sign in to view your account',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _profileMuted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            DateFormat('EEEE, MMMM d').format(DateTime.now()),
                            style: const TextStyle(
                              color: _profilePlum,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'A softer space to care for yourself, one day at a time.',
                  style: TextStyle(
                    color: _profileInk.withValues(alpha: .78),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _profilePlum,
                    backgroundColor: Colors.white.withValues(alpha: .55),
                    side: BorderSide(color: Colors.white.withValues(alpha: .8)),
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _profilePink.withValues(alpha: .1)),
      boxShadow: [
        BoxShadow(
          color: _profilePlum.withValues(alpha: .055),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Material(color: Colors.transparent, child: child),
  );
}

class _ProfileValueRow extends StatelessWidget {
  const _ProfileValueRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _profilePlum),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: _profileMuted, fontSize: 10),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: _profileInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProfileHint extends StatelessWidget {
  const _ProfileHint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: _profileMuted, fontSize: 11, height: 1.45),
  );
}

Widget _profileSectionTitle(String title, String subtitle, IconData icon) =>
    Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFF4ECF8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _profilePlum, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _profileInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _profileMuted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.logs});
  final List<Map<String, dynamic>> logs;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    bool recent(Map<String, dynamic> row, int days) {
      final date = DateTime.tryParse(row['log_date']?.toString() ?? '');
      if (date == null) return false;
      final day = DateTime(date.year, date.month, date.day);
      final today = DateTime(now.year, now.month, now.day);
      return !day.isAfter(today) && today.difference(day).inDays < days;
    }

    final week = logs.where((row) => recent(row, 7)).toList();
    final checkins = week
        .where(
          (row) =>
              (row['mood'] != null && row['mood'].toString().isNotEmpty) ||
              (row['symptoms'] is List &&
                  (row['symptoms'] as List).isNotEmpty) ||
              row['journal'] != null ||
              row['water_glasses'] != null ||
              row['sleep_hours'] != null ||
              row['energy_level'] != null,
        )
        .length;
    final waterDays = week.where((row) => row['water_glasses'] != null).length;
    final sleepDays = week.where((row) => row['sleep_hours'] != null).length;
    return _ProfileCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ProgressMetric(
                  icon: Icons.check_circle_outline,
                  title: 'Check-in days',
                  value: '$checkins / 7',
                  progress: checkins / 7,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProgressMetric(
                  icon: Icons.local_drink_outlined,
                  title: 'Water logged',
                  value: '$waterDays / 7',
                  progress: waterDays / 7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ProgressMetric(
            icon: Icons.bedtime_outlined,
            title: 'Sleep tracked',
            value: '$sleepDays of 7 days',
            progress: sleepDays / 7,
          ),
          const SizedBox(height: 10),
          const _ProfileHint(
            'These are counts from your saved records in the last seven days. Your personal milestones will grow as you track; no missing days are counted as completed.',
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.icon,
    required this.title,
    required this.value,
    required this.progress,
  });
  final IconData icon;
  final String title;
  final String value;
  final double progress;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 16, color: _profilePink),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: _profileMuted, fontSize: 10),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: _profileInk,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(
          value: progress.clamp(0, 1),
          minHeight: 5,
          backgroundColor: const Color(0xFFF4EDF5),
          color: _profilePink,
        ),
      ),
    ],
  );
}
