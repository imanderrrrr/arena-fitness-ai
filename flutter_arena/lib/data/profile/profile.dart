/// Modelo de profile — espejo de la tabla `public.profiles` en Supabase.
class Profile {
  final String id;
  final String? email;
  final String? fullName;
  final String? avatarUrl;

  final String? nickname;
  final String? sex;
  final int? age;
  final double? weightKg;
  final int? heightCm;
  final String? activity;

  final List<String> injuries;
  final String? injuriesNote;
  final List<String> healthFlags;
  final String? healthNote;

  final String? notes;
  final List<String> allergies;
  final String? allergiesNote;

  final String? goal;
  final String? place;
  final int? daysPerWeek;
  final String? coachTone;

  final bool onboardingCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Profile({
    required this.id,
    this.email,
    this.fullName,
    this.avatarUrl,
    this.nickname,
    this.sex,
    this.age,
    this.weightKg,
    this.heightCm,
    this.activity,
    this.injuries = const [],
    this.injuriesNote,
    this.healthFlags = const [],
    this.healthNote,
    this.notes,
    this.allergies = const [],
    this.allergiesNote,
    this.goal,
    this.place,
    this.daysPerWeek,
    this.coachTone,
    required this.onboardingCompleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      email: map['email'] as String?,
      fullName: map['full_name'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      nickname: map['nickname'] as String?,
      sex: map['sex'] as String?,
      age: map['age'] as int?,
      weightKg: (map['weight_kg'] as num?)?.toDouble(),
      heightCm: map['height_cm'] as int?,
      activity: map['activity'] as String?,
      injuries: _stringList(map['injuries']),
      injuriesNote: map['injuries_note'] as String?,
      healthFlags: _stringList(map['health_flags']),
      healthNote: map['health_note'] as String?,
      notes: map['notes'] as String?,
      allergies: _stringList(map['allergies']),
      allergiesNote: map['allergies_note'] as String?,
      goal: map['goal'] as String?,
      place: map['place'] as String?,
      daysPerWeek: map['days_per_week'] as int?,
      coachTone: map['coach_tone'] as String?,
      onboardingCompleted: map['onboarding_completed'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  static List<String> _stringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  Profile copyWith({
    String? nickname,
    String? sex,
    int? age,
    double? weightKg,
    int? heightCm,
    String? activity,
    List<String>? injuries,
    List<String>? healthFlags,
    String? notes,
    List<String>? allergies,
    String? goal,
    String? place,
    int? daysPerWeek,
    String? coachTone,
    bool? onboardingCompleted,
  }) {
    return Profile(
      id: id,
      email: email,
      fullName: fullName,
      avatarUrl: avatarUrl,
      nickname: nickname ?? this.nickname,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      activity: activity ?? this.activity,
      injuries: injuries ?? this.injuries,
      injuriesNote: injuriesNote,
      healthFlags: healthFlags ?? this.healthFlags,
      healthNote: healthNote,
      notes: notes ?? this.notes,
      allergies: allergies ?? this.allergies,
      allergiesNote: allergiesNote,
      goal: goal ?? this.goal,
      place: place ?? this.place,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      coachTone: coachTone ?? this.coachTone,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
