import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_repository.dart';

String _safeDiagnosticText(String message) => message
    .replaceAll(
      RegExp(r'\b[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}\b'),
      '[redacted-id]',
    )
    .replaceAll(RegExp(r'\b[^\s@]+@[^\s@]+\b'), '[redacted-email]')
    .replaceAll(
      RegExp(r'(bearer\s+)\S+', caseSensitive: false),
      r'$1[redacted-token]',
    )
    .replaceAll(
      RegExp(
        r'(password|access_token|refresh_token|api[_-]?key)\s*[:=]\s*\S+',
        caseSensitive: false,
      ),
      r'$1=[redacted]',
    )
    .replaceAll(
      RegExp(r'(user_id)\s*[:=]\s*[^\s,;)]+', caseSensitive: false),
      r'$1=[redacted-id]',
    )
    .replaceAll(
      RegExp(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b'),
      '[redacted-token]',
    )
    .replaceAll(
      RegExp(r'\bsb_(?:publishable|secret)_[A-Za-z0-9_-]+\b'),
      '[redacted-key]',
    );

class HomeData {
  const HomeData({
    this.userId,
    this.lastPeriod,
    this.cycleLength,
    this.periods = const [],
    this.logs = const [],
  });
  final String? userId;
  final DateTime? lastPeriod;
  final int? cycleLength;
  final List<Map<String, dynamic>> periods;
  final List<Map<String, dynamic>> logs;
  Map<String, dynamic>? get today {
    final key = DateFormat('yyyy-MM-dd').format(DateTime.now());
    for (final log in logs) {
      if (log['log_date']?.toString() == key) return log;
    }
    return null;
  }

  int? get cycleDay {
    if (lastPeriod == null) return null;
    return DateTime.now()
            .difference(
              DateTime(lastPeriod!.year, lastPeriod!.month, lastPeriod!.day),
            )
            .inDays +
        1;
  }
}

class HomeDataLoadFailure implements Exception {
  const HomeDataLoadFailure({
    required this.operation,
    this.code,
    required this.userMessage,
    this.originalError,
    this.stackTrace,
    this.authenticated,
    this.repositoryUserMatches,
  });
  final String operation;
  final String? code;
  final String userMessage;
  final Object? originalError;
  final StackTrace? stackTrace;
  final bool? authenticated;
  final bool? repositoryUserMatches;

  String get diagnostics {
    final rawMessage = originalError is PostgrestException
        ? (originalError as PostgrestException).message
        : userMessage;
    final safeMessage = _safeDiagnosticText(rawMessage);
    return [
      'LunaCycle Home data diagnostics',
      'Failed operation: $operation',
      'PostgREST code: ${code ?? 'not provided'}',
      'Exception type: ${originalError?.runtimeType ?? 'not available'}',
      'Message: $safeMessage',
      'Supabase authenticated session: ${authenticated == null
          ? 'not checked'
          : authenticated!
          ? 'present'
          : 'missing'}',
      'Auth repository user matches Supabase user: ${repositoryUserMatches == null
          ? 'not checked'
          : repositoryUserMatches!
          ? 'yes'
          : 'no'}',
    ].join('\n');
  }

  @override
  String toString() =>
      '$operation${code == null ? '' : ' ($code)'}: $userMessage';
}

Future<T> _homeQuery<T>({
  required String operation,
  required Future<T> Function() query,
  required bool authenticated,
  required bool? repositoryUserMatches,
}) async {
  try {
    return await query();
  } on PostgrestException catch (error, stackTrace) {
    developer.log(
      'Supabase Home query failed: $operation; code=${error.code ?? 'unknown'}; authenticated=$authenticated; repositoryUserMatches=$repositoryUserMatches',
      name: 'lunacycle.home.supabase',
      error:
          'PostgrestException(${error.code ?? 'unknown'}): ${_safeDiagnosticText(error.message)}',
      stackTrace: stackTrace,
    );
    final code = error.code;
    final message = switch (code) {
      '42501' =>
        'Supabase denied access to $operation. Check the authenticated user’s RLS policy and table permissions.',
      '42P01' || '42703' || 'PGRST200' || 'PGRST204' || 'PGRST205' =>
        'The database schema for $operation does not match the Home screen. Check the table and column names, then refresh the Supabase schema cache if needed.',
      _ =>
        'Supabase could not load $operation. Check the database response and try again.',
    };
    throw HomeDataLoadFailure(
      operation: operation,
      code: code,
      userMessage: message,
      originalError: error,
      stackTrace: stackTrace,
      authenticated: authenticated,
      repositoryUserMatches: repositoryUserMatches,
    );
  } catch (error, stackTrace) {
    developer.log(
      'Home data operation failed: $operation; exceptionType=${error.runtimeType}',
      name: 'lunacycle.home.load',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
    throw HomeDataLoadFailure(
      operation: operation,
      userMessage:
          'Home data could not be decoded for $operation. Check the Flutter debug console for the original exception.',
      originalError: error,
      stackTrace: stackTrace,
      authenticated: authenticated,
      repositoryUserMatches: repositoryUserMatches,
    );
  }
}

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  late final SupabaseClient client;
  try {
    client = Supabase.instance.client;
  } catch (error, stackTrace) {
    developer.log(
      'Home data could not access the initialized Supabase client.',
      name: 'lunacycle.home.load',
      error: error,
      stackTrace: stackTrace,
    );
    throw const HomeDataLoadFailure(
      operation: 'Supabase client',
      userMessage:
          'LunaCycle could not access Supabase. Confirm the app is running with its Supabase configuration.',
    );
  }
  final user = client.auth.currentUser;
  if (user == null) {
    developer.log(
      'Home data load stopped: Supabase has no authenticated user session.',
      name: 'lunacycle.home.auth',
    );
    return const HomeData();
  }
  bool? repositoryUserMatches;
  try {
    repositoryUserMatches =
        ref.read(authRepositoryProvider).currentUser?.id == user.id;
  } on Object catch (error, stackTrace) {
    developer.log(
      'Could not compare the app auth user with Supabase auth state; exceptionType=${error.runtimeType}.',
      name: 'lunacycle.home.auth',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
  developer.log(
    'Loading Home data; authenticated=true; authRepositoryUserMatches=$repositoryUserMatches; user id omitted.',
    name: 'lunacycle.home.auth',
  );
  final periodRows = await _homeQuery(
    operation: 'period_logs (user_id, start_date)',
    query: () => client
        .from('period_logs')
        .select('*')
        .eq('user_id', user.id)
        .order('start_date', ascending: false)
        .limit(24),
    authenticated: true,
    repositoryUserMatches: repositoryUserMatches,
  );
  final since = DateFormat(
    'yyyy-MM-dd',
  ).format(DateTime.now().subtract(const Duration(days: 55)));
  final settings = await _homeQuery(
    operation: 'cycle_settings (user_id)',
    query: () => client
        .from('cycle_settings')
        .select('*')
        .eq('user_id', user.id)
        .maybeSingle(),
    authenticated: true,
    repositoryUserMatches: repositoryUserMatches,
  );
  final rows = await _homeQuery(
    operation: 'daily_logs (user_id, log_date)',
    query: () => client
        .from('daily_logs')
        .select('*')
        .eq('user_id', user.id)
        .gte('log_date', since)
        .order('log_date', ascending: false),
    authenticated: true,
    repositoryUserMatches: repositoryUserMatches,
  );
  try {
    final periods = (periodRows as List).cast<Map<String, dynamic>>();
    final logs = (rows as List).cast<Map<String, dynamic>>();
    final rawStart = periods.isEmpty ? null : periods.first['start_date'];
    final start = rawStart == null
        ? null
        : DateTime.tryParse(rawStart.toString());
    if (rawStart != null && start == null) {
      throw const HomeDataLoadFailure(
        operation: 'period_logs.start_date',
        userMessage:
            'A saved period start date has an unexpected format. Please contact support.',
      );
    }
    final preferredCycleLength = int.tryParse(
      user.userMetadata?['cycle_length_preference']?.toString() ?? '',
    );
    final rawLength = preferredCycleLength ?? settings?['average_cycle_length'];
    if (rawLength != null && rawLength is! num) {
      throw const HomeDataLoadFailure(
        operation: 'cycle_settings.average_cycle_length',
        userMessage:
            'Your saved cycle length has an unexpected format. Please contact support.',
      );
    }
    return HomeData(
      userId: user.id,
      lastPeriod: start,
      cycleLength: (rawLength as num?)?.toInt(),
      periods: periods,
      logs: logs,
    );
  } catch (error, stackTrace) {
    developer.log(
      'Supabase Home response could not be decoded; exceptionType=${error.runtimeType}.',
      name: 'lunacycle.home.decode',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
    if (error is HomeDataLoadFailure) rethrow;
    throw const HomeDataLoadFailure(
      operation: 'Home response data',
      userMessage:
          'Supabase returned cycle data in an unexpected format. Check the table columns and data types.',
    );
  }
});

/// Loads the selected calendar month under the same authenticated owner scope
/// as the Home query. Keeping this month-scoped avoids an unbounded diary read.
final calendarMonthLogsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, DateTime>((
      ref,
      month,
    ) async {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return const [];
      final repositoryUserMatches =
          ref.read(authRepositoryProvider).currentUser?.id == user.id;
      final first = DateTime(month.year, month.month, 1);
      final next = DateTime(month.year, month.month + 1, 1);
      final rows = await _homeQuery(
        operation: 'daily_logs calendar month (user_id, log_date)',
        query: () => client
            .from('daily_logs')
            .select('*')
            .eq('user_id', user.id)
            .gte('log_date', DateFormat('yyyy-MM-dd').format(first))
            .lt('log_date', DateFormat('yyyy-MM-dd').format(next))
            .order('log_date', ascending: false),
        authenticated: true,
        repositoryUserMatches: repositoryUserMatches,
      );
      try {
        return (rows as List).cast<Map<String, dynamic>>();
      } on Object catch (error, stackTrace) {
        developer.log(
          'Calendar month response could not be decoded; exceptionType=${error.runtimeType}.',
          name: 'lunacycle.home.decode',
          error: error.runtimeType,
          stackTrace: stackTrace,
        );
        throw const HomeDataLoadFailure(
          operation: 'daily_logs calendar response',
          userMessage: 'Supabase returned an unexpected calendar entry format.',
        );
      }
    });

Future<void> saveHomeLog({
  required String userId,
  DateTime? logDate,
  String? mood,
  List<String>? symptoms,
  String? journal,
  int? waterGlasses,
  double? sleepHours,
  String? sleepQuality,
  int? energyLevel,
}) async {
  try {
    final client = Supabase.instance.client;
    final date = DateFormat('yyyy-MM-dd').format(
      logDate == null
          ? DateTime.now()
          : DateTime(logDate.year, logDate.month, logDate.day),
    );
    final existing = await client
        .from('daily_logs')
        .select('user_id')
        .eq('user_id', userId)
        .eq('log_date', date)
        .maybeSingle();
    final values = <String, dynamic>{};
    if (mood != null) values['mood'] = mood;
    if (symptoms != null) values['symptoms'] = symptoms;
    if (journal != null) values['journal'] = journal;
    if (waterGlasses != null) values['water_glasses'] = waterGlasses;
    if (sleepHours != null) values['sleep_hours'] = sleepHours;
    if (sleepQuality != null) values['sleep_quality'] = sleepQuality;
    if (energyLevel != null) values['energy_level'] = energyLevel;
    if (existing != null) {
      await client
          .from('daily_logs')
          .update(values)
          .eq('user_id', userId)
          .eq('log_date', date);
    } else {
      await client.from('daily_logs').insert({
        'user_id': userId,
        'log_date': date,
        'mood': mood,
        'symptoms': symptoms ?? <String>[],
        ...values,
      });
    }
  } on PostgrestException catch (error, stackTrace) {
    developer.log(
      'Supabase Home save failed: daily_logs write; code=${error.code ?? 'unknown'}; message=${error.message}',
      name: 'lunacycle.home.supabase',
      error:
          'PostgrestException(${error.code ?? 'unknown'}): ${_safeDiagnosticText(error.message)}',
      stackTrace: stackTrace,
    );
    rethrow;
  } on Object catch (error, stackTrace) {
    developer.log(
      'Home daily log save failed; exceptionType=${error.runtimeType}.',
      name: 'lunacycle.home.save',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
    rethrow;
  }
}
