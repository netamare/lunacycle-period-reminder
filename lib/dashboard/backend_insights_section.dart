import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/backend_providers.dart';

const _rose = Color(0xFFCE789D);
const _ink = Color(0xFF49364F);
const _muted = Color(0xFF8C7C90);

class BackendInsightsSection extends ConsumerWidget {
  const BackendInsightsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final predictions = ref.watch(cyclePredictionsProvider);
    final summary = ref.watch(symptomsSummaryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Backend cycle and symptom insights',
          style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 9),
        predictions.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: _rose, strokeWidth: 2),
          ),
          error: (error, _) => Text(
            'Cycle predictions unavailable: $error',
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
          data: (data) => _PredictionCard(data: data),
        ),
        const SizedBox(height: 9),
        summary.when(
          loading: () => const SizedBox.shrink(),
          error: (error, _) => Text(
            'Symptom summary unavailable: $error',
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
          data: (data) => _SymptomSummaryCard(data: data),
        ),
      ],
    );
  }
}

class _PredictionCard extends StatelessWidget {
  const _PredictionCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    String value(String key) => (data[key] ?? 'Not available').toString();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF3EFFA), Color(0xFFFFFCFD)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cycle predictions',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _row('Average cycle', '${value('averageCycleLength')} days'),
          _row('Average period', '${value('averagePeriodDuration')} days'),
          _row('Next period', value('predictedNextPeriodStart')),
          _row('Ovulation', value('estimatedOvulationDate')),
          _row('Fertile window', '${value('fertileWindowStart')} to ${value('fertileWindowEnd')}'),
          _row('Status', value('predictionStatus')),
          const SizedBox(height: 4),
          Text(
            (data['notice'] ?? '').toString(),
            style: const TextStyle(color: _muted, fontSize: 8, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(color: _muted, fontSize: 9)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(color: _ink, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

class _SymptomSummaryCard extends StatelessWidget {
  const _SymptomSummaryCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final freq = (data['frequencyByName'] as Map?) ?? {};
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF0F4), Color(0xFFFFFCFD)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Symptom summary',
              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _row('Total records', '${data['totalRecords'] ?? 0}'),
          _row('Average severity', (data['averageSeverity'] ?? 'Not available').toString()),
          _row('Most frequent', (data['mostFrequentSymptom'] ?? 'None').toString()),
          _row('Severe count', '${data['severeCount'] ?? 0}'),
          if (freq.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final entry in freq.entries)
              _row(entry.key.toString(), '${entry.value}'),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(color: _muted, fontSize: 9)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(color: _ink, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}