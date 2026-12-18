# QuickLaunch_LIVE-Synthesis_and_HotReload.ps1

# -------------------------------------------------------------------------
# Teil 1. Daten für QuickLaunch LIVE aus dem System ausgelesenen und den REG-Key für die Injektion generieren.
# -------------------------------------------------------------------------
[void](Write-Host "[INFO] Starte Initialisierung der Schnellstartleiste..." -ForegroundColor Cyan)
# Pfade definieren
$RegSubKey   = "Software\Microsoft\Windows\CurrentVersion\Explorer\Streams\Desktop" # QuickLaunch Registry-Pfad
$RegValue    = "TaskbarWinXP" # Name Registry-Key
$FullRegPath = "HKCU:\$RegSubKey" # Kompletter QuickLaunch Registry-Pfad
$ValueName = "TaskbarWinXP"
# Den absoluten Pfad zum QuickLaunch Ordner des aktuellen Benutzers über das .NET-Dateisystem definieren
$QuickLaunchPath = [System.IO.Path]::GetFullPath("$env:APPDATA\Microsoft\Internet Explorer\Quick Launch")
$InfoQuickLaunchPath = New-Object System.IO.DirectoryInfo($QuickLaunchPath) # Zeitstempel-Objekte aus dem Dateisystem abgreifen
$Identity = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name # Aktueller Windows-Benutzernamen

# 01. Erster HEX-Block (Statische Struktur-Bytes) der QuickLaunch. Bei 99% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic01HEX =	"0c,00,00,00,08,00,00,00,02,00,00,00,00,00,00,00,b0,e2,2b,d8,64,57,d0,11,a9,6e,00,c0,4f," + `
						"d7,05,a2,22,00,1c,00,0a,10,00,00,01,00,00,00,01,00,00,00,00,00,00,00,00,00,00,00,00,00," + `
						"00,00,4c,00,00,00,01,14,02,00,00,00,00,00,c0,00,00,00,00,00,00,46,81,01,00,00,11,00,00,00"

# 02. 2ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic02HEX =	"00,10,00,00,00,00,00,00,01,00,00,00,00,00,00,00,00,00,00,00,00,00,00,00"

# 03. 3ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic03HEX =	"00,00,10,00,00,00,05,00,00,a0,ff,ff,ff,ff"

# 04. 4ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic04HEX =	"00,00,1c,00,00,00,0b,00,00,a0,21,f0,a4,52,75,7b,a9,48,9f,6b,4b,87,a2,10,bc,8f"

# 05. 5ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic05HEX =	"00,00,60,00,00,00,03,00,00,a0,58,00,00,00,00,00,00,00"

# 06. 6ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic06HEX =	"00,00,09,00,00,a0"

# 07. 7ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic07HEX =	"00,00,31,53,50,53,e2,8a,58,46,bc,4c,38,43,bb,fc,13,93,26,98,6d,ce"

# 08. 8ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic08HEX =	"00,00,04,00,00,00,00,1f,00,00,00"

# 09. 9ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic09HEX =	"00,00,00,00,39,00,00,00,31,53,50,53,b1,16,6d,44,ad,8d,70,48,a7,48,40,2e,a4,3d,78,8c,1d,00,00,00,68,00,00,00,00,48,00,00,00"

# 10. 10ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich.
$QLaunchStatic10HEX =	"00,00,00,00,00,00,00,00,00,00,00,00"

# 11. 11ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich. Wiederholt sich mehrmals.
$NullBlock = "00,00,00,00"

# 12. 12ter statischer Struktur-Bytes-Block der QuickLaunch. Bei 100% ausgelesener QuickLaunch REG-Keys gleich. Wiederholt sich mehrmals.
$OneBlock = "01,00,00,00"

# 13. FILETIME-Zeitstempel > UTC Erstellungszeit (CreationTime) des QuickLaunch Ordners auslesen.
$QlFtCreationTime = $InfoQuickLaunchPath.CreationTimeUtc.ToFileTime() # UTC CreationTime auslesen
$QlFtCreationTimeBytes = [System.BitConverter]::GetBytes($QlFtCreationTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
$QlFtCreationTimeHEX = ([System.BitConverter]::ToString($QlFtCreationTimeBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

# 14. FILETIME-Zeitstempel > Letzten UTC Zugriffzeitpunkt (AccessTime) auf den QuickLaunch Ordner auslesen.
$QlFtAccessTime = $InfoQuickLaunchPath.LastAccessTimeUtc.ToFileTime() # UTC AccessTime auslesen
$QlFtAccessTimeBytes = [System.BitConverter]::GetBytes($QlFtAccessTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
$QlFtAccessTimeHEX = ([System.BitConverter]::ToString($QlFtAccessTimeBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

# 15. FILETIME-Zeitstempel > UTC Zeitpunkt der letzten Änderung (WriteTime) vom QuickLaunch Ordner auslesen.
$QlFtWriteTime = $InfoQuickLaunchPath.LastWriteTimeUtc.ToFileTime() # UTC WriteTime auslesen
$QlFtWriteTimeBytes = [System.BitConverter]::GetBytes($QlFtWriteTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
$QlFtWriteTimeHEX = ([System.BitConverter]::ToString($QlFtWriteTimeBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

# 16. PIDL-Struktur und die Längen von QuickLaunch-Ordner auslesen.
# Definiert die C#-Signaturen für den direkten Zugriff auf die nativen Funktionen der Windows-Systemdatei 'shell32.dll'.
$Signature = '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr ILCreateFromPath(string pszPath); [DllImport("shell32.dll")] public static extern void ILFree(IntPtr pidl);'
# Kompiliert die C#-Signaturen zur Laufzeit in den PowerShell-Speicher, falls die Klasse 'Win32Shell' dort noch nicht existiert.
if (-not ("Win32Shell" -as [Type])) { Add-Type -MemberDefinition $Signature -Name "Win32Shell" -Namespace "Win32API" }
$PidlPointer = [Win32API.Win32Shell]::ILCreateFromPath($QuickLaunchPath) # Ruft die Windows-API auf, um die binäre Pfadstruktur (IDList/PIDL) im unverwalteten Speicher (Unmanaged Memory) zu erstellen.
if ($PidlPointer -ne [IntPtr]::Zero) { # Stellt sicher, dass der von der Windows-API zurückgegebene Speicherzeiger gültig und nicht Null ist.
	$Length = 0 # Initialisiert den Byte-Zähler (Length) bei 0, um die binäre Struktur von Anfang an zu erfassen.
	# Schleife liest die Größe des aktuellen PIDL-Blocks (2-Byte-Wort) aus und durchläuft die Struktur so lange, bis der Abschluss-Block (0) erreicht ist.
	while (($BlockSize = [System.Runtime.InteropServices.Marshal]::ReadInt16($PidlPointer, $Length)) -ne 0) {
		$Length += $BlockSize # Addiert die zuvor ausgelesene Größe des aktuellen Blocks zur Gesamtlänge hinzu, um zum nächsten Block zu springen.
	}
	 # Konvertiert die Länge als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
	$PidlLengthSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]$Length)) -replace '-', ',').ToLower()
	 # Konvertiert die Länge als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
	$PidlFullLengthSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]($Length + 2))) -replace '-', ',').ToLower()
	$QLaunchFullPidlBytes = New-Object Byte[] $Length # Erstellt ein leeres Byte-Array im PowerShell-Speicher, das exakt so groß ist wie die berechnete Gesamtlänge der PIDL.
	[System.Runtime.InteropServices.Marshal]::Copy($PidlPointer, $QLaunchFullPidlBytes, 0, $Length) # Kopiert die rohen PIDL-Bytes aus dem unverwalteten Windows-Speicher in das PowerShell-Byte-Array.
	[Win32API.Win32Shell]::ILFree($PidlPointer) # Gibt den belegten Speicherbereich im Windows-Kernel wieder frei.
	$QLaunchFullPidlHEX = ([System.BitConverter]::ToString($QLaunchFullPidlBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)
}

# 17. Computernamen (Client) LIVE  auslesen einer Variablen speichern.
$ClientName = $env:COMPUTERNAME # Den echten Computernamen des aktuellen Systems live als String holen.
$ClientLower = $ClientName.ToLower() # Den String zwingend in Kleinbuchstaben konvertieren (Windows-Standard im Reg-Key).
$ClientANSIBytes = [System.Text.Encoding]::ASCII.GetBytes($ClientLower) # Den String in ein ANSI (ASCII) Byte-Array umwandeln
if ($ClientANSIBytes.Length -lt 15) { # Falls der Name kürzer als 15 Bytes ist, auf exakt 15 Bytes mit Null-Bytes (0x00) auffüllen.
	$ClientANSIBytes += [byte[]]::new(15 - $ClientANSIBytes.Length)
}
$ClientANSIHEX = ([System.BitConverter]::ToString($ClientANSIBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

# 18. User-SID LIVE auslesen und in eine Variable speichern inkl. Längen-Header, Null-Terminierung und Längenananpassung (durch 4 teilbar.)
$SIDString = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value # Die echte SID des aktuellen Benutzers als String holen
$sidBytes = [System.Text.Encoding]::Unicode.GetBytes($SIDString) # Den String in ein UTF-16LE (Unicode) Byte-Array umwandeln
$sidBytes += @(0x00, 0x00) # Das abschließende Null-Zeichen (2 Byte für Unicode) hinzufügen.
$charCount = $sidBytes.Length / 2 # Die Zeichenlänge berechnen (Anzahl der Bytes geteilt durch 2)
$headerBytes = [System.BitConverter]::GetBytes([uint32]$charCount) # Den 4-Byte-Längen-Header im Little-Endian-Format erzeugen
$UserSIDBytes = $headerBytes + $sidBytes # Header und SID-Bytes zu dem exakten Segment zusammenfügen
if ($UserSIDBytes.Length % 4 -ne 0) {
    $UserSIDBytes += @(0x00, 0x00)
}
$UserSIDHEX = ([System.BitConverter]::ToString($UserSIDBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

# 19. Eindeutige Hardware-Identifikationsnummer (Volume-GUID) der Systempartition C: LIVE aus dem Windows-Kernel auslesen.
$CDrive = Get-CimInstance Win32_Volume -Filter "DriveLetter = 'C:'" # 1. Abruf der systemspezifischen Partitions-ID des Systemlaufwerks C:
if ($CDrive.DeviceID) { # Prüft, ob die ID für das Systemlaufwerk C: ausgelesen wurde.
	$CDrive.DeviceID -match '\{([^}]+)\}' | Out-Null # Isoliert die reine GUID (ID) aus dem geschweiften Klammerpaar des Kernel-Pfads.
	$CleanGuidString = $Matches[1]; $GuidObject = [Guid]$CleanGuidString # Konvertiert den ausgelesenen Text-String in ein .NET/Windows-Datenobjekt.
	$VolumeGuidBytes = $GuidObject.ToByteArray()  # Zerlegt die GUID in ein 16-Byte-Array und konvertiert die ersten drei Blöcke in das Little-Endian-Format.
	$VolumeGuidHEX = ([System.BitConverter]::ToString($VolumeGuidBytes) -replace '-' , ',').ToLower() # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)
}

# 20. NTFS Object-ID und Birth-Volume-ID des QuickLaunch-Ordners auslesen 
$Code = @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

public class NtfsFullObjectIdHelper {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern SafeFileHandle CreateFile(
        string lpFileName, uint dwDesiredAccess, uint dwShareMode,
        IntPtr lpSecurityAttributes, uint dwBirthDisposition,
        uint dwFlagsAndAttributes, IntPtr hTemplateFile);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool DeviceIoControl(
        SafeFileHandle hDevice, uint dwIoControlCode,
        IntPtr lpInBuffer, uint nInBufferSize,
        byte[] lpOutBuffer, uint nOutBufferSize,
        out uint lpBytesReturned, IntPtr lpOverlapped);

    public static byte[] GetFullObjectIdBuffer(string path) {
        using (SafeFileHandle handle = CreateFile(path, 0xC0000000, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero)) {
            if (handle.IsInvalid) throw new System.ComponentModel.Win32Exception();

            byte[] ObjectIdBytes = new byte[64];
            uint bytesReturned;
            if (!DeviceIoControl(handle, 0x000900C0, IntPtr.Zero, 0, ObjectIdBytes, (uint)ObjectIdBytes.Length, out bytesReturned, IntPtr.Zero)) {
                throw new System.ComponentModel.Win32Exception();
            }
            return ObjectIdBytes;
        }
    }
}
"@
# $QuickLaunchPath = [System.IO.Path]::GetFullPath("$env:APPDATA\Microsoft\Internet Explorer\Quick Launch")
Add-Type -TypeDefinition $Code -ErrorAction SilentlyContinue # Kompiliert den C#-Code zur Laufzeit im Arbeitsspeicher zu einer nutzbaren .NET-Klasse.
$ObjectIdBytes = [NtfsFullObjectIdHelper]::GetFullObjectIdBuffer($QuickLaunchPath) # Liest den 64-Byte NTFS-Object-ID-Puffer des QuickLaunch-Ordners aus und speichert ihn als Byte-Array.
# Die ausgelesene Byte-Kette duplizieren, vorne ein NULL-Byte hinzufügen und anschließend Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien).
$QLaunchBirthVolumeAndObjectIdFullHEX = ([System.BitConverter]::ToString([byte[]](@(0x00) + $ObjectIdBytes[16..31 + 0..15] + $ObjectIdBytes[16..31 + 0..15])) -replace '-', ',').ToLower()

# 21. Berechnet die Länge von ClientANSI bis Ende User-SID (110 + SID) und konvertiert die Längenangabe anschließend als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
$ClientToSidSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]($UserSIDBytes.Length + 110))) -replace '-', ',').ToLower()

# 22. Berechnet die Länge von Anfang User-SID bis VolumeGUID (SID + 41) und konvertiert die Längenangabe anschließend als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
$SidToVolumeSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]($UserSIDBytes.Length + 41))) -replace '-', ',').ToLower()

# 23. Berechnet die Länge von Längenangabe (2 Bytes) + direkten Header + User-SID (13 + SID) und konvertiert die Längenangabe anschließend als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
$SidBlockSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]($UserSIDBytes.Length + 13))) -replace '-', ',').ToLower()

# 24. Gibt den fester Wert für die Breite der Schnellstartleiste an und konvertiert die Breitenangabe anschließend als 2-Byte-Wert (UInt16, Little-Endian) in einen kommagetrennten HEX-String für die Registry.
$QuickLaunchWidth = 240
$QLaunchSizeHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]$QuickLaunchWidth)) -replace '-', ',').ToLower() + ",00,00"

# 25. Fixier-Status der Taskleiste auslesen (1 = nicht fixiert, 0 oder nicht vorhanden = fixiert)
$TaskbarLockState = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -ErrorAction SilentlyContinue).TaskbarSizeMove
if ($TaskbarLockState -eq 1) {
    # Taskleiste ist nicht fixiert (Griffleisten sichtbar)
    $QLaunchLock1HEX = "c0,06,00,00,00,00,00,00"
    $QLaunchLock2HEX = "c0,0c,00,00,00,00,00,00"
} else {
    # Taskleiste ist fixiert (Standard bei Neuinstallation oder Wert 0)
    $QLaunchLock1HEX = "40,07,00,00,00,00,00,00"
    $QLaunchLock2HEX = "40,0d,00,00,00,00,00,00"
}

# 26. Frei verfügbare Breite und Skalierungs-Höhen der Taskleiste in Pixeln berechnen.
# C#-Codeblock definieren, um auf die native Windows-Systembibliothek 'user32.dll' zuzugreifen
$Signature = @"
// Definiert eine Speicherstruktur (Struct) für ein Rechteck in Bildschirmkoordinaten exakt in der Reihenfolge, wie es Windows erwartet.
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
// Importiert 'FindWindow' aus user32.dll, um das Handle (IntPtr) eines Hauptfensters anhand seines Klassennamens und Titels abzurufen.
[DllImport("user32.dll")] public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);
// Importiert 'FindWindowEx' aus user32.dll, um das Handle (IntPtr) eines untergeordneten Kindfensters innerhalb eines Elternfensters anhand seines Klassennamens.
[DllImport("user32.dll")] public static extern IntPtr FindWindowEx(IntPtr hwndParent, IntPtr hwndChildAfter, string lpszClass, string lpszWindow);
// Importiert 'GetWindowRect' aus user32.dll, um die Bildschirm-Koordinaten eines Fensters (via Handle) in eine RECT-Struktur auszulesen und den Erfolg als bool zurückzugeben.
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
// Importiert 'GetDpiForWindow' aus user32.dll, um den aktuellen DPI-Wert (Skalierung) eines Fensters anhand seines Handles abzurufen.
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hwnd);
"@
if (-not ("Win32API.Win32Taskbar" -as [Type])) { # Prüft, ob die Klasse 'Win32API.Win32Taskbar' bereits in der Sitzung geladen ist, um Fehler bei mehrfacher Skriptausführung zu vermeiden.
    Add-Type -MemberDefinition $Signature -Name "Win32Taskbar" -Namespace "Win32API" # Kompiliert den C#-Code im RAM und stellt ihn unter dem Klassennamen [Win32API.Win32Taskbar] für PowerShell bereit.
}
$ShellTray = [Win32API.Win32Taskbar]::FindWindow("Shell_TrayWnd", [NullString]::Value) # Ermittelt das Fenster-Handle der Haupt-Taskleiste ('Shell_TrayWnd').
# Ermittelt das Fenster-Handle des beweglichen Taskleisten-Containers ('ReBarWindow32') innerhalb der Haupt-Taskleiste.
$ReBar     = [Win32API.Win32Taskbar]::FindWindowEx($ShellTray, [IntPtr]::Zero, "ReBarWindow32", [NullString]::Value)
$RectReBar = New-Object Win32API.Win32Taskbar+RECT # Erstellt ein leeres Koordinaten-Objekt vom Typ RECT für die ausgelesenen Pixel-Werte.
if ([Win32API.Win32Taskbar]::GetWindowRect($ReBar, [ref]$RectReBar)) { # Liest die Bildschirm-Koordinaten des Containers aus und prüft, ob der Abruf erfolgreich war.
    $TaskBarFreeWidth = $RectReBar.Right - $RectReBar.Left # Berechnet die frei verfügbare Breite des Taskleisten-Containers in Pixeln (Rechter Rand minus Linker Rand).
}
$TaskBarRestWidthHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16]($TaskBarFreeWidth - $QuickLaunchWidth - 4))) -replace '-', ',').ToLower() + ",00,00"
$Dpi = [Win32API.Win32Taskbar]::GetDpiForWindow($ShellTray) # Liest den aktuellen DPI-Wert der Taskleiste aus (96 = 100%, 120 = 125%, 144 = 150%, 168 = 175%).
$ScalePercent = [int](($Dpi / 96) * 100) # Rechnet den DPI-Wert in den prozentualen Skalierungsfaktor um.
# Berechnet die Innenhöhe der Taskleiste (Punkt 27) als 2-Byte Little-Endian HEX inkl. 6 NULL-Bytes.
$TaskBarInnerHeightHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16](30 + (($ScalePercent - 100) / 25 * 4)))) -replace '-', ',').ToLower() + ",00,00,00,00,00,00"
# Berechnet die Gesamthöhe der Taskleiste (Punkt 29) als 2-Byte Little-Endian HEX inkl. 6 NULL-Bytes.
$TaskBarOuterHeightHEX = ([System.BitConverter]::ToString([System.BitConverter]::GetBytes([uint16](40 * ($Dpi / 96)))) -replace '-', ',').ToLower() + ",00,00,00,00,00,00"

# 27. 13ter statischer Struktur-Bytes-Block der QuickLaunch. Beschreibt die Position (Taskleiste unten links) der Schnellstartleiste. Bei allen Variationen 100% gleich.
$QLaunchPosBlockHEX = "aa,4f,28,68,48,6a,d0,11,8c,78,00,c0,4f,d9,18,b4"

# 28. Alle generierten HEX-Strings zusammenführen.
$Part01 = $QLaunchStatic01HEX
$Part02 = $QlFtCreationTimeHEX
$Part03 = $QlFtAccessTimeHEX
$Part04 = $QlFtWriteTimeHEX
$Part05 = $QLaunchStatic02HEX
$Part06 = $PidlFullLengthSizeHEX
$Part07 = $QLaunchFullPidlHEX
$Part08 = $QLaunchStatic03HEX
$Part09 = $PidlLengthSizeHEX
$Part10 = $QLaunchStatic04HEX
$Part11 = $PidlLengthSizeHEX
$Part12 = $QLaunchStatic05HEX
$Part13 = $ClientANSIHEX
$Part14 = $QLaunchBirthVolumeAndObjectIdFullHEX
$Part15 = $ClientToSidSizeHEX
$Part16 = $QLaunchStatic06HEX
$Part17 = $SidToVolumeSizeHEX
$Part18 = $QLaunchStatic07HEX
$Part19 = $SidBlockSizeHEX
$Part20 = $QLaunchStatic08HEX
$Part21 = $UserSIDHEX
$Part22 = $QLaunchStatic09HEX
$Part23 = $VolumeGuidHEX
$Part24 = $QLaunchStatic10HEX
$Part25 = $QLaunchSizeHEX
$Part26 = $QLaunchLock1HEX
$Part27 = $TaskBarInnerHeightHEX
$Part28 = $NullBlock
$Part29 = $TaskBarOuterHeightHEX
$Part30 = $OneBlock
# Ab jetzt fängt der Block an, der hinzugefügt wird, sobald man die Schnellstartleiste aktiviert und links positioniert.
$Part31 = $OneBlock
$Part32 = $QLaunchPosBlockHEX
$Part33 = $TaskBarRestWidthHEX
$Part34 = $QLaunchLock2HEX
$Part35 = $TaskBarOuterHeightHEX
$Part36 = $NullBlock
$Part37 = $TaskBarOuterHeightHEX
$Part38 = $OneBlock
$TaskbarHex = @($Part01, $Part02, $Part03, $Part04, $Part05, $Part06, $Part07, $Part08, $Part09, $Part10, `
				$Part11, $Part12, $Part13, $Part14, $Part15, $Part16, $Part17, $Part18, $Part19, $Part20, `
				$Part21, $Part22, $Part23, $Part24, $Part25, $Part26, $Part27, $Part28, $Part29, $Part30, ` 
				$Part31, $Part32, $Part33, $Part34, $Part35, $Part36, $Part37, $Part38) -join ','
						
# -------------------------------------------------------------------------
# Teil 2. Den vorbereiteten Registry-Key LIVE injizieren & die Schnellstartleiste via ACL-LOCK aktivieren
# -------------------------------------------------------------------------

# 29. Erstellten Registry-Schlüssel in die Registry injizieren
if ($TaskbarHex) {
	$BinaryString = ($TaskbarHex -replace ',').ToUpper().Trim() # Kommas und Leerzeichen aus Hex-String entfernen da reg.exe das Format "AABBCC" erwartet
	$regProcess = Start-Process reg.exe -ArgumentList "add `"HKCU\$RegSubKey`" /v `"$RegValue`" /t REG_BINARY /d $BinaryString /f" -Wait -PassThru -NoNewWindow -RedirectStandardOutput "$env:TEMP\RegLog.tmp"
	Remove-Item -Path "$env:TEMP\RegLog.tmp" -Force # Temp-Datei wieder löschen.
	if ($regProcess.ExitCode -eq 0) {
	} else {
		[void](Write-Error "-> FEHLER: Die Live-Injektion ueber reg.exe schlug fehl." -ForegroundColor Red)
		Exit
	}
} else {
	[void](Write-Error "-> FEHLER: Der QuickLaunch REG-Key konnte nicht generiert werden." -ForegroundColor Red)
	Exit
}

# 30. Einstellungen für Desktop-Symbole > Kleine Symbole, Auto-Anordnen & Am Raster ausrichten
if (-not (Test-Path "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop")) { [void](New-Item -Path "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop" -Force) }
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop" -Name "IconSize" -Value 32 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop" -Name "FFlags" -Value 0x40000225 -Type DWord -Force

# 31. Schreibrechte entziehen (Regel für ACL auf Deny setzen)
try {
	Start-Sleep -Seconds 1
	$RegistryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegSubKey, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ChangePermissions)
	$ACL = $RegistryKey.GetAccessControl()
	$DenyRule = New-Object System.Security.AccessControl.RegistryAccessRule($Identity, "SetValue,CreateSubKey", "None", "None", "Deny")
	$ACL.AddAccessRule($DenyRule)
	$RegistryKey.SetAccessControl($ACL)
	$RegistryKey.Close()
} catch {
	[void](Write-Error "-> FEHLER beim Setzen der ACL-Sperre." -ForegroundColor Red)
	Exit
}

# 32. Explorer beenden
Start-Sleep -Seconds 1
Stop-Process -Name explorer -Force
Start-Sleep -Seconds 1

# 33. Schreibrechte wieder freigeben (Deny-Regel für ACL entfernen)
try {
	$RegistryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegSubKey, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ChangePermissions)
	$ACL = $RegistryKey.GetAccessControl()
	$ACL.RemoveAccessRule($DenyRule)
	$RegistryKey.SetAccessControl($ACL)
	$RegistryKey.Close()
} catch {
	[void](Write-Error "-> FEHLER beim Entfernen der ACL-Sperre." -ForegroundColor Red)
}

# 34. Explorer wieder starten
Start-Process explorer.exe
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() } # Weiches Beenden aller Datei-Explorer-Fenster (sauberer Shell-Neustart ohne Fenstererzwingung)
[void](Write-Host "[ERFOLG] Schnellstartleiste erfolgreich erstellt." -ForegroundColor Green)
