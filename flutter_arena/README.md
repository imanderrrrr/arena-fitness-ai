# Arena — Onboarding Intro (Flutter)

Port 1:1 a Flutter de la pantalla `OnboardingIntro` del prototipo `arena.html`
("Vamos a conocerte un poco"). Reproduce los design tokens de `src/tokens.css`.

## Estructura

```
lib/
├── main.dart                                # Entry point
├── theme.dart                               # Tokens (colores, radii, tipografía)
├── screens/
│   └── onboarding_intro_screen.dart         # Pantalla "Vamos a conocerte un poco"
└── widgets/
    ├── page_header.dart                     # Título + subtítulo + back "Volver"
    ├── info_card.dart                       # Tarjeta informativa con icono
    └── primary_button.dart                  # Botón ".btn" (Empezar)
```

## Cómo correrlo

```bash
cd flutter_arena
flutter pub get
flutter run
```

Requiere Flutter SDK 3.10+ y Dart 3.0+.

## Design tokens (reflejan tokens.css)

| Token            | Valor       |
|------------------|-------------|
| `primary`        | `#E0561F`   |
| `primaryPress`   | `#C4481A`   |
| `primaryTint`    | `#F4E0D2`   |
| `bg`             | `#F1ECE3`   |
| `surface`        | `#FBF9F5`   |
| `ink` (texto)    | `#221C16`   |
| `textSec`        | `#6F675B`   |
| `border`         | `#E5DDCF`   |
| `rCard`          | `20px`      |
| `rBtn`           | `14px`      |
| Botón alto       | `52px`      |

## Fuente Manrope (opcional)

El diseño original usa Manrope. Flutter cae al sistema si no la encuentras.
Para usarla:

1. Descarga los TTF desde [Google Fonts → Manrope](https://fonts.google.com/specimen/Manrope)
2. Copia a `assets/fonts/` (Regular, Medium, SemiBold, Bold)
3. Agrega a `pubspec.yaml`:

```yaml
flutter:
  fonts:
    - family: Manrope
      fonts:
        - asset: assets/fonts/Manrope-Regular.ttf
        - asset: assets/fonts/Manrope-Medium.ttf
          weight: 500
        - asset: assets/fonts/Manrope-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Manrope-Bold.ttf
          weight: 700
```

## Diferencias deliberadas vs. el web

- **Iconos:** uso `Icons.fitness_center`, `Icons.favorite_outline`,
  `Icons.auto_awesome_outlined` (Material) en lugar de los SVG custom de
  `src/icons.jsx`. Si querés los iconos exactos hay que convertir los SVG a
  un `IconData` custom (vía font-icons o `SvgPicture` con `flutter_svg`).
- **Frame iOS de la web:** no lo replico — la app corre directo nativa.
