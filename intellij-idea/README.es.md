# IntelliJ IDEA (versión gratuita) - configuración ligera

[English](README.md) · **Español**

Guía rápida para usar IntelliJ IDEA con poco consumo de recursos y control estricto de los plugins activos. Solo documentación: `Sync-DotLink` no despliega nada de aquí, y el bootstrap no instala IntelliJ.

Verificado contra la documentación de JetBrains (ayuda de 2026.2 / 2026.3) y contra un IDEA 2026.2.0.1 instalado (build 262.8665.337) en una máquina Windows. Los elementos marcados "(sin verificar)" vienen de resúmenes de búsqueda o son mi propio criterio, no una afirmación de JetBrains. Los nombres de menús y ajustes se dejan en inglés, como aparecen en la interfaz.

## Script: `disable-plugins.ps1`

Añade grupos de IDs de plugins incluidos a `<config dir>/disabled_plugins.txt` (el directorio de config `IntelliJIdea*` más reciente, salvo que se pase `-ConfigDir`). Solo añade IDs, nunca quita los tuyos. El IDE tiene que estar cerrado. El archivo anterior se copia al directorio de copias de seguridad de `application.properties` (subcarpeta `<timestamp>/`).

| Comando | Acción |
| --- | --- |
| `pwsh intellij-idea/disable-plugins.ps1 -List` | Muestra los grupos, sus IDs y cuáles son los de por defecto |
| `pwsh intellij-idea/disable-plugins.ps1 -WhatIf` | Vista previa de los grupos por defecto |
| `pwsh intellij-idea/disable-plugins.ps1` | Desactiva los grupos por defecto: `keymaps`, `trainer`, `remote-dev`, `ml`, `quality` |
| `pwsh intellij-idea/disable-plugins.ps1 -Groups javascript,css,gradle` | Desactiva los grupos que nombres (también: `ai-agents`, `app-servers`) |
| `pwsh intellij-idea/disable-plugins.ps1 -Restore <file>` | Restaura el archivo anterior |

En el siguiente arranque el IDE avisa si un plugin activo depende de uno que desactivaste. Vuelve a activar plugins sueltos desde `Settings > Plugins`.

## Lista rápida (lo de más impacto primero)

1. Instala el **IntelliJ IDEA unificado** (un solo instalador, 2025.3+). No instales el antiguo build "Community". Ver [Qué significa "gratis" ahora](#qué-significa-gratis-ahora).
2. **Rechaza o termina la prueba de 30 días de Ultimate** si quieres un comportamiento solo gratuito: `Help > Manage Subscription`. Data sharing y Full Line completion dependen de Ultimate (ver abajo).
3. **Marca `target/` (y cualquier carpeta generada/de salida) como Excluded**: clic derecho > `Mark Directory as > Excluded`. Importador de Maven: marca **Exclude build directory**.
4. **Descarga los módulos** que no estás tocando en repos multimódulo: clic derecho en el módulo > `Load/Unload Modules`.
5. **Desactiva la sincronización automática de Maven**: `Settings > Build, Execution, Deployment > Build Tools` (opción Auto-sync), sincroniza a mano desde la ventana de herramientas de Maven.
6. **Desactiva los plugins incluidos que nunca usas** (stack JS/web, Docker/Kubernetes, desarrollo remoto, Gradle si solo usas Maven, keymaps...): `Settings > Plugins > Installed`. Ver la [tabla de plugins](#plugins).
7. **Deja `-Xmx` en el valor de fábrica** (2048m en 2026.2) hasta que el indicador de memoria o el aviso de poca memoria digan otra cosa; entonces `Help > Change Memory Settings`.
8. **Añade el indicador de memoria**: clic derecho en la barra de estado > Memory Indicator.
9. **Desactiva la inspección Spelling**: `Settings > Editor > Inspections > Proofreading > Spelling`.
10. **Desactiva los inlay hints**: `Settings > Editor > Inlay Hints`, o la acción `Toggle Inlay Hints Globally`.
11. **No instales/actives AI Assistant** (no viene incluido; desactivado por defecto). Añade un archivo `.noai` vacío en la raíz de los proyectos si quieres que esté desactivado del todo.
12. **Antivirus**: excluye la instalación del IDE, `%LOCALAPPDATA%\JetBrains` y los directorios de proyectos/`.m2`. Necesita admin (admin). Ver [Windows](#particularidades-de-windows-y-linux).
13. **Mantén los proyectos y `~/.m2` en un SSD local**, no en una unidad de red (requisitos del sistema de JetBrains: 3,5 GB de disco, SSD recomendado).
14. **Linux**: sube `fs.inotify.max_user_watches` si el IDE avisa del límite de watches (admin).
15. **Mide antes y después**: `Help > Diagnostic Tools > Activity Monitor`. Ver [Diagnóstico](#diagnóstico).
16. **Alivio temporal**: `File > Power Save Mode` (detiene las inspecciones y el análisis en segundo plano; no está pensado para uso permanente).

## Qué significa "gratis" ahora

| Hecho | Detalle | Fuente |
|---|---|---|
| Producto | Community y Ultimate se unieron en un **IntelliJ IDEA unificado** a partir de **2025.3**; un solo instalador, una sola línea de actualizaciones | ayuda: single-distribution, FAQ |
| Última versión | **2026.3** (título de la página de novedades; un registro de releases indica 2026-11-05). 2026.2 salió el 2026-07-16, parche 2026.2.2 visto en septiembre de 2026 | jetbrains.com/idea/whatsnew, `product-info.json` |
| Gratis, sin activación | Núcleo de Java/Kotlin (todas las funciones del antiguo Community), resaltado de sintaxis básico para Spring/Jakarta EE/Thymeleaf, asistente de proyectos Spring Boot, conexiones a BD + vista de esquema + autocompletado SQL según el esquema, soporte completo del lenguaje SQL, Ktor, API de LSP, soporte de esquemas HELM, integración con Kubernetes, soporte de lenguajes no JVM | FAQ, ayuda |
| Suscripción (Ultimate) | Herramientas completas de Spring, ecosistema/tecnologías JVM completos más allá de Java/Kotlin, herramientas de datos integradas, IntelliJ Profiler, HTTP Client, asistencia de IA, otras funciones avanzadas | FAQ |
| Prueba | La prueba de 30 días de Ultimate empieza sola en la primera instalación; al terminar se apagan las funciones avanzadas, el núcleo sigue gratis. Termínala antes en `Help > Manage Subscription` | FAQ |
| Sin documentar | Si Quarkus, Micronaut, JSP y el desarrollo remoto son gratis: el FAQ no lo dice. Un resumen independiente dice que Quarkus/Micronaut/JSP no eran gratis en 2025.3 pero estaba previsto (sin verificar para 2026.3) | FAQ, resumen de búsqueda |
| Descarga | https://www.jetbrains.com/idea/download/ , Toolbox App, o actualización desde el IDE. También existe un build de código abierto en GitHub (solo el núcleo, admite plugins del Marketplace) | FAQ, ayuda |

Para un proyecto tipo Spring en la versión gratuita: espera solo soporte a nivel de editor (resaltado, asistente). La navegación/inspecciones completas de Spring son de Ultimate.

## Memoria y JVM

| Ajuste | Dónde | Por qué |
|---|---|---|
| Heap del IDE (`-Xmx`) | `Help > Change Memory Settings` -> Save and Restart | Edita `-Xmx`; necesita reiniciar. El aviso de poca memoria salta cuando el heap libre después de un GC está por debajo del 5 % del máximo |
| Indicador de memoria | Clic derecho en la barra de estado | Muestra el heap usado; decide `-Xmx` según el uso real |
| Opciones de VM propias | `Help > Edit Custom VM Options` | Ajuste por usuario; el archivo por defecto de `<IDE_HOME>\bin` se reemplaza al actualizar, no lo edites |
| Archivo vmoptions de usuario (Windows) | `%APPDATA%\JetBrains\IntelliJIdea<ver>\idea64.exe.vmoptions` | Visto en una instalación real de 2026.2 |
| Archivo vmoptions de usuario (Linux) | `~/.config/JetBrains/IntelliJIdea<ver>/idea64.vmoptions` | Directorio de config según la documentación de JetBrains; el nombre del archivo sigue al archivo por defecto `idea64.vmoptions` |
| vmoptions por defecto (Windows) | `<IDE_HOME>\bin\idea64.exe.vmoptions` | Referencia de solo lectura |
| Sobrescritura por entorno | `IDEA_VM_OPTIONS` | Sobrescribe la copia por defecto y la del directorio de config; úsalo cuando el directorio de config no se pueda escribir |
| Heap inicial | `-Xms` | Documentación: normalmente más o menos la mitad de `-Xmx` |
| Proporción joven/vieja | `-XX:NewRatio` | Documentación: proporción de 2-4 en la mayoría de los casos; `1` si abres muchos archivos / cambias de proyecto a menudo |
| Heap del proceso de build | `Settings > Build, Execution, Deployment > Compiler > Shared build process heap size` | Separado del heap del IDE |
| Heap/JDK del importador de Maven | `Settings > Build, Execution, Deployment > Build Tools > Maven > Importing` | VM del importador por defecto `-Xmx512m`; el JDK por defecto es el JRE interno del IDE |
| IDE gestionado por Toolbox | Toolbox > engranaje en el IDE > Settings > Configuration > Maximum heap size | Toolbox escribe sus propias entradas en el mismo archivo vmoptions |

Valores de fábrica en 2026.2 (leídos del archivo real): `-Xms128m`, `-Xmx2048m`, `-XX:ReservedCodeCacheSize=512m`, `-XX:CICompilerCount=2`, `-XX:+UseCompactObjectHeaders`, `-XX:+HeapDumpOnOutOfMemoryError`. El IDE se ejecuta sobre el JetBrains Runtime (JBR) incluido; `product-info.json` exige Java 25 para el IDE, así que no usa tu Temurin de mise.

Recomendación (criterio propio, sin verificar como afirmación de JetBrains): cambia solo `-Xmx` (y opcionalmente `-Xms`/`NewRatio` según la documentación de arriba). No pegues listas de flags de GC/JIT de blogs; el archivo de fábrica ya los ajusta y la documentación de JetBrains aconseja contactar con Soporte antes de cambios de bajo nivel, porque unas opciones malas pueden impedir que el IDE arranque. Bajar `-Xmx` por debajo del valor de fábrica cambia poco ahorro por más trabajo del GC.

Si el IDE no arranca después de una mala edición: borra el archivo vmoptions propio, o apunta `IDEA_VM_OPTIONS` a una copia buena.

## Plugins

Cómo funciona:

| Hecho | Dónde |
|---|---|
| Los plugins incluidos se pueden desactivar, no desinstalar | `Settings > Plugins > Installed` -> seleccionar -> Disable |
| Desactivar de una vez todos los plugins instalados a mano | Menú del engranaje de Plugins > `Disable All Downloaded Plugins` |
| Reinicio al desactivar | La documentación no lo dice. La plataforma admite carga/descarga dinámica desde 2020.1, pero el IDE pide reiniciar si la descarga falla. Espera el aviso a veces |
| Lista de desactivados en disco | `<config dir>\disabled_plugins.txt` (un ID de plugin por línea). La documentación no describe el archivo; visto en una instalación real. Edítalo con el IDE cerrado |
| Lista de plugins del último arranque | `<config dir>\bundled_plugins.txt` (nombre\|categoría) |
| Reanálisis | Activar/desactivar plugins vuelve a lanzar el análisis del proyecto (indexación) |

Directorio de config: Windows `%APPDATA%\JetBrains\IntelliJIdea<ver>`; Linux `~/.config/JetBrains/IntelliJIdea<ver>`.

Plugins incluidos candidatos a desactivar para trabajo backend con Maven/Java. Los IDs son del paquete de Ultimate 2026.2 de una instalación real. No se verificó cuáles se cargan realmente en modo gratuito. "Seguro" es mi criterio: el IDE avisa cuando otro plugin activo depende del que desactivas.

| Plugin (ID) | Hace | Veredicto |
|---|---|---|
| Stack de JavaScript: `JavaScript`, `NodeJS`, `JavaScriptDebugger`, `Karma`, `intellij.javascript.eslint`, `intellij.prettierJS`, `intellij.webpack`, `intellij.vitejs`, `intellij.nextjs`, `com.intellij.react`, `org.jetbrains.plugins.vue`, `AngularJS`, `JSIntentionPowerPack`, `tslint`, `jshint`, `com.intellij.plugins.webcomponents`, `org.jetbrains.plugins.node-remote-interpreter` | Herramientas de JS/TS | Desactívalo si no haces frontend en IDEA |
| Estilos: `com.intellij.css`, `org.jetbrains.plugins.sass`, `org.jetbrains.plugins.less`, `org.intellij.plugins.postcss`, `com.intellij.stylelint`, `com.intellij.tailwindcss` | Herramientas de CSS | Desactívalo (conserva CSS solo si editas estilos de Thymeleaf) |
| Desarrollo remoto: `com.jetbrains.gateway`, `com.jetbrains.remoteDevServer`, `com.jetbrains.remoteDevelopment`, `com.jetbrains.station`, `org.jetbrains.plugins.remote-run`, `org.jetbrains.plugins.docker.gateway`, `intellij.platform.ijent.bundledBinaries` | Backend del IDE remoto | Desactívalo si nunca usas el desarrollo remoto de JetBrains |
| Despliegue: `Docker`, `Tomcat`, `JBoss`, `com.intellij.kubernetes`, `com.intellij.javaee.app.servers.integration`, `com.jetbrains.plugins.webDeployment`, `org.jetbrains.plugins.wsl.remoteSdk` (desactívalo solo si no hay SDKs de WSL) | Servidores de aplicaciones, contenedores, despliegue por SFTP | Desactiva lo que no uses; conserva Docker si usas la vista Services con contenedores |
| Gradle: `org.jetbrains.plugins.gradle`, `org.jetbrains.idea.gradle.dsl`, `com.android.tools.gradle.dcl`, `com.intellij.gradle` | Importación/DSL de Gradle | Desactívalo si solo usas Maven; consérvalo si algún proyecto usa Gradle |
| Keymaps: `com.intellij.plugins.eclipsekeymap`, `com.intellij.plugins.netbeanskeymap`, `com.intellij.plugins.visualstudiokeymap` | Keymaps alternativos | Seguro |
| Migración: `org.jetbrains.idea.eclipse` | Importación de proyectos de Eclipse | Seguro salvo que importes proyectos de Eclipse |
| Cobertura/calidad: `Coverage`, `org.jetbrains.qodana`, `org.jetbrains.security.package-checker` | Ejecutor de cobertura, Qodana, comprobación de vulnerabilidades de paquetes | Conserva Coverage si ejecutas cobertura; Qodana y package-checker, seguros |
| ML local: `org.jetbrains.completion.full.line`, `com.intellij.searcheverywhere.ml` | Modelo local de Full Line completion; ordenación por ML en Search Everywhere | Seguro. Full Line es solo de Ultimate según la documentación; desactivarlo puede afectar también a AI Assistant si está instalado |
| IA/agentes: `com.intellij.mcpServer`, `intellij.debuggerMcp`, `com.intellij.platform.acp` | Servidor MCP, protocolo de cliente de agentes | Seguro si no usas ninguna integración con agentes |
| Aprendizaje: `training` | IDE Features Trainer | Seguro |
| Sync/cercano a telemetría: `com.intellij.settingsSync` | Settings Sync | Seguro si no sincronizas los ajustes |
| Web/microservicios: `com.intellij.swagger`, `com.jetbrains.restClient`, `com.intellij.microservices.ui`, `com.intellij.microservices.jvm`, `intellij.grid.*`, `com.intellij.database` | OpenAPI, cliente HTTP, vistas de endpoints, herramientas de BD | Opcional; conserva `com.intellij.database` si usas la ventana de herramientas Database. Desactivar `microservices.jvm` puede quitar las vistas de endpoints de Spring (sin verificar) |
| Otros frameworks: `com.intellij.quarkus`, `com.intellij.micronaut`, `com.intellij.jsp`, `com.intellij.freemarker`, `com.intellij.velocity`, `com.intellij.cdi`, `com.intellij.javaee.*`, `org.jetbrains.plugins.javaFX`, `com.intellij.compose`, `intellij.ktor` | Frameworks que no usas | Desactiva los que no estén en tu stack; conserva `com.intellij.persistence`/JPA solo si usas las herramientas de JPA |
| Varios: `com.jetbrains.sh` (scripts de shell), `org.jetbrains.plugins.textmate`, `idea.plugin.protoeditor`, `com.intellij.mermaid`, `com.intellij.cron`, `org.toml.lang`, `com.intellij.jsonpath`, `org.intellij.groovy.*` | Soporte de lenguajes | Desactiva lo que nunca edites. `org.jetbrains.plugins.terminal`: desactívalo si siempre usas WezTerm/tmux |
| `com.jetbrains.performancePlugin` | Necesario para `Profile Slow Startup` | Consérvalo mientras diagnosticas |
| De terceros instalados (ejemplos vistos desactivados en una instalación real): GitHub Copilot, AWS Toolkit, Azure Toolkit, telemetría de Red Hat | Plugins del Marketplace | Mantenlos desactivados salvo que los necesites; ejecutan servicios en segundo plano y algunos envían su propia telemetría (los ajustes del IDE no controlan la telemetría de los plugins) |

NO desactivar (núcleo de backend Java/Maven):

| Plugin (ID) | Por qué |
|---|---|
| `com.intellij.java` (Java), `com.intellij.java.ide`, `intellij.java.aetherDependencyResolver.plugin` | Soporte del lenguaje Java |
| `org.jetbrains.idea.maven`, `org.jetbrains.idea.reposearch` | Integración con Maven y búsqueda de dependencias |
| `Git4Idea` (Git), `intellij.git.commit.modal`, `intellij.vcs.split.plugin` | Integración con Git |
| `lombok` (aparece como "Lombook Plugin" en `bundled_plugins.txt`, con la ortografía de JetBrains; categoría JVM Frameworks) | Soporte de Lombok; activa también el procesamiento de anotaciones para Lombok/MapStruct (ruta no verificada en esta investigación: `Settings > Build, Execution, Deployment > Compiler > Annotation Processors`) |
| `JUnit`, `intellij.testRunner.plugin`, `TestNG-J` (TestNG solo si lo usas) | Ejecutores de tests |
| `org.jetbrains.plugins.yaml`, `com.intellij.properties`, `HtmlTools`, `org.editorconfig.editorconfigjetbrains` | `application.yml`/`.properties`, XML/HTML, EditorConfig |
| `org.jetbrains.java.decompiler`, `ByteCodeViewer` | Navegar dentro de archivos de clase |
| `org.jetbrains.kotlin` | Muchos otros plugins dependen de él; desactivarlo es arriesgado salvo que el IDE confirme que no hay dependientes |
| `org.intellij.plugins.markdown` | Vista previa de README/documentación (desactívalo solo si nunca abres Markdown) |
| Plugins de Spring (`com.intellij.spring*`) | Consérvalos si tu licencia/prueba incluye las herramientas de Spring; inútiles pero inofensivos de desactivar si solo usas la versión gratuita (sin verificar cuáles se cargan) |

## Indexación / análisis del proyecto

Desde 2025.3 JetBrains llama a la indexación "project analysis". El escaneo no se puede pausar; el análisis se puede pausar y reanudar desde el diálogo Processes (clic en la barra de progreso de la barra de estado).

| Ajuste | Dónde | Por qué |
|---|---|---|
| Excluir carpeta | clic derecho > `Mark Directory as > Excluded` | La indexación, el autocompletado y las inspecciones la omiten; úsalo para `target/`, `node_modules`, `dist`, salida generada |
| Excluir por patrón de nombre | `Settings > Editor > File Types > Ignored Files and Folders` | Omite logs y artefactos en todas partes |
| Forzar texto plano | `Override File Type` en un archivo | Excluye un archivo grande de la indexación |
| Descargar módulos | clic derecho en el módulo > `Load/Unload Modules` | Los módulos descargados no se indexan ni se compilan (atención a errores de compilación por dependencias entre módulos) |
| Maven: excluir el directorio de build | `Settings > Build, Execution, Deployment > Build Tools > Maven > Importing` | `Exclude build directory`: omite `target` al importar |
| Maven: fuentes generadas | la misma página | La detección automática busca en `target/generated-sources`; la salida de MapStruct/Lombok vive ahí, mantén la detección activada |
| Maven: descarga automática | la misma página | `Automatically download` fuentes/documentación/anotaciones; desactívalo para ahorrar ancho de banda y tiempo |
| Índices compartidos | `Settings > Tools > Shared Indexes` (necesita el plugin "Shared Indexes" para índices de proyecto) | El IDE trae índices compartidos precompilados para los tres JDK LTS más recientes. Los nombres de las opciones de descarga de librerías de Maven no se verificaron para 2026.x. `File > Invalidate Caches > Invalidate downloaded shared indexes` para reiniciarlos |
| Límite de archivos grandes | `Help > Edit Custom Properties`: `idea.max.intellisense.filesize=2500` (KB, por defecto) | Por encima del límite la asistencia de código se apaga; bajarlo ahorra memoria |
| Archivo máximo que se puede abrir | `idea.max.content.load.filesize=20000` (KB, por defecto) | Límite duro de apertura |
| Volver a ejecutar el análisis | `File > Invalidate Caches` | Arregla índices corruptos/obsoletos |
| Power Save Mode | `File > Power Save Mode` | Apaga las inspecciones y el análisis en segundo plano, los code vision hints y el autocompletado automático; la navegación/refactorización/VCS siguen funcionando |

## Inspecciones y trabajo en segundo plano

| Ajuste | Dónde | Por qué |
|---|---|---|
| Nivel de resaltado por archivo | widget de inspecciones, arriba a la derecha del editor | `None` / `Syntax` / `All Problems` |
| Reducir el perfil de inspecciones | `Settings > Editor > Inspections` | Desmarca lo que no necesites |
| Ejecutar el análisis solo antes del commit | Opciones de commit | Pospone el análisis |
| Ortografía | `Settings > Editor > Inspections > Proofreading > Spelling` | Desactivado = sin comprobación de erratas sobre la marcha |
| Gramática de los mensajes de commit | `Settings > Editor > Natural Languages > Grammar and Style > Scope` -> desmarca "Commit messages" | Comprobaciones de Grazie |
| Ortografía en proyectos nuevos | `File > New Projects Setup > Settings for New Projects > Editor > Inspections` | Se aplica a los proyectos que abras después |
| Inlay hints | `Settings > Editor > Inlay Hints`; acción `Toggle Inlay Hints Globally` | Menos cálculos en el editor |
| Code vision (usos/herederos) | `Settings > Editor > Inlay Hints > Code vision` (ruta deducida, no está en la página que leí) | Se oculta automáticamente en Power Save Mode |
| Sincronización automática de Maven | `Settings > Build, Execution, Deployment > Build Tools` (Auto-sync / "Any changes" frente a solo externos) | Evita volver a sincronizar en cada edición de `pom.xml` |
| Sincronizar al recibir el foco | `Settings > Appearance & Behavior > System Settings` -> `Sync files on frame activation` | Mantenlo ACTIVADO cuando Neovim edita el mismo árbol, para que sus cambios aparezcan al hacer alt-tab. Desactivarlo ahorra un refresco del VFS por cada foco, pero entonces necesitas `File > Reload All from Disk` |
| Guardar al perder el foco / Autoguardado | la misma página | Menos escrituras/recompilaciones |
| Delegar el build | `Settings > Build, Execution, Deployment > Build Tools > Maven > Runner` -> delegar en Maven | El builder por defecto del IDE es más rápido para Java puro (incremental). Delega solo para una salida de build personalizada |
| Segundo plano del VCS | `Settings > Version Control` (no verificado aquí) | Reduce el refresco de estado en segundo plano si va lento en repos enormes |

## Telemetría, red, IA

| Elemento | Dónde | Por qué / estado |
|---|---|---|
| Data sharing | `Settings > Appearance & Behavior > System Settings > Data Sharing` | Builds de release: recopilación desactivada por defecto excepto "Send error reports to JetBrains automatically" (activado). Opciones: informes de errores, estadísticas de uso anónimas, datos detallados relacionados con el código (uso de IA). JetBrains afirma que la recopilación de datos de uso no se puede activar sin una suscripción Ultimate. Desmarca los informes de errores. La telemetría propia de los plugins no está cubierta |
| Búsqueda de actualizaciones del IDE | `Settings > Appearance & Behavior > System Settings > Check IDE updates` (opción listada ahí) | Las actualizaciones las controlas tú; versión fijada por Toolbox o por instalación manual |
| Toolbox App frente a independiente | Engranaje de Toolbox | Toolbox gestiona las actualizaciones/vmoptions y añade `-Dide.managed.by.toolbox`; el zip/instalador independiente evita la app extra en segundo plano. Los dos funcionan |
| AI Assistant | No incluido, desactivado por defecto (documentación de 2026.2) | `Disable Permanently via Plugin` en el widget de IA, o desinstalarlo en `Settings > Plugins > Installed`. Un archivo `.noai` vacío en la raíz del proyecto = desactivado para ese proyecto. Bloquea `api.jetbrains.ai` y `api.app.prod.grazie.aws.intellij.net` para cortar la red. No está confirmado si el nivel AI Free está disponible para el IDEA unificado gratuito |
| Full Line completion (modelo local) | `Settings > Editor > General > Code Completion > Inline` -> desmarca "Enable inline completion using language models"; o desactiva el plugin `org.jetbrains.completion.full.line` | Documentación: necesita Ultimate; los modelos de Java/Kotlin vienen con el IDE; se ejecuta en local; necesita AVX2 o se apaga solo. Uso de memoria no documentado |
| Ordenación por ML en Search Everywhere | plugin `com.intellij.searcheverywhere.ml` | Desactívalo en los plugins |
| Code With Me | Plugin, en retirada | JetBrains: separado de los IDEs, 2026.1 es la última versión con soporte oficial, el relay se apaga en el primer trimestre de 2027. El desarrollo remoto no se ve afectado |
| IDE Features Trainer / consejos | plugin `training` | Desactiva el plugin; los consejos de la pantalla de bienvenida son cosméticos |
| Rutas propias para las cachés | `Help > Edit Custom Properties` -> `idea.system.path`, `idea.config.path`, `idea.plugins.path`, `idea.log.path` | Mueve las cachés a otra unidad |

## Particularidades de Windows y Linux

| Elemento | Detalle |
|---|---|
| Directorio de config (Win) | `%APPDATA%\JetBrains\IntelliJIdea<ver>` |
| Cachés/sistema/logs (Win) | `%LOCALAPPDATA%\JetBrains\IntelliJIdea<ver>` (`\log`) |
| Config (Linux) | `~/.config/JetBrains/IntelliJIdea<ver>` |
| Cachés/logs (Linux) | `~/.cache/JetBrains/IntelliJIdea<ver>` (`/log`) |
| Plugins (Linux) | `~/.local/share/JetBrains/IntelliJIdea<ver>` |
| Aviso de Defender | El IDE ofrece excluir las carpetas del IDE y de los proyectos del análisis en tiempo real de Microsoft Defender. El modo automático muestra un aviso de UAC (admin); sin él, añade las carpetas a mano en Seguridad de Windows > Protección antivirus y contra amenazas > Administrar la configuración > Exclusiones (admin). Usa rutas absolutas, no `%USERPROFILE%`. JetBrains no puede leer la lista de exclusiones de Defender sin admin, así que el aviso puede seguir apareciendo (incidencia IDEA-309894, según un resumen de búsqueda del foro de JetBrains; sin verificar en esta sesión) |
| Carpetas que vale la pena excluir | Carpeta de instalación del IDE, `%LOCALAPPDATA%\JetBrains`, proyectos, `~/.m2`; Defender Dev Drive es la otra opción (función de Microsoft, no verificada aquí) |
| inotify en Linux | El valor por defecto de `fs.inotify.max_user_watches` suele ser 8192. JetBrains sugiere un archivo adicional como `/etc/sysctl.d/60-jetbrains.conf` con `fs.inotify.max_user_watches = 524288` (un artículo de JetBrains sugería hasta 1048576), después `sudo sysctl --system` y reiniciar el IDE (admin). En Ubuntu 24.04 comprueba que no lo sobrescriba un archivo de `/usr/lib/sysctl.d/` que se ordene después. Verifícalo con `cat /proc/sys/fs/inotify/max_user_watches`. El límite de instancias es aparte: `fs.inotify.max_user_instances` |
| JDKs de mise | `File > Project Structure > SDKs` -> añade `~/.local/share/mise/installs/java/temurin-<N>` (la junction al último parche, así las actualizaciones de parche siguen funcionando). El propio IDE usa su JBR incluido |
| Neovim + IDEA sobre el mismo árbol | Mantén `Sync files on frame activation` ACTIVADO (ver Inspecciones y trabajo en segundo plano) |

## Diagnóstico

| Herramienta | Dónde | Uso |
|---|---|---|
| Activity Monitor | `Help > Diagnostic Tools > Activity Monitor` | % de CPU por subsistema/plugin (experimental). Si la CPU va alta sin ningún análisis en curso, avisa a JetBrains |
| Indicador de memoria | clic derecho en la barra de estado | Heap usado |
| Tareas en segundo plano | progreso de la barra de estado -> diálogo Processes | Qué se está ejecutando; pausar el análisis del proyecto |
| Perfil de CPU | `Help > Diagnostic Tools > Start CPU Usage Profiling` / `Stop CPU Usage Profiling` | Captura para un congelamiento |
| Perfil de arranque | `Help > Diagnostic Tools > Profile Slow Startup` | Necesita el plugin Performance Testing (`com.jetbrains.performancePlugin`, incluido en el build de Ultimate que inspeccioné; JetBrains dice que en algunos builds hay que instalarlo desde el Marketplace). La captura es para el Soporte de JetBrains, no una tabla por plugin |
| Tiempo de arranque por plugin | no encontrado en la documentación | No se pudo verificar la entrada de menú "Analyze plugin startup"; usa Activity Monitor o compara el arranque con plugins desactivados |
| Logs | `Help > Collect Logs and Diagnostic Data` | Comprime los logs; las rutas de los logs están en la tabla de arriba |
| Registros de congelamientos | `<config dir>\options\pluginFreezes.xml` | Plugins implicados en congelamientos (visto en una instalación real) |

## Varios microservicios Maven (repos separados)

Opciones, con lo que documenta JetBrains:

| Enfoque | Cómo | Coste / comportamiento |
|---|---|---|
| Una ventana por servicio | `File > Open` la carpeta del servicio, elige `New Window` | Cada proyecto tiene sus propios módulos, exclusiones, configuraciones de ejecución e índice. Las ventanas de una instancia del IDE se ejecutan en un solo proceso (foro de soporte de JetBrains, no documentación oficial: una JVM, un bloqueo para toda la app; los totales del Administrador de tareas suman todas las ventanas). Un solo `-Xmx` cubre todos los proyectos abiertos |
| Proyecto paraguas (enlazar varios `pom.xml`) | Ventana de herramientas de Maven > `Link Maven Projects` > selecciona cada `pom.xml` (documentación). Desenlazar: clic derecho > `Unlink Maven Projects (Delete)`; o `Ignore Project` (sigue en la lista, la importación se detiene) | Una ventana, un índice sobre todos los módulos. El coste crece con el total de módulos y dependencias; la navegación y la refactorización entre servicios funcionan. Un proyecto ignorado del que dependen otros pasa a ser una librería (en rojo si no está en el repositorio local: ejecuta `install` en él) |
| `pom.xml` agregador con `<modules>` en una carpeta padre | Abre el `pom.xml` padre | El mismo coste que el paraguas. Los servicios son repos de git separados, así que la carpeta padre necesitaría su propio repo o quedar sin versionar; no encontré documentación de JetBrains que cubra esta estructura (sin verificar). Mejor enlazar que inventar un pom padre |
| Workspace (plugin Multi-Project Workspace) | Plugin del Marketplace; `File > New > Project` o `File > Open` de varios proyectos -> notificación -> `New Workspace` | Ver abajo |
| Attach (solo ventana de herramientas Files) | `Attach` en el diálogo de apertura | Documentado (ayuda de DataGrip/DataSpell) como añadir la carpeta a la ventana de herramientas Files del proyecto actual, no como módulo de build. Sirve para leer código; sin importación de Maven (deducción mía) |

La función Workspace (estado según la ayuda de 2026.2 y 2026.3):

- Necesita el plugin **Multi-Project Workspace**, instalado desde el Marketplace (`Settings > Plugins`). No está en la lista de plugins incluidos de la instalación de 2026.2 que inspeccioné.
- La documentación no dice si es gratis o de Ultimate, ni lo marca como beta. Edición: sin verificar. No se pudieron descargar las entradas del blog de JetBrains de 2025-03 y 2024-08 (403).
- Un workspace no cambia la configuración ni la ubicación de los proyectos originales; `jb-workspace.xml` guarda las rutas de los proyectos.
- Los proyectos Maven/Gradle conservan sus ventanas de herramientas. Por proyecto: `Unload` (desactivar) / `Load` en la ventana de herramientas Project; desenlazar en la ventana de herramientas de Maven también lo desactiva (vuelve a enlazarlo con `Load`).
- Git: el menú de repositorio lista todos los repositorios del workspace; la ventana de herramientas de Git agrupa los proyectos por repositorio.
- Construye un proyecto o `Build All Projects`.
- Una página de JetBrains sobre worktrees de Git indica que IDEA identifica mal los proyectos en worktrees como proyectos multirraíz, lo que rompe la integración con worktrees (según un resumen de búsqueda de la página de 2026.2; sin verificar aquí).

Comportamiento del diálogo de apertura (documentado en la ayuda de DataGrip 2026.3; la página de IDEA no se leyó; el comportamiento es interfaz común de la plataforma, se supone igual):

| Ajuste | Dónde | Valores |
|---|---|---|
| Valor por defecto al abrir un proyecto | `Settings > Appearance & Behavior > System Settings > Project > Open project in` | `New window`, `Current window`, `Ask` |
| Opciones de la pregunta | aparece al abrir un proyecto | `Attach` (lo añade a la ventana de herramientas Files), `New Window`, `This Window` (cierra el proyecto actual) |
| Atajo al workspace | pon `Open project in` en `Ask`, después `File > Open` | la notificación ofrece `Add to Workspace` |

Git con varias raíces en un proyecto (la documentación leída es escasa): el menú de repositorio de Git / la ventana de herramientas listan todos los repos de un workspace. `Settings > Version Control > Directory Mappings` es el sitio habitual para mapear raíces, pero la documentación que descargué no lo cubre (sin verificar).

Recomendación (escenario y enfoque):

| Escenario | Enfoque | Por qué |
|---|---|---|
| Trabajar en un servicio todo el día | Una ventana, solo ese servicio | El índice y el heap más pequeños; sin ruido de otros repos |
| Dos o tres servicios que se llaman entre sí, cambiando ambos | Un proyecto, `Link Maven Projects` para cada uno; o un Workspace si quieres agrupar Git por repo | Una ventana, navegación y refactorización entre servicios |
| Muchos servicios (5+) casi siempre de solo lectura | Una ventana por servicio activo; `Attach` o Neovim para el resto | El coste del índice crece con los módulos enlazados; mantén pequeño el conjunto activo |
| Proyecto enlazado que necesitas pero no ahora | `Ignore Project` o `Unload` del workspace, o `Load/Unload Modules` | Los módulos descargados no se indexan ni se compilan (documentación); la importación del proyecto Maven ignorado se detiene |
| Librerías compartidas consumidas como artefactos Maven | Déjalas fuera del proyecto; `mvn install` en local | Evita indexar fuentes que no editas; o enlaza/ignora solo cuando las edites |
| Necesitas el mismo servicio en varias ramas | Checkouts separados o worktrees; no los mezcles con workspaces | Ver la advertencia de worktree/multirraíz de arriba |

Implicaciones de recursos:

| Tema | Hecho | Fuente |
|---|---|---|
| Heap | Un solo `-Xmx` del IDE (`Help > Change Memory Settings`); el heap del proceso de build es aparte (`Compiler > Shared build process heap size`) | Ayuda oficial |
| Las ventanas comparten un proceso | Las respuestas del foro de soporte dicen que todas las ventanas de proyectos abiertas comparten una JVM y un bloqueo de aplicación; un proyecto analizándose puede frenar a los demás | Foro de soporte de JetBrains, no documentación |
| Carpetas excluidas | Por proyecto: marca `target/` etc. como Excluded en cada servicio (se guarda en el `.idea` de ese proyecto) | Ayuda oficial |
| Índices compartidos | Reutilizan índices de archivos de proyecto entre ordenadores, no entre tus propios proyectos locales; los índices de JDK incluidos cubren los tres JDK LTS más recientes | Ayuda oficial |
| Descargar módulos | `Load/Unload Modules` omite la indexación/compilación de los módulos descargados; las dependencias cruzadas pueden causar errores de compilación | Ayuda oficial |
| Importador de Maven | `Exclude build directory`, `-Xmx512m` por defecto en el importador | Ayuda oficial |
| Cierra las ventanas que no usas | Menos índices en memoria | Deducción, sin afirmación oficial |

## Preguntas abiertas

- Comportamiento exacto en la versión gratuita para Quarkus, Micronaut, JSP y desarrollo remoto (el FAQ no lo dice).
- Si desactivar un plugin incluido concreto requiere reiniciar (la documentación no lo dice).
- Desglose del arranque por plugin en la interfaz del IDE (no encontrado).
- Si el IDE unificado gratuito recibe el nivel AI Free.
- Ajustes de índices compartidos de librerías de Maven en 2026.x.
- Si el plugin Multi-Project Workspace funciona en la edición gratuita (la documentación no lo dice).
- Afirmación oficial sobre el uso compartido de memoria entre ventanas de proyectos (solo se encontraron respuestas en el foro).

## Fuentes

Páginas leídas:

- https://www.jetbrains.com/help/idea/intellij-idea-single-distribution.html.md
- https://www.jetbrains.com/help/idea/2026.2/intellij-idea-single-distribution.html
- https://lp.jetbrains.com/intellij-idea-unified-faq/
- https://www.jetbrains.com/idea/whatsnew/
- https://www.jetbrains.com/help/idea/tuning-the-ide.html
- https://www.jetbrains.com/help/idea/increasing-memory-heap.html
- https://www.jetbrains.com/help/idea/directories-used-by-the-ide-to-store-settings-caches-plugins-and-logs.html
- https://www.jetbrains.com/help/idea/2026.2/file-idea-properties.html
- https://www.jetbrains.com/help/idea/2026.3/managing-plugins.html
- https://www.jetbrains.com/help/idea/plugins-settings.html
- https://www.jetbrains.com/help/rust/2025.3/performance-tuning-tips.html (la misma documentación de plataforma que IDEA; la página propia de IDEA devolvió 404)
- https://www.jetbrains.com/help/idea/activity-monitor.html
- https://jetbrains.com/help/datagrip/performance-issues-slow-startup.html
- https://jetbrains.com/help/idea/indexing.html
- https://www.jetbrains.com/help/idea/project-analysis.html.md
- https://www.jetbrains.com/help/idea/2026.3/shared-indexes.html
- https://www.jetbrains.com/help/idea/2026.3/maven-importing.html
- https://www.jetbrains.com/help/idea/2026.2/delegate-build-and-run-actions-to-maven.html
- https://www.jetbrains.com/help/idea/2026.3/workspaces.html.md
- https://www.jetbrains.com/help/idea/2026.2/workspaces.html
- https://www.jetbrains.com/help/datagrip/2026.3/create-open-and-move-projects.html (opciones del diálogo de apertura; página de DataGrip)
- https://www.jetbrains.com/help/idea/set-up-a-git-repository.html.md
- https://www.jetbrains.com/help/idea/full-line-code-completion.html.md
- https://www.jetbrains.com/help/idea/usage-statistics.html
- https://www.jetbrains.com/help/idea/settings-usage-statistics.html.md
- https://www.jetbrains.com/help/idea/inlay-hints.html.md
- https://www.jetbrains.com/help/idea/spellchecking.html.md
- https://www.jetbrains.com/help/idea/settings-system-settings.html.md (devolvió la página Getting started; solo se usó su lista final de ajustes)
- https://www.jetbrains.com/help/ai-assistant/2026.2/disable-ai-assistant.html
- https://platform.jetbrains.com/t/microsoft-defender-may-affect-ide/4624 (hilo de la comunidad, poco contenido)
- Inspección local de un IntelliJ IDEA 2026.2.0.1 instalado: `product-info.json`, `bin\idea64.exe.vmoptions`, `bundled_plugins.txt` y `disabled_plugins.txt` del directorio de config, carpetas de plugins.

Solo desde resúmenes de búsqueda (páginas que no se pudieron abrir; trátalas como sin verificar):

- https://blog.jetbrains.com/platform/2026/03/sunsetting-code-with-me/
- https://intellij-support.jetbrains.com/hc/en-us/articles/15268113529362 (inotify; 403 al descargar)
- https://intellij-support.jetbrains.com/hc/en-us/articles/360006298560 (antivirus; 403 al descargar)
- https://plugins.jetbrains.com/docs/intellij/dynamic-plugins.html
- https://www.jetbrains.com.cn/en-us/help/rider/Power_save_mode.html
