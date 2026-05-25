import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../data/graphql/graphql_client.dart';
import '../data/profile/profile.dart';
import '../data/profile/profile_repository.dart';
import 'auth_providers.dart';

/// Cliente GraphQL — singleton. Lee el JWT dinámicamente de Supabase.
final graphqlClientProvider = Provider<GraphQLClient>((ref) {
  return buildGraphQLClient();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(graphqlClientProvider));
});

/// Profile del usuario actual.
///
/// Se invalida automáticamente cuando cambia la sesión. Para refrescar
/// después de un mutation, llamá `ref.invalidate(currentProfileProvider)`.
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  // Re-evalúa cuando cambia la sesión.
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).fetchCurrent();
});
