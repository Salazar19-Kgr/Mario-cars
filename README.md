# CUMBRE KART

Videojuego de karts de **KRYTON PLATFORM**. Godot 4.4.1 + GDScript.
Logotipos, sonidos, historia y escenario propios. Personajes VRoid (ver game/assets/anime/LICENCIAS.md) y superdeportivo "Car Concept" CC BY 4.0 (ver game/assets/car/LICENCIA.md).
Sin recursos de Nintendo ni de otras franquicias.

## Estado real (v0.1.0)

| Funciona | Todavía no existe |
|---|---|
| Intro animada con sonido, Enter / toque | Conducción, físicas y circuitos jugables |
| Omitir intro (tras verla una vez) | Objetos, historia, garaje |
| Menú con Configuración, Ver introducción y Salir | Alojamiento de la web |
| Volumen y pantalla completa guardados | |

## Web

El portal está en `website/`. Para verlo en el teléfono: `python -m http.server 8080 -d website` y abre `http://localhost:8080`.

## Termux

1. `./install.sh`
2. `./tools/validate.sh`
3. `./build.sh nube` (compila EXE y APK en GitHub Actions)

Más información en `documentation/`.

Tipografía: Chakra Petch (SIL Open Font License, ver game/fonts/OFL.txt).
