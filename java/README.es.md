# java

[English](README.md) · **Español**

JDKs instalados en paralelo con mise: descargas de Eclipse Temurin, o JDKs
que ya tienes en disco. Qué versiones mayores y cuál es la predeterminada
vienen de `application.properties` (igual en los dos SO):

```
JAVA__VERSIONS=8,11,17,21,25
JAVA__DEFAULT=25
JAVA__LOCAL_PATHS=
```

- `JAVA__VERSIONS`: versiones mayores separadas por comas (enteros
  positivos, se permiten espacios, los duplicados se ignoran, el orden da
  igual). Es la única fuente de verdad: una versión mayor que no está en
  esta lista no se conserva.
- `JAVA__DEFAULT`: debe ser una de ellas. Es el default global de `mise`
  (a lo que resuelven `java`/`javac`) y a lo que apunta `JAVA_HOME`.
- `JAVA__LOCAL_PATHS`: opcional, puede estar vacía; ver "JDKs locales" abajo.
- Las dos primeras son obligatorias; `prereq.ps1`/`prereq.sh` las piden y
  `main.ps1` las valida. Después de editarlas, ejecuta
  `pwsh ./main.ps1 -Tool java`.
- Las demás versiones están ahí para los proyectos que fijan una versión en
  su propio `mise.toml`.

## JAVA_HOME

`install.ps1` define la variable de **usuario** `JAVA_HOME` (sin admin;
registro de Windows / `~/.profile` en Linux) apuntando al enlace por versión
mayor de mise para el default:

- default descargado: `~/.local/share/mise/installs/java/temurin-<DEFAULT>`,
  una junction (Windows) / symlink (Linux) que mise mantiene apuntando al
  parche más nuevo, así que una actualización de parche nunca necesita
  cambiar `JAVA_HOME`;
- default local: `~/.local/share/mise/installs/java/local-<DEFAULT>`, el
  enlace a tu directorio (se usa el enlace por coherencia con el caso
  descargado, para que `JAVA_HOME` siga funcionando si más adelante mueves
  el JDK y lo vuelves a enlazar).

Abre una terminal nueva para que se aplique. Si falta un enlace descargado,
recurre al directorio concreto del parche (con una advertencia).

## JDKs locales: `JAVA__LOCAL_PATHS`

Usa un JDK que ya tengas (imagen de la empresa, build de un proveedor, ...)
en lugar de una descarga de Temurin.

```
JAVA__LOCAL_PATHS=C:\developmentApps\jdk-21.0.2;C:\developmentApps\jdk-8u402
```

- Separados por `;` en los dos SO; se recortan los espacios alrededor de cada
  elemento y se ignoran los vacíos. Cada elemento es una ruta absoluta a un
  home de JDK (la carpeta con `bin/java`). `prereq` lo valida cuando lo
  escribes.
- La versión mayor se detecta por ruta: archivo `release`
  (`JAVA_VERSION="1.8.0_402"` es 8, `"21.0.2"` es 21, `"25"` es 25), si no
  `bin/java -version`.
- Esa versión mayor **debe estar en `JAVA__VERSIONS`** (si no, la etapa
  falla antes de instalar nada: la lista es la única fuente de verdad) y dos
  rutas no pueden compartir versión mayor.
- Para esa versión mayor no se descarga nada.
  `mise link --force java@local-<N> <path>` la registra (una junction en
  Windows, un symlink en Linux, en
  `~/.local/share/mise/installs/java/local-<N>`). El enlace solo se vuelve a
  crear cuando apunta a otro lugar.
- mise nunca modifica ni borra tu directorio. `mise uninstall` de una
  versión enlazada quita solo el enlace: verificado en una copia desechable
  (un JDK falso enlazado como `java@zz-test-99` y desinstalado; el enlace
  desapareció, el destino y sus archivos quedaron intactos).
- Certificados: el `cacerts` de tu JDK se modifica directamente (solo las
  entradas `devenv-*`, ver Certificados). Si la ubicación es de solo
  lectura, la etapa registra un `WARN` y continúa.
- Si la versión mayor de `JAVA__DEFAULT` es local,
  `mise use --global java@local-<N>` es el default y `JAVA_HOME` es el
  enlace `local-<N>`.

## Quitar una versión

`install.ps1` libera espacio en disco: después de que los JDKs deseados
están instalados/enlazados, el default está puesto y `JAVA_HOME` está
escrito, desinstala (`mise uninstall java@<exact version>`, registrado por
versión):

| Qué                                                                                                            | Por qué                                                     |
| -------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| todo `temurin-<N>.*` cuya versión mayor no está en `JAVA__VERSIONS`                                            | eliminado de la lista                                       |
| todo `temurin-<N>.*` de una versión mayor cubierta por una ruta de `JAVA__LOCAL_PATHS`                         | reemplazado: elegiste el JDK local                          |
| todo enlace `local-<N>` cuya versión mayor salió de `JAVA__VERSIONS`, o cuya ruta salió de `JAVA__LOCAL_PATHS` | enlace obsoleto (solo se va el enlace, nunca tu directorio) |

Protecciones:

- Solo se tocan nombres que empiezan por `temurin-` o `local-`. Un JDK que
  mise obtuvo de otra fuente (p. ej. `zulu-17...`) se queda.
- Aquello a lo que resuelve el default nunca está en la lista.
- No se desinstala nada si falló una instalación/enlace (la etapa se detiene
  antes).
- Una desinstalación fallida es un `WARN`; el resto continúa. Ejecuta a mano
  el comando impreso.
- Una versión mayor que vuelve a `JAVA__VERSIONS` simplemente se descarga de
  nuevo.

El plan es la función pura `Get-JavaUninstallPlan` en `install.ps1`.
## Versiones

| Comando                                      | Acción                                                        |
| -------------------------------------------- | ------------------------------------------------------------- |
| `java -version`                              | Default global (`JAVA__DEFAULT`)                              |
| `mise ls java`                               | Todos los JDKs instalados                                     |
| `mise where java@temurin-17`                 | Ruta de instalación del Temurin 17 más nuevo                  |
| `mise use java@temurin-17`                   | Fija Temurin 17 para el proyecto actual (escribe `mise.toml`) |
| `mise exec java@temurin-11 -- java -version` | Ejecuta un comando con otro JDK                               |

### Actualizaciones: dos parches por versión mayor

`mise install java@temurin-<N>` siempre resuelve al parche publicado más
nuevo. Volver a ejecutar `install.ps1` instala un parche nuevo cuando sale
uno, y después conserva solo los **dos parches más nuevos de cada versión
mayor**:

- el actual (al que resuelve `temurin-<N>`), y
- el anterior, como respaldo por si el parche nuevo rompe algo.

Todo lo más antiguo se quita con `mise uninstall`. (Las versiones mayores
cubiertas por un JDK local no se descargan, así que esto no les aplica.) Un
proyecto fijado a un parche antiguo exacto (p. ej. `temurin-17.0.20+8`) lo
pierde, así que fíjalo a la versión mayor (`temurin-17`).

**No** ejecutes `mise prune java`. Solo el default está en la config global,
así que prune borraría por completo todas las demás versiones mayores.
`install.ps1` hace sus propias desinstalaciones dirigidas (ver "Quitar una
versión").

## Certificados

Para proxies corporativos o CAs internas en las que Java debe confiar.

| Paso | Acción                                                                                              |
| ---- | --------------------------------------------------------------------------------------------------- |
| 1    | Copia el/los certificado(s) en `~/.config/java/certs` (Windows: `%USERPROFILE%\.config\java\certs`) |
| 2    | Ejecuta `pwsh java/install.ps1` (o el bootstrap completo)                                           |

- Se aceptan: `.crt`, `.cer`, `.pem`, `.der`, en PEM (texto) o DER
  (binario). Un archivo PEM con varios certificados (raíz + intermedio)
  importa cada uno.
- Se importan en el truststore `cacerts` de **todos** los JDKs instalados,
  incluido cada parche nuevo que se instale después. Solo agregas un
  certificado una vez.
- Alias en el truststore: `devenv-<nombre de archivo>`, en minúsculas (más
  `-1`, `-2`, ... para archivos con varios certificados).
- Sincroniza, no solo importa:

  | Situación                       | Qué pasa                   |
  | ------------------------------- | -------------------------- |
  | Archivo nuevo                   | Se agrega                  |
  | Cambió el contenido del archivo | Se reemplaza               |
  | Archivo borrado                 | Se quita de todos los JDKs |
  | Sin cambios                     | Se omite                   |

- Solo se tocan las entradas `devenv-*`. Los certificados que trae el JDK
  nunca se modifican.
- La carpeta es por máquina y vive fuera de este repo a propósito. Los
  certificados pertenecen a la máquina, no a los dotfiles. Se crea vacía en
  la primera ejecución.

### Verificar que un JDK tiene un certificado

```
keytool -list -alias devenv-<file name> -cacerts -storepass changeit
```

`-cacerts` funciona en JDK 9+. En JDK 8 usa
`-keystore "$(mise where java@temurin-8)/jre/lib/security/cacerts"`.
El log de instalación también imprime, por JDK:
`Certs in <version>: added N, replaced N, removed N, unchanged N`.

## Neovim

`neovim/config/lua/plugins/java.lua` descubre los JDKs instalados en
`installs/java` de mise: los enlaces `temurin-<N>` y los enlaces
`local-<N>` de `JAVA__LOCAL_PATHS`. Cada versión mayor se registra como
runtime de jdtls (`JavaSE-1.8` para la 8, `JavaSE-<N>` para las demás). Si
una versión mayor tiene los dos, gana el `local-<N>` (es el que elegiste).
El runtime marcado como default es aquel al que apunta `JAVA_HOME`; si no, el
más alto. jdtls se ejecuta en la versión mayor instalada más alta >= 21,
incluidas las locales (un requisito de jdtls; se muestra una advertencia
cuando no hay ninguna), y por tanto también confía en estos certificados.
