# SPEC 03 — Aspecto visual lúdico, modo oscuro e identidad de la app

> **Estado:** Implementado
> **Depende de:** SPEC 02
> **Fecha:** 2026-12-11
> **Objetivo:** Dar a la app Flutter de `app/` un estilo lúdico y frutal en las 3 pantallas y el diálogo de victoria, con fuentes propias, modo oscuro con interruptor, animaciones sutiles, icono de la app y pantalla de carga.

## Por qué existe esta spec

SPEC 02 dejó un juego completo pero con la UI Material por defecto: celdas planas con bordes finos, `ListTile` en el inicio y un `AlertDialog` estándar. También dejó fuera de forma explícita las animaciones, los temas, el modo oscuro y los iconos definitivos.

Esta spec cambia solo la presentación. La lógica (`lib/logic/`), los modelos (`lib/models/`), el formato del progreso y los niveles no cambian.

Todo el trabajo va en una sola spec por decisión del usuario, aunque el icono y el splash tocan los proyectos nativos.

## Alcance

**Entra:**

- Un tema propio claro y oscuro en `lib/theme/`, con fondo cálido, esquinas redondeadas y colores frutales.
- Las fuentes Baloo 2 (títulos) y Nunito (todo lo demás), incluidas como assets con su licencia OFL.
- Un modo oscuro que sigue al sistema por defecto, con un botón en el AppBar de todas las pantallas que rota sistema → claro → oscuro. La elección se guarda en `shared_preferences`.
- Dos paletas de 10 colores de región, una para claro y otra para oscuro, y un color por dificultad.
- El tablero con celdas separadas por un hueco y con las esquinas redondeadas. Las regiones se distinguen solo por el color.
- El nuevo aspecto del conflicto: borde rojo, tinte rojo, sacudida al entrar en conflicto, aguacate triste y una X roja pequeña en la esquina superior derecha.
- La animación al colocar un aguacate y las transiciones suaves de color.
- Una barra común en la lista y en el juego con el aguacate y «Fruitsdoku», el contexto debajo («Fácil», «Fácil · Nivel 2») y el botón de tema. En el inicio la barra solo lleva el botón de tema.
- Una pantalla de carga con el aguacate saltando en bucle sobre su sombra, y el mismo salto en el splash Web (CSS en `web/index.html`).
- Quitar el banner de debug.
- El inicio: una cabecera con el aguacate grande, «Fruitsdoku» debajo y el lema, y 3 tarjetas de color con `x/30` y una barra de progreso.
- La lista de niveles: fichas en el tono de su dificultad, un aguacate pequeño en los completados y una entrada escalonada.
- La victoria: los aguacates rebotan en cadena con confeti (paquete `confetti`: una ráfaga central y dos cañones en las esquinas superiores) y unos 1,2 s después entra el diálogo con escala.
- Se respeta «reducir movimiento» (`MediaQuery.disableAnimations`).
- El icono de la app y el splash en Android, iOS y Web, generados a partir de un SVG propio.
- El script `pnpm render-icons`, que convierte los SVG de marca a PNG.
- Actualizar `CLAUDE.md` con el script nuevo y la estructura nueva de `app/`.

**Fuera de alcance (para specs futuras):**

- Sonido y vibración.
- Una pantalla de ajustes. El único ajuste es el botón de tema del inicio.
- Bordes gruesos o patrones entre regiones, y otras mejoras de accesibilidad de color.
- Zoom del tablero.
- Golden tests.
- Deshacer, cronómetro y pistas (siguen fuera, como en SPEC 02).
- Publicar en tiendas: ficha, capturas y firma.
- Cambiar la lógica, los niveles, el formato del progreso o el generador.

## Modelo de datos

### Preferencia de tema

Se guarda en una clave nueva de `shared_preferences`, `fruitsdoku.theme.v1`, aparte del progreso:

```dart
// Valor guardado: "system" | "light" | "dark"
enum ThemePreference { system, light, dark } // se mapea a ThemeMode
```

- Si la clave no existe o tiene otro valor, se usa `system` y no se lanza ningún error.
- El botón rota `system` → `light` → `dark` → `system` y guarda la elección tras cada cambio.
- Los iconos del botón son `brightness_auto`, `light_mode` y `dark_mode`, con el tooltip «Tema: sistema», «Tema: claro» o «Tema: oscuro».
- La clave `fruitsdoku.progress.v1` no cambia.

### Tema y paletas

```dart
// lib/theme/app_theme.dart
ThemeData buildLightTheme();
ThemeData buildDarkTheme();

// lib/theme/palette.dart
const regionColorsLight = <Color>[/* 10 colores frutales, saturación media */];
const regionColorsDark  = <Color>[/* 10 colores equivalentes, de luminosidad media y más saturados */];
const difficultyColors  = {
  Difficulty.easy: /* verde */,
  Difficulty.medium: /* naranja */,
  Difficulty.hard: /* rojo fresa */,
};
Color conflictColor(Brightness b);
List<Color> regionColorsFor(Brightness b);
```

- `regionColors` sale de `board_view.dart` y pasa a `palette.dart`.
- Las fuentes de títulos (`display*`, `headline*`, `title*`) usan Baloo 2. El cuerpo y las etiquetas (`body*`, `label*`) usan Nunito.
- El fondo claro es crema (en torno a `#FFF8EC`) y el oscuro es marrón casi negro (en torno a `#1E1B16`).

### Tablero

- El hueco entre celdas es de 3 px si `size ≤ 8` y de 2 px si `size` es 9 o 10.
- El radio de cada celda es el 18 % de su lado.
- El tablero no tiene fondo propio: entre las celdas se ve el fondo de la pantalla. Su padding es igual al hueco.
- Se mantiene el lado máximo de 600 px.
- La X normal sigue siendo un icono neutro (gris en claro, gris claro en oscuro).

### Conflicto

- El borde de la celda es rojo y de 2,5 px, y el fondo lleva un tinte rojo.
- El aguacate se dibuja con `assets/avocado_sad.svg` (arte propio, el mismo aguacate con cara triste).
- Hay una X roja pequeña, de un 30 % del lado, en la esquina superior derecha, con la key `conflict-badge-$index`.
- El aguacate se sacude una vez (unos 300 ms) cuando la celda pasa de no estar en conflicto a estarlo.

### Animaciones

| Animación                       | Duración aprox.       | Con «reducir movimiento»   |
| ------------------------------- | --------------------- | -------------------------- |
| Aparición del aguacate (escala) | 250 ms                | Sin animación              |
| Transición de color de la celda | 150 ms                | Sin animación              |
| Sacudida por conflicto          | 300 ms                | Sin animación              |
| Entrada escalonada de la lista  | 200 ms + 20 ms/ficha  | Sin animación              |
| Rebote en cadena al ganar       | 80 ms de retardo/fila | Sin animación              |
| Confeti (centro y 2 esquinas)   | 2 s, una sola ráfaga  | Sin confeti                |
| Salto del aguacate del splash Web | 550 ms, en bucle    | Aguacate quieto (`prefers-reduced-motion`) |
| Retardo del diálogo de victoria | 1200 ms               | El diálogo sale en el acto |
| Entrada del diálogo (escala)    | 250 ms                | Sin animación              |
| Salto del aguacate de carga     | 550 ms, en bucle      | Aguacate quieto            |

### Keys que se conservan

Los widget tests de SPEC 02 dependen de estas keys, que no cambian: `cell-$i`, `cross-$i`, `avocado-$i`, `conflict-$i`, `restart`, `difficulty-<name>`, `count-<name>`, `level-<id>` y `status-<name>`. Se añaden `theme-toggle`, `conflict-badge-$i`, `brand-title`, `brand-subtitle` y `loading-avocado`.

### Estructura de archivos

```text
app/
  pubspec.yaml                       # + confetti; dev: flutter_launcher_icons, flutter_native_splash; fuentes y assets
  flutter_launcher_icons.yaml        # configuración del icono (Android adaptativo, iOS, Web)
  flutter_native_splash.yaml         # configuración del splash claro y oscuro
  assets/avocado_sad.svg             # arte propio
  assets/fonts/Baloo2-SemiBold.ttf
  assets/fonts/Baloo2-ExtraBold.ttf
  assets/fonts/Nunito-Regular.ttf
  assets/fonts/Nunito-Bold.ttf
  assets/fonts/OFL-Baloo2.txt
  assets/fonts/OFL-Nunito.txt
  assets/branding/icon.svg           # aguacate sobre un fondo verde redondeado
  assets/branding/icon_foreground.svg # solo el aguacate, para el icono adaptativo de Android
  assets/branding/splash.svg         # aguacate sin fondo, para el splash
  assets/branding/*.png              # generados por pnpm render-icons y versionados
  lib/theme/app_theme.dart
  lib/theme/palette.dart
  lib/services/theme_store.dart      # lee y escribe fruitsdoku.theme.v1
  lib/state/theme_controller.dart    # ChangeNotifier con la ThemePreference
  lib/widgets/victory_overlay.dart   # rebote en cadena y confeti
  lib/widgets/brand_app_bar.dart     # barra común: aguacate, nombre, contexto y botón de tema
  lib/widgets/theme_toggle.dart      # botón de tema
  lib/widgets/loading_view.dart      # pantalla de carga con el aguacate saltando
src/branding/render-icons.ts         # SVG → PNG con @resvg/resvg-js
```

- Los archivos nativos que generan `flutter_launcher_icons` y `flutter_native_splash` (en `android/`, `ios/` y `web/`) se versionan.
- Los comentarios nuevos van en español.

## Plan de implementación

1. **Fuentes y tema.** Añadir los TTF y las licencias OFL a `assets/fonts/`, declararlos en `pubspec.yaml` y registrar las licencias con `LicenseRegistry`. Crear `app_theme.dart` y `palette.dart` y mover `regionColors` a `palette.dart`. Usar `buildLightTheme()` y `buildDarkTheme()` en `main.dart` con `ThemeMode.system`. Test: el `titleLarge` usa Baloo 2 y el `bodyMedium` usa Nunito en los dos temas. Comprobación: `flutter test` pasa sin cambiar los tests de SPEC 02.
2. **Interruptor de tema.** Crear `theme_store.dart` y `theme_controller.dart`, registrar el controlador en `main.dart` y añadir el botón `theme-toggle` al AppBar del inicio. Tests: el ciclo de 3 estados; la elección se guarda y se restaura; un valor inválido da `system`.
3. **Tablero con huecos.** Reescribir el dibujo de `board_view.dart`: hueco, celdas redondeadas, contenedor del tablero, paleta según el brillo y transición de color de 150 ms. Comprobación: los widget tests de SPEC 02 pasan.
4. **Colocación y conflicto.** Crear `avocado_sad.svg`. Añadir la aparición con escala del aguacate y, en conflicto, el aguacate triste, la X de esquina (`conflict-badge-$i`) y la sacudida al entrar en conflicto. Widget test: dos aguacates en la misma fila muestran los dos `conflict-badge`; al quitar uno desaparecen.
5. **Reducir movimiento.** Crear un helper que lea `MediaQuery.disableAnimations` y lo devuelva como duración cero o «sin animación». Aplicarlo a todo lo del tablero. Widget test: con `disableAnimations: true`, colocar un aguacate no deja animaciones pendientes tras un solo `pump()`.
6. **Inicio.** Crear la cabecera (aguacate y «Fruitsdoku» en Baloo 2) y las 3 tarjetas con el color de su dificultad, `x/30` y un `LinearProgressIndicator`. Comprobación: `navigation_test.dart` pasa.
7. **Lista de niveles.** Crear las fichas en el tono de su dificultad para los 4 estados, el aguacate pequeño en los completados (con la key `status-completed`) y la entrada escalonada, que respeta «reducir movimiento». Comprobación: `navigation_test.dart` pasa.
8. **Victoria.** Añadir `confetti`. Crear `victory_overlay.dart` con el rebote en cadena y una ráfaga de confeti de 2 s. En `game_screen.dart`, mostrar el diálogo a los 1200 ms con una entrada en escala, con el texto «¡Nivel completado!» y los botones «Siguiente» y «Volver». Ajustar `game_screen_test.dart` para avanzar 1200 ms antes de buscar el diálogo. Widget test: con `disableAnimations: true`, el diálogo sale sin esperar y no hay confeti.
9. **Arte de marca y script.** Crear `icon.svg`, `icon_foreground.svg` y `splash.svg` en `assets/branding/`. Crear `src/branding/render-icons.ts` y el script `"render-icons": "tsx src/branding/render-icons.ts"`, con `@resvg/resvg-js` como devDependency. El script genera `icon.png` (1024×1024), `icon_foreground.png` (1024×1024, con margen de zona segura) y `splash.png` (768×768). Ejecutarlo y versionar los PNG.
10. **Icono y splash nativos.** Añadir `flutter_launcher_icons` y `flutter_native_splash` como dev_dependencies, con su configuración: icono adaptativo en Android con fondo verde, icono en iOS, favicon e iconos PWA en Web, y splash con fondo crema en claro y oscuro en oscuro. Ejecutar `dart run flutter_launcher_icons` y `dart run flutter_native_splash:create`, y versionar los archivos generados.
11. **Plataformas y documentación.** Ejecutar `flutter analyze`, `flutter test`, `flutter build apk` y `flutter build web`. Revisar a mano en Android y Chrome, en claro y en oscuro. Añadir a `CLAUDE.md` `pnpm render-icons`, los comandos para regenerar el icono y el splash, la carpeta `lib/theme/` y la clave `fruitsdoku.theme.v1`.
12. **Ajustes tras la revisión.** Subir el contraste de `regionColorsDark` y quitar el banner de debug. Llevar el botón de tema a las 3 pantallas (`lib/widgets/theme_toggle.dart`). Quitar el fondo del tablero. Crear `brand_app_bar.dart` y usarlo en todas las pantallas; la cabecera del inicio pierde el título grande para no repetirlo. Crear `loading_view.dart` y usarlo mientras carga la app. Tests: la marca y el botón de tema en las 3 pantallas; el aguacate de carga salta, y está quieto con «reducir movimiento».
13. **Segunda revisión.** Más confeti: ráfaga central de 30 partículas y dos cañones desde las esquinas superiores. En el inicio, la barra pierde la marca y «Fruitsdoku» vuelve a la cabecera, debajo del aguacate. Animar con CSS el aguacate del splash Web, que es lo primero que se ve mientras arranca la app. Tests: el inicio lleva el nombre en la cabecera y no en la barra; al ganar hay 3 emisores de confeti.

## Criterios de aceptación

- [x] `flutter analyze` en `app/` no da errores ni avisos.
- [x] `flutter test` en `app/` pasa todos los tests.
- [x] `flutter build apk` termina con éxito.
- [x] `flutter build web` termina con éxito.
- [ ] `flutter build ios --no-codesign` termina con éxito en macOS (comprobación humana: no se puede hacer desde Windows).
- [x] Los tests de SPEC 02 pasan sin cambios, salvo la espera de 1200 ms del diálogo en `game_screen_test.dart`.
- [x] Hay un test que comprueba que los títulos usan Baloo 2 y el cuerpo usa Nunito.
- [x] Hay tests del ciclo del botón de tema, de su guardado en `fruitsdoku.theme.v1` y de que un valor inválido da `system`.
- [x] Tocar `theme-toggle` rota sistema → claro → oscuro → sistema, y el tema cambia en el acto.
- [ ] Cerrar la app (o recargar la pestaña en Web) conserva la elección de tema.
- [x] Con el tema en `system`, la app sigue el modo claro u oscuro del sistema.
- [x] Las celdas del tablero están separadas por un hueco y tienen las esquinas redondeadas, en claro y en oscuro.
- [x] Un aguacate en conflicto muestra el borde rojo, el tinte, el aguacate triste y la X roja en la esquina superior derecha. Al quitar el conflicto vuelven el aguacate normal y el borde normal.
- [x] Hay un widget test que comprueba que aparece `conflict-badge-$i` en conflicto y desaparece al resolverlo.
- [x] El inicio muestra la cabecera con el aguacate y 3 tarjetas de color con `x/30` y una barra de progreso que coincide con los completados.
- [x] Los niveles completados de la lista muestran un aguacate pequeño en lugar del ✓.
- [x] Al ganar, los aguacates rebotan, sale confeti y el diálogo «¡Nivel completado!» aparece unos 1,2 s después.
- [x] Con «reducir movimiento» activo, el diálogo de victoria aparece en el acto y no hay confeti (hay un widget test).
- [ ] El icono de la app es el aguacate de marca en Android (adaptativo), en Web (favicon y PWA) y en iOS (comprobación humana en macOS).
- [ ] El splash muestra el aguacate sobre crema en claro y sobre oscuro en oscuro, en Android.
- [x] `pnpm render-icons` regenera los 3 PNG de `app/assets/branding/` sin errores.
- [ ] La app se ve y se juega en un emulador de Android y en Chrome, en claro y en oscuro (comprobación humana).
- [ ] Los textos se leen bien sobre todos los colores de región y de dificultad, en claro y en oscuro (comprobación humana).
- [ ] Las regiones se distinguen bien entre sí y sobre el fondo en modo oscuro (comprobación humana).
- [x] El inicio muestra «Fruitsdoku» debajo del aguacate y su barra no lleva la marca; la lista y el juego llevan el aguacate y «Fruitsdoku» en la barra (hay un widget test).
- [x] Al ganar salen 3 emisores de confeti: uno central y dos en las esquinas superiores (hay un widget test).
- [ ] El aguacate del splash Web salta mientras arranca la app, y queda quieto con `prefers-reduced-motion`.
- [x] El botón de tema está en el inicio, la lista y el juego (hay un widget test).
- [x] La pantalla de carga muestra el aguacate saltando, y quieto con «reducir movimiento» (hay widget tests).
- [x] La app no muestra el banner de debug.
- [x] El tablero no tiene fondo propio: entre las celdas se ve el fondo de la pantalla.
- [x] `lib/logic/`, `lib/models/`, `src/common/`, `src/generator/` y `levels/levels.json` no cambian.
- [x] La clave `fruitsdoku.progress.v1` y su formato no cambian: el progreso de antes de esta spec se conserva.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` documenta `pnpm render-icons`, la regeneración del icono y el splash, y `lib/theme/`.

## Decisiones

- **Sí:** las 3 pantallas y el diálogo, con un tema común. Así el resultado es coherente.
- **Sí:** un estilo lúdico y frutal. Encaja con el aguacate y el nombre.
- **No:** minimalista ni papel/lápiz.
- **Sí:** Baloo 2 para títulos y Nunito para el resto, incluidas como assets. Funcionan sin red y la licencia OFL lo permite.
- **No:** el paquete `google_fonts`. Descarga las fuentes en runtime por defecto, y la app es 100 % local.
- **Sí:** las regiones se distinguen solo por el color, con un hueco entre celdas y esquinas redondeadas, por preferencia del usuario.
- **No:** bordes gruesos entre regiones ni patrones. El riesgo de daltonismo de SPEC 02 sigue abierto.
- **Sí:** el modo oscuro sigue al sistema, con un interruptor en el AppBar de todas las pantallas que rota sistema → claro → oscuro. Al principio iba solo en el inicio; tras la revisión se llevó a todas.
- **Sí:** una barra común con el aguacate y el nombre en la lista y el juego, con el contexto debajo. En el inicio el nombre va en la cabecera, debajo del aguacate grande, y la barra solo lleva el botón de tema, por preferencia del usuario.
- **Sí:** el tablero sin fondo propio, por preferencia del usuario tras la revisión.
- **No:** el contenedor con color de superficie detrás del tablero.
- **Sí:** una paleta oscura de luminosidad media y más saturada. La primera versión, más apagada, tenía poco contraste.
- **Sí:** la pantalla de carga de Flutter muestra el aguacate saltando.
- **Sí:** animar con CSS el aguacate del splash Web, en un bloque propio de `web/index.html` que `flutter_native_splash:create` conserva al regenerar. En la Web es lo primero y lo que más tiempo se ve.
- **No:** animar el splash nativo de Android e iOS. Es una imagen estática del sistema, dura muy poco y después entra la pantalla de carga animada.
- **Sí:** la clave aparte `fruitsdoku.theme.v1`. No mezcla preferencias con progreso, y el progreso no necesita migrar.
- **No:** guardar el tema dentro de `fruitsdoku.progress.v1`.
- **No:** una pantalla de ajustes. Un único ajuste no la justifica.
- **Sí:** una paleta de región propia para el modo oscuro. Los pasteles claros deslumbran sobre fondo oscuro.
- **Sí:** el conflicto se marca con borde rojo, tinte, sacudida, aguacate triste y una X roja en la esquina. La X va en la esquina para no tapar el aguacate.
- **Sí:** el rebote en cadena y el confeti al ganar, y después el diálogo.
- **Sí:** el paquete `confetti`. Hacer un sistema de partículas propio no compensa.
- **Sí:** respetar «reducir movimiento». Es accesible y además simplifica los tests.
- **Sí:** el icono y el splash en esta misma spec, por decisión del usuario, aunque tocan los proyectos nativos.
- **Sí:** los SVG de marca y `pnpm render-icons` con `@resvg/resvg-js`. El arte queda versionado como fuente editable y los PNG son reproducibles.
- **No:** PNG hechos a mano sin script, ni que el usuario aporte el PNG.
- **Sí:** `flutter_launcher_icons` y `flutter_native_splash` como dev_dependencies. Generan los recursos nativos de las 3 plataformas desde un solo PNG.
- **Sí:** verificar con los tests de SPEC 02 más tests nuevos del tema, del conflicto y de reducir movimiento, y revisar a mano lo visual.
- **No:** golden tests. Las fuentes se renderizan distinto en Windows, Linux y macOS, y los tests serían frágiles.
- **Sí:** conservar todas las keys de SPEC 02, para que los tests existentes sigan valiendo.

## Riesgos

| Riesgo                                                                                       | Mitigación                                                                                                                                                  |
| -------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| El confeti o las animaciones dejan `pumpAndSettle` colgado en los widget tests.              | El confeti dura 2 s, en una sola ráfaga. Los tests que no prueban animaciones usan `disableAnimations: true` o avanzan un tiempo fijo con `pump(duration)`. |
| Con huecos, las celdas de 10×10 quedan aún más pequeñas en móviles estrechos.                | El hueco baja a 2 px desde 9×9. Si resulta incómodo, el zoom va en otra spec.                                                                               |
| Algunos colores de región se confunden en oscuro o con daltonismo.                           | Revisión humana del contraste en los criterios. Los bordes o patrones van en otra spec.                                                                     |
| `flutter_native_splash` y `flutter_launcher_icons` sobrescriben archivos nativos de SPEC 02. | Se revisa el diff de `android/`, `ios/` y `web/` antes de versionar. El nombre visible `Fruitsdoku` debe seguir igual.                                      |
| `@resvg/resvg-js` es un binario nativo y puede fallar al instalarse en algún sistema.        | Los PNG se versionan. El script solo hace falta para cambiar el arte, no para compilar la app.                                                              |
| El retardo de 1200 ms del diálogo da sensación de lentitud.                                  | La duración está en una constante. Con «reducir movimiento» el diálogo sale en el acto.                                                                     |
| Las fuentes aumentan el tamaño de la app.                                                    | Solo se incluyen 4 pesos estáticos (unos 100–150 KB cada uno).                                                                                              |

## Qué **no** entra en esta spec

- Sonido, vibración y una pantalla de ajustes.
- Bordes gruesos, patrones u otras mejoras de accesibilidad de color.
- Zoom del tablero y golden tests.
- Deshacer, cronómetro y pistas.
- Publicar en tiendas.
- Cambios en la lógica, los niveles, el formato del progreso o el generador.

Cada una de estas cosas, si llega, va en su propia spec.
