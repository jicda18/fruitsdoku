# SPEC 10 — La fruta elegida es la marca, y diez frutas más

> **Estado:** Implementado, pendiente de probar en un Android real
> **Depende de:** SPEC 09
> **Fecha:** 2026-12-12
> **Objetivo:** Que la fruta elegida cambie el logo, la carga, el splash, los textos y el icono de la app, y que haya 16 frutas.

## Por qué existe esta spec

En SPEC 09 la fruta solo cambia la ficha del tablero. El usuario quiere que la app entera «sea» de su fruta y quiere más variedad, con mango y piña sin falta.

## Alcance

**Entra:**

- Diez frutas nuevas: mango, piña, sandía, banano, pitahaya, coco, manzana, kiwi, durazno y pera.
- La fruta elegida en el encabezado del inicio, el AppBar, la carga, la insignia de nivel completado, el tutorial y los textos.
- Icono de la app en Android.
- Splash y favicon en Web.

**Fuera de alcance:**

- Icono y splash en iOS.
- El splash de Android 11 o menor: es un recurso fijo del APK.
- El icono de una PWA ya instalada.
- El nombre «Fruitsdoku» y los colores del tema.

## Comportamiento

- Los textos concuerdan en género: «Un mango por fila…», «Una piña por fila…», «todas las piñas».
- La carga muestra la fruta guardada desde el primer fotograma.
- En Android el icono cambia al salir de la app, para no cerrarla mientras se usa. En Android 12 o superior el splash de arranque sigue al icono.
- En Web el splash y el favicon usan la fruta guardada antes de que arranque Flutter.
- Las keys `avocado-*` no cambian.

## Plan de implementación

1. Frutas nuevas.
2. La marca dentro de la app.
3. Recursos de icono y splash por fruta.
4. Icono en Android.
5. Web.
6. `CLAUDE.md` y verificación.

## Criterios de aceptación

- [x] `flutter analyze` no da errores ni avisos y `flutter test` pasa.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [x] Hay 16 frutas y cada una tiene su versión triste (test).
- [x] Al elegir mango o piña cambian el encabezado, el AppBar, la insignia y los textos con su género (widget test).
- [x] La carga muestra la fruta guardada (widget test).
- [x] El manifest, los recursos generados y `index.html` cubren las 16 frutas (test).
- [x] En Web, al recargar, el splash y el favicon son los de la fruta elegida.
- [ ] En un Android real, el icono cambia al salir de la app y esta vuelve a abrir (comprobación humana o emulador).
- [ ] En un Android 12 o superior, el splash muestra la fruta elegida (comprobación humana o emulador).

## Decisiones

- **Sí:** icono cambiante en Android con `activity-alias`. Decisión del usuario.
- **Sí:** canal propio en `MainActivity`, sin dependencias nuevas en Android.
- **Sí:** aplicar el cambio en `onStop`.
- **No:** iOS, hasta poder compilarlo en un Mac.

## Riesgos

| Riesgo                                                                                   | Mitigación                                     |
| ---------------------------------------------------------------------------------------- | ---------------------------------------------- |
| Algunos launchers quitan el acceso directo de la pantalla de inicio al cambiar de alias. | Aceptado por el usuario. El cajón lo conserva. |
| Actualizar desde 1.1.0 puede quitar ese acceso directo una vez.                          | Aceptado.                                      |
