import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Borrador del onboarding — vive en memoria entre pantallas.
///
/// Se sincroniza con el backend solo al final del Step 4 (un único
/// `updateOnboarding` mutation con todas las respuestas).
class OnboardingDraft {
  // Step 1 — Sobre vos
  final String? sex; // 'Hombre' | 'Mujer'
  final int age;
  final double weightKg;
  final int heightCm;
  final String? activity; // 'sedentario' | 'de_pie' | 'fisico'

  // Step 2 — Salud
  final List<String> injuries;
  final String? injuriesNote;
  final List<String> healthFlags;
  final String? healthNote;

  // Step 3 — Contame más
  final String? notes;
  final List<String> allergies;
  final String? allergiesNote;

  // Step 4 — Coach
  final String? nickname;
  final String? goal;
  final String? goalNote;
  final String? place; // 'Casa' | 'Gimnasio' | 'Ambos'
  final int? daysPerWeek;
  final String? coachTone;

  const OnboardingDraft({
    this.sex,
    this.age = 28,
    this.weightKg = 70,
    this.heightCm = 170,
    this.activity,
    this.injuries = const [],
    this.injuriesNote,
    this.healthFlags = const [],
    this.healthNote,
    this.notes,
    this.allergies = const [],
    this.allergiesNote,
    this.nickname,
    this.goal,
    this.goalNote,
    this.place,
    this.daysPerWeek,
    this.coachTone,
  });

  OnboardingDraft copyWith({
    Object? sex = _kSentinel,
    int? age,
    double? weightKg,
    int? heightCm,
    Object? activity = _kSentinel,
    List<String>? injuries,
    Object? injuriesNote = _kSentinel,
    List<String>? healthFlags,
    Object? healthNote = _kSentinel,
    Object? notes = _kSentinel,
    List<String>? allergies,
    Object? allergiesNote = _kSentinel,
    Object? nickname = _kSentinel,
    Object? goal = _kSentinel,
    Object? goalNote = _kSentinel,
    Object? place = _kSentinel,
    int? daysPerWeek,
    Object? coachTone = _kSentinel,
  }) {
    return OnboardingDraft(
      sex: identical(sex, _kSentinel) ? this.sex : sex as String?,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      activity: identical(activity, _kSentinel)
          ? this.activity
          : activity as String?,
      injuries: injuries ?? this.injuries,
      injuriesNote: identical(injuriesNote, _kSentinel)
          ? this.injuriesNote
          : injuriesNote as String?,
      healthFlags: healthFlags ?? this.healthFlags,
      healthNote: identical(healthNote, _kSentinel)
          ? this.healthNote
          : healthNote as String?,
      notes: identical(notes, _kSentinel) ? this.notes : notes as String?,
      allergies: allergies ?? this.allergies,
      allergiesNote: identical(allergiesNote, _kSentinel)
          ? this.allergiesNote
          : allergiesNote as String?,
      nickname:
          identical(nickname, _kSentinel) ? this.nickname : nickname as String?,
      goal: identical(goal, _kSentinel) ? this.goal : goal as String?,
      goalNote:
          identical(goalNote, _kSentinel) ? this.goalNote : goalNote as String?,
      place: identical(place, _kSentinel) ? this.place : place as String?,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      coachTone: identical(coachTone, _kSentinel)
          ? this.coachTone
          : coachTone as String?,
    );
  }

  /// Convierte el draft a las variables del `updateOnboarding` mutation
  /// (snake → camel + enum mapping para el server).
  Map<String, dynamic> toGraphQLInput() {
    return {
      if (nickname != null) 'nickname': nickname,
      if (sex != null) 'sex': _sexToGql(sex!),
      'age': age,
      'weightKg': weightKg,
      'heightCm': heightCm,
      if (activity != null) 'activity': _activityToGql(activity!),
      'injuries': injuries,
      if (injuries.contains('Otros') &&
          injuriesNote != null &&
          injuriesNote!.isNotEmpty)
        'injuriesNote': injuriesNote,
      'healthFlags': healthFlags,
      if (healthFlags.contains('Otros') &&
          healthNote != null &&
          healthNote!.isNotEmpty)
        'healthNote': healthNote,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
      'allergies': allergies,
      if (allergies.contains('Otros') &&
          allergiesNote != null &&
          allergiesNote!.isNotEmpty)
        'allergiesNote': allergiesNote,
      if (goal != null) 'goal': goal,
      // TODO: goalNote needs schema/DB support — currently kept local only.
      if (place != null) 'place': _placeToGql(place!),
      if (daysPerWeek != null) 'daysPerWeek': daysPerWeek,
      if (coachTone != null) 'coachTone': coachTone,
    };
  }

  static String _sexToGql(String v) => v == 'Hombre' ? 'HOMBRE' : 'MUJER';
  static String _activityToGql(String v) => const {
        'sedentario': 'SEDENTARIO',
        'de_pie': 'DE_PIE',
        'fisico': 'FISICO',
      }[v]!;
  static String _placeToGql(String v) => const {
        'Casa': 'CASA',
        'Gimnasio': 'GIMNASIO',
        'Ambos': 'AMBOS',
      }[v]!;
}

const _kSentinel = Object();

/// Notifier para mutar el draft.
class OnboardingDraftNotifier extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  void update(
    OnboardingDraft Function(OnboardingDraft current) updater,
  ) {
    state = updater(state);
  }

  void reset() => state = const OnboardingDraft();
}

final onboardingDraftProvider =
    NotifierProvider<OnboardingDraftNotifier, OnboardingDraft>(
  OnboardingDraftNotifier.new,
);
