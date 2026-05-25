/// Configuración pública del proyecto. Todos estos valores son seguros para
/// embeber en el cliente — la `anonKey` está protegida por RLS, y los OAuth
/// client IDs son identificadores públicos.
///
/// ## Override en dev
///
/// Importante: `supabaseUrl` SIEMPRE apunta al proyecto remoto, porque ahí
/// vive el OAuth (Google sign-in), GoTrue, Storage, etc. Solo el endpoint
/// GraphQL (las queries de negocio) se puede redirigir al backend local
/// para usar LM Studio:
///
///   flutter run -d <device> \
///     --dart-define=GRAPHQL_URL=http://127.0.0.1:8000/graphql
///
/// Para device físico en la misma red, reemplazá 127.0.0.1 por el IP del Mac.
class Env {
  // ─── Supabase ──────────────────────────────────────────────
  /// URL del proyecto Supabase (auth + storage + DB). NO se override en dev:
  /// el OAuth y la sesión están atados a este proyecto.
  static const String supabaseUrl = 'https://vxqniyzyadnkpktzzfdt.supabase.co';

  static const String supabaseAnonKey =
      'sb_publishable_r8MPwvEwfwtbF8e7LJh1Sw_YD3nTRPM';

  /// Endpoint GraphQL. Por default usa el Edge Function deployado.
  /// Override con --dart-define=GRAPHQL_URL=... para apuntar al backend
  /// Deno local que conecta a LM Studio.
  static const String graphqlUrl = String.fromEnvironment(
    'GRAPHQL_URL',
    defaultValue:
        'https://vxqniyzyadnkpktzzfdt.supabase.co/functions/v1/graphql',
  );

  /// True si el GraphQL apunta a localhost — útil para mostrar badge "DEV"
  /// y para debug logs.
  static bool get isLocalGraphql =>
      graphqlUrl.contains('127.0.0.1') ||
      graphqlUrl.contains('localhost') ||
      graphqlUrl.startsWith('http://192.168.') ||
      graphqlUrl.startsWith('http://10.');

  // ─── Google OAuth ──────────────────────────────────────────
  // iOS Client ID → de tu OAuth client "iOS" en Google Cloud Console.
  static const String iosClientId =
      '186982703803-o2tbs80vf73mrti6bpajv3m0eihg1dbu.apps.googleusercontent.com';

  // Web Client ID → de tu OAuth client "Web" en Google Cloud Console.
  // Este lo usa Supabase para validar el ID token. También es el `serverClientId`
  // que pasa el plugin google_sign_in para pedir un ID token compatible.
  static const String googleServerClientId =
      '186982703803-nabkdma28rhcbo87nb6o96ha4302totj.apps.googleusercontent.com';

  /// Helper para detectar si la config está completa.
  static bool get googleConfigured =>
      !iosClientId.startsWith('TODO_') &&
      !googleServerClientId.startsWith('TODO_');
}
