import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/sexual_health_models.dart';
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

// Sexual health
final sexualHealthTodayProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final api = ref.watch(backendApiProvider);
  return api.todaySexualHealth();
});

/// First page of the check-in history. Newest first.
final sexualHealthHistoryProvider =
    FutureProvider.family<List<SexualHealthCheckIn>, SexualHealthFilters>((
      ref,
      filters,
    ) async {
      final api = ref.watch(backendApiProvider);
      final response = await api.historySexualHealth(
        page: 1,
        limit: 20,
        query: shFilterQuery(filters),
      );
      final data = response['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(SexualHealthCheckIn.new)
          .toList();
    });

final sexualHealthSummaryProvider =
    FutureProvider.family<Map<String, dynamic>, SexualHealthFilters>((
      ref,
      filters,
    ) async {
      final api = ref.watch(backendApiProvider);
      final response = await api.summarySexualHealth(
        query: shFilterQuery(filters),
      );
      return (response['data'] as Map<String, dynamic>?) ?? response;
    });

final sexualHealthPatternsProvider =
    FutureProvider.family<Map<String, dynamic>, SexualHealthFilters>((
      ref,
      filters,
    ) async {
      final api = ref.watch(backendApiProvider);
      final response = await api.patternsSexualHealth(
        query: shFilterQuery(filters),
      );
      return (response['data'] as Map<String, dynamic>?) ?? response;
    });

final sexualHealthPreferencesProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.getSexualHealthPreferences();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});


/// Period support summary from the backend.
final periodSupportSummaryProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.periodSupportSummary();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

/// Period support predictions from the backend.
final periodSupportPredictionsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.periodSupportPredictions();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

/// Period support patterns from the backend.
final periodSupportPatternsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.periodSupportPatterns();
  return (response['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
});

/// Period support options from the backend.
final periodSupportOptionsProvider = FutureProvider<List<dynamic>>((ref) async {
  final api = ref.watch(backendApiProvider);
  final response = await api.periodSupportOptions();
  final data = response['data'];
  if (data is List) return data;
  return const [];
});

/// Next assistant question for one concern.
final sexualHealthQuestionProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, concern) async {
      final api = ref.watch(backendApiProvider);
      final response = await api.nextSexualHealthQuestion(concern);
      return (response['data'] as Map<String, dynamic>?) ?? response;
    });