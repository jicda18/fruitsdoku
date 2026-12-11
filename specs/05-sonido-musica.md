# SPEC 05 — Efectos de sonido, música de fondo y vibración

> **Estado:** Implementado
> **Depende de:** SPEC 02, SPEC 03
> **Fecha:** 2026-12-11
> **Objetivo:** Añadir a la app Flutter efectos de sonido en el juego y la navegación, una música de fondo en bucle y una vibración básica, con dos botones en el AppBar para activar o desactivar los efectos y la música.

## Por qué existe esta spec

SPEC 03 dejó fuera de forma explícita el sonido y la vibración. Esta spec los añade.

No se compone audio a mano. Los audios salen de bancos CC0 (Kenney, OpenGameArt). Si para algún evento no hay un audio que encaje, se sintetiza con un script. Tanto la conversión como la síntesis son reproducibles con `pnpm render-audio`, igual que los PNG de marca con `pnpm render-icons`.

## Alcance

**Entra:**

- Efectos de sonido en el juego: poner una X, poner un aguacate, vaciar una celda y entrar en conflicto.
- Una fanfarria al ganar, sincronizada con el rebote y el confeti de SPEC 03.
- Efectos en la navegación: un toque en botones, tarjetas de dificultad, fichas de nivel desbloqueadas y botones del AppBar, y un sonido de «no» al tocar un nivel bloqueado.
- Una pista de música en bucle que suena en todas las pantallas sin cortarse al navegar.
- La música se pausa cuando la app pasa a segundo plano y vuelve al regresar.
- La música baja de volumen mientras suena la fanfarria de victoria y después sube.
- Una vibración básica al poner un aguacate, al entrar en conflicto y al ganar. Va ligada al botón de efectos. En Web no hace nada.
- Dos botones en el AppBar de las 3 pantallas, junto al de tema: efectos (sí/no) y música (sí/no).
- Las preferencias se guardan en la clave `fruitsdoku.audio.v1` de `shared_preferences`. La primera vez, los dos están activos.
- En Web, la música arranca con el primer toque del usuario, porque el navegador bloquea el audio hasta entonces.
- El paquete `audioplayers`.
- El manifiesto `audio/sources.json` y los originales descargados en `audio/src/`, versionados.
- El script `pnpm render-audio`, que convierte los originales con `ffmpeg` y sintetiza en Node los efectos que no tengan original.
- Un archivo de créditos de los audios, registrado en `LicenseRegistry` como las licencias de las fuentes.
- Una abstracción `AudioEngine` con una implementación falsa para los tests.
- Actualizar `CLAUDE.md`.

**Fuera de alcance (para specs futuras):**

- Control de volumen (deslizadores) y una pantalla de ajustes.
- Más de una pista de música (por pantalla o por dificultad).
- Un botón propio para la vibración.
- Sonidos distintos por fruta o por región.
- Audio espacial, efectos que dependan de la posición de la celda y música adaptativa.
- Cambiar la lógica, los niveles, el formato del progreso, el generador o el aspecto visual.

## Modelo de datos

### Preferencias de audio

Clave nueva de `shared_preferences`, aparte del progreso y del tema:

```dart
// fruitsdoku.audio.v1 → cadena JSON
// {"sfx": true, "music": true}
class AudioPrefs {
  final bool sfx;   // efectos y vibración
  final bool music; // música de fondo
}
```

- Si la clave no existe, no es JSON válido o le falta un campo booleano, ese campo vale `true`. No se lanza ningún error.
- Se guarda tras cada cambio.
- `fruitsdoku.progress.v1` y `fruitsdoku.theme.v1` no cambian.

### Eventos de sonido

```dart
enum Sfx { cross, place, clear, conflict, victory, tap, locked }
enum Haptic { light, medium, heavy }
```

| Evento                                                                                        | `Sfx`      | Vibración |
| --------------------------------------------------------------------------------------------- | ---------- | --------- |
| La celda pasa a X                                                                             | `cross`    | —         |
| La celda pasa a aguacate sin conflicto nuevo                                                  | `place`    | `light`   |
| La celda pasa a aguacate y la celda tocada queda en conflicto                                 | `conflict` | `medium`  |
| La celda se vacía                                                                             | `clear`    | —         |
| El nivel queda resuelto                                                                       | `victory`  | `heavy`   |
| Tarjeta de dificultad, ficha desbloqueada, reiniciar, botones del diálogo, botones del AppBar | `tap`      | —         |
| Ficha de nivel bloqueado                                                                      | `locked`   | —         |

- En un mismo toque suena un solo efecto. `conflict` sustituye a `place`. `victory` sustituye al efecto de la celda que gana.
- Al pulsar el botón de efectos para activarlos suena `tap`. Al desactivarlos no suena nada.
- La vibración solo se produce si los efectos están activos, y nunca en Web.
- «Reducir movimiento» no afecta al sonido.

### Motor de audio

```dart
// lib/services/audio_engine.dart
abstract class AudioEngine {
  Future<void> preload();                 // carga los efectos y la música
  Future<void> playSfx(Sfx sfx);
  Future<void> startMusic();              // en bucle; no hace nada si ya suena
  Future<void> pauseMusic();
  Future<void> setMusicVolume(double v);  // de 0 a 1
  Future<void> haptic(Haptic kind);
}

class AudioplayersEngine implements AudioEngine { /* audioplayers + HapticFeedback */ }

// test/support/fake_audio_engine.dart
class FakeAudioEngine implements AudioEngine { /* anota cada llamada en una lista */ }
```

- `AudioplayersEngine` captura todos los errores (archivo ausente, plugin ausente, autoplay bloqueado). En el peor caso no suena nada y el juego sigue.
- Los efectos usan reproductores en modo de baja latencia, precargados.
- La música usa `ReleaseMode.loop`.

### Controlador

```dart
// lib/state/audio_controller.dart
class AudioController extends ChangeNotifier with WidgetsBindingObserver {
  static const musicVolume = 0.35;
  static const duckedVolume = 0.1;
  static const duckDuration = Duration(milliseconds: 2500);

  bool get sfxOn;
  bool get musicOn;
  Future<void> toggleSfx();
  Future<void> toggleMusic();
  void play(Sfx sfx, {Haptic? haptic}); // no hace nada si sfxOn es false
  void duckForVictory();                // baja a duckedVolume y vuelve tras duckDuration
  void unlock();                        // primer toque en Web: arranca la música si musicOn
}
```

- Ciclo de vida: con `paused` o `hidden`, pausa la música. Con `resumed`, la reanuda si `musicOn`.
- `FruitsdokuApp` recibe un `AudioEngine? audioEngine` opcional (por defecto `AudioplayersEngine`) y un `AudioPrefsStore? audioPrefsStore`, igual que `themeStore`.
- Un `Listener` en la raíz llama a `unlock()` en el primer `PointerDown`.

### Botones del AppBar

- `SfxToggle`: key `sfx-toggle`, iconos `volume_up` / `volume_off`, tooltip «Efectos: sí» / «Efectos: no».
- `MusicToggle`: key `music-toggle`, iconos `music_note` / `music_off`, tooltip «Música: sí» / «Música: no».
- Orden en el AppBar: acciones propias de la pantalla, efectos, música y tema.

### Manifiesto de audios

```jsonc
// audio/sources.json
{
  "version": 1,
  "entries": [
    {
      "id": "place", // nombre del archivo final
      "kind": "sfx", // "sfx" → .wav, "music" → .m4a
      "source": {
        // o bien "file", o bien "synth"
        "file": "audio/src/kenney-interface/click_002.ogg",
        "url": "https://kenney.nl/assets/interface-sounds",
        "author": "Kenney",
        "license": "CC0 1.0",
      },
      "trim": { "start": 0, "end": 0.4 }, // opcional, en segundos
    },
    {
      "id": "clear",
      "kind": "sfx",
      "synth": {
        "wave": "sine",
        "freqStart": 660,
        "freqEnd": 440,
        "duration": 0.12,
      },
    },
  ],
}
```

- Cada `id` de `Sfx` tiene una entrada, más la entrada `music` de tipo `music`.
- Una entrada lleva `source` (original descargado) o `synth` (parámetros de síntesis), nunca las dos.

### Formatos

- Efectos: `.wav` mono, 44,1 kHz, 16 bits, normalizados al mismo volumen percibido y de menos de 1,5 s (la victoria puede llegar a 3 s).
- Música: `.m4a` (AAC) estéreo, 128 kbps, de menos de 3 MB.
- El `.ogg` se descarta como formato final porque no suena en iOS. El `.mp3` se descarta porque deja un hueco en el bucle.

### Fuentes candidatas

- Efectos: el paquete [Interface Sounds](https://kenney.nl/assets/interface-sounds) de Kenney (CC0) y otros paquetes CC0 de Kenney, como «Music Jingles» para la victoria.
- Música: [Cozy Puzzle In-Game 2](https://opengameart.org/node/185146) de MintoDog en OpenGameArt (CC0, se anuncia en bucle), u otra pista CC0 en bucle equivalente.
- Antes de usar un archivo se lee el readme o la licencia incluida en la descarga. Si no es CC0, se descarta.

### Estructura de archivos

```text
audio/
  sources.json                     # manifiesto: origen, licencia y recorte de cada audio
  src/                             # originales descargados, versionados
src/audio/render-audio.ts          # convierte con ffmpeg o sintetiza, según el manifiesto
app/
  pubspec.yaml                     # + audioplayers; assets de audio y créditos
  assets/audio/cross.wav
  assets/audio/place.wav
  assets/audio/clear.wav
  assets/audio/conflict.wav
  assets/audio/victory.wav
  assets/audio/tap.wav
  assets/audio/locked.wav
  assets/audio/music.m4a
  assets/audio/CREDITS.txt         # generado desde sources.json
  lib/services/audio_engine.dart   # AudioEngine, AudioplayersEngine, Sfx, Haptic
  lib/services/audio_prefs_store.dart
  lib/state/audio_controller.dart
  lib/widgets/audio_toggles.dart   # SfxToggle y MusicToggle
  test/support/fake_audio_engine.dart
```

- Los archivos de `app/assets/audio/` se generan con `pnpm render-audio` y se versionan.
- Los comentarios nuevos van en español.

## Plan de implementación

1. **Script con síntesis.**
   - Crear `audio/sources.json` con una entrada `synth` para cada efecto y para la música (una melodía corta y simple, de relleno).
   - Crear `src/audio/render-audio.ts` y el script `"render-audio": "tsx src/audio/render-audio.ts"`. La síntesis escribe WAV con onda y envolvente, sin dependencias nuevas.
   - Mientras no haya originales, la música se escribe en `.wav`. Pasa a `.m4a` en el paso 2.
   - El script genera también `app/assets/audio/CREDITS.txt`.
   - Prueba manual: `pnpm render-audio` crea los 8 archivos y se oyen en un reproductor.
2. **Originales CC0 con ffmpeg.**
   - Descargar a `audio/src/` los paquetes y la pista elegidos, y comprobar su licencia en el readme.
   - Cambiar a `source` las entradas que tengan un original adecuado. Las demás se quedan en `synth`.
   - `render-audio` llama a `ffmpeg` para recortar, normalizar (`loudnorm`) y convertir. Si `ffmpeg` no está en el PATH, sale con código 1 y un mensaje que indica cómo instalarlo (`winget install ffmpeg`).
   - Ejecutarlo y versionar `audio/` y `app/assets/audio/`.
3. **Motor y preferencias.**
   - Añadir `audioplayers` y los assets a `pubspec.yaml`, y registrar `CREDITS.txt` en `LicenseRegistry`.
   - Crear `audio_engine.dart`, `audio_prefs_store.dart`, `audio_controller.dart` y `FakeAudioEngine`.
   - Registrar el controlador en `main.dart`. Inyectar `FakeAudioEngine` en los tests que construyen `FruitsdokuApp`.
   - Tests: un valor ausente o inválido da los dos activos; los cambios se guardan y se restauran; con `sfxOn` falso, `play` no llama al motor.
4. **Botones del AppBar.**
   - Crear `audio_toggles.dart` y añadir los dos botones a `BrandAppBar` y al AppBar del inicio.
   - Tests: los dos botones están en las 3 pantallas; desactivar la música pausa la música y activarla la arranca.
5. **Sonido y vibración del juego.**
   - En `game_screen.dart`, después de cada toque de celda, elegir el efecto según la marca nueva y si la celda queda en conflicto, como en la tabla de eventos.
   - Tests: el ciclo vacío → X → aguacate → vacío produce `cross`, `place` y `clear`; dos aguacates en la misma fila producen `conflict` y `medium`; con efectos desactivados no hay llamadas.
6. **Navegación y nivel bloqueado.**
   - `tap` en las tarjetas de dificultad, las fichas desbloqueadas, reiniciar, los botones del diálogo de victoria y los botones del AppBar. `locked` en las fichas bloqueadas.
   - Tests: tocar una ficha bloqueada produce `locked`; tocar una tarjeta de dificultad produce `tap`.
7. **Victoria.**
   - Al resolver: `victory`, `heavy` y `duckForVictory()`.
   - Test con `FakeAudioEngine` y `pump`: el volumen baja a `duckedVolume` y vuelve a `musicVolume` tras `duckDuration`.
8. **Música, ciclo de vida y Web.**
   - Arrancar la música tras la carga si `musicOn`. Pausar y reanudar según el ciclo de vida. Añadir el `Listener` de `unlock()`.
   - Tests: simular `paused` y `resumed` con `musicOn` verdadero y falso.
9. **Plataformas y documentación.**
   - Ejecutar `flutter analyze`, `flutter test`, `flutter build apk` y `flutter build web`.
   - Revisar a mano en Android y Chrome.
   - Añadir a `CLAUDE.md`: `pnpm render-audio` y su requisito de `ffmpeg`, `audio/`, `app/assets/audio/`, la clave `fruitsdoku.audio.v1`, `AudioEngine` y `FakeAudioEngine`.

## Criterios de aceptación

- [x] `flutter analyze` en `app/` no da errores ni avisos.
- [x] `flutter test` en `app/` pasa todos los tests.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [x] Los tests de SPEC 02 y SPEC 03 pasan sin más cambio que inyectar `FakeAudioEngine`.
- [x] `pnpm render-audio` genera los 7 `.wav`, `music.m4a` y `CREDITS.txt` en `app/assets/audio/`, y ejecutarlo dos veces no cambia los archivos.
- [x] Sin `ffmpeg` en el PATH, `pnpm render-audio` sale con código 1 y explica cómo instalarlo.
- [x] Cada entrada de `audio/sources.json` tiene `source` con `url`, `author` y `license` CC0, o tiene `synth`.
- [x] `CREDITS.txt` aparece en la pantalla de licencias de la app.
- [x] `music.m4a` pesa menos de 3 MB y cada efecto dura menos de 1,5 s (la victoria, menos de 3 s).
- [x] Hay tests de que una clave `fruitsdoku.audio.v1` ausente o inválida da efectos y música activos, y de que los cambios se guardan.
- [x] Los botones `sfx-toggle` y `music-toggle` están en el inicio, la lista y el juego (hay un widget test).
- [x] Hay widget tests de los efectos `cross`, `place`, `clear`, `conflict`, `victory`, `tap` y `locked` en sus eventos.
- [x] Con los efectos desactivados no suena ningún efecto ni hay vibración (hay un widget test).
- [x] Al ganar, la música baja a `duckedVolume` y vuelve a `musicVolume` tras `duckDuration` (hay un test).
- [x] Al pasar a segundo plano la música se pausa, y al volver se reanuda solo si está activa (hay un test).
- [x] Al cerrar la app (o recargar la pestaña en Web) se conservan las preferencias de audio.
- [ ] En Android, cada evento de la tabla suena y la vibración se nota al poner un aguacate, en conflicto y al ganar (comprobación humana).
- [ ] La música suena en bucle sin un corte molesto al volver a empezar (comprobación humana).
- [ ] En Chrome, la música empieza con el primer toque y los efectos suenan sin retraso perceptible (comprobación humana).
- [x] `lib/logic/`, `lib/models/`, `src/common/`, `src/generator/` y `levels/levels.json` no cambian.
- [x] Las claves `fruitsdoku.progress.v1` y `fruitsdoku.theme.v1` y sus formatos no cambian.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` documenta `pnpm render-audio`, el requisito de `ffmpeg`, `audio/` y la clave `fruitsdoku.audio.v1`.

## Decisiones

- **Sí:** efectos en el juego, la victoria, la navegación y el nivel bloqueado. Decisión del usuario.
- **Sí:** una sola pista de música en bucle en todas las pantallas. Es lo más simple y lo que menos pesa.
- **No:** una pista por pantalla o por dificultad. Más peso y fundidos entre pistas, sin una ganancia clara.
- **Sí:** audios CC0 de Kenney y OpenGameArt, y síntesis en Node para lo que falte. Decisión del usuario: buscar primero audios libres y, si no hay, generarlos.
- **Sí:** CC0 aunque no exija atribución. Se lleva igualmente el registro en `sources.json` y `CREDITS.txt`, para saber de dónde sale cada archivo.
- **No:** licencias CC-BY. Exigen atribución visible y complican el control.
- **Sí:** el script `pnpm render-audio` con `ffmpeg` y los originales versionados en `audio/src/`. El resultado es reproducible, como `render-icons`.
- **No:** convertir a mano una sola vez. No se podría rehacer ni ajustar un recorte.
- **Sí:** `.wav` para los efectos y `.m4a` (AAC) para la música. Suenan en Android, iOS y Web.
- **No:** `.ogg`, porque no suena en iOS con `audioplayers`, ni `.mp3`, porque deja un hueco en el bucle.
- **No:** la música en `.wav`. Pesaría entre 5 y 10 MB por minuto.
- **Sí:** el paquete `audioplayers`. Es el más simple y funciona en las 3 plataformas sin configuración extra.
- **No:** `flutter_soloud`, que exige scripts WASM en Web y es más pesado, ni `just_audio`, menos pensado para efectos cortos simultáneos.
- **Sí:** dos botones (efectos y música) en el AppBar de las 3 pantallas, junto al de tema. Decisión del usuario.
- **No:** una pantalla de ajustes ni control de volumen. Igual que en SPEC 03, no compensa todavía.
- **Sí:** una sola clave JSON, `fruitsdoku.audio.v1`, aparte del progreso y del tema.
- **Sí:** los dos activos la primera vez. En Web la música espera al primer toque.
- **Sí:** pausar la música en segundo plano y bajarla durante la fanfarria de victoria.
- **Sí:** vibración básica ligada al botón de efectos. Decisión del usuario.
- **No:** un botón propio para la vibración. Con 4 botones el AppBar queda apretado en móviles.
- **Sí:** «reducir movimiento» no silencia nada. Es una preferencia visual, no de sonido.
- **Sí:** la abstracción `AudioEngine` con `FakeAudioEngine`. Los widget tests no pueden reproducir audio, y así se comprueba qué suena y cuándo.
- **Sí:** `AudioplayersEngine` se traga los errores. Un fallo de audio nunca rompe el juego.

## Riesgos

| Riesgo                                                                                      | Mitigación                                                                                                                           |
| ------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| Un audio marcado como CC0 trae en el readme otra licencia que exige atribución.             | Se lee el readme o la licencia de cada descarga antes de usarla. Si no es CC0 se descarta y se busca otro o se sintetiza.            |
| El bucle de `.m4a` tiene un micro-corte por el relleno del códec AAC.                       | Se elige una pista que empiece y acabe suave. Si el corte molesta, el paso 2 puede probar a recortar el relleno con `ffmpeg`.        |
| Latencia perceptible de los efectos en Web o en Android.                                    | Reproductores precargados en modo de baja latencia. La comprobación humana en Chrome y Android lo valida.                            |
| El navegador bloquea el audio hasta el primer toque.                                        | `unlock()` en el primer `PointerDown`. Antes de eso no suena nada, sin errores.                                                      |
| El plugin de `audioplayers` no existe en los widget tests y lanza `MissingPluginException`. | Los tests inyectan `FakeAudioEngine`. Además, `AudioplayersEngine` captura todos los errores.                                        |
| `ffmpeg` no está instalado en la máquina de desarrollo.                                     | Los archivos finales se versionan. El script solo hace falta para cambiar los audios, y sale con un mensaje claro si falta `ffmpeg`. |
| Los audios aumentan el tamaño de la app.                                                    | Efectos mono y cortos. Música de menos de 3 MB.                                                                                      |

## Qué **no** entra en esta spec

- Control de volumen y pantalla de ajustes.
- Más de una pista de música y música adaptativa.
- Un botón propio para la vibración.
- Sonidos por fruta, por región o por posición.
- Cambios en la lógica, los niveles, el formato del progreso, el generador o el aspecto visual.

Cada una de estas cosas, si llega, va en su propia spec.
