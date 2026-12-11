# Cloud PC / Escritorio remoto: reducir el retraso

[English](README.md) · **Español**

Volver al [índice de la guía de Windows](../README.es.md).

Por Escritorio remoto (Windows 365 Cloud PC, Azure Virtual Desktop) la pantalla se codifica en la máquina remota y se transmite a la tuya. El retraso tiene dos orígenes: la **red** (tiempo de ida y vuelta, TCP en lugar de UDP), que ningún ajuste del Cloud PC arregla, y **cuánto de la pantalla cambia** (animaciones, desplazamiento suave), que sí puedes reducir.

**1. Mide primero** (durante una sesión, en la máquina DESDE la que te conectas):

| Qué                    | Dónde                                                                       | Bien / mal                                                                                                                                                                                                                             |
| ---------------------- | --------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Transporte             | Windows App: barra de conexión arriba de la sesión > Connection information | UDP es bueno. TCP agrega latencia, sobre todo con pérdida de paquetes. UDP (RDP Shortpath) depende de la red y de IT, no de ti                                                                                                         |
| Tiempo de ida y vuelta | El mismo panel                                                              | Por debajo de unos 100 ms va bien. Mucho más alto significa distancia o red: pregunta a IT si la región del Cloud PC está cerca de ti                                                                                                  |
| VPN                    | Tu propia máquina                                                           | Una VPN corporativa de túnel completo envía el tráfico de Escritorio remoto a través de ella y agrega latencia. Microsoft recomienda excluir el tráfico de Windows 365 / Azure Virtual Desktop de la VPN (split tunnel): pregunta a IT |

**2. En la máquina desde la que te conectas:**

| Ajuste                                                      | Por qué                                                                                                |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| Usa la Windows App (escritorio), no el cliente de navegador | El cliente de navegador no puede usar UDP                                                              |
| Red cableada, o Wi-Fi de 5 GHz cerca del punto de acceso    | La pérdida de paquetes perjudica más que el ancho de banda                                             |
| Un monitor, resolución normal                               | Cada píxel extra se codifica y se transmite: dos monitores 4K cuestan mucho más que una pantalla 1080p |

**3. Dentro del Cloud PC** (por usuario, sin admin):

| Ajuste                               | Cómo                                                                                                                                                                                                                                                                |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Animaciones desactivadas             | `pwsh ./main.ps1 -Tool windows-optimize` dentro del Cloud PC: `Transparency`, `MinimizeAnimation`, `TaskbarAnimations` (ver la [tabla de ajustes](../README.es.md#qué-hace-cada-ajuste)). También Settings > Accessibility > Visual effects > Animation effects Off |
| Contenido de la ventana al arrastrar | Se deja ACTIVADO a propósito: desactivado solo ves un contorno y no notas que la ventana se mueve                                                                                                                                                                   |
| Fondo de color sólido                | Settings > Personalization > Background > Solid color: una foto hay que volver a transmitirla cada vez que queda al descubierto                                                                                                                                     |
| Neovim                               | Desactiva por sí solo sus animaciones (desplazamiento suave) en una sesión RDP o SSH: ver [Neovim](../../neovim/README.es.md)                                                                                                                                       |
| WezTerm                              | Ejecuta sus animaciones a 1 fps en una sesión RDP: ver [WezTerm](../../wezterm/README.es.md)                                                                                                                                                                        |
| Teams                                | "Always use efficiency mode": ver [Teams](../teams/README.es.md#2-efficiency-mode-siempre)                                                                                                                                                                          |
