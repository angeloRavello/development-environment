# maven

[English](README.md) · **Español**

Apache Maven, instalado con mise o tomado de una copia que ya tienes. Maven
necesita un JDK (`JAVA_HOME` o `java` en el PATH): `main.ps1` ejecuta antes
la etapa `java`.

## Cómo se instala

| `MAVEN__LOCAL_PATH` | Qué hace `maven/install.ps1`                                                                                                                                                                                                       |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| vacío (por defecto) | `mise use --global maven@latest` (registro `maven` = `aqua:apache/maven`). Después conserva solo el Maven instalado por mise más nuevo y hace `mise uninstall` de los anteriores                                                   |
| un home de Maven    | valida `bin/mvn.cmd` (Windows) / `bin/mvn` (Linux), lee la versión de `lib/maven-core-<version>.jar` (alternativa: `mvn -v`), después `mise link --force maven@local-<version> <path>` y `mise use --global maven@local-<version>` |

`MAVEN__LOCAL_PATH` vive en `application.properties`. Es opcional (las
únicas claves, además de `JAVA__LOCAL_PATHS`, que pueden estar vacías) y
admite UNA ruta absoluta:

```
MAVEN__LOCAL_PATH=C:\developmentApps\apache-maven-3.9.9
```

- El enlace es una junction (Windows) / symlink (Linux) en
  `~/.local/share/mise/installs/maven/local-<version>`. Solo se vuelve a
  crear cuando apunta a otro lugar, así que las nuevas ejecuciones no hacen
  nada.
- `mise` nunca modifica ni borra tu directorio de Maven. `mise uninstall` de
  una versión enlazada quita solo el enlace (verificado en una copia
  desechable).
- Después de cualquier cambio, ejecuta `pwsh ./main.ps1 -Tool maven`. Lo que
  ya no se quiere se desinstala, después de que la versión deseada esté instalada y puesta como default global:

  | Situación     | Se desinstala                                                                                              |
  | ------------- | ---------------------------------------------------------------------------------------------------------- |
  | ruta vacía    | todo Maven instalado por mise excepto el más nuevo, y todo enlace `local-*` que quede de una ruta anterior |
  | ruta definida | todo Maven instalado por mise (la descarga es peso muerto), y todo enlace `local-*` excepto el actual      |

  Una falla en una versión es un `WARN`; el resto continúa. No se usa
  `mise prune maven`.
- Necesita un JDK para verificar: el último paso ejecuta `mvn -v` y solo da
  un `WARN` si todavía no hay ninguno.

## Telemetría y búsqueda de actualizaciones

Maven no tiene telemetría ni búsqueda de actualizaciones, así que no hay
nada que desactivar.

## Comandos

Verificado contra `mvn --help` de la 3.9.9.

| Comando                                     | Acción                                                                          |
| ------------------------------------------- | ------------------------------------------------------------------------------- |
| `mvn -v`                                    | Versiones de Maven, Java y el SO, y el home de Maven                            |
| `mvn -o <goal>`                             | Sin conexión: nunca toca la red (falla si algo no está en `~/.m2`)              |
| `mvn -U <goal>`                             | Fuerza la búsqueda de releases y snapshots actualizados                         |
| `mvn -pl <module> -am <goal>`               | Construye un módulo más los módulos de los que depende                          |
| `mvn -rf :<module> <goal>`                  | Reanuda el reactor desde un módulo                                              |
| `mvn -T 4 <goal>` / `-T 1C`                 | Build en paralelo (4 hilos / 1 por núcleo)                                      |
| `mvn -DskipTests package`                   | No ejecuta los tests (se siguen compilando)                                     |
| `mvn -P<profile> <goal>`                    | Activa un perfil                                                                |
| `mvn -q <goal>` / `-X <goal>` / `-e <goal>` | Silencioso / depuración / stack traces completos                                |
| `mvn -s <file> <goal>`                      | Usa otro `settings.xml` de usuario (`-gs` para el global)                       |
| `mvn dependency:tree`                       | Árbol de dependencias (agrega `-Dincludes=<groupId>:<artifactId>` para filtrar) |
| `mvn versions:display-dependency-updates`   | Versiones más nuevas de las dependencias                                        |
| `mvn versions:display-plugin-updates`       | Versiones más nuevas de los plugins                                             |
| `mvn help:effective-pom`                    | El pom después de la herencia y los perfiles                                    |

## Dónde está cada cosa

| Qué                                                      | Dónde                                                        |
| -------------------------------------------------------- | ------------------------------------------------------------ |
| Repositorio local (artefactos descargados)               | `~/.m2/repository` (Windows: `%USERPROFILE%\.m2\repository`) |
| Ajustes de usuario (mirrors, servers, proxies, perfiles) | `~/.m2/settings.xml`                                         |
| Ajustes globales                                         | `<maven home>/conf/settings.xml`                             |
| Home de Maven activo                                     | `mise where maven`                                           |

Para un proxy corporativo o una CA interna, los certificados van a Java, no
a Maven: ver [`java/README.es.md`](../java/README.es.md#certificados).
