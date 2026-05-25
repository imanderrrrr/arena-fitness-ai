import 'package:graphql_flutter/graphql_flutter.dart';
import 'session.dart';

class SessionRepositoryException implements Exception {
  final String message;
  final String? code;
  SessionRepositoryException(this.message, {this.code});
  @override
  String toString() => 'SessionRepositoryException($code): $message';
}

const String _sessionFields = r'''
  id planId workoutId workoutName workoutFocus
  localDate startedAt completedAt durationSeconds status
  totalSets totalVolumeKg
  logs {
    id exerciseIndex exerciseName muscleGroup setNumber reps weightKg loggedAt
  }
''';

final String _kQueryActive = '''
  query MyActiveSession {
    myActiveSession { $_sessionFields }
  }
''';

final String _kQueryHistory = '''
  query MyHistory(\$limit: Int) {
    myHistory(limit: \$limit) { $_sessionFields }
  }
''';

final String _kQueryBetween = '''
  query MySessionsBetween(\$start: String!, \$end: String!) {
    mySessionsBetween(startDate: \$start, endDate: \$end) { $_sessionFields }
  }
''';

final String _kQueryById = '''
  query SessionById(\$id: ID!) {
    session(id: \$id) { $_sessionFields }
  }
''';

const String _kQueryStats = r'''
  query MySessionStats($date: String!) {
    mySessionStats(clientDate: $date) {
      streak weekCompletedCount weekTotalPlanned
      totalSessions totalDurationMinutes thisWeekVolumeKg
    }
  }
''';

final String _kMutationStart = '''
  mutation StartSession(\$input: StartSessionInput!) {
    startSession(input: \$input) { $_sessionFields }
  }
''';

const String _kMutationLog = r'''
  mutation LogSet($input: LogSetInput!) {
    logSet(input: $input) {
      id exerciseIndex exerciseName muscleGroup setNumber reps weightKg loggedAt
    }
  }
''';

final String _kMutationComplete = '''
  mutation CompleteSession(\$id: ID!) {
    completeSession(sessionId: \$id) { $_sessionFields }
  }
''';

final String _kMutationAbandon = '''
  mutation AbandonSession(\$id: ID!) {
    abandonSession(sessionId: \$id) { $_sessionFields }
  }
''';

class SessionRepository {
  SessionRepository(this._client);
  final GraphQLClient _client;

  Future<WorkoutSession?> fetchActive() async {
    final res = await _client.query(QueryOptions(
      document: gql(_kQueryActive),
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    _throwIfError(res);
    final m = res.data?['myActiveSession'];
    if (m == null) return null;
    return WorkoutSession.fromMap(m as Map<String, dynamic>);
  }

  Future<List<WorkoutSession>> fetchHistory({int limit = 30}) async {
    final res = await _client.query(QueryOptions(
      document: gql(_kQueryHistory),
      variables: {'limit': limit},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    _throwIfError(res);
    final list = (res.data?['myHistory'] as List?) ?? const [];
    return list
        .map((s) => WorkoutSession.fromMap(s as Map<String, dynamic>))
        .toList();
  }

  Future<List<WorkoutSession>> fetchBetween({
    required String startDate,
    required String endDate,
  }) async {
    final res = await _client.query(QueryOptions(
      document: gql(_kQueryBetween),
      variables: {'start': startDate, 'end': endDate},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    _throwIfError(res);
    final list = (res.data?['mySessionsBetween'] as List?) ?? const [];
    return list
        .map((s) => WorkoutSession.fromMap(s as Map<String, dynamic>))
        .toList();
  }

  Future<WorkoutSession?> fetchById(String id) async {
    final res = await _client.query(QueryOptions(
      document: gql(_kQueryById),
      variables: {'id': id},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    _throwIfError(res);
    final m = res.data?['session'];
    if (m == null) return null;
    return WorkoutSession.fromMap(m as Map<String, dynamic>);
  }

  Future<SessionStats> fetchStats(String clientDate) async {
    final res = await _client.query(QueryOptions(
      document: gql(_kQueryStats),
      variables: {'date': clientDate},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    _throwIfError(res);
    final m = res.data?['mySessionStats'] as Map<String, dynamic>?;
    if (m == null) return SessionStats.empty;
    return SessionStats.fromMap(m);
  }

  Future<WorkoutSession> start({
    required String workoutId,
    required String clientDate,
  }) async {
    final res = await _client.mutate(MutationOptions(
      document: gql(_kMutationStart),
      variables: {
        'input': {'workoutId': workoutId, 'clientDate': clientDate},
      },
    ));
    _throwIfError(res);
    return WorkoutSession.fromMap(
        res.data!['startSession'] as Map<String, dynamic>);
  }

  Future<ExerciseLog> logSet({
    required String sessionId,
    required int exerciseIndex,
    required String exerciseName,
    String? muscleGroup,
    required int setNumber,
    required int reps,
    required double weightKg,
  }) async {
    final res = await _client.mutate(MutationOptions(
      document: gql(_kMutationLog),
      variables: {
        'input': {
          'sessionId': sessionId,
          'exerciseIndex': exerciseIndex,
          'exerciseName': exerciseName,
          'muscleGroup': muscleGroup,
          'setNumber': setNumber,
          'reps': reps,
          'weightKg': weightKg,
        },
      },
    ));
    _throwIfError(res);
    return ExerciseLog.fromMap(res.data!['logSet'] as Map<String, dynamic>);
  }

  Future<WorkoutSession> complete(String sessionId) async {
    final res = await _client.mutate(MutationOptions(
      document: gql(_kMutationComplete),
      variables: {'id': sessionId},
    ));
    _throwIfError(res);
    return WorkoutSession.fromMap(
        res.data!['completeSession'] as Map<String, dynamic>);
  }

  Future<WorkoutSession> abandon(String sessionId) async {
    final res = await _client.mutate(MutationOptions(
      document: gql(_kMutationAbandon),
      variables: {'id': sessionId},
    ));
    _throwIfError(res);
    return WorkoutSession.fromMap(
        res.data!['abandonSession'] as Map<String, dynamic>);
  }

  void _throwIfError(QueryResult res) {
    if (!res.hasException) return;
    final first = res.exception?.graphqlErrors.firstOrNull;
    throw SessionRepositoryException(
      first?.message ?? res.exception.toString(),
      code: first?.extensions?['code'] as String?,
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
