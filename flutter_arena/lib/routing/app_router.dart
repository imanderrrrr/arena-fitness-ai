import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/page_enter.dart';
// Onboarding
import '../screens/main/main_shell.dart';
import '../screens/onboarding/plan_error_screen.dart';
import '../screens/onboarding/plan_loading_screen.dart';
import '../screens/onboarding/plan_ready_screen.dart';
import '../screens/onboarding/step1_about_you.dart';
import '../screens/onboarding/step2_health.dart';
import '../screens/onboarding/step3_more.dart';
import '../screens/onboarding/step4_coach.dart';
import '../screens/onboarding_intro_screen.dart';
import '../screens/welcome_screen.dart';
// Workout
import '../screens/workout/ajustar_rutina_screen.dart';
import '../screens/workout/biblioteca_ejercicios_screen.dart';
import '../screens/workout/calendario_screen.dart';
import '../screens/workout/cambiar_ejercicio_screen.dart';
import '../screens/workout/detalle_rutina_futura_screen.dart';
import '../screens/workout/exercise_active_screen.dart';
import '../screens/workout/exercise_rest_screen.dart';
import '../screens/workout/historial_rutinas_screen.dart';
import '../screens/workout/progreso_screen.dart';
import '../screens/workout/session_complete_screen.dart';
import '../screens/workout/ver_cambiar_ejercicios_screen.dart';
import '../screens/workout/ver_tecnica_screen.dart';
import '../screens/workout/ver_todos_entrenamientos_screen.dart';
// Nutrition
import '../screens/nutrition/agregar_manualmente_screen.dart';
import '../screens/nutrition/buscar_alimento_screen.dart';
import '../screens/nutrition/editar_datos_comida_screen.dart';
import '../screens/nutrition/meal_detail_screen.dart';
import '../screens/nutrition/meal_flow_args.dart';
import '../screens/nutrition/recetas_guardadas_screen.dart';
import '../screens/nutrition/registrar_comida_screen.dart';
import '../screens/nutrition/revision_comida_screen.dart';
import '../screens/nutrition/sugerencias_coach_screen.dart';
// Coach IA
import '../screens/coach/coach_chat_screen.dart';
// Liga
import '../screens/liga/invitar_modal_screen.dart';
import '../screens/liga/liga_empty_screen.dart';
import '../screens/liga/liga_join_success_screen.dart';
import '../screens/liga/modal_confirmacion_screen.dart';
// Edit
import '../screens/edit/editar_alimentacion_screen.dart';
import '../screens/edit/editar_cuidado_personal_screen.dart';
import '../screens/edit/editar_datos_screen.dart';
import '../screens/edit/editar_entrenamiento_coach_screen.dart';
import '../screens/edit/editar_sobre_vos_screen.dart';

class AppRoutes {
  static const welcome = '/welcome';
  static const onboarding = '/onboarding';
  static const onboardingStep1 = '/onboarding/step1';
  static const onboardingStep2 = '/onboarding/step2';
  static const onboardingStep3 = '/onboarding/step3';
  static const onboardingStep4 = '/onboarding/step4';
  static const onboardingLoading = '/onboarding/loading';
  static const onboardingReady = '/onboarding/ready';
  static const onboardingError = '/onboarding/error';
  static const home = '/home';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.welcome,
    refreshListenable: _RouterRefreshNotifier(ref),
    redirect: (context, state) {
      final session = ref.read(currentSessionProvider);
      final isAuthed = session != null;
      final location = state.matchedLocation;

      if (!isAuthed) {
        return location == AppRoutes.welcome ? null : AppRoutes.welcome;
      }

      final profile = ref.read(currentProfileProvider).valueOrNull;
      if (profile == null) return null;

      if (!profile.onboardingCompleted) {
        final inOnboarding = location.startsWith(AppRoutes.onboarding);
        return inOnboarding ? null : AppRoutes.onboarding;
      }

      // /onboarding/loading|ready|error son válidos POST-onboarding también:
      // se usan para regenerar el plan a demanda desde el dashboard.
      const postOnboardingAllowed = {
        AppRoutes.onboardingLoading,
        AppRoutes.onboardingReady,
        AppRoutes.onboardingError,
      };
      if (location == AppRoutes.welcome ||
          (location.startsWith(AppRoutes.onboarding) &&
              !postOnboardingAllowed.contains(location))) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.welcome, builder: (_, __) => const PageEnter(child: WelcomeScreen())),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const PageEnter(child: OnboardingIntroScreen()),
        routes: [
          GoRoute(path: 'step1', builder: (_, __) => const PageEnter(child: OnboardingStep1Screen())),
          GoRoute(path: 'step2', builder: (_, __) => const PageEnter(child: OnboardingStep2Screen())),
          GoRoute(path: 'step3', builder: (_, __) => const PageEnter(child: OnboardingStep3Screen())),
          GoRoute(path: 'step4', builder: (_, __) => const PageEnter(child: OnboardingStep4Screen())),
          GoRoute(path: 'loading', builder: (_, __) => const PageEnter(child: PlanLoadingScreen())),
          GoRoute(path: 'ready', builder: (_, __) => const PageEnter(child: PlanReadyScreen())),
          GoRoute(path: 'error', builder: (_, __) => const PageEnter(child: PlanErrorScreen())),
        ],
      ),
      GoRoute(path: AppRoutes.home, builder: (_, __) => const MainShell()),

      // ─── Workout ────────────────────────────────────
      GoRoute(
        path: '/workout/active',
        builder: (_, state) => PageEnter(
          child: ExerciseActiveScreen(
            sessionId: state.uri.queryParameters['sessionId'],
            workoutId: state.uri.queryParameters['workoutId'],
            exerciseIndex:
                int.tryParse(state.uri.queryParameters['exerciseIndex'] ?? '') ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: '/workout/rest',
        builder: (_, state) => PageEnter(
          child: ExerciseRestScreen(
            workoutId: state.uri.queryParameters['workoutId'],
            exerciseIndex: int.tryParse(
                    state.uri.queryParameters['exerciseIndex'] ?? '') ??
                0,
            nextSet:
                int.tryParse(state.uri.queryParameters['nextSet'] ?? '') ?? 1,
            restSeconds:
                int.tryParse(state.uri.queryParameters['restSeconds'] ?? '') ??
                    90,
          ),
        ),
      ),
      GoRoute(
        path: '/workout/complete',
        builder: (_, state) => PageEnter(
          child: SessionCompleteScreen(
            sessionId: state.uri.queryParameters['sessionId'],
          ),
        ),
      ),
      GoRoute(
        path: '/workout/cambiar',
        builder: (_, state) => PageEnter(
          child: CambiarEjercicioScreen(
            workoutId: state.uri.queryParameters['workoutId'],
            exerciseIndex: int.tryParse(
                    state.uri.queryParameters['exerciseIndex'] ?? '') ??
                0,
          ),
        ),
      ),
      GoRoute(
        path: '/workout/ver-cambiar',
        builder: (_, state) => PageEnter(
          child: VerCambiarEjerciciosScreen(
            workoutId: state.uri.queryParameters['workoutId'],
          ),
        ),
      ),
      GoRoute(
        path: '/workout/tecnica',
        builder: (_, state) => PageEnter(
          child: VerTecnicaScreen(
            workoutId: state.uri.queryParameters['workoutId'],
            exerciseIndex: int.tryParse(
                    state.uri.queryParameters['exerciseIndex'] ?? '') ??
                0,
          ),
        ),
      ),
      GoRoute(path: '/workout/ver-todos', builder: (_, __) => const PageEnter(child: VerTodosEntrenamientosScreen())),
      GoRoute(
        path: '/workout/detalle-futura',
        builder: (_, state) => PageEnter(
          child: DetalleRutinaFuturaScreen(
            workoutId: state.uri.queryParameters['workoutId'],
          ),
        ),
      ),
      GoRoute(path: '/workout/biblioteca', builder: (_, __) => const PageEnter(child: BibliotecaEjerciciosScreen())),
      GoRoute(path: '/workout/historial', builder: (_, __) => const PageEnter(child: HistorialRutinasScreen())),
      GoRoute(path: '/workout/ajustar', builder: (_, __) => const PageEnter(child: AjustarRutinaScreen())),
      GoRoute(path: '/workout/progreso', builder: (_, __) => const PageEnter(child: ProgresoScreen())),
      GoRoute(path: '/workout/calendario', builder: (_, __) => const PageEnter(child: CalendarioScreen())),

      // ─── Nutrition ──────────────────────────────────
      GoRoute(path: '/nutrition/registrar', builder: (_, __) => const PageEnter(child: RegistrarComidaScreen())),
      GoRoute(
        path: '/nutrition/revision',
        builder: (_, state) => PageEnter(
          child: RevisionComidaScreen(
            args: state.extra as RevisionComidaArgs?,
          ),
        ),
      ),
      GoRoute(
        path: '/nutrition/editar-datos',
        builder: (_, state) => PageEnter(
          child: EditarDatosComidaScreen(
            args: state.extra as EditarComidaArgs?,
          ),
        ),
      ),
      GoRoute(path: '/nutrition/buscar', builder: (_, __) => const PageEnter(child: BuscarAlimentoScreen())),
      GoRoute(path: '/nutrition/agregar', builder: (_, __) => const PageEnter(child: AgregarManualmenteScreen())),
      GoRoute(
        path: '/nutrition/detalle',
        builder: (_, state) => PageEnter(
          child: MealDetailScreen(
            recipeId: state.uri.queryParameters['recipeId'],
            mealName: state.uri.queryParameters['mealName'],
          ),
        ),
      ),
      GoRoute(path: '/nutrition/sugerencias', builder: (_, __) => const PageEnter(child: SugerenciasCoachScreen())),
      GoRoute(path: '/nutrition/recetas', builder: (_, __) => const PageEnter(child: RecetasGuardadasScreen())),

      // ─── Coach IA Chat ──────────────────────────────
      GoRoute(path: '/coach/chat', builder: (_, __) => const PageEnter(child: CoachChatScreen())),

      // ─── Liga ───────────────────────────────────────
      GoRoute(path: '/liga/empty', builder: (_, __) => const PageEnter(child: LigaEmptyScreen())),
      GoRoute(
        path: '/liga/invitar',
        builder: (_, __) => const InvitarModalScreen(),
        pageBuilder: (context, state) => CustomTransitionPage(
          opaque: false,
          barrierColor: Colors.transparent,
          child: const InvitarModalScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      ),
      GoRoute(path: '/liga/join-success', builder: (_, __) => const PageEnter(child: LigaJoinSuccessScreen())),
      GoRoute(
        path: '/liga/confirmar',
        pageBuilder: (context, state) => CustomTransitionPage(
          opaque: false,
          barrierColor: Colors.transparent,
          child: const ModalConfirmacionScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      ),

      // ─── Perfil / Edit ──────────────────────────────
      GoRoute(path: '/perfil/datos', builder: (_, __) => const PageEnter(child: EditarDatosScreen())),
      GoRoute(path: '/perfil/sobre-vos', builder: (_, __) => const PageEnter(child: EditarSobreVosScreen())),
      GoRoute(path: '/perfil/cuidado', builder: (_, __) => const PageEnter(child: EditarCuidadoPersonalScreen())),
      GoRoute(path: '/perfil/alimentacion', builder: (_, __) => const PageEnter(child: EditarAlimentacionScreen())),
      GoRoute(path: '/perfil/coach', builder: (_, __) => const PageEnter(child: EditarEntrenamientoCoachScreen())),
    ],
  );
});

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue>(authStateChangesProvider, (_, __) => notifyListeners());
    ref.listen<AsyncValue>(currentProfileProvider, (_, __) => notifyListeners());
  }
}
