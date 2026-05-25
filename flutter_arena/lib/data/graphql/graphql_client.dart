import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';

/// Construye un `GraphQLClient` apuntado al Edge Function `graphql`.
///
/// El JWT del usuario se inyecta dinámicamente en cada request leyendo la
/// sesión actual de Supabase. Así no hace falta reconstruir el cliente cuando
/// el token se refresca.
GraphQLClient buildGraphQLClient() {
  final httpLink = HttpLink(
    Env.graphqlUrl,
    defaultHeaders: {
      // `apikey` identifica al proyecto Supabase ante el gateway. Esto NO es
      // el JWT del usuario — ese lo agrega AuthLink abajo.
      'apikey': Env.supabaseAnonKey,
    },
  );

  final authLink = AuthLink(
    getToken: () async {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return null;
      return 'Bearer ${session.accessToken}';
    },
  );

  return GraphQLClient(
    link: authLink.concat(httpLink),
    // Cache mínima — para el MVP. Después podemos activar normalización.
    cache: GraphQLCache(),
    defaultPolicies: DefaultPolicies(
      query: Policies(fetch: FetchPolicy.networkOnly),
      mutate: Policies(fetch: FetchPolicy.networkOnly),
    ),
  );
}
