import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';

/// Errores tipados para que el UI pueda reaccionar a casos puntuales.
sealed class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => 'AuthFailure: $message';
}

class AuthCancelled extends AuthFailure {
  const AuthCancelled() : super('El usuario canceló el inicio de sesión.');
}

class AuthMisconfigured extends AuthFailure {
  const AuthMisconfigured(super.message);
}

class AuthNetworkFailure extends AuthFailure {
  const AuthNetworkFailure(super.message);
}

class AuthUnknownFailure extends AuthFailure {
  const AuthUnknownFailure(super.message);
}

/// Wrapper sobre Supabase Auth + google_sign_in.
class AuthRepository {
  AuthRepository({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  /// Stream de cambios de sesión. Emite cuando el usuario inicia sesión,
  /// cierra sesión, o el token se refresca.
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Session? get currentSession => _supabase.auth.currentSession;
  User? get currentUser => _supabase.auth.currentUser;

  /// Inicia sesión con Google usando el flujo nativo (iOS/Android).
  ///
  /// Flujo:
  /// 1. `google_sign_in` abre la UI nativa de Google.
  /// 2. Google devuelve un `idToken` firmado por sus servidores.
  /// 3. Pasamos el `idToken` a Supabase que lo valida y crea/retorna el user.
  Future<AuthResponse> signInWithGoogle() async {
    if (!Env.googleConfigured) {
      throw const AuthMisconfigured(
        'Google OAuth no está configurado todavía. '
        'Revisá lib/config/env.dart',
      );
    }

    final googleSignIn = GoogleSignIn(
      // En iOS necesita el client ID de la app iOS.
      clientId: Platform.isIOS ? Env.iosClientId : null,
      // Server client ID = Web Client ID. Necesario para obtener un ID token
      // que Supabase pueda validar.
      serverClientId: Env.googleServerClientId,
      scopes: const ['email', 'profile'],
    );

    final GoogleSignInAccount? googleUser;
    try {
      googleUser = await googleSignIn.signIn();
    } catch (e) {
      throw AuthUnknownFailure('Error al abrir Google Sign-In: $e');
    }

    if (googleUser == null) {
      throw const AuthCancelled();
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null) {
      throw const AuthUnknownFailure(
        'Google no devolvió un ID token. Verificá el serverClientId.',
      );
    }

    try {
      final response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      if (kDebugMode) {
        debugPrint('Signed in as ${response.user?.email}');
      }
      return response;
    } on AuthException catch (e) {
      throw AuthUnknownFailure(e.message);
    } catch (e) {
      throw AuthUnknownFailure('Error al validar el token con Supabase: $e');
    }
  }

  /// Cierra sesión en Supabase y revoca la sesión de Google local.
  Future<void> signOut() async {
    await _supabase.auth.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {
      // No bloqueante: si Google falla, la sesión de Supabase ya cerró.
    }
  }
}
