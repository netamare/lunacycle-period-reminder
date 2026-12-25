import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const String backendBaseUrl = String.fromEnvironment(
  'BACKEND_URL',
  defaultValue: 'http://localhost:3000',
);

class BackendApiException implements Exception {
  const BackendApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class BackendApi {
  BackendApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String? get _token =>
      Supabase.instance.client.auth.currentSession?.accessToken;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$backendBaseUrl$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _decode(http.Response response) async {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw BackendApiException(
        'Unexpected response from server.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BackendApiException(
        (body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? query}) async {
    final response = await _client.get(_uri(path, query), headers: _headers);
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final response = await _client.post(
      _uri(path),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async {
    final response = await _client.patch(
      _uri(path),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await _client.delete(_uri(path), headers: _headers);
    return _decode(response);
  }

  // Cycle
  Future<Map<String, dynamic>> createCycle(Map<String, dynamic> body) =>
      post('/api/cycle', body);

  Future<Map<String, dynamic>> updateCycle(String id, Map<String, dynamic> body) =>
      patch('/api/cycle/$id', body);

  Future<void> deleteCycle(String id) async {
    await delete('/api/cycle/$id');
  }

  Future<Map<String, dynamic>> currentCycle() => get('/api/cycle/current');

  Future<Map<String, dynamic>> cycleHistory({
    int page = 1,
    int limit = 20,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/cycle/history', query: query);
  }

  Future<Map<String, dynamic>> cyclePredictions() =>
      get('/api/cycle/predictions');

  // Symptoms
  Future<Map<String, dynamic>> createSymptom(Map<String, dynamic> body) =>
      post('/api/symptoms', body);

  Future<Map<String, dynamic>> updateSymptom(String id, Map<String, dynamic> body) =>
      patch('/api/symptoms/$id', body);

  Future<void> deleteSymptom(String id) async {
    await delete('/api/symptoms/$id');
  }

  Future<Map<String, dynamic>> symptoms({
    int page = 1,
    int limit = 20,
    String? name,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (name != null) 'name': name,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/symptoms', query: query);
  }

  Future<Map<String, dynamic>> symptomHistory({
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/symptoms/history', query: query);
  }

  Future<Map<String, dynamic>> symptomSummary({
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/symptoms/summary', query: query.isEmpty ? null : query);
  }

  // Health patterns
  Future<Map<String, dynamic>> createHealthPattern(Map<String, dynamic> body) =>
      post('/api/health-patterns', body);

  Future<Map<String, dynamic>> updateHealthPattern(
    String id,
    Map<String, dynamic> body,
  ) =>
      patch('/api/health-patterns/$id', body);

  Future<void> deleteHealthPattern(String id) async {
    await delete('/api/health-patterns/$id');
  }

  Future<Map<String, dynamic>> getHealthPattern(String id) =>
      get('/api/health-patterns/$id');

  Future<Map<String, dynamic>> listHealthPatterns({
    int page = 1,
    int limit = 20,
    String? primaryMood,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (primaryMood != null) 'primaryMood': primaryMood,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/health-patterns', query: query);
  }

  Future<Map<String, dynamic>> todayHealthPattern({String? timezone}) {
    final query = <String, String>{
      if (timezone != null) 'timezone': timezone,
    };
    return get('/api/health-patterns/today', query: query.isEmpty ? null : query);
  }

  Future<Map<String, dynamic>> historyHealthPatterns({
    String? primaryMood,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      if (primaryMood != null) 'primaryMood': primaryMood,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/health-patterns/history', query: query.isEmpty ? null : query);
  }

  Future<Map<String, dynamic>> summaryHealthPatterns({
    String? primaryMood,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      if (primaryMood != null) 'primaryMood': primaryMood,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/health-patterns/summary', query: query.isEmpty ? null : query);
  }

  Future<Map<String, dynamic>> trendsHealthPatterns({
    String period = 'weekly',
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      'period': period,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/health-patterns/trends', query: query);
  }

  Future<Map<String, dynamic>> cyclePatternsHealthPatterns({
    String? primaryMood,
    String? startDate,
    String? endDate,
  }) {
    final query = <String, String>{
      if (primaryMood != null) 'primaryMood': primaryMood,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    return get('/api/health-patterns/cycle-patterns', query: query.isEmpty ? null : query);
  }

  // Period support
  Future<Map<String, dynamic>> periodSupportOptions() =>
      get('/api/ai/period-support/options');

  Future<Map<String, dynamic>> periodSupportSummary() =>
      get('/api/ai/period-support/summary');

  Future<Map<String, dynamic>> periodSupportPredictions() =>
      get('/api/ai/period-support/predictions');

  Future<Map<String, dynamic>> periodSupportPatterns() =>
      get('/api/ai/period-support/patterns');

  Future<Map<String, dynamic>> createPeriodSupportSession() =>
      post('/api/ai/period-support/sessions', <String, dynamic>{});

  Future<Map<String, dynamic>> listPeriodSupportSessions() =>
      get('/api/ai/period-support/sessions');

  Future<Map<String, dynamic>> getPeriodSupportSession(String id) =>
      get('/api/ai/period-support/sessions/$id');

  Future<Map<String, dynamic>> sendPeriodSupportMessage(
    String sessionId,
    String message, {
    String? selectedOption,
  }) {
    final body = <String, dynamic>{'message': message};
    if (selectedOption != null) body['selectedOption'] = selectedOption;
    return post('/api/ai/period-support/sessions/$sessionId/messages', body);
  }

  Future<Map<String, dynamic>> submitPeriodSupportAnswer(
    String sessionId,
    String questionId,
    String answer,
  ) =>
      post('/api/ai/period-support/sessions/$sessionId/answers', {
        'questionId': questionId,
        'answer': answer,
      });

  Future<void> deletePeriodSupportSession(String id) async {
    await delete('/api/ai/period-support/sessions/$id');
  }

  // Sexual support (AI)
  Future<Map<String, dynamic>> sexualSupportOptions() =>
      get('/api/ai/sexual-support/options');

  Future<Map<String, dynamic>> sexualSupportSummary() =>
      get('/api/ai/sexual-support/summary');

  Future<Map<String, dynamic>> sexualSupportPatterns() =>
      get('/api/ai/sexual-support/patterns');

  Future<Map<String, dynamic>> createSexualSupportSession() =>
      post('/api/ai/sexual-support/sessions', <String, dynamic>{});

  Future<Map<String, dynamic>> listSexualSupportSessions() =>
      get('/api/ai/sexual-support/sessions');

  Future<Map<String, dynamic>> getSexualSupportSession(String id) =>
      get('/api/ai/sexual-support/sessions/$id');

  Future<Map<String, dynamic>> sendSexualSupportMessage(
    String sessionId,
    String message, {
    String? selectedOption,
  }) {
    final body = <String, dynamic>{'message': message};
    if (selectedOption != null) body['selectedOption'] = selectedOption;
    return post('/api/ai/sexual-support/sessions/$sessionId/messages', body);
  }

  Future<Map<String, dynamic>> submitSexualSupportAnswer(
    String sessionId,
    String questionId,
    String answer,
  ) =>
      post('/api/ai/sexual-support/sessions/$sessionId/answers', {
        'questionId': questionId,
        'answer': answer,
      });

  Future<void> deleteSexualSupportSession(String id) async {
    await delete('/api/ai/sexual-support/sessions/$id');
  }

  // Sexual health
  Future<Map<String, dynamic>> createSexualHealthCheckIn(
    Map<String, dynamic> body,
  ) => post('/api/sexual-health/check-ins', body);

  Future<Map<String, dynamic>> updateSexualHealthCheckIn(
    String id,
    Map<String, dynamic> body,
  ) => patch('/api/sexual-health/check-ins/$id', body);

  Future<void> deleteSexualHealthCheckIn(String id) async {
    await delete('/api/sexual-health/check-ins/$id');
  }

  Future<Map<String, dynamic>> getSexualHealthCheckIn(String id) =>
      get('/api/sexual-health/check-ins/$id');

  Future<Map<String, dynamic>> listSexualHealthCheckIns({
    int page = 1,
    int limit = 20,
    Map<String, String> query = const {},
  }) {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      ...query,
    };
    return get('/api/sexual-health/check-ins', query: params);
  }

  Future<Map<String, dynamic>> todaySexualHealth({String? timezone}) {
    final query = <String, String>{
      if (timezone != null) 'timezone': timezone,
    };
    return get(
      '/api/sexual-health/check-ins/today',
      query: query.isEmpty ? null : query,
    );
  }

  Future<Map<String, dynamic>> historySexualHealth({
    int page = 1,
    int limit = 20,
    Map<String, String> query = const {},
  }) {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      ...query,
    };
    return get('/api/sexual-health/check-ins/history', query: params);
  }

  Future<Map<String, dynamic>> summarySexualHealth({
    Map<String, String> query = const {},
  }) => get(
    '/api/sexual-health/check-ins/summary',
    query: query.isEmpty ? null : query,
  );

  Future<Map<String, dynamic>> patternsSexualHealth({
    Map<String, String> query = const {},
  }) => get(
    '/api/sexual-health/check-ins/patterns',
    query: query.isEmpty ? null : query,
  );

  Future<Map<String, dynamic>> getSexualHealthPreferences() =>
      get('/api/sexual-health/preferences');

  Future<Map<String, dynamic>> updateSexualHealthPreferences(
    Map<String, dynamic> body,
  ) => patch('/api/sexual-health/preferences', body);

  Future<Map<String, dynamic>> nextSexualHealthQuestion(
    String concern, {
    int? days,
  }) {
    final query = <String, String>{
      'concern': concern,
      if (days != null) 'days': '$days',
    };
    return get('/api/sexual-health/assistant/next-question', query: query);
  }

  Future<Map<String, dynamic>> sexualHealthContext({int? days}) {
    final query = <String, String>{
      if (days != null) 'days': '$days',
    };
    return get(
      '/api/sexual-health/assistant/context',
      query: query.isEmpty ? null : query,
    );
  }
}
