<p align="center">
  <img src="Icon/AppIcon.png" width="128" alt="DockPeek icon">
</p>

<h1 align="center">DockPeek</h1>

<p align="center">
  Window previews for the macOS Dock · Vista previa de ventanas en el Dock de macOS
</p>

<p align="center">
  <img src="docs/screenshot.png" width="800" alt="DockPeek screenshot">
</p>

**[English](#english) · [Español](#español)**

---

## English

DockPeek is a small menu bar app. Hover over an app's icon in the Dock and it shows a preview of every window that app has open, including minimized ones. Then you can choose which one to open, minimize or close.

### Features

- Hover a Dock icon → see a thumbnail of each window.
- Click a thumbnail → bring that window to the front (restores it if minimized).
- macOS-style buttons on each thumbnail: 🔴 close · 🟡 minimize / restore · 🟢 full screen.
- Many windows? They wrap into a grid and shrink, so the panel never covers the whole screen.
- Works with the Dock at the bottom, left or right.
- Menu bar options: show only for apps with 2+ windows, show only minimized windows, open at login, hide the menu bar icon (open DockPeek again to bring it back).

### Requirements

- macOS 14 (Sonoma) or later
- Xcode or the Command Line Tools (`xcode-select --install`)

### Build and run

```bash
git clone https://github.com/jaburkat/dockpeek.git
cd dockpeek
./build.sh
open build/DockPeek.app
```

Optionally move `build/DockPeek.app` to `/Applications`.

### Permissions

In **System Settings → Privacy & Security**, enable DockPeek in:

1. **Accessibility**: required to read the Dock and control windows.
2. **Screen & System Audio Recording**: required for the thumbnails.

Then quit DockPeek from its menu and open it again.

> The app is signed ad hoc. If you rebuild it, macOS may forget the permissions: remove DockPeek from both lists with **−**, add it again, and relaunch.

### Limitations

- macOS can't capture a window that is already minimized. DockPeek remembers the last image of each window while it is visible. A window minimized before DockPeek was running shows the app icon until it is seen again.
- Windows on other Spaces (desktops) aren't listed.

---

## Español

DockPeek es una pequeña app de la barra de menú. Al poner el cursor sobre el icono de una app en el Dock, muestra una vista previa de cada ventana abierta de esa app, también de las minimizadas. Así puedes elegir cuál abrir, minimizar o cerrar.

### Funciones

- Cursor sobre un icono del Dock → miniatura de cada ventana.
- Clic en una miniatura → trae esa ventana al frente (la restaura si estaba minimizada).
- Botones como los de macOS en cada miniatura: 🔴 cerrar · 🟡 minimizar / restaurar · 🟢 pantalla completa.
- ¿Muchas ventanas? Se reparten en filas y se hacen más pequeñas, así el panel nunca ocupa toda la pantalla.
- Funciona con el Dock abajo, a la izquierda o a la derecha.
- Opciones en la barra de menú: mostrar solo en apps con 2 o más ventanas, mostrar solo ventanas minimizadas, abrir al iniciar sesión y ocultar el icono de la barra de menú (se recupera abriendo DockPeek otra vez).

### Requisitos

- macOS 14 (Sonoma) o posterior
- Xcode o las Command Line Tools (`xcode-select --install`)

### Compilar y abrir

```bash
git clone https://github.com/jaburkat/dockpeek.git
cd dockpeek
./build.sh
open build/DockPeek.app
```

Si quieres, mueve `build/DockPeek.app` a `/Aplicaciones`.

### Permisos

En **Ajustes del Sistema → Privacidad y seguridad**, activa DockPeek en:

1. **Accesibilidad**: obligatorio para leer el Dock y controlar las ventanas.
2. **Grabación de pantalla y audio del sistema**: necesario para las miniaturas.

Después sal de DockPeek desde su menú y vuelve a abrirla.

> La app tiene firma ad hoc. Si la recompilas, macOS puede olvidar los permisos: quita DockPeek de las dos listas con **−**, vuelve a añadirla y reiníciala.

### Limitaciones

- macOS no puede capturar una ventana que ya está minimizada. DockPeek guarda la última imagen de cada ventana mientras está visible. Si una ventana se minimizó antes de abrir DockPeek, se muestra el icono de la app hasta que vuelva a verse.
- Las ventanas de otros Espacios (escritorios) no aparecen.
