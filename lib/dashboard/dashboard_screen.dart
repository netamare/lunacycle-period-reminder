import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app.dart';
import '../auth/auth_repository.dart';
import '../routing/app_routes.dart';
import 'home_repository.dart';

const _rose = Color(0xFFCE789D);
const _plum = Color(0xFF755B88);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);
const _line = Color(0xFFF0E7F0);
const _moods = [('😞', 'Low'), ('😕', 'Uneasy'), ('😐', 'Okay'), ('🙂', 'Good'), ('😊', 'Great')];
const _symptoms = ['Cramps', 'Headache', 'Acne', 'Bloating', 'Low energy', 'Sleep changes'];

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;
  static const _tabs = <(String, IconData)>[
    ('Home', Icons.home_rounded), ('Calendar', Icons.calendar_month_rounded), ('Tracking', Icons.favorite_rounded), ('Insights', Icons.insights_rounded), ('Profile', Icons.person_rounded),
  ];
  Future<void> _signOut() async {
    try { await ref.read(authRepositoryProvider).signOut(); if (mounted) context.go(AppRoutes.login); }
    on AuthFailure catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('LunaCycle', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.4)), actions: [IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout_rounded))]),
    body: IndexedStack(index: _selectedIndex, children: [const _HomeBody(), for (final item in _tabs.skip(1)) _Placeholder(title: item.$1, icon: item.$2)]),
    bottomNavigationBar: NavigationBar(selectedIndex: _selectedIndex, onDestinationSelected: (index) => setState(() => _selectedIndex = index), backgroundColor: Colors.white, indicatorColor: const Color(0xFFF3EAF7), destinations: [for (final tab in _tabs) NavigationDestination(icon: Icon(tab.$2), label: tab.$1)]),
  );
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeDataProvider);
    final auth = ref.watch(authRepositoryProvider).currentUser;
    String name = auth?.email?.split('@').first ?? 'there';
    try {
      final metadata = Supabase.instance.client.auth.currentUser?.userMetadata;
      name = (metadata?['full_name'] ?? metadata?['name'] ?? name).toString().split(' ').first;
    } on Object { /* Auth-only fallback for unconfigured Supabase. */ }
    return data.when(
      loading: () => const Center(child: CircularProgressIndicator(color: _rose)),
      error: (error, stack) => _HomeError(error: error, onRetry: () => ref.invalidate(homeDataProvider)),
      data: (value) => _HomeDashboard(data: value, name: name),
    );
  }
}

class _HomeDashboard extends StatelessWidget {
  const _HomeDashboard({required this.data, required this.name});
  final HomeData data;
  final String name;
  @override
  Widget build(BuildContext context) {
    final today = data.today ?? const <String, dynamic>{};
    final cycleDay = data.cycleDay;
    final length = data.cycleLength;
    final validCycle = cycleDay != null && cycleDay > 0 && length != null && length >= 18;
    final phase = _phase(cycleDay, length);
    final nextPeriod = validCycle ? data.lastPeriod!.add(Duration(days: length!)) : null;
    final daysLeft = nextPeriod == null ? null : DateTime(nextPeriod.year, nextPeriod.month, nextPeriod.day).difference(DateTime.now()).inDays;
    final ovulation = validCycle ? data.lastPeriod!.add(Duration(days: length! - 15)) : null;
    final fertileStart = validCycle ? data.lastPeriod!.add(Duration(days: length! - 20)) : null;
    final fertileEnd = validCycle ? data.lastPeriod!.add(Duration(days: length! - 14)) : null;
    return SafeArea(top: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 36), children: [
      _header(name), const SizedBox(height: 18),
      _cycleOverview(data, cycleDay, length, phase, nextPeriod, daysLeft), const SizedBox(height: 12),
      _predictionRow(fertileStart, fertileEnd, ovulation), const SizedBox(height: 18),
      _sectionTitle('Your daily check-in', DateFormat('EEE, MMM d').format(DateTime.now())),
      const SizedBox(height: 9),
      _DailyCheckIn(userId: data.userId, initial: today), const SizedBox(height: 12),
      _WaterTracker(userId: data.userId, initial: (today['water_glasses'] as num?)?.toInt() ?? 0), const SizedBox(height: 12),
      _SleepEnergy(userId: data.userId, initialHours: (today['sleep_hours'] as num?)?.toDouble(), initialQuality: today['sleep_quality']?.toString(), initialEnergy: (today['energy_level'] as num?)?.toInt()), const SizedBox(height: 18),
      _WeeklyReport(logs: data.logs), const SizedBox(height: 12),
      _HistoryCard(data: data), const SizedBox(height: 12),
      _RemindersCard(nextPeriod: nextPeriod), const SizedBox(height: 12),
      _AffirmationCard(phase: phase), const SizedBox(height: 12),
      const _EducationCard(), const SizedBox(height: 12),
      _JournalCard(userId: data.userId, initial: today['journal']?.toString()),
      const SizedBox(height: 12),
      const Text('Cycle, ovulation, and fertile-window dates are estimates based on the information you log. They can vary and are not contraception advice.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 10, height: 1.45)),
    ]))));
  }
}

Widget _header(String name) => Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('GOOD ${DateTime.now().hour < 12 ? 'MORNING' : DateTime.now().hour < 17 ? 'AFTERNOON' : 'EVENING'},', style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)), const SizedBox(height: 4), Text(name, style: const TextStyle(color: _ink, fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -.7))])), Container(width: 46, height: 46, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF5D9E7), Color(0xFFE4D8F2)])), child: Center(child: Text(name.isEmpty ? 'L' : name[0].toUpperCase(), style: const TextStyle(color: _plum, fontSize: 18, fontWeight: FontWeight.w700))))]);
Widget _sectionTitle(String title, String trailing) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700)), Text(trailing, style: const TextStyle(color: _muted, fontSize: 10))]);
String _phase(int? day, int? length) {
  if (day == null || length == null || day < 1 || day > length) return 'Cycle overview';
  if (day <= 5) return 'Menstrual phase';
  if (day < length - 14) return 'Follicular phase';
  if (day <= length - 12) return 'Around ovulation';
  return 'Luteal phase';
}

Widget _cycleOverview(HomeData data, int? day, int? length, String phase, DateTime? next, int? daysLeft) => Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFDB9CB5), Color(0xFFB6A0D0)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: _plum.withValues(alpha: .16), blurRadius: 20, offset: const Offset(0, 8))]), child: Column(children: [const Align(alignment: Alignment.centerLeft, child: Text('YOUR CYCLE', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800))), const SizedBox(height: 6), SizedBox(height: 155, child: Stack(alignment: Alignment.center, children: [SizedBox(width: 144, height: 144, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: day == null || length == null ? 0 : (day / length).clamp(0, 1)), duration: const Duration(milliseconds: 850), curve: Curves.easeOutCubic, builder: (context, value, _) => CustomPaint(painter: _RingPainter(value)))), Column(mainAxisSize: MainAxisSize.min, children: [Text(day != null ? '$day' : '—', style: const TextStyle(color: Colors.white, fontSize: 39, height: 1, fontWeight: FontWeight.w700)), Text(day != null ? 'cycle day' : 'add period dates', style: const TextStyle(color: Colors.white70, fontSize: 11))])])), Text(phase, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(next == null ? 'Next period estimate needs a cycle length and period start.' : daysLeft == 0 ? 'Next period estimate: today' : daysLeft! < 0 ? 'Your estimated date has passed; log a period to refresh.' : 'Next period in about $daysLeft days', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11))]));

Widget _predictionRow(DateTime? fertileStart, DateTime? fertileEnd, DateTime? ovulation) => Row(children: [Expanded(child: _metric(Icons.auto_awesome_rounded, _plum, 'FERTILE WINDOW', fertileStart == null ? 'Not estimated' : '${DateFormat('MMM d').format(fertileStart)}–${DateFormat('d').format(fertileEnd!)}', 'Estimate only')), const SizedBox(width: 10), Expanded(child: _metric(Icons.brightness_3_rounded, _rose, 'OVULATION', ovulation == null ? 'Not estimated' : DateFormat('MMM d').format(ovulation), 'Estimate only'))]);
Widget _metric(IconData icon, Color color, String label, String value, String hint) => _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color, size: 19), const SizedBox(height: 9), Text(label, style: const TextStyle(color: _muted, fontSize: 9, letterSpacing: .7, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)), Text(hint, style: const TextStyle(color: _muted, fontSize: 10))]));

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(15), this.gradient});
  final Widget child; final EdgeInsets padding; final Gradient? gradient;
  @override
  Widget build(BuildContext context) => Container(padding: padding, decoration: BoxDecoration(color: gradient == null ? Colors.white : null, gradient: gradient, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line), boxShadow: [BoxShadow(color: _plum.withValues(alpha: .025), blurRadius: 12, offset: const Offset(0, 4))]), child: child);
}

class _DailyCheckIn extends ConsumerStatefulWidget {
  const _DailyCheckIn({required this.userId, required this.initial});
  final String? userId; final Map<String, dynamic> initial;
  @override ConsumerState<_DailyCheckIn> createState() => _DailyCheckInState();
}
class _DailyCheckInState extends ConsumerState<_DailyCheckIn> {
  late String? mood = widget.initial['mood']?.toString();
  late Set<String> symptoms = ((widget.initial['symptoms'] as List?) ?? const []).map((e) => e.toString()).toSet();
  bool saving = false;
  Future<void> save() async {
    if (widget.userId == null) return _notice(context, 'Sign in to save your daily check-in.');
    setState(() => saving = true);
    try { await saveHomeLog(userId: widget.userId!, mood: mood, symptoms: symptoms.toList()); ref.invalidate(homeDataProvider); _notice(context, 'Check-in saved.'); }
    on Object { _notice(context, 'Could not save. Check your connection and try again.'); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override Widget build(BuildContext context) => _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('How are you feeling?', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)), const SizedBox(height: 9), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final value in _moods) InkWell(onTap: () => setState(() => mood = value.$2), borderRadius: BorderRadius.circular(13), child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6), decoration: BoxDecoration(color: mood == value.$2 ? const Color(0xFFF7E9F1) : Colors.transparent, borderRadius: BorderRadius.circular(13)), child: Column(children: [Text(value.$1, style: const TextStyle(fontSize: 22)), Text(value.$2, style: const TextStyle(color: _muted, fontSize: 9))])))]), const SizedBox(height: 10), Wrap(spacing: 6, runSpacing: -5, children: [for (final item in _symptoms) FilterChip(label: Text(item, style: const TextStyle(fontSize: 10)), selected: symptoms.contains(item), showCheckmark: false, onSelected: (selected) => setState(() => selected ? symptoms.add(item) : symptoms.remove(item)), selectedColor: const Color(0xFFF1EAF7), side: const BorderSide(color: _line), visualDensity: VisualDensity.compact)]), Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: saving ? null : save, icon: saving ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check_rounded, size: 16), label: const Text('Save mood & symptoms')))]));
}

class _JournalCard extends ConsumerStatefulWidget {
  const _JournalCard({required this.userId, this.initial}); final String? userId; final String? initial;
  @override ConsumerState<_JournalCard> createState() => _JournalCardState();
}
class _JournalCardState extends ConsumerState<_JournalCard> {
  late final controller = TextEditingController(text: widget.initial ?? ''); bool saving = false; bool expanded = false;
  @override void dispose() { controller.dispose(); super.dispose(); }
  Future<void> save() async { if (widget.userId == null) return _notice(context, 'Sign in to save your private diary.'); setState(() => saving = true); try { await saveHomeLog(userId: widget.userId!, journal: controller.text.trim()); ref.invalidate(homeDataProvider); _notice(context, 'Diary entry saved privately to your account.'); } on Object { _notice(context, 'Could not save your entry. Try again.'); } finally { if (mounted) setState(() => saving = false); } }
  @override Widget build(BuildContext context) => _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [InkWell(onTap: () => setState(() => expanded = !expanded), child: Row(children: [const Icon(Icons.menu_book_rounded, color: _plum), const SizedBox(width: 9), const Expanded(child: Text('Personal cycle diary', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))), Icon(expanded ? Icons.expand_less : Icons.expand_more, color: _muted)])), if (expanded) ...[const SizedBox(height: 10), const Text('Your entries are saved to your signed-in account and protected by Supabase row-level security.', style: TextStyle(color: _muted, fontSize: 11, height: 1.4)), const SizedBox(height: 8), TextField(controller: controller, minLines: 3, maxLines: 6, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: 'Feelings, symptoms, or anything you want to remember…', filled: true, fillColor: const Color(0xFFFFFAFC), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _line)))), Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: saving ? null : save, style: FilledButton.styleFrom(backgroundColor: _plum), child: Text(saving ? 'Saving…' : 'Save diary entry')))] ]));
}

class _WaterTracker extends ConsumerStatefulWidget {
  const _WaterTracker({required this.userId, required this.initial}); final String? userId; final int initial;
  @override ConsumerState<_WaterTracker> createState() => _WaterTrackerState();
}
class _WaterTrackerState extends ConsumerState<_WaterTracker> {
  late int glasses = widget.initial; int goal = 8; bool loading = true;
  @override void initState() { super.initState(); _loadGoal(); }
  Future<void> _loadGoal() async { final p = await SharedPreferences.getInstance(); if (mounted) setState(() { goal = p.getInt('luna_water_goal') ?? 8; loading = false; }); }
  Future<void> _update(int value) async { if (widget.userId == null) return _notice(context, 'Sign in to save hydration.'); setState(() => glasses = value.clamp(0, 30)); try { await saveHomeLog(userId: widget.userId!, waterGlasses: glasses); ref.invalidate(homeDataProvider); } on Object { _notice(context, 'Could not save water intake. Try again.'); } }
  @override Widget build(BuildContext context) { final progress = (glasses / goal).clamp(0.0, 1.0); return _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.water_drop_rounded, color: _rose), const SizedBox(width: 8), const Expanded(child: Text('Water today', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))), Text('$glasses / $goal glasses', style: const TextStyle(color: _muted, fontSize: 11))]), const SizedBox(height: 10), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: const Color(0xFFF5EDF4), color: _rose)), const SizedBox(height: 8), Row(children: [Text(glasses >= goal ? 'Daily goal reached — lovely work!' : 'A glass at a time, at your own pace.', style: const TextStyle(color: _muted, fontSize: 11)), const Spacer(), IconButton(visualDensity: VisualDensity.compact, onPressed: glasses == 0 ? null : () => _update(glasses - 1), icon: const Icon(Icons.remove_circle_outline)), IconButton(visualDensity: VisualDensity.compact, onPressed: () => _update(glasses + 1), icon: const Icon(Icons.add_circle_outline, color: _plum))]), Row(children: [const Text('Daily goal', style: TextStyle(color: _muted, fontSize: 10)), const Spacer(), IconButton(onPressed: loading || goal <= 1 ? null : () async { final p = await SharedPreferences.getInstance(); await p.setInt('luna_water_goal', goal - 1); setState(() => goal--); }, icon: const Icon(Icons.remove, size: 16)), Text('$goal', style: const TextStyle(color: _ink, fontWeight: FontWeight.w700)), IconButton(onPressed: loading || goal >= 20 ? null : () async { final p = await SharedPreferences.getInstance(); await p.setInt('luna_water_goal', goal + 1); setState(() => goal++); }, icon: const Icon(Icons.add, size: 16))]) ])); }
}

class _SleepEnergy extends ConsumerStatefulWidget {
  const _SleepEnergy({required this.userId, this.initialHours, this.initialQuality, this.initialEnergy}); final String? userId; final double? initialHours; final String? initialQuality; final int? initialEnergy;
  @override ConsumerState<_SleepEnergy> createState() => _SleepEnergyState();
}
class _SleepEnergyState extends ConsumerState<_SleepEnergy> {
  late double hours = widget.initialHours ?? 7; late String quality = widget.initialQuality ?? 'Okay'; late int energy = widget.initialEnergy ?? 3; bool saving = false; bool expanded = false;
  Future<void> save() async { if (widget.userId == null) return _notice(context, 'Sign in to save sleep and energy.'); setState(() => saving = true); try { await saveHomeLog(userId: widget.userId!, sleepHours: hours, sleepQuality: quality, energyLevel: energy); ref.invalidate(homeDataProvider); _notice(context, 'Sleep and energy saved.'); } on Object { _notice(context, 'Could not save sleep and energy. Try again.'); } finally { if (mounted) setState(() => saving = false); } }
  @override Widget build(BuildContext context) => _Card(child: Column(children: [InkWell(onTap: () => setState(() => expanded = !expanded), child: Row(children: [const Icon(Icons.bedtime_outlined, color: _plum), const SizedBox(width: 8), const Expanded(child: Text('Sleep & energy', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))), Text(widget.initialHours == null ? 'Not logged' : '${widget.initialHours} h', style: const TextStyle(color: _muted, fontSize: 11)), Icon(expanded ? Icons.expand_less : Icons.expand_more, color: _muted)])), if (expanded) ...[const SizedBox(height: 12), Row(children: [const Text('Hours slept', style: TextStyle(color: _muted, fontSize: 12)), const Spacer(), Text('${hours.toStringAsFixed(1)} h', style: const TextStyle(color: _ink, fontWeight: FontWeight.w700))]), Slider(value: hours, min: 0, max: 14, divisions: 28, activeColor: _rose, onChanged: (v) => setState(() => hours = v)), const Align(alignment: Alignment.centerLeft, child: Text('Sleep quality', style: TextStyle(color: _muted, fontSize: 12))), Wrap(spacing: 6, children: [for (final item in ['Poor', 'Okay', 'Good', 'Restful']) ChoiceChip(label: Text(item), selected: quality == item, onSelected: (_) => setState(() => quality = item))]), const Align(alignment: Alignment.centerLeft, child: Text('Energy level', style: TextStyle(color: _muted, fontSize: 12))), Slider(value: energy.toDouble(), min: 1, max: 5, divisions: 4, label: '$energy / 5', activeColor: _plum, onChanged: (v) => setState(() => energy = v.round())), Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: saving ? null : save, style: FilledButton.styleFrom(backgroundColor: _plum), child: Text(saving ? 'Saving…' : 'Save sleep & energy')))] ]));
}

class _WeeklyReport extends StatelessWidget {
  const _WeeklyReport({required this.logs}); final List<Map<String, dynamic>> logs;
  @override Widget build(BuildContext context) { final days = List.generate(7, (i) { final d = DateTime.now().subtract(Duration(days: 6 - i)); final key = DateFormat('yyyy-MM-dd').format(d); for (final log in logs) { if (log['log_date']?.toString() == key) return log; } return null; }); final tracked = days.whereType<Map<String, dynamic>>().length; final moodValues = days.map((x) => _moodScore(x?['mood']?.toString())).toList(); final energy = days.map((x) => (x?['energy_level'] as num?)?.toDouble() ?? 0).toList(); final sleep = days.map((x) => ((x?['sleep_hours'] as num?)?.toDouble() ?? 0) / 2.4).toList(); final symptomCounts = days.map((x) { final n = (x?['symptoms'] as List?)?.length ?? 0; return n == 0 ? 0.0 : (n / 6 * 5); }).toList(); return _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Expanded(child: Text('Your week in wellness', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))), Text('$tracked / 7 check-ins', style: const TextStyle(color: _muted, fontSize: 10))]), const SizedBox(height: 5), const Text('Saved check-ins only · no data is filled in for untracked days', style: TextStyle(color: _muted, fontSize: 10)), if (tracked == 0) const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: Text('Your weekly chart will grow as you log check-ins.', style: TextStyle(color: _muted, fontSize: 12)))) else ...[const SizedBox(height: 12), SizedBox(height: 78, child: CustomPaint(size: const Size(double.infinity, 78), painter: _WeeklyPainter(mood: moodValues, energy: energy, sleep: sleep, symptoms: symptomCounts))), const SizedBox(height: 5), const Wrap(spacing: 12, runSpacing: 5, children: [_Legend(color: _rose, text: 'Mood'), _Legend(color: _plum, text: 'Energy'), _Legend(color: Color(0xFFC9A7EB), text: 'Sleep'), _Legend(color: Color(0xFFE8B5C7), text: 'Symptoms')]), const SizedBox(height: 7), Text('Tracking consistency: ${((tracked / 7) * 100).round()}% this week', style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w600))] ])); }
}
double _moodScore(String? mood) => switch (mood) { 'Low' => 1.0, 'Uneasy' => 2.0, 'Okay' => 3.0, 'Good' => 4.0, 'Great' => 5.0, _ => 0.0 };
class _WeeklyPainter extends CustomPainter {
  const _WeeklyPainter({required this.mood, required this.energy, required this.sleep, required this.symptoms}); final List<double> mood, energy, sleep, symptoms;
  @override void paint(Canvas canvas, Size size) { final lines = [(mood, _rose), (energy, _plum), (sleep, const Color(0xFFC9A7EB)), (symptoms.map((v) => v == 0 ? 0 : 6 - v).toList(), const Color(0xFFE8B5C7))]; for (final (values, color) in lines) { final path = Path(); bool started = false; for (int i = 0; i < values.length; i++) { final v = values[i]; if (v <= 0) { started = false; continue; } final p = Offset((i / 6) * size.width, size.height - (v.clamp(1, 5) / 5) * (size.height - 10) - 4); if (!started) { path.moveTo(p.dx, p.dy); started = true; } else { path.lineTo(p.dx, p.dy); } canvas.drawCircle(p, 2.5, Paint()..color = color); } canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round); } }
  @override bool shouldRepaint(covariant _WeeklyPainter old) => old.mood != mood || old.energy != energy || old.sleep != sleep || old.symptoms != symptoms;
}
class _Legend extends StatelessWidget { const _Legend({required this.color, required this.text}); final Color color; final String text; @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 4), Text(text, style: const TextStyle(color: _muted, fontSize: 9))]); }

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.data}); final HomeData data;
  @override Widget build(BuildContext context) { final starts = data.periods.map((x) => DateTime.tryParse(x['start_date']?.toString() ?? '')).whereType<DateTime>().toList(); final intervals = <int>[]; for (int i = 0; i + 1 < starts.length; i++) { final n = starts[i].difference(starts[i + 1]).inDays; if (n > 0 && n < 100) intervals.add(n); } final average = intervals.isEmpty ? null : (intervals.reduce((a, b) => a + b) / intervals.length).round(); final durations = data.periods.map((x) { final a = DateTime.tryParse(x['start_date']?.toString() ?? ''); final b = DateTime.tryParse(x['end_date']?.toString() ?? ''); return a == null || b == null ? null : b.difference(a).inDays + 1; }).whereType<int>().toList(); final duration = durations.isEmpty ? null : (durations.reduce((a, b) => a + b) / durations.length).round(); final streak = _streak(data.logs); return _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Cycle history highlights', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)), const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: [_historyStat('Average cycle', average == null ? 'Need 2 periods' : '$average days'), _historyStat('Period duration', duration == null ? 'Not recorded' : '$duration days'), _historyStat('Tracking streak', streak == 0 ? 'No current streak' : '$streak days')]), const SizedBox(height: 8), Text(intervals.length < 2 ? 'More logged periods will reveal cycle-to-cycle changes.' : 'Recent cycle lengths: ${intervals.take(4).join(' · ')} days', style: const TextStyle(color: _muted, fontSize: 10))])); }
}
Widget _historyStat(String title, String value) => Container(width: 130, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFFF8FB), borderRadius: BorderRadius.circular(13)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: _muted, fontSize: 9)), const SizedBox(height: 3), Text(value, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700))]));
int _streak(List<Map<String, dynamic>> logs) { final dates = logs.map((x) => DateTime.tryParse(x['log_date']?.toString() ?? '')).whereType<DateTime>().map((d) => DateTime(d.year, d.month, d.day)).toSet(); var streak = 0; var cursor = DateTime.now(); for (int i = 0; i < 366; i++) { final d = DateTime(cursor.year, cursor.month, cursor.day); if (!dates.contains(d)) { if (i == 0) { cursor = cursor.subtract(const Duration(days: 1)); continue; } break; } streak++; cursor = cursor.subtract(const Duration(days: 1)); } return streak; }

class _EducationCard extends StatelessWidget {
  const _EducationCard(); static const _articles = [('Hormones across the cycle', 'Estrogen and progesterone change throughout the cycle. These hormones are part of a normal pattern, and individual experiences differ.'), ('Understanding the phases', 'The menstrual, follicular, ovulatory, and luteal phases describe common parts of a cycle. Their timing can vary between people and between cycles.'), ('When to seek support', 'Severe pain, very heavy bleeding, or a sudden change from your usual pattern is worth discussing with a qualified health professional.')];
  @override Widget build(BuildContext context) => _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Row(children: [Icon(Icons.menu_book_outlined, color: _plum), SizedBox(width: 8), Text('Cycle education', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))]), const SizedBox(height: 5), for (final article in _articles) ListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(article.$1, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w600)), trailing: const Icon(Icons.chevron_right_rounded, color: _muted), onTap: () => showDialog<void>(context: context, builder: (context) => AlertDialog(title: Text(article.$1), content: Text(article.$2), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))])))]));
}

class _AffirmationCard extends StatelessWidget {
  const _AffirmationCard({required this.phase}); final String phase;
  static const _affirmations = ['I can meet this day one moment at a time.', 'My body deserves patience and care.', 'Rest is a meaningful part of progress.', 'I am allowed to listen to what I need.'];
  @override Widget build(BuildContext context) { final index = DateTime.now().difference(DateTime(2024)).inDays % _affirmations.length; final advice = switch (phase) { 'Menstrual phase' => 'Try warmth, gentle movement, or extra rest if it feels good.', 'Follicular phase' => 'A light walk or a new activity may feel refreshing.', 'Around ovulation' => 'Make room for movement and keep checking in with your energy.', 'Luteal phase' => 'A calmer evening and regular meals can support your routine.', _ => 'Take a slow breath and choose one kind thing for yourself.' }; return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF7EAF1), Color(0xFFF0ECF8)]), borderRadius: BorderRadius.circular(20)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.favorite_rounded, color: _rose), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Today’s gentle reminder', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text('“${_affirmations[index]}”', style: const TextStyle(color: _plum, fontSize: 12, fontStyle: FontStyle.italic)), const SizedBox(height: 6), Text(advice, style: const TextStyle(color: _muted, fontSize: 11, height: 1.35))]))])); }
}

const _reminderLabels = {'period': 'Period', 'water': 'Hydration', 'medication': 'Medication', 'checkin': 'Daily tracking'};
class _RemindersCard extends ConsumerStatefulWidget { const _RemindersCard({this.nextPeriod}); final DateTime? nextPeriod; @override ConsumerState<_RemindersCard> createState() => _RemindersCardState(); }
class _RemindersCardState extends ConsumerState<_RemindersCard> with WidgetsBindingObserver {
  Map<String, bool> enabled = {for (final k in _reminderLabels.keys) k: false}; Map<String, String> times = {for (final k in _reminderLabels.keys) k: '09:00'}; Timer? timer;
  @override void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); _load(); timer = Timer.periodic(const Duration(minutes: 1), (_) => _check()); }
  @override void dispose() { timer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _check(); }
  Future<void> _load() async { final p = await SharedPreferences.getInstance(); final raw = p.getString('luna_reminders'); if (raw != null) { try { final map = jsonDecode(raw) as Map<String, dynamic>; if (mounted) setState(() { for (final k in _reminderLabels.keys) { enabled[k] = map['${k}_on'] == true; times[k] = map['${k}_time']?.toString() ?? '09:00'; } }); } on Object { /* Ignore malformed local preferences. */ } } }
  Future<void> _store() async { final p = await SharedPreferences.getInstance(); final map = <String, dynamic>{}; for (final k in _reminderLabels.keys) { map['${k}_on'] = enabled[k]; map['${k}_time'] = times[k]; } await p.setString('luna_reminders', jsonEncode(map)); }
  Future<void> _check() async { if (!mounted) return; final now = DateTime.now(); final key = '${now.year}-${now.month}-${now.day}-${now.hour}:${now.minute}'; for (final k in _reminderLabels.keys) { final t = times[k]!.split(':'); if (enabled[k] == true && now.hour == int.parse(t[0]) && now.minute == int.parse(t[1])) { final p = await SharedPreferences.getInstance(); final previous = p.getString('luna_reminder_last_$k'); if (previous != key) { await p.setString('luna_reminder_last_$k', key); if (mounted) _notice(context, '${_reminderLabels[k]} reminder: take a moment for yourself.'); } } } }
  Future<void> _edit(String key) async { final parts = times[key]!.split(':'); final selected = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]))); if (selected != null) { setState(() => times[key] = '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}'); await _store(); } }
  @override Widget build(BuildContext context) => _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Row(children: [Icon(Icons.notifications_active_outlined, color: _plum), SizedBox(width: 8), Text('Smart reminders', style: TextStyle(color: _ink, fontWeight: FontWeight.w700))]), const SizedBox(height: 4), const Text('Reminders alert while LunaCycle is open.', style: TextStyle(color: _muted, fontSize: 10)), for (final key in _reminderLabels.keys) Row(children: [Expanded(child: Text(_reminderLabels[key]!, style: const TextStyle(color: _ink, fontSize: 12))), TextButton(onPressed: () => _edit(key), child: Text(times[key]!, style: const TextStyle(color: _plum))), Switch.adaptive(value: enabled[key]!, activeColor: _rose, onChanged: (v) async { setState(() => enabled[key] = v); await _store(); })])]));
}

void _notice(BuildContext context, String text) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }
class _RingPainter extends CustomPainter { const _RingPainter(this.progress); final double progress; @override void paint(Canvas canvas, Size size) { final rect = Offset.zero & size; canvas.drawArc(rect.deflate(5), 0, math.pi * 2, false, Paint()..color = Colors.white.withValues(alpha: .24)..style = PaintingStyle.stroke..strokeWidth = 9); final paint = Paint()..shader = const SweepGradient(colors: [Color(0xFFFFF8FC), Color(0xFFFFD6E6)], startAngle: -math.pi / 2, endAngle: math.pi * 1.5).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = 9..strokeCap = StrokeCap.round; canvas.drawArc(rect.deflate(5), -math.pi / 2, math.pi * 2 * progress, false, paint); } @override bool shouldRepaint(_RingPainter old) => old.progress != progress; }
class _HomeError extends StatelessWidget {
  const _HomeError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  Future<void> _copyDiagnostics(BuildContext context, String diagnostics) async {
    try {
      await Clipboard.setData(ClipboardData(text: diagnostics));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Safe diagnostics copied.')));
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not copy diagnostics.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = error is HomeDataLoadFailure ? error as HomeDataLoadFailure : null;
    final description = failure?.userMessage ?? 'Check your connection and try again. If this continues, review the Flutter console for the Home query error.';
    final reference = failure == null ? null : '${failure.operation}${failure.code == null ? '' : ' · ${failure.code}'}';
    final diagnostics = failure?.diagnostics ?? 'LunaCycle Home data diagnostics\nException type: ${error.runtimeType}\nMessage: A non-query Home load error occurred. Check the Flutter debug console.';
    return Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off_rounded, color: _plum, size: 40), const SizedBox(height: 12), const Text('Your cycle data could not load', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)), const SizedBox(height: 6), Text(description, textAlign: TextAlign.center, style: const TextStyle(color: _muted)), if (reference != null) ...[const SizedBox(height: 8), Text('Query: $reference', textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 10))], const SizedBox(height: 4), Wrap(alignment: WrapAlignment.center, spacing: 8, children: [TextButton(onPressed: onRetry, child: const Text('Retry')), OutlinedButton.icon(onPressed: () => _copyDiagnostics(context, diagnostics), icon: const Icon(Icons.copy_rounded, size: 16), label: const Text('Copy Diagnostics'))])])));
  }
}
class _Placeholder extends StatelessWidget { const _Placeholder({required this.title, required this.icon}); final String title; final IconData icon; @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 38, backgroundColor: const Color(0xFFEDE7F6), foregroundColor: const Color(0xFF80699B), child: Icon(icon, size: 38)), const SizedBox(height: 18), Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: lunaText, fontWeight: FontWeight.w700)), const SizedBox(height: 8), Text('$title is coming soon. Your LunaCycle tools will appear here.', textAlign: TextAlign.center, style: TextStyle(color: lunaText.withValues(alpha: .7)))]))); }
