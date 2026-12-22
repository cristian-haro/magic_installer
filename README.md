# Magic Installer

<p align="center">
  <strong>Automated Batch Application Installer for Windows (Ninite Alternative)</strong><br>
  <em>Instalador desatendido de aplicaciones por lotes para Windows con interfaz grafica moderna</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/Powered%20by-PowerShell%20%26%20Winget-5391FE?logo=powershell&logoColor=white" alt="PowerShell & Winget" />
  <img src="https://img.shields.io/badge/UI-WPF%20%2F%20XAML-512BD4" alt="UI" />
  <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License" />
</p>

<p align="center">
  <img src="assets/screenshots/magic_installer_selection.png" alt="Magic Installer Selection View" width="850" />
</p>

---

## Language / Idioma
- [Espanol](#espanol)
- [English](#english)

---

## Espanol

### Descripcion
**Magic Installer** es una herramienta ligera y de codigo abierto para Windows inspirada en *Ninite*. Permite gestionar aplicaciones mediante una interfaz grafica nativa moderna (WPF) en tres modos principales:
1. **Instalador por Lotes:** Seleccionar multiples programas populares organizados por categorias e instalarlos todos en lote de forma **100% silenciosa, automatica y desatendida** con **Microsoft Winget**.
2. **Actualizaciones Selectivas:** Listar los programas instalados que tienen nueva version disponible (`vActual -> vDisponible`), buscar y seleccionar exactamente `N` programas para actualizar o lanzarlos todos desde el banner superior.
3. **Desinstalador por Lotes:** Escanear el software presente en el equipo y eliminar multiples programas seleccionados de forma masiva y limpia con un solo clic.

Sin barras de publicidad, sin instaladores basura (bloatware) y **siempre descargando la version mas reciente oficial** de cada programa directamente desde los servidores de los desarrolladores.

### Capturas de Pantalla

#### 1. Modo Instalador y Buscador en Tiempo Real
Permite filtrar rapidamente cualquier programa, marcar casillas, detectar aplicaciones ya instaladas y recibir notificaciones de actualizaciones disponibles.

<p align="center">
  <img src="assets/screenshots/magic_installer_selection.png" alt="Vista de Seleccion" width="850" />
</p>

#### 2. Modo Desinstalador por Lotes
Lista todos los programas instalados en el equipo y permite seleccionarlos y desinstalarlos masivamente de forma desatendida.

<p align="center">
  <img src="assets/screenshots/magic_installer_uninstaller.png" alt="Vista de Desinstalador" width="850" />
</p>

#### 3. Monitoreo del Progreso en Vivo
Muestra una barra de progreso animada y el estado individual de instalacion, actualizacion o desinstalacion en tiempo real.

<p align="center">
  <img src="assets/screenshots/magic_installer_progress.png" alt="Vista de Progreso" width="850" />
</p>

### Caracteristicas Clave
* **Triple Modo (Instalador, Actualizaciones & Desinstalador):** Cambia con un clic entre instalar paquetes nuevos, seleccionar actualizaciones disponibles y desinstalar aplicaciones existentes en lote.
* **Actualizacion Selectiva de N Programas:** Pestana dedicada `Actualizaciones` que muestra la transicion de version (`vActual -> vDisponible`), ID del paquete, buscador en tiempo real y casillas individuales para actualizar solo los programas elegidos o todos desde el banner verde (`Ver y Seleccionar` / `Actualizar Todos`).
* **Progreso Asincrono con Scroll Fluido:** La ejecucion de `winget` corre de forma no bloqueante en segundo plano (`DispatcherTimer`), manteniendo la interfaz y el listado de progreso totalmente desplazables durante instalaciones, actualizaciones y desinstalaciones.
* **Pausa, Reanudacion y Cancelacion Segura:** Permite pausar la cola (se detiene al terminar la tarea activa), reanudar en cualquier momento o cancelar con confirmacion explicita terminando de forma limpia el arbol de procesos activo.
* **Tiempo Estimado (ETA) en Vivo:** Muestra una estimacion previa en los pies de seleccion y, durante la ejecucion, reloj transcurrido, tiempo restante autocalibrado, porcentaje fluido y duracion individual por aplicacion.
* **Desinstalador por Lotes (Bulk Uninstaller):** Escanea el software instalado en el sistema, filtra dependencias internas y desinstala programas de forma silenciosa con confirmacion de seguridad.
* **Barra de Informacion de Hardware en el Pie:** Monitoriza en tiempo real el Sistema Operativo, procesador (CPU), memoria RAM usada/total y espacio libre en la unidad `C:`.
* **Identidad Nativa e Icono en Barra de Tareas:** Compilado a `Magic_Installer.exe` con icono multi-resolucion (`assets/icon.ico`), `AppUserModelID` explicito y propiedades Win32/COM (`WM_SETICON` y `SHGetPropertyStoreForWindow`) para mostrar el icono real del programa en la barra de tareas tanto en modo `.exe` como en `.bat`.
* **Interfaz Grafica Nativa (WPF / XAML):** Ventana visual moderna con casillas de verificacion (`CheckBoxes`) organizadas por categorias.
* **Buscador en Tiempo Real:** Filtra instantaneamente cualquier aplicacion o categoria escribiendo en la barra superior.
* **Deteccion Inteligente de Programas Instalados:** Escanea el sistema y resalta con una etiqueta `[Instalado]` los programas ya presentes en tu equipo.
* **Ejecucion Standalone y Silenciosa:** Se puede ejecutar mediante el lanzador [`Magic_Installer.bat`](Magic_Installer.bat) o mediante el ejecutable compilado `Magic_Installer.exe` sin ventanas de consola visibles (`-WindowStyle Hidden`).
* **Instalacion Desatendida:** Automatiza la aceptacion de licencias y acuerdos mediante `winget`.
* **Siempre Actualizado:** Sincroniza fuentes antes de cada instalacion para garantizar la ultima version estable.

### Estructura del Proyecto
```text
magic_installer/
|
+-- Magic_Installer.bat       <-- Lanzador principal para el usuario (1 clic)
+-- Magic_Installer.exe       <-- Ejecutable standalone compilado
|
+-- assets/                   <-- Recursos graficos e icono
|   +-- icon.ico
|   +-- icon.png
|   +-- logo.png
|   +-- screenshots/          <-- Capturas de pantalla de la interfaz
|
+-- src/                      <-- Codigo fuente modular
|   +-- Magic_Installer.ps1   <-- Punto de entrada y orquestacion principal
|   +-- modules/              <-- Modulos especializados (<= 200 lineas)
|       +-- Catalog.ps1
|       +-- EtaEstimator.ps1
|       +-- WindowIcon.ps1
|       +-- WingetService.ps1
|       +-- SystemInfoService.ps1
|       +-- UiSelectionXaml.ps1
|       +-- UiSecondaryXaml.ps1
|       +-- UiShellXaml.ps1
|       +-- ProgressRows.ps1
|       +-- BatchRunner.ps1
|       +-- InstallerView.ps1
|       +-- UpdatesView.ps1
|       +-- UninstallerView.ps1
|
+-- build/                    <-- Scripts de empaquetado y compilacion (.exe)
|   +-- build.ps1
|   +-- build.bat
|   +-- capture.ps1
|   +-- generate_icon.ps1
|
+-- .github/                  <-- CI/CD Workflows para Releases
|   +-- workflows/
|       +-- release.yml
|
+-- .gitignore
+-- GEMINI.md
+-- LICENSE
+-- README.md
```

### Catalogo de Aplicaciones Incluidas

| Categoria | Aplicaciones Incluidas |
| :--- | :--- |
| **Navegadores** | Google Chrome, Mozilla Firefox, Brave Browser, Opera GX, Microsoft Edge, Vivaldi, Tor Browser |
| **Comunicacion** | Mozilla Thunderbird, Asana, Discord, Telegram Desktop, WhatsApp, Zoom, Microsoft Teams, Slack |
| **Multimedia y Diseno** | Figma, VLC Media Player, Spotify, OBS Studio, Audacity, HandBrake, GIMP, Paint.NET, Blender, K-Lite Codec Pack |
| **Cloud** | Google Drive, Microsoft OneDrive, Dropbox, SugarSync |
| **Sistema** | 7-Zip, WinRAR, Transmission, qBittorrent, TeamViewer, AnyDesk, Glary Utilities, CCleaner, AutoHotkey, Microsoft PowerToys, Everything, TreeSize Free, CrystalDiskInfo, CPU-Z, GPU-Z, Rufus |
| **Ofimatica y Notas** | Adobe Acrobat Reader, LibreOffice, Obsidian, Notion |
| **Dev** | Visual Studio Code, Cursor, Claude, Antigravity, Codex CLI, Git, Python 3, Android Studio, Eclipse IDE, Docker Desktop, WinSCP / FTP, GitHub Desktop, Notepad++, Node.js (LTS), Postman, Windows Terminal, DBeaver Community |
| **Gaming y Tiendas** | Steam, Epic Games Launcher, GOG Galaxy, EA App |
| **Seguridad y Contrasenas** | Bitwarden, KeePassXC, Malwarebytes |

### Requisitos y Uso Rapido
1. **Requisitos:** Windows 10 (version 1809 o superior) o Windows 11 con **App Installer / Winget** habilitado (incluido por defecto en Windows).
2. **Uso:**
   * Descarga la ultima version desde la seccion de **Releases** o clona el repositorio:
     ```bash
     git clone https://github.com/cristian-haro/magic_installer.git
     ```
   * Ejecuta [`Magic_Installer.bat`](Magic_Installer.bat) o `Magic_Installer.exe`.
   * Selecciona los programas deseados (o usa el buscador para encontrarlos rapidamente).
   * Haz clic en **"Instalar Seleccionadas"** y observa el progreso en vivo.

### Compilacion a Ejecutable (.exe)
Para compilar un ejecutable independiente `Magic_Installer.exe` en la raiz del proyecto:
```bash
.\build\build.bat
```
Esto utilizara el compilador C# nativo de Windows (`csc.exe`) con manifiesto de administrador integrado.

---

## English

### Overview
**Magic Installer** is a lightweight, open-source Windows tool inspired by *Ninite*. It allows users to manage applications through a clean, modern native WPF graphical interface with three primary modes:
1. **Batch Installer Mode:** Select multiple popular applications organized by categories and install them silently and unattended using **Microsoft Winget**.
2. **Selective Updates Mode:** List installed applications with newer versions available (`vCurrent -> vAvailable`), search and check exactly `N` programs to upgrade, or update them all from the top banner.
3. **Bulk Uninstaller Mode:** Scan installed system software and remove unwanted applications in bulk with a single click.

Zero toolbars, zero bloatware, and **always fetching the latest official release** directly from the vendors' servers.

### Screenshots

#### 1. Batch Installer Mode & Real-Time Search
Quickly filter programs, toggle category cards, view pre-installed tags, and receive update notifications.

<p align="center">
  <img src="assets/screenshots/magic_installer_selection.png" alt="Selection View" width="850" />
</p>

#### 2. Bulk Uninstaller Mode
Scans and lists installed programs, allowing fast multi-selection and silent removal.

<p align="center">
  <img src="assets/screenshots/magic_installer_uninstaller.png" alt="Uninstaller View" width="850" />
</p>

#### 3. Live Progress Tracker
Follow real-time installation, upgrade, or uninstallation stages with an animated progress bar and detailed badges.

<p align="center">
  <img src="assets/screenshots/magic_installer_progress.png" alt="Progress View" width="850" />
</p>

### Key Features
* **Triple Mode (Installer, Updates & Uninstaller):** Switch seamlessly between installing new tools, selectively upgrading outdated software, and removing bloatware in bulk.
* **Selective N-Program Updates:** Dedicated `Actualizaciones` tab displaying version transitions (`vCurrent -> vAvailable`), package IDs, real-time filtering, and individual checkboxes to upgrade only chosen programs or all of them via the emerald banner (`Ver y Seleccionar` / `Actualizar Todos`).
* **Non-Blocking Progress & Smooth Scrolling:** `winget` executes asynchronously via a `DispatcherTimer` state machine so the live progress list remains fully scrollable during installs, upgrades, and uninstalls.
* **Pause, Resume & Safe Cancel:** Pause the queue cleanly (finishes the active item first), resume anytime, or cancel with an explicit confirmation dialog that terminates the active process tree safely.
* **Live Estimated Time (ETA):** Shows pre-execution time estimates in selection footers and live elapsed clock, self-calibrated remaining ETA, smooth fractional progress bar, and per-app duration badges during execution.
* **Bulk Uninstaller:** Scans installed software, filters out system packages, and uninstalls selected apps silently with safety confirmation prompts.
* **Live System & Hardware Footer Bar:** Displays Operating System, CPU model, RAM usage (used/total), and available disk space on `C:` in real time.
* **Native Taskbar Icon Identity:** Compiles into a standalone `Magic_Installer.exe` with a custom multi-resolution `.ico` (`assets/icon.ico`), explicit `AppUserModelID`, and Win32/COM window properties (`WM_SETICON` and `SHGetPropertyStoreForWindow`) so the taskbar displays the app icon reliably in both `.exe` and `.bat` modes.
* **Modern Native UI (WPF / XAML):** Clean desktop interface featuring direct checkboxes grouped into clear categories.
* **Real-Time Search & Filter:** Instantly filter any application or category as you type in the search bar.
* **Smart Installed Detection:** Automatically scans Windows and highlights previously installed programs with an `[Instalado]` badge.
* **Standalone & Hidden Execution:** Run directly through [`Magic_Installer.bat`](Magic_Installer.bat) or compile into a standalone `Magic_Installer.exe` executable without visible console windows (`-WindowStyle Hidden`).
* **Unattended Batch Installs:** Auto-accepts package agreements and licenses via `winget`.
* **Always Up-to-Date:** Synchronizes repository sources before every install run to guarantee the newest available version.

### Repository Structure
```text
magic_installer/
|
+-- Magic_Installer.bat       <-- Main launcher for end users (1 click)
+-- Magic_Installer.exe       <-- Compiled standalone executable
|
+-- assets/                   <-- Visual assets and icon
|   +-- icon.ico
|   +-- icon.png
|   +-- logo.png
|   +-- screenshots/          <-- Application UI preview screenshots
|
+-- src/                      <-- Modular source code
|   +-- Magic_Installer.ps1   <-- Entry point and orchestration
|   +-- modules/              <-- Single-responsibility modules (<= 200 lines)
|       +-- Catalog.ps1
|       +-- EtaEstimator.ps1
|       +-- WindowIcon.ps1
|       +-- WingetService.ps1
|       +-- SystemInfoService.ps1
|       +-- UiSelectionXaml.ps1
|       +-- UiSecondaryXaml.ps1
|       +-- UiShellXaml.ps1
|       +-- ProgressRows.ps1
|       +-- BatchRunner.ps1
|       +-- InstallerView.ps1
|       +-- UpdatesView.ps1
|       +-- UninstallerView.ps1
|
+-- build/                    <-- Bundling and .exe build scripts
|   +-- build.ps1
|   +-- build.bat
|   +-- capture.ps1
|   +-- generate_icon.ps1
|
+-- .github/                  <-- GitHub Actions CI/CD workflows
|   +-- workflows/
|       +-- release.yml
|
+-- .gitignore
+-- GEMINI.md
+-- LICENSE
+-- README.md
```

### Included Software Catalog

| Category | Included Applications |
| :--- | :--- |
| **Web Browsers** | Google Chrome, Mozilla Firefox, Brave Browser, Opera GX, Microsoft Edge, Vivaldi, Tor Browser |
| **Communication** | Mozilla Thunderbird, Asana, Discord, Telegram Desktop, WhatsApp, Zoom, Microsoft Teams, Slack |
| **Media & Design** | Figma, VLC Media Player, Spotify, OBS Studio, Audacity, HandBrake, GIMP, Paint.NET, Blender, K-Lite Codec Pack |
| **Cloud** | Google Drive, Microsoft OneDrive, Dropbox, SugarSync |
| **System** | 7-Zip, WinRAR, Transmission, qBittorrent, TeamViewer, AnyDesk, Glary Utilities, CCleaner, AutoHotkey, Microsoft PowerToys, Everything, TreeSize Free, CrystalDiskInfo, CPU-Z, GPU-Z, Rufus |
| **Office & Notes** | Adobe Acrobat Reader, LibreOffice, Obsidian, Notion |
| **Dev** | Visual Studio Code, Cursor, Claude, Antigravity, Codex CLI, Git, Python 3, Android Studio, Eclipse IDE, Docker Desktop, WinSCP / FTP, GitHub Desktop, Notepad++, Node.js (LTS), Postman, Windows Terminal, DBeaver Community |
| **Gaming Launchers** | Steam, Epic Games Launcher, GOG Galaxy, EA App |
| **Security & Passwords** | Bitwarden, KeePassXC, Malwarebytes |

### Requirements & Quick Start
1. **Requirements:** Windows 10 (1809+) or Windows 11 with **App Installer / Winget** (pre-installed by default).
2. **How to run:**
   * Download the latest release from the **Releases** section or clone the repository:
     ```bash
     git clone https://github.com/cristian-haro/magic_installer.git
     ```
   * Run [`Magic_Installer.bat`](Magic_Installer.bat) or `Magic_Installer.exe`.
   * Check the boxes for the applications you want (or use the search bar to locate them).
   * Click **"Instalar Seleccionadas"** and enjoy the automated installation.

### Building Standalone Executable (.exe)
To compile a standalone `Magic_Installer.exe` file in the root directory:
```bash
.\build\build.bat
```
This uses Windows' native C# compiler (`csc.exe`) with an embedded UAC administrator manifest.

---

## License
This project is licensed under the [MIT License](LICENSE) - see the LICENSE file for details.

Developed by **[Cristian Haro](https://github.com/cristian-haro)**.
