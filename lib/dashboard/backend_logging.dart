import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../backend/backend_providers.dart';

const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

class BackendLoggingCard extends ConsumerWidget {
  const BackendLoggingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      elevation: 0,
      color: Colors.white.withValues(alpha: .75),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cycle and symptom records',
                style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Save detailed records to your secure backend.',
                style: TextStyle(color: _muted, fontSize: 9)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () => _showPeriodDialog(context, ref),
                    child: const Text('Log period'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () => _showSymptomDialog(context, ref),
                    child: const Text('Log symptom'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPeriodDialog(BuildContext context, WidgetRef ref) async {
    DateTime? start = DateTime.now();
    DateTime? end;
    String flow = 'medium';
    final notesController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log a period'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(start == null
                      ? 'Start date'
                      : DateFormat('MMM d, y').format(start!)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: start ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => start = picked);
                  },
                ),
                ListTile(
                  title: Text(end == null
                      ? 'End date (optional)'
                      : DateFormat('MMM d, y').format(end!)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: end ?? start ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => end = picked);
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: flow,
                  items: const [
                    DropdownMenuItem(value: 'spotting', child: Text('Spotting')),
                    DropdownMenuItem(value: 'light', child: Text('Light')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'heavy', child: Text('Heavy')),
                  ],
                  onChanged: (v) => setState(() => flow = v ?? 'medium'),
                  decoration: const InputDecoration(labelText: 'Flow'),
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (start == null) return;
                try {
                  await ref.read(backendApiProvider).createCycle({
                    'startDate': DateFormat('yyyy-MM-dd').format(start!),
                    if (end != null) 'endDate': DateFormat('yyyy-MM-dd').format(end!),
                    'flow': flow,
                    if (notesController.text.trim().isNotEmpty)
                      'notes': notesController.text.trim(),
                  });
                  ref.invalidate(cycleCurrentProvider);
                  ref.invalidate(cyclePredictionsProvider);
                  ref.invalidate(cycleHistoryProvider);
                  ref.invalidate(cycleHistoryProvider((page: 1, limit: 50)));
                  ref.invalidate(cycleHistoryProvider((page: 1, limit: 100)));
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Period record saved.')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not save period: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSymptomDialog(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    int severity = 5;
    final durationController = TextEditingController();
    final locationController = TextEditingController();
    DateTime date = DateTime.now();
    final notesController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log a symptom'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Symptom name'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Severity'),
                    Expanded(
                      child: Slider(
                        value: severity.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        label: '$severity',
                        onChanged: (v) => setState(() => severity = v.round()),
                      ),
                    ),
                    Text('$severity'),
                  ],
                ),
                TextField(
                  controller: durationController,
                  decoration: const InputDecoration(labelText: 'Duration (minutes, optional)'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Body location (optional)'),
                ),
                ListTile(
                  title: Text(DateFormat('MMM d, y').format(date)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => date = picked);
                  },
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                try {
                  await ref.read(backendApiProvider).createSymptom({
                    'name': nameController.text.trim(),
                    'severity': severity,
                    if (durationController.text.trim().isNotEmpty)
                      'durationMinutes': int.tryParse(durationController.text.trim()),
                    if (locationController.text.trim().isNotEmpty)
                      'bodyLocation': locationController.text.trim(),
                    'symptomDate': DateFormat('yyyy-MM-dd').format(date),
                    if (notesController.text.trim().isNotEmpty)
                      'notes': notesController.text.trim(),
                  });
                  ref.invalidate(symptomsSummaryProvider);
                  ref.invalidate(symptomsListProvider);
                  ref.invalidate(symptomsHistoryProvider);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Symptom saved.')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not save symptom: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}