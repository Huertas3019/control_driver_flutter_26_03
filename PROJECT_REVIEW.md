# Revision del proyecto

## Estado general

Los puntos 1–4 y 6–10 estan implementados y verificados. El unico punto que queda pospuesto para mas adelante es el punto 5, porque requiere revisar, probar y publicar reglas en el proyecto Firebase correcto.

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

No se modificaron ni publicaron reglas. Antes de avanzar, confirmar el proyecto Firebase destino y revisar/probar reglas que validen:

- Propietario autenticado (`userId`).
- Campos obligatorios, tipos y rangos validos.
- Propiedades permitidas y consultas de cada coleccion.

Este punto requiere probar los permisos y desplegar las reglas deliberadamente en Firebase; queda como el unico pendiente de esta revision.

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
Se mantienen los avisos informativos de APIs de Material obsoletas; no se hizo
una migracion visual masiva porque no es necesaria para la compatibilidad.

## Resultado de las comprobaciones

- `flutter test`: las 20 pruebas pasan.
- `flutter analyze --no-fatal-infos`: sin errores; mantiene 28 avisos informativos de APIs de Material obsoletas.
- `git diff --check`: pasa.

## Unico pendiente

Completar el punto 5 cuando se confirme el proyecto Firebase de destino y se autorice probar y publicar las reglas.
