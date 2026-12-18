# Windows 10 Quick Launch Live Activation (`TaskbarWinXP`)

> **English & German Whitepaper + Ready-to-Use PowerShell Scripts (Tested on Windows 10)**  
> Reverse-engineering the undocumented Windows 10 `TaskbarWinXP` binary registry stream and activating the Classic Quick Launch bar completely live, user-independently, and without logging off.

---

## Overview (English)

Activating the classic Windows Quick Launch bar automatically via script is widely considered impossible due to missing official documentation and the complex, system-specific binary structure stored in `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Streams\Desktop` (`TaskbarWinXP`).

Through systematic binary analysis, memory dumps (`ILCreateFromPath`), and comparison across dozens of clean Windows 10 installations, this project breaks down the entire `TaskbarWinXP` byte stream into **38 clearly defined static and dynamic components** — including:

* **MS-DOS/FAT & FILETIME Timestamps** (including Windows' strict even-second UTC ceiling logic)
* **Complete PIDL Structures & Lengths** (`shell32.dll` / `ILCreateFromPath`)
* **User-Folder-Shell-Item** (8.3 DOS ANSI short name with 2-byte alignment, UTF-16LE Unicode name, MFT Record Index & Sequence Number, and PIDL metadata)
* **NTFS Object ID & Birth Volume ID** (`DeviceIoControl`)
* **User SID** (including 4-byte alignment) & **Volume GUID**
* **DPI-Aware Taskbar Dimensions** (`user32.dll` / `ReBarWindow32` & `GetDpiForWindow`)

The result is a **100% reproducible, zero-touch PowerShell solution** that builds and injects the binary stream live on any Windows 10 machine, with any username, and at any display scaling.

> **Compatibility Note:** Developed and thoroughly tested exclusively on **Windows 10**.

---

## Überblick (Deutsch)

Die klassische Windows-Schnellstartleiste vollautomatisch per Skript zu aktivieren, gilt mangels offizieller Dokumentation und aufgrund der komplexen, systemspezifischen Binärstruktur unter `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Streams\Desktop` (`TaskbarWinXP`) oft als unmöglich.

Durch systematische Binäranalyse, Arbeitsspeicher-Dumps (`ILCreateFromPath`) und den Abgleich unzähliger Windows-10-Neuinstallationen zerlegt dieses Projekt den gesamten `TaskbarWinXP`-Datenstrom in **38 klar definierte statische und dynamische Einzelteile** – darunter:

* **MS-DOS/FAT- & FILETIME-Zeitstempel** (inklusive der strikten Aufrundungslogik auf gerade UTC-Sekunden)
* **Vollständige PIDL-Strukturen & Längenangaben** (`shell32.dll` / `ILCreateFromPath`)
* **User-Folder-Shell-Item** (8.3-DOS-ANSI-Kurzname mit 2-Byte-Alignment, UTF-16LE-Unicode-Name, MFT-Record-Index & Sequence-Number sowie PIDL-Metadaten)
* **NTFS Object ID & Birth Volume ID** (`DeviceIoControl`)
* **User-SID** (inklusive 4-Byte-Alignment) & **Volume-GUID**
* **DPI-genaue Taskleisten-Maße** (`user32.dll` / `ReBarWindow32` & `GetDpiForWindow`)

Das Ergebnis ist eine **zu 100 % reproduzierbare Zero-Touch-PowerShell-Lösung**, die den Binär-Stream auf jedem Windows-10-System, mit jedem Benutzernamen und bei jeder Bildschirm-Skalierung live generiert und injiziert.

> **Kompatibilitätshinweis:** Ausschließlich für **Windows 10** entwickelt und umfassend getestet.

---

## Included Files / Enthaltene Dateien

| File / Datei | Description / Beschreibung |
| :--- | :--- |
| `Whitepaper_EN.pdf` | Complete technical documentation & research journey (English) |
| `Whitepaper_DE.pdf` | Vollständige technische Dokumentation & Forschungsreise (Deutsch) |
| `LIVE-Erstellung des REG-Keys.ps1` | Standalone PowerShell script: dynamically reads all system values and injects the stream live |
| `Aktivierung der Schnellstartleiste über QuickLaunchBackup.reg.ps1` | Alternative script: modifies a template `.reg` file with live system values |
| `QuickLaunchBackup.reg` | Template registry export for the backup-based method |

---

*Author: SystemLogic-Dev*
