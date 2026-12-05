# Blueprint del Portal de Clientes

## Descripción General

Este documento describe la arquitectura, el diseño y las características de la aplicación del Portal de Clientes. La aplicación está construida con Flutter y Firebase, y está diseñada para ser una aplicación multiplataforma (web, iOS, Android) que permite a los clientes gestionar sus servicios, ver facturas, obtener soporte y más.

## Arquitectura

La aplicación sigue una arquitectura limpia y en capas para la separación de intereses y la escalabilidad.

- **Presentación:** Construida con Flutter. Los widgets se utilizan para la interfaz de usuario, y el estado de la interfaz de usuario se gestiona mediante una combinación de `StatefulWidget` para el estado local y `Provider` para el estado de la aplicación.
- **Lógica de Negocio:** Encapsulada en `ChangeNotifier`s (Proveedores) que son proporcionados a la interfaz de usuario a través de `ChangeNotifierProvider`.
- **Datos:** Repositorios que abstraen las fuentes de datos (Firestore, Firebase Storage, etc.) de la lógica de negocio.
- **Enrutamiento:** Gestionado por el paquete `go_router` para habilitar la navegación declarativa, el enrutamiento basado en URL y los enlaces profundos.

## Estilo y Diseño

- **Tema:** La aplicación utiliza un tema profesional y sobrio con un esquema de color primario de azul oscuro (`0xFF1B2A41`). Se admiten los modos claro y oscuro.
- **Tipografía:** Las fuentes de Google se utilizan para un aspecto limpio y moderno. `Montserrat` para los encabezados y `Lato` para el cuerpo del texto.
- **Iconografía:** Se utilizan iconos de Material Design para la navegación y las acciones.

## Características

### Versión 1.0.0 (Inicial)

- **Autenticación:**
  - Integración con Firebase Authentication.
  - Inicio de sesión con Google a través de `firebase_ui_auth` y `firebase_ui_oauth_google`.
  - `AuthGate` para gestionar los estados de autenticación del usuario y redirigir a los usuarios a la pantalla de inicio de sesión o a la pantalla de inicio.
- **Tema:**
  - Proveedor de tema para cambiar entre los modos claro y oscuro.
  - Temas claro y oscuro definidos con `ColorScheme.fromSeed`.
  - `GoogleFonts` para una tipografía consistente.
- **Enrutamiento:**
  - Navegación gestionada por `go_router`.
  - Ruta inicial (`/`) que dirige a `AuthGate`.
  - Ruta de inicio (`/home`) para usuarios autenticados.
- **Perfil y bienvenida:**
  - Saludo personalizado en el panel de inicio usando el nombre o correo disponible en Firebase Authentication.
  - Tarjeta de perfil en Ajustes con datos de cuenta, vehículos y plataformas registrados.

## Plan Inicial — Completado

**Objetivo:** Personalizar el panel de inicio y facilitar la consulta del perfil y los registros del usuario sin modificar datos de Firebase/Firestore.

**Pasos:**

1.  Mostrar un saludo en Inicio con el nombre o, si no está disponible, el correo del usuario.
2.  Añadir a Ajustes una tarjeta con datos disponibles de Firebase Authentication, vehículos y plataformas.
3.  Mantener estados comprensibles para datos opcionales o listas vacías.
4.  Ejecutar formato, pruebas y análisis con el SDK Flutter configurado en `/home/codespace/flutter-sdk`.

## Estado técnico y actualización de dependencias — 2026-12-05

- Flutter 3.50.1 estable y Dart 3.14.0, fijados por `.idx/dev.nix`.
- Dependencias directas actualizadas a sus últimas versiones resolubles; se regeneró el código Freezed/JSON y se migraron los imports de Material/Cupertino a `material_ui` y `cupertino_ui`.
- Verificación actual: 24 pruebas Flutter aprobadas, análisis sin issues, build web exitoso y auditoría npm de las pruebas locales de Firestore sin vulnerabilidades reportadas.
- `flutter pub outdated` aún identifica 11 paquetes transitivos cuya última versión no es compatible con las restricciones de sus dependencias padres. No se forzaron overrides.

### Pendiente / no verificado

- Revisar compatibilidad de las reglas Firestore con datos históricos y obtener autorización antes de desplegarlas en `control-driver-flutter-26-03`. Las pruebas locales no equivalen a validar el backend real.
- La instalación del SDK Android y ADB no terminó en este workspace; no se verificó un build APK ni una prueba en teléfono. El perfilado móvil queda pospuesto hasta disponer del SDK y un dispositivo.
- Ejecutar la checklist de prueba real de `PROJECT_REVIEW.md` cuando haya dispositivo disponible.

## Punto 1 de Revision del Proyecto

**Estado:** Completado

- Se sustituyó el test plantilla por pruebas enfocadas en el tema, filtros de ingresos y gastos, jornadas duplicadas y proveedores sin usuario Firebase.
- Los proveedores de ingresos y gastos aceptan datos iniciales y un servicio opcional para facilitar pruebas sin conexión con Firebase.
- La creación de Firestore ahora ocurre de forma diferida y no bloquea escenarios de prueba o usuarios sin sesión.

## Punto 2 de Revision del Proyecto

**Estado:** Completado

- Los proveedores de ingresos y gastos mantienen `errorMessage` y normalizan errores de permisos, red y operaciones inesperadas.
- Las pantallas muestran un banner recuperable con acción de reintento.
- Las operaciones de agregar, actualizar y eliminar muestran errores mediante `SnackBar` y ya no presentan éxito prematuro.

## Punto 3 de Revision del Proyecto

**Estado:** Completado

- Los proveedores de vehículos, ingresos, gastos y plataformas ahora se reutilizan con `ChangeNotifierProxyProvider` en lugar de recrearse en cada cambio de autenticación.
- Cada proveedor admite `setUserId(String?)`, cancela la suscripción anterior y borra sus datos y estado de carga/error al cambiar de usuario o cerrar sesión.
- Los eventos tardíos de la sesión previa se ignoran para evitar que repongan datos obsoletos.
- `FirestoreService` inicializa Firebase de forma diferida, permitiendo probar el ciclo de vida de los proveedores con un servicio simulado.

## Punto 4 de Revision del Proyecto

**Estado:** Completado

- Las altas de vehículos, ingresos y gastos generan un ID cuando el modelo no trae uno y persisten ese mismo ID en el documento.
- Las actualizaciones y eliminaciones validan el ID antes de invocar Firestore y fallan explícitamente con `ArgumentError` si falta.
- Las pantallas de eliminación pasan el modelo al proveedor y muestran mensajes cuando no se puede completar la operación.
- Se añadieron pruebas para IDs generados y para operaciones bloqueadas cuando el documento no tiene un ID válido.

## Punto 5 de Revision del Proyecto

**Estado:** Pospuesto para el final

- El cambio requiere modificar `firestore.rules`, probar la matriz de permisos y publicar las reglas en el proyecto Firebase. No desplegar sin revisar y confirmar el proyecto destino.

## Punto 6 de Revision del Proyecto

**Estado:** Completado

- `AuthService` inicia en estado de carga y marca la autenticación como inicializada al recibir el primer evento de Firebase Auth.
- El servicio cancela su suscripción de autenticación al destruirse.
- Los errores comunes de autenticación se convierten en mensajes en español, sin exponer mensajes técnicos de Firebase.
- El router muestra una pantalla de carga mientras se resuelve la sesión inicial y después dirige a la ruta correspondiente.

## Punto 7 de Revision del Proyecto

**Estado:** Completado

- Los modelos de ingresos y gastos convierten explícitamente `DateTime` a `Timestamp` al guardar en Firestore y leen tanto `Timestamp` como fechas ISO-8601 existentes.
- `MaintenanceProvider` realiza lecturas y escrituras mediante `FirestoreService` en lugar de acceder directamente a `FirebaseFirestore`.
- Se añadieron pruebas de ida y vuelta para las fechas y de acceso a mantenimientos a través del servicio compartido.

## Punto 8 de Revision del Proyecto

**Estado:** Completado

- El motor analítico agrupa semanas de lunes a domingo y meses calendario; los históricos del gráfico incluyen mes y año.
- Los ingresos brutos solo incluyen jornadas completadas. Los gastos registrados de combustible y mantenimiento se descuentan del neto.
- Para insights, los gastos se prorratean por vehículo entre las jornadas completadas del mismo periodo; es una estimación porque los gastos no están vinculados a una jornada concreta.
- Los insights de días agrupan los netos prorrateados de cada jornada por día de semana. Las comparaciones mensuales agrupan el mismo mes calendario a través de distintos años.
- Se requieren al menos 3 jornadas por grupo; se informa el número de jornadas, los periodos comparados y un intervalo de confianza del 95% aproximado.
- Los filtros de 30 días incluyen hoy y excluyen fechas futuras. Los reportes del inicio y mensual comparten las mismas fórmulas de ingreso bruto, gastos y neto.
- Se añadieron pruebas analíticas de semanas que cruzan mes/año, prorrateo por vehículo, agregación por día/mes, tamaño mínimo de muestra y neto de jornadas completadas.

## Punto 9 de Revision del Proyecto

**Estado:** Completado

- La redirección de autenticación es síncrona y la política central permite login/registro públicamente, conserva la pantalla de carga durante la inicialización y protege el resto de rutas.
- `/vehicles` es la única ruta que construye la gestión de vehículos; `/add-vehicle` redirige allí para preservar enlaces antiguos.
- Se añadieron pruebas para sesión sin inicializar, usuario no autenticado y usuario autenticado.

## Punto 10 de Revision del Proyecto

**Estado:** Completado

- `.idx/dev.nix` fija el canal Nix `stable-26.11` y usa el paquete específico `pkgs.flutterPackages.v3_50`, correspondiente a Flutter 3.50.1 y Dart 3.14.0.
- Para restaurar dependencias manteniendo las versiones del lockfile, usar `flutter pub get --enforce-lockfile`; las actualizaciones de paquetes deben revisarse explícitamente.
- Se dejan los avisos informativos de APIs de Material obsoletas sin migración masiva; no impiden compilar ni ejecutar las pruebas.

## Pendiente

- El unico pendiente de `PROJECT_REVIEW.md` es el punto 5: revisar, probar y confirmar las reglas de Firestore y el proyecto Firebase destino antes de publicar cambios.
- Los puntos 1–4 y 6–10 estan completados; `PROJECT_REVIEW.md` refleja su estado y las comprobaciones realizadas.
