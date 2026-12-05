# Revision del proyecto

## Estado general

Los puntos 1–4 y 6–10 estan implementados; el punto 5 de Firestore sigue pendiente de revision y despliegue. Se actualizaron las dependencias directas a sus versiones mas recientes resolubles y se migraron los imports de Material/Cupertino. La prueba en telefono sigue pendiente porque el Android SDK no quedo instalado ni verificado en este workspace.

## 1. Corregir y ampliar las pruebas — Completado

- Se reemplazo la prueba plantilla por pruebas de autenticacion, rutas, filtros y logica de proveedores.
- Se cubrio la prevencion de jornadas duplicadas en `IncomeProvider`.
- Se habilitaron pruebas de proveedores sin depender directamente de Firebase.

## 2. Anadir estados de error visibles — Completado

- Los proveedores de ingresos y gastos exponen errores normalizados.
- Las pantallas muestran errores recuperables con opcion de reintento.
- Las operaciones de escritura y eliminacion informan los fallos al usuario.

## 3. Reorganizar la actualizacion de usuarios — Completado

- Los proveedores de vehiculos, ingresos, gastos y plataformas se reutilizan al cambiar la sesion.
- `setUserId(String?)` cancela suscripciones anteriores, limpia datos de otra sesion e ignora eventos tardios.

## 4. Prevenir operaciones mediante documentos invalidos — Completado

- Las altas generan y persisten un ID cuando el modelo no lo proporciona.
- Las actualizaciones y eliminaciones validan el ID antes de acceder a Firestore.
- Se agregaron pruebas para generacion y validacion de IDs.

## 5. Mejorar las reglas de Firestore — Pospuesto para mas adelante

El proyecto Firebase destino confirmado es `control-driver-flutter-26-03`. Hay un borrador local de reglas en `firestore.rules` y pruebas para el emulador local; cuatro grupos de pruebas del emulador pasaron. Esto no equivale a revisar los datos existentes ni a validar o publicar las reglas en Firebase. El punto sigue **pendiente** y no se desplegaron cambios.

### Trabajo pendiente

1. Revisar el borrador contra los modelos, escrituras, consultas y documentos historicos de `vehicles`, `incomes`, `expenses`, `platforms` y `maintenances`; comprobar especialmente compatibilidad con documentos existentes antes de restringir campos requeridos.
2. Completar y ejecutar las pruebas de reglas en el emulador para cada coleccion: acceso sin autenticar, propietario correcto, usuario ajeno, consultas filtradas por `userId`, campos extra o faltantes, tipos/rangos invalidos y cambios de propietario.
3. Confirmar que las operaciones que la app necesita siguen permitidas y que las operaciones indebidas se rechazan.
4. Revisar el diff final con el usuario y obtener autorizacion explicita antes de desplegar al proyecto confirmado.
5. Desplegar las reglas solo tras esa autorizacion y verificar que Firebase las acepte en el proyecto correcto.

### Resultado esperado

- Solo usuarios autenticados pueden acceder a sus propios documentos; las consultas sin filtro de propietario y el acceso a documentos de otros usuarios se deniegan.
- Las escrituras con esquema valido y campos/rangos aceptados funcionan; los datos malformados, campos no permitidos y cambios de propietario se rechazan.
- Los flujos actuales de la app y los documentos historicos compatibles siguen funcionando; cualquier incompatibilidad detectada se resuelve antes del despliegue.
- El despliegue queda confirmado en `control-driver-flutter-26-03`, sin errores de reglas y sin afectar datos.

Hasta completar estos pasos y la verificacion posterior al despliegue, este punto permanece como el unico pendiente de esta revision.

## 6. Mejorar el servicio de autenticacion — Completado

- `AuthService` representa la carga inicial, cancela su suscripcion y normaliza errores comunes a mensajes en espanol.
- El router conserva una pantalla de carga mientras se resuelve la sesion.

## 7. Estandarizar los modelos y la persistencia — Completado

- Ingresos y gastos convierten fechas explicitamente entre `DateTime` y `Timestamp`, y mantienen compatibilidad de lectura con fechas ISO existentes.
- `MaintenanceProvider` realiza operaciones mediante `FirestoreService`.
- Se agregaron pruebas de conversion y acceso a mantenimientos.

## 8. Revisar los calculos de reportes — Completado

Las comparaciones usan semanas calendario de lunes a domingo y meses calendario.
Los gastos registrados se prorratean entre las jornadas completadas del mismo
vehiculo y periodo, ya que el modelo de gastos no los vincula con una jornada
concreta. Los promedios requieren al menos 3 jornadas y muestran el tamaño de
muestra y un intervalo de confianza del 95% aproximado.

## 9. Simplificar el enrutamiento — Completado

La redireccion ahora es sincrona y centraliza las decisiones de acceso: mientras
se resuelve la sesion se conserva la pantalla de carga, las rutas de login y
registro son publicas, y el resto requiere autenticacion. La gestion de
vehiculos tiene una sola ruta canonica (`/vehicles`); `/add-vehicle` se conserva
como alias de compatibilidad que redirige a esa ruta. Hay pruebas unitarias para
los estados de autenticacion del router.

## 10. Resolver compatibilidad con el SDK actual — Completado

El entorno Nix usa el canal `stable-26.11` y fija Flutter mediante
`pkgs.flutterPackages.v3_50` (Flutter 3.50.1 / Dart 3.14.0), compatible con el
SDK requerido por el proyecto y su `pubspec.lock`. Para restaurar dependencias
sin cambiar versiones bloqueadas, usar `flutter pub get --enforce-lockfile`;
las actualizaciones deben ser explicitas y revisarse junto con el diff del lock.
El 2026-12-05 se migraron los imports obsoletos de `flutter/material.dart` a
`material_ui` y se ajustaron las localizaciones. La migracion elimina los avisos
de APIs obsoletas y conserva las pruebas.

## 11. Actualizar dependencias y APIs — Completado con pendientes transitivos

- Se actualizaron las dependencias directas al ultimo nivel resoluble en la
  herramienta del 2026-12-05, incluidos los majors de Firebase, Firebase UI,
  `go_router`, `google_fonts`, `cached_network_image` y `freezed`.
- Se regeneraron los modelos con `build_runner`; el generador actual informa que
  `--delete-conflicting-outputs` fue retirado e ignorado, pero la generacion
  termino correctamente.
- `flutter pub outdated` aun muestra 11 dependencias transitivas cuya ultima
  version no es resoluble con las restricciones de sus paquetes padres. No se
  forzaron versiones incompatibles ni overrides para aparentar que estan al dia.
  Son `cli_util`, `cross_file`, `desktop_webview_window`, `email_validator`,
  `flutter_web_auth_2`, `flutter_web_auth_2_platform_interface`,
  `material_color_utilities`, `test_api`, `vector_graphics_compiler`,
  `window_to_front` y `xml`.
- La version de Flutter del entorno se mantiene en 3.50.1 / Dart 3.14.0; no se
  cambio a un canal prerelease.

## Resultado de las comprobaciones

- `flutter test --no-pub`: las 24 pruebas pasan con las dependencias actualizadas.
- `flutter analyze --no-pub --no-fatal-infos`: sin errores ni avisos.
- `flutter build web --no-pub`: compilacion exitosa; el dry run de Wasm recomienda probar el build Wasm, pero no es un error.
- Las pruebas de reglas locales pasaron en cuatro grupos y `npm audit` reporta cero vulnerabilidades para sus dependencias.
- `git diff --check`: pasa.

## Pendientes y tareas no completadas

- **Firestore remoto:** revisar compatibilidad con datos historicos, obtener aprobacion explicita, desplegar y verificar reglas en `control-driver-flutter-26-03`. No se desplego nada.
- **Android SDK y telefono:** el intento de instalacion Nix se detuvo tras errores repetidos de descarga HTTP/2. La configuracion declara el SDK y las platform-tools, pero `adb`, el SDK y un build APK no se verificaron. El perfilado y la prueba real en telefono siguen pendientes.
- **Dependencias transitivas:** `cli_util`, `cross_file`, `desktop_webview_window`, `email_validator`, `flutter_web_auth_2`, `flutter_web_auth_2_platform_interface`, `material_color_utilities`, `test_api`, `vector_graphics_compiler`, `window_to_front` y `xml` siguen bloqueados por restricciones ascendentes; revisar cuando los paquetes padres las habiliten.
- **Checklist de prueba real:** ejecutar en un dispositivo cuando este disponible, segun la lista de abajo.

## Checklist para una prueba real

Usar esta lista cuando haya un dispositivo disponible y la app esté lista para la prueba. No usar datos personales ni cuentas de producción para los escenarios de validación.

### Antes de instalar

- [ ] Confirmar que el build de la versión candidata termina sin errores y registrar su versión.
- [ ] Confirmar el backend Firebase y las reglas aprobadas para la prueba. El punto 5 anterior sigue pendiente: no asumir que el borrador local está desplegado.
- [ ] Preparar una cuenta de prueba y datos descartables; verificar que no se mezclen con datos reales.
- [ ] Anotar el dispositivo, versión del sistema operativo y condiciones de red.

### Flujos funcionales

- [ ] Crear cuenta, iniciar/cerrar sesión y comprobar la recuperación tras cerrar y volver a abrir la app.
- [ ] Crear, editar y eliminar vehículo, plataforma, jornada, gasto y mantenimiento; confirmar que los datos persisten al reiniciar.
- [ ] Probar formularios vacíos, valores inválidos, cancelación y errores de red/permisos; confirmar que se muestra un mensaje claro y que no se guardan datos inválidos.
- [ ] Verificar filtros por periodo, selección de vehículo, finalización de jornada y cálculos de informes contra casos conocidos.
- [ ] Revisar navegación de regreso desde cada pantalla y los destinos principales.

### Interfaz, accesibilidad y rendimiento

- [ ] Revisar tema claro/oscuro, tamaños de texto, orientación, teclado en pantalla y pantallas estrechas.
- [ ] Recorrer controles con lector de pantalla y confirmar nombres, foco y orden de lectura.
- [ ] Observar desplazamiento, animaciones, tiempos de carga, consumo anormal de batería y comportamiento al volver desde segundo plano.
- [ ] Repetir los flujos principales con conectividad lenta o intermitente y confirmar recuperación al reconectar.

### Cierre de la prueba

- [ ] Registrar pasos para reproducir cada fallo, capturas/logs sin credenciales ni datos personales y severidad.
- [ ] Limpiar los datos de prueba de forma controlada y confirmar que no se afectó información real.
- [ ] Resolver bloqueantes y repetir los casos afectados antes de considerar la versión lista.
