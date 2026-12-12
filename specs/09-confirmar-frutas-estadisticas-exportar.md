# SPEC 09 — Confirmar reinicio, frutas, estadísticas y exportar el progreso

> **Estado:** Implementado
> **Depende de:** SPEC 02, SPEC 03, SPEC 05, SPEC 06, SPEC 07
> **Fecha:** 2026-12-12
> **Objetivo:** Evitar reinicios por accidente, dejar elegir la fruta del tablero, mostrar estadísticas y poder llevar el progreso a otro dispositivo.

## Por qué existe esta spec

Un toque en «Reiniciar» borra la partida sin preguntar. La ficha es siempre un aguacate. El progreso solo dice qué niveles están completados, sin tiempos, y vive en un único dispositivo.

## Alcance

**Entra:**

- Confirmación al reiniciar un nivel con marcas.
- Récord y fecha de cada nivel completado, y aviso de «¡Nuevo récord!».
- Pantalla de estadísticas.
- Seis frutas para la ficha del tablero, todas libres.
- Exportar e importar el progreso por el portapapeles, fusionando con el actual.

**Fuera de alcance:**

- Copia de seguridad en Google Drive (tarjeta de Trello «Backup/restore del progreso en Google Drive»).
- Exportar a archivo o con la hoja de compartir.
- Cambiar el logo, el icono de la app, el splash, la carga o los encabezados según la fruta.
- Desbloquear frutas.

## Comportamiento

### Reinicio

- Si hay alguna celda marcada, un diálogo pregunta «¿Reiniciar nivel?» con «Se borrarán tus marcas y el tiempo.» y los botones «Cancelar» (`restart-cancel`) y «Reiniciar» (`restart-confirm`).
- Con el tablero vacío reinicia sin preguntar.
- El cronómetro sigue corriendo mientras el diálogo está abierto.

### Récord

- `LevelProgress` gana `bestMs` (mejor tiempo) y `completedAt` (epoch en ms de la primera vez). Son opcionales: un valor ausente, no entero o negativo se lee como nulo y no se escribe. `version` sigue en 1.
- El diálogo de victoria muestra «¡Nuevo récord!» (`victory-record`) cuando el tiempo mejora un récord anterior.

### Estadísticas

- Botón `stats` en el AppBar del inicio.
- Resumen: niveles completados, niveles en curso y tiempo total (suma de récords).
- Por dificultad y tamaño: `completados/total`, mejor tiempo y tiempo medio. Los niveles sin récord guardado no cuentan para los tiempos.
- Sección «Tus datos» con «Exportar» e «Importar».

### Frutas

- Aguacate (por defecto), fresa, limón, cereza, uva y naranja, con su versión triste.
- Cambian la ficha del tablero (también en el tutorial) y el contador de la partida.
- Se eligen en una hoja que abre el botón `fruit-picker` del inicio. Opciones con key `fruit-<nombre>`.
- Se guarda en `fruitsdoku.fruit.v1`. Un valor ausente o desconocido es aguacate.

### Exportar e importar

- Texto: `FRUITSDOKU1:` + base64url de `{"app":"fruitsdoku","version":1,"progress":…}`.
- Al importar se fusiona, nivel a nivel:

| Local       | Importado   | Resultado                                  |
| ----------- | ----------- | ------------------------------------------ |
| Completado  | Completado  | Completado, menor `bestMs` y `completedAt` |
| Completado  | En curso    | Local                                      |
| En curso    | Completado  | Importado                                  |
| En curso    | En curso    | Local                                      |
| No existe   | Cualquiera  | Importado                                  |
| Cualquiera  | No existe   | Local                                      |

- Antes de aplicar se confirma «Se fusionarán N niveles».
- Un texto que no es válido muestra «El texto no es un progreso válido» y no cambia nada.
- Las entradas de niveles desconocidos o con otra huella se descartan.

## Plan de implementación

1. Confirmación al reiniciar.
2. Récord y fecha en el progreso.
3. Pantalla de estadísticas.
4. Frutas en el tablero.
5. Exportar e importar.
6. `CLAUDE.md` y verificación en plataformas.

## Criterios de aceptación

- [x] `flutter analyze` en `app/` no da errores ni avisos.
- [x] `flutter test` en `app/` pasa todos los tests.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [x] Reiniciar con marcas pide confirmación y «Cancelar» las conserva (widget test).
- [x] Reiniciar sin marcas no pide confirmación (widget test).
- [x] Mejorar un récord lo guarda y muestra «¡Nuevo récord!» (test).
- [x] La pantalla de estadísticas muestra los completados por dificultad y tamaño (widget test).
- [x] La fruta elegida se ve en el tablero y se mantiene al reabrir la app (widget test).
- [x] Exportar e importar recupera el progreso, y cada regla de la fusión se cumple (tests).
- [x] Un texto inválido no cambia el progreso (test).
- [x] `CLAUDE.md` documenta lo nuevo.
- [ ] En un móvil, las seis frutas se distinguen bien sobre los colores de región (comprobación humana).

## Decisiones

- **Sí:** frutas libres y solo en el tablero. Decisión del usuario.
- **Sí:** fusionar al importar. Decisión del usuario.
- **Sí:** Drive después, en una tarjeta de Trello. Decisión del usuario.
- **Sí:** portapapeles. No añade dependencias.
- **No:** estrellas, pistas o logros. No se eligieron.
