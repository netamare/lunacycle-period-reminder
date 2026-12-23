import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backend_api.dart';

final backendApiProvider = Provider<BackendApi>((ref) => BackendApi());

final cycleCurrentProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.currentCycle();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

final cyclePredictionsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.cyclePredictions();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

final cycleHistoryProvider =
    FutureProvider.family<Map<String, dynamic>, ({int page, int limit})>(
        (ref, args) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.cycleHistory(page: args.page, limit: args.limit);
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

final symptomsListProvider =
    FutureProvider.family<Map<String, dynamic>, ({int page, int limit})>(
        (ref, args) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.symptoms(page: args.page, limit: args.limit);
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

final symptomsHistoryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.symptomHistory();
  // Backend returns a list directly in data.
  return {'items': response['data']};
});

final symptomsSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.symptomSummary();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

final healthTodayProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.todayHealthPattern();
  return response;
});

final healthSummaryProvider =
    FutureProvider.family<Map<String, dynamic>, ({String? startDate, String? endDate})>(
        (ref, args) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.summaryHealthPatterns(
    startDate: args.startDate,
    endDate: args.endDate,
  );
  return response;
});

final healthTrendsProvider =
    FutureProvider.family<Map<String, dynamic>, ({String period, String? startDate, String? endDate})>(
        (ref, args) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.trendsHealthPatterns(
    period: args.period,
    startDate: args.startDate,
    endDate: args.endDate,
  );
  return response;
});

final healthCyclePatternsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.cyclePatternsHealthPatterns();
  return response;
});

final healthHistoryProvider = FutureProvider<List<dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.historyHealthPatterns();
  if (response['data'] is List) return response['data'] as List<dynamic>;
  return const [];
});