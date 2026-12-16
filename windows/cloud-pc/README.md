# Cloud PC / Remote Desktop: reduce the delay

**English** · [Español](README.es.md)

Back to the [Windows guide index](../README.md).

Over Remote Desktop (Windows 365 Cloud PC, Azure Virtual Desktop) the screen is encoded on the remote machine and streamed to yours. Lag has two sources: the **network** (round-trip time, TCP instead of UDP), which no setting on the Cloud PC fixes, and **how much of the screen changes** (animations, smooth scrolling), which you can reduce.

**1. Measure first** (during a session, on the machine you connect FROM):

| What            | Where                                                                          | Good / bad                                                                                                                                                                                               |
| --------------- | ------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Transport       | Windows App: connection bar at the top of the session > Connection information | UDP is good. TCP adds latency, especially with packet loss. UDP (RDP Shortpath) depends on the network and on IT, not on you                                                                             |
| Round-trip time | Same panel                                                                     | Under about 100 ms feels fine. Much higher means distance or network: ask IT whether the Cloud PC region is close to you                                                                                 |
| VPN             | Your own machine                                                               | A full-tunnel corporate VPN sends the Remote Desktop traffic through it and adds latency. Microsoft recommends excluding Windows 365 / Azure Virtual Desktop traffic from the VPN (split tunnel): ask IT |

**2. On the machine you connect from:**

| Setting                                                 | Why                                                                                            |
| ------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Use the Windows App (desktop), not the browser client   | The browser client cannot use UDP                                                              |
| Wired network, or 5 GHz Wi-Fi close to the access point | Packet loss hurts more than raw bandwidth                                                      |
| One monitor, normal resolution                          | Every extra pixel is encoded and streamed: two 4K monitors cost far more than one 1080p screen |

**3. Inside the Cloud PC** (per user, no admin):

| Setting                        | How                                                                                                                                                                                                                                                       |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Animations off                 | `pwsh ./main.ps1 -Tool windows-optimize` inside the Cloud PC: `Transparency`, `MinimizeAnimation`, `TaskbarAnimations` (see the [tweak table](../README.md#what-each-tweak-does)). Also Settings > Accessibility > Visual effects > Animation effects Off |
| Window contents while dragging | Deliberately left ON: with it off you only see an outline and cannot tell the window is moving                                                                                                                                                            |
| Solid-colour background        | Settings > Personalization > Background > Solid color: a photo has to be streamed again whenever it is uncovered                                                                                                                                          |
| Neovim                         | Turns its animations (smooth scrolling) off by itself in an RDP or SSH session: see [Neovim](../../neovim/README.md)                                                                                                                                      |
| WezTerm                        | Runs its animations at 1 fps in an RDP session: see [WezTerm](../../wezterm/README.md)                                                                                                                                                                    |
| Teams                          | "Always use efficiency mode": see [Teams](../teams/README.md#2-efficiency-mode-always)                                                                                                                                                                    |
