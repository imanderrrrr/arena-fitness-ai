// Operaciones GraphQL como strings. Más adelante podemos generar tipado
// con `graphql_codegen`, pero para un MVP esto alcanza.

const String kProfileFields = r'''
  id
  email
  fullName
  avatarUrl
  nickname
  sex
  age
  weightKg
  heightCm
  activity
  injuries
  injuriesNote
  healthFlags
  healthNote
  notes
  allergies
  allergiesNote
  goal
  place
  daysPerWeek
  coachTone
  onboardingCompleted
  createdAt
  updatedAt
''';

final String kQueryMe = '''
  query Me {
    me {
      id
      email
      profile {
        $kProfileFields
      }
    }
  }
''';

final String kMutationUpdateOnboarding = '''
  mutation UpdateOnboarding(\$input: OnboardingInput!) {
    updateOnboarding(input: \$input) {
      $kProfileFields
    }
  }
''';

final String kMutationCompleteOnboarding = '''
  mutation CompleteOnboarding {
    completeOnboarding {
      $kProfileFields
    }
  }
''';
