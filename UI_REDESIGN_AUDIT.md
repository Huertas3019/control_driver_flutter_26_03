# Auditoría visual para el rediseño de la app

**Fecha de revisión:** 2026-12-02
**Alcance:** lectura estática de tema, navegación, componentes compartidos y pantallas principales.
**Estado:** diagnóstico y propuesta; no se modificó código de la interfaz.

## Resumen

La app ya tiene una base visual reconocible: paleta azul, tipografía Inter, temas claro/oscuro y componentes glass reutilizados. La oportunidad principal no es empezar de cero, sino hacer que esos elementos formen un sistema consistente, legible y adaptable a móvil y web.


## Hallazgos

### 1. Los colores fijos no respetan de forma consistente el tema claro — Prioridad alta

**Fecha: 2026-12-02**

Hay tema claro y oscuro en `main.dart`, pero varias pantallas mantienen colores fijos como `Colors.white70`, grises claros y tonos azules definidos directamente. Por ejemplo, títulos y detalles en Informes usan blanco y las listas muestran algunos textos en grises claros. En tema claro, esos colores podrían perder contraste o no corresponder al fondo.

Referencias: [main.dart](./lib/main.dart), [reports_screen.dart](./lib/screens/reports/reports_screen.dart), [incomes_screen.dart](./lib/screens/incomes/incomes_screen.dart), [scaffold_with_nav_bar.dart](./lib/widgets/scaffold_with_nav_bar.dart).

**Recomendación:** usar `ColorScheme` y estilos del tema para texto, superficies, estados y navegación; verificar cada pantalla tanto en modo claro como oscuro.

### 2. La identidad visual está repartida entre el tema y estilos locales — Prioridad alta

**Fecha: 2026-12-02**

`main.dart` define colores, tipografía, tarjetas, campos, botones y diálogos, pero distintas pantallas vuelven a establecer colores, bordes, sombras y tamaños. Esto puede producir diferencias entre tarjetas, formularios, botones y estados equivalentes.

Referencias: [main.dart](./lib/main.dart), [glass_card.dart](./lib/widgets/glass/glass_card.dart), [home_screen.dart](./lib/screens/home/home_screen.dart), [vehicle_management_screen.dart](./lib/screens/vehicles/vehicle_management_screen.dart).

**Recomendación:** acordar y centralizar tokens de color, tipografía, espaciado, radios y elevación antes de rediseñar cada pantalla. Mantener excepciones visuales solo para estados o acciones que realmente deban destacarse.

### 3. El efecto glass se usa de forma extensa y animada — Prioridad media

**Fecha: 2026-12-02**

`GlassBackground` anima gradientes continuamente y aplica un desenfoque de fondo; `GlassCard` aplica `BackdropFilter` por tarjeta. Ambos componentes se reutilizan en varias pantallas y también en listas. El impacto visual y de rendimiento no se midió en dispositivos, pero esta combinación puede restar legibilidad o fluidez en equipos modestos.

Referencias: [glass_background.dart](./lib/widgets/glass/glass_background.dart), [glass_card.dart](./lib/widgets/glass/glass_card.dart), [incomes_screen.dart](./lib/screens/incomes/incomes_screen.dart), [expenses_screen.dart](./lib/screens/expenses/expenses_screen.dart).

**Recomendación:** conservar el glass como acento —por ejemplo, en una cabecera o tarjeta destacada— y preferir superficies opacas o blur reducido en filas y contenido denso. Comparar el resultado visual antes de retirar la identidad actual.

### 4. Inicio concentra muchas secciones en una sola columna — Prioridad media

**Fecha: 2026-12-02**

El panel reúne saludo, alertas, jornada activa, selector de vehículo, aviso de combustible, resumen financiero, acceso a informes y gráficos en un `SingleChildScrollView`. La información es útil, pero su jerarquía puede competir y exige bastante desplazamiento.

Referencia: [home_screen.dart](./lib/screens/home/home_screen.dart).

**Recomendación:** priorizar la acción inmediata del conductor y el resumen del periodo; agrupar acciones secundarias y separar visualmente alertas, métricas e informes. En pantallas anchas, aprovechar un diseño de columnas en lugar de estirar la misma lista vertical.

### 5. La navegación inferior está pensada para una sola distribución — Prioridad media

**Fecha: 2026-12-02**

La navegación usa cinco destinos en una `BottomNavigationBar` con fondo y blur fijos. No encontré una adaptación explícita para tablet o escritorio; en esos tamaños, una navegación lateral o un contenido con ancho máximo podría aprovechar mejor el espacio.

Referencia: [scaffold_with_nav_bar.dart](./lib/widgets/scaffold_with_nav_bar.dart).

**Recomendación:** mantener navegación inferior en móvil y evaluar `NavigationRail` o una alternativa adaptativa en tamaños amplios. Alinear sus colores con el tema en ambos modos.

### 6. Las pantallas de autenticación no comparten las mismas restricciones de ancho — Prioridad media

**Fecha: 2026-12-02**

La pantalla de registro que aparece en el router y la de login no limitan explícitamente el ancho del formulario. Existe una pantalla de registro alternativa con ancho máximo, pero no es la que construye la ruta activa. En web, los campos podrían quedar demasiado extendidos.

Referencias: [app_router.dart](./lib/routing/app_router.dart), [login_screen.dart](./lib/screens/auth/login_screen.dart), [register_screen.dart](./lib/screens/auth/register_screen.dart), [signup_screen.dart](./lib/screens/auth/signup_screen.dart).

**Recomendación:** unificar las pantallas de autenticación activas y limitar el ancho del formulario con un patrón compartido que siga siendo fluido en móvil.

### 7. Hay pantallas duplicadas que conviene aclarar antes de rediseñar — Prioridad baja

**Fecha: 2026-12-02**

La búsqueda de referencias indica que [screens/home_screen.dart](./lib/screens/home_screen.dart) y [signup_screen.dart](./lib/screens/auth/signup_screen.dart) no son las pantallas usadas por el router. Tener versiones alternativas puede confundir futuras modificaciones y generar trabajo visual en un archivo que no afecta la navegación actual.

**Recomendación:** confirmar si son archivos obsoletos y, si corresponde, retirarlos en una tarea separada. No borrarlos como parte del rediseño sin verificar su uso fuera del router.

### 8. Pocas acciones de icono tienen ayudas explícitas de accesibilidad — Prioridad media

**Fecha: 2026-12-02**

La búsqueda encontró pocos `tooltip` y no encontró etiquetas `Semantics` explícitas en las pantallas. Acciones representadas solo por iconos —como agregar, editar o eliminar— deberían tener nombres accesibles y, cuando corresponda, ayudas visibles al mantener el cursor.

Referencias: [vehicle_management_screen.dart](./lib/screens/vehicles/vehicle_management_screen.dart), [platform_management_screen.dart](./lib/screens/platforms/platform_management_screen.dart), [scaffold_with_nav_bar.dart](./lib/widgets/scaffold_with_nav_bar.dart).

**Recomendación:** agregar tooltips y etiquetas semánticas a controles cuyo propósito no quede claro para lectores de pantalla o usuarios de web.

## Propuesta de trabajo

1. **Fecha: 2026-12-02 — Dirección visual acordada.** Estilo minimalista claro, con superficies limpias y acentos azules; reducir el glass y reservar transparencias/desenfoque para elementos destacados. Mantener una jerarquía clara, legibilidad en ambos temas y adaptación a móvil/web.
2. **Fecha: 2026-12-02 — Sistema visual centralizado.** Se extrajeron los temas claro/oscuro y los tokens compartidos de color, espaciado y radios a `lib/theme/app_theme.dart`; `main.dart` consume el tema compartido. Pendiente aplicar gradualmente esos tokens a estilos locales durante el prototipado.
3. **Fecha: 2026-12-02 — Prototipo de Inicio implementado.** Se simplificó la cabecera, se reemplazaron los efectos glass de Inicio e informes embebidos por superficies del tema, se adaptó el panel a una columna en móvil y dos columnas en pantallas anchas, y se armonizó el color de la navegación inferior. Se conservaron los cálculos y destinos existentes.
4. **Fecha: 2026-12-02 — Extender y validar (completado).** Se aplicó el patrón aprobado a ingresos, gastos, vehículos, plataformas, mantenimiento, informes y ajustes. Informes reutiliza los widgets compartidos de Inicio para evitar duplicar el resumen y los gráficos; Análisis Avanzado usa superficies del tema, textos adaptativos y métricas que se reorganizan en pantallas estrechas. Se mantuvieron acciones, filtros y cálculos.
5. **Fecha: 2026-12-05 — Validación web completada; móvil pospuesto.** El usuario confirmó que la interfaz funciona y que la navegación de regreso de Mantenimiento se comporta correctamente. Se cubren automáticamente contraste WCAG AA, texto al 200% en 360 px, semántica de los cinco destinos y regreso de Mantenimiento desde los dos flujos. El perfilado y la prueba en dispositivo móvil se posponen hasta que haya un teléfono y el SDK Android estén disponibles.

**Estado de los puntos 1–4:** completados el 2026-12-02. **Punto 5:** validado en web; el usuario confirmó que la app funciona. El perfilado en móvil se pospone hasta que el SDK y un dispositivo estén disponibles para una prueba real. Validación automática actualizada el 2026-12-05: 24 pruebas aprobadas, análisis sin errores ni avisos y compilación web exitosa.

## Registro de cambios de este documento

- **2026-12-02:** creación de la auditoría visual y propuesta inicial. No se modificaron archivos de código ni se ejecutaron cambios visuales.
- **2026-12-02:** se registró la dirección minimalista clara, reduciendo el glass a acentos visuales. No se modificó código de la interfaz.
- **2026-12-02:** se centralizaron temas claro/oscuro y tokens base en `lib/theme/app_theme.dart`; `lib/main.dart` ahora consume `AppTheme`. Se conservaron los estilos locales de las pantallas para tratarlos al prototipar.
- **2026-12-02:** se implementó el prototipo minimalista de Inicio en `lib/screens/home/home_screen.dart` y `lib/screens/home/reports_widgets.dart`, y se adaptaron los colores de `lib/widgets/scaffold_with_nav_bar.dart` al tema. Se mantuvieron los cálculos y acciones existentes. `flutter test` (20 pruebas), `flutter analyze --no-fatal-infos` y `flutter build web --no-pub` finalizaron correctamente; el análisis conserva 29 avisos informativos de Material.
- **2026-12-02:** se extendió el rediseño a ingresos, gastos, vehículos, plataformas, mantenimiento, informes y ajustes. Se sustituyeron fondos glass y colores fijos por superficies y colores del tema; Informes reutiliza `ReportsWidgets` y Análisis Avanzado adopta tarjetas adaptables para ambos temas y anchos. Se conservaron acciones, filtros y cálculos. Validación: `dart format` en los archivos modificados, 20 pruebas aprobadas, análisis sin errores (29 avisos informativos), compilación web exitosa y `git diff --check` limpio. Queda pendiente la inspección visual real indicada en el punto 5.
- **2026-12-04:** el usuario confirmó que los modos claro y oscuro se ven bien y que la app se ve bien después del hot reload en el puerto 3001. Al revisar contraste se encontró que el texto blanco de los botones primarios no llegaba a WCAG AA; se ajustaron los azules a `#006BA6` y `#0277BD`, con ratios medidos de 5.75:1 y 4.80:1. Los filtros de Análisis Avanzado ahora hacen wrap y se agregó una prueba a 360 px con escala de texto 2x. Otra prueba verifica nombres accesibles, rol de botón y acciones de foco/activación de los cinco destinos del menú. Validación final: 23 pruebas aprobadas, análisis sin errores (29 avisos informativos) y preview HTTP 200; el build web se había completado tras los cambios de interfaz. Pendiente: verificación manual con teclado/lector de pantalla y perfilado de fluidez en dispositivo real, no disponible en este entorno.
- **2026-12-04:** se añadieron tooltips «Volver» a los botones de regreso en Ajustes, Vehículos, Plataformas, Gastos, Ingresos, Informes y Registro. Validación: 23 pruebas aprobadas, análisis sin errores (29 avisos informativos), compilación web exitosa y `git diff --check` limpio. La compilación mostró un aviso de dry run de Wasm, pero completó correctamente. No se verificaron todavía teclado/lector de pantalla ni rendimiento en dispositivo real.
- **2026-12-04:** a partir de la revisión del usuario, se confirmó que Mantenimiento no tenía botón de regreso. Se añadió en sus dos estados; vuelve a la pantalla previa cuando se abrió desde Inicio y navega a Inicio cuando se llega desde la pestaña inferior. La prueba widget cubre ambos casos. Validación: 24 pruebas aprobadas, análisis sin errores (29 avisos informativos) y `git diff --check` limpio.
- **2026-12-04:** el usuario probó la app en el preview 3002 y confirmó que la navegación de regreso de Mantenimiento funciona. La verificación con teclado/lector de pantalla y el perfilado en un dispositivo real siguen pendientes.
- **2026-12-04:** el usuario pidió posponer el perfilado móvil hasta que la app esté lista para una prueba real. El siguiente paso disponible es verificar navegación y nombres accesibles con teclado/lector de pantalla en la versión web.
- **2026-12-05:** el usuario confirmó que la interfaz funciona. Se actualizaron dependencias directas y se migraron los imports de Material/Cupertino a los paquetes actuales. La compilación web y las 24 pruebas pasan; el análisis no informa errores ni avisos. El perfilado en teléfono queda pospuesto porque el SDK Android no se pudo instalar en este workspace.
