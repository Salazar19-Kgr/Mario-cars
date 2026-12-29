# Compilación e instalación

## Desde la nube (recomendado para Termux)
`./build.sh nube`, o en GitHub: pestaña Actions. Los archivos aparecen en
"Artifacts": `kryton-windows` y `kryton-android-prueba`.

## Windows (64 bits)
Ejecuta `KrytonKartRacing-Setup.exe`. Crea accesos directos y desinstalador.
No está firmado: SmartScreen puede avisar. Pendiente de probar en Windows 10 y 11 reales.

## Android
Instala el APK de prueba permitiendo "orígenes desconocidos". Pendiente de probar en teléfonos reales.
La clave de prueba cambia en cada compilación: desinstala la versión anterior antes de actualizar.

## APK de distribución (pendiente)
1. Crea tu clave: `keytool -genkeypair -keystore kryton.jks -alias kryton -keyalg RSA -keysize 4096 -validity 10000`
2. Guárdala fuera del repositorio; si la pierdes no podrás actualizar la app.
3. En la fase 15 se cargará como secreto de GitHub y se exportará con `--export-release`.

## PC propio
Godot 4.4.1 con plantillas, NSIS y (para Android) JDK 17 + Android SDK: `./build.sh windows|android`.

## Recursos
`python3 tools/generate_assets.py` regenera los sonidos de intro y selección; `python3 tools/generate_engine.py` (requiere NumPy) el motor.
