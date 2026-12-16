# Super Mercado

Aplicación Flutter para Android/iOS con catálogo, lista de compras, cantidades,
precios y un historial local en SQLite (Drift). Requiere Dart `^3.12.1`.

## Desarrollo

```sh
flutter pub get
flutter run
```

La funcionalidad vive en `lib/features/shopping/`: dominio y casos de uso,
`ShoppingController`/`ShoppingScope`, repositorios y presentación. El tema está
en `lib/core/theme/`. El arranque es propietario del controlador y la conexión;
las pruebas pueden inyectar un repositorio o una conexión SQLite independiente.

## Datos y comportamiento

- Guardar una compra conserva los artículos encontrados y faltantes y vacía la
  lista completa en una sola transacción. Un fallo revierte toda la escritura.
- Eliminar un producto lo quita del catálogo y la lista activa. Los resúmenes
  conservan una copia del producto, independiente de futuros cambios o borrados.
- El catálogo de ejemplo se crea una sola vez. Vaciarlo no lo vuelve a generar.
- La versión 4 de SQLite migra las versiones 1–3 sin borrar datos, incorpora
  copias históricas y una posición explícita para ordenar artículos. No puede
  recuperar artículos históricos eliminados por versiones anteriores.
- Cantidades y precios aceptan punto o coma decimal, sin separadores de miles.
  El precio al marcar comprado debe ser positivo; el total editable puede ser cero.

Después de modificar el esquema:

```sh
dart run build_runner build
```

Nunca editar `app_database.g.dart` manualmente.

## Validación

```sh
dart format lib test integration_test test_driver
flutter analyze
flutter test
flutter build apk --debug
```

`test/` cubre controlador, validación, ambos repositorios, migraciones 1–3,
rollback, reapertura de SQLite, formularios y adaptación con texto al 200 %.

Para el flujo completo, conectar un Android compatible y ejecutar:

```sh
flutter test integration_test/shopping_flow_test.dart -d <device-id>
```

También se incluye `test_driver/integration_test.dart` para `flutter drive`.
La prueba usa una base temporal aislada y comprueba la persistencia tras reabrirla.
La compilación y validación de iOS requieren macOS y Xcode.

En Windows, si Kotlin falla al cerrar cachés incrementales cuando el proyecto y
la caché de paquetes están en unidades distintas, reintentar en PowerShell con:

```powershell
$env:GRADLE_OPTS = '-Dorg.gradle.project.kotlin.incremental=false'
flutter build apk --debug
```
