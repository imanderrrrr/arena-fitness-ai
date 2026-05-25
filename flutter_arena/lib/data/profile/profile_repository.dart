import 'package:graphql_flutter/graphql_flutter.dart';
import '../graphql/operations.dart';
import 'profile.dart';

/// Errores del backend GraphQL.
class ProfileRepositoryException implements Exception {
  final String message;
  final String? code;
  ProfileRepositoryException(this.message, {this.code});
  @override
  String toString() => 'ProfileRepositoryException($code): $message';
}

/// Acceso a `profile` vía nuestro Edge Function GraphQL.
///
/// El repository ya no toca Supabase directamente — toda la lógica
/// (validación, cálculo de calorías, etc.) vive en el backend.
class ProfileRepository {
  ProfileRepository(this._client);

  final GraphQLClient _client;

  /// Lee el profile del usuario actual. `null` si no hay sesión.
  Future<Profile?> fetchCurrent() async {
    final result = await _client.query(QueryOptions(
      document: gql(kQueryMe),
    ));

    if (result.hasException) {
      // Si el server respondió UNAUTHENTICATED, devolvemos null.
      final code = result.exception?.graphqlErrors.firstOrNull?.extensions?['code'];
      if (code == 'UNAUTHENTICATED') return null;
      throw ProfileRepositoryException(
        result.exception?.graphqlErrors.firstOrNull?.message ??
            result.exception.toString(),
        code: code as String?,
      );
    }

    final me = result.data?['me'];
    if (me == null) return null;
    return Profile.fromMap(_camelToSnake(me['profile'] as Map<String, dynamic>));
  }

  /// Patchea respuestas del onboarding. Cualquier campo nulo se ignora.
  Future<Profile> updateOnboarding(Map<String, dynamic> input) async {
    final result = await _client.mutate(MutationOptions(
      document: gql(kMutationUpdateOnboarding),
      variables: {'input': input},
    ));

    if (result.hasException) {
      throw ProfileRepositoryException(
        result.exception?.graphqlErrors.firstOrNull?.message ??
            result.exception.toString(),
        code: result.exception?.graphqlErrors.firstOrNull?.extensions?['code']
            as String?,
      );
    }

    final data = result.data?['updateOnboarding'] as Map<String, dynamic>;
    return Profile.fromMap(_camelToSnake(data));
  }

  /// Marca el onboarding como completo.
  Future<Profile> completeOnboarding() async {
    final result = await _client.mutate(MutationOptions(
      document: gql(kMutationCompleteOnboarding),
    ));

    if (result.hasException) {
      throw ProfileRepositoryException(
        result.exception?.graphqlErrors.firstOrNull?.message ??
            result.exception.toString(),
      );
    }

    final data = result.data?['completeOnboarding'] as Map<String, dynamic>;
    return Profile.fromMap(_camelToSnake(data));
  }

  /// Mapper: la API devuelve camelCase, nuestro `Profile.fromMap` espera
  /// snake_case (compatible con la tabla de Supabase). Convertimos.
  Map<String, dynamic> _camelToSnake(Map<String, dynamic> camel) {
    return {
      'id': camel['id'],
      'email': camel['email'],
      'full_name': camel['fullName'],
      'avatar_url': camel['avatarUrl'],
      'nickname': camel['nickname'],
      'sex': camel['sex'] == null ? null : _sexFromGql(camel['sex'] as String),
      'age': camel['age'],
      'weight_kg': camel['weightKg'],
      'height_cm': camel['heightCm'],
      'activity': camel['activity'] == null
          ? null
          : _activityFromGql(camel['activity'] as String),
      'injuries': camel['injuries'],
      'injuries_note': camel['injuriesNote'],
      'health_flags': camel['healthFlags'],
      'health_note': camel['healthNote'],
      'notes': camel['notes'],
      'allergies': camel['allergies'],
      'allergies_note': camel['allergiesNote'],
      'goal': camel['goal'],
      'place': camel['place'] == null
          ? null
          : _placeFromGql(camel['place'] as String),
      'days_per_week': camel['daysPerWeek'],
      'coach_tone': camel['coachTone'],
      'onboarding_completed': camel['onboardingCompleted'],
      'created_at': camel['createdAt'],
      'updated_at': camel['updatedAt'],
    };
  }

  static String? _sexFromGql(String v) => const {
        'HOMBRE': 'Hombre',
        'MUJER': 'Mujer',
      }[v];

  static String? _activityFromGql(String v) => const {
        'SEDENTARIO': 'sedentario',
        'DE_PIE': 'de_pie',
        'FISICO': 'fisico',
      }[v];

  static String? _placeFromGql(String v) => const {
        'CASA': 'Casa',
        'GIMNASIO': 'Gimnasio',
        'AMBOS': 'Ambos',
      }[v];
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
