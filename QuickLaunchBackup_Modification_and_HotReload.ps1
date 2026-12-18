# QuickLaunchBackup_Modification_and_HotReload.ps1

# =========================================================================
# Registry-Key für Schnellstartleiste (User- & Hardwareunabhängig) modifizieren, LIVE injizieren & via ACL-LOCK aktivieren
# =========================================================================
# Teil 1. Backup-Datei QuickLaunchBackup.reg auslesen & den Registry-Key für Import vorbereiten
# -------------------------------------------------------------------------
[void](Write-Host "[INFO] Starte Initialisierung der Schnellstartleiste..." -ForegroundColor Cyan)
# Pfade definieren
$RegSubKey   = "Software\Microsoft\Windows\CurrentVersion\Explorer\Streams\Desktop" # QuickLaunch Registry-Pfad
$RegValue    = "TaskbarWinXP" # Name Registry-Key
$FullRegPath = "HKCU:\$RegSubKey" # Kompletter QuickLaunch Registry-Pfad
$ValueName = "TaskbarWinXP"
$RegFilePath = Join-Path $PSScriptRoot "QuickLaunchBackup.reg" # Die Datei "QuickLaunchBackup.reg" muss im gleichen Verzeichnis liegen, wie die Datei "Aktivierung der Schnellstartleiste über QuickLaunchBackup.reg.ps1"
$Identity = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name # Aktueller Windows-Benutzernamen

# Sicherstellen, dass die QuickLaunchBackup.reg existiert und falls nicht, diese Aufgabe überspringen
if (Test-Path $RegFilePath) {
	# -------------------------------------------------------------------------
	# Punkt 1. REG-Key aus der Datei QuickLaunchBackup.reg im User-Ordner auslesen, vorbereiten und im Zwischenspeicher legen.
	# -------------------------------------------------------------------------
	$RegData = Get-Content -Path $RegFilePath -Raw # Inhalt der auslesen und in den RAM legen
	$TaskbarHex = (Get-Content -Path $RegFilePath -Raw) -replace '(?s)^.*?=hex:' # Entfernt Inhalt von Anfang bis & inkl. =hex:

	# -------------------------------------------------------------------------
	# Punkt 2. Nutzer-Name auslesen und in Variablen speichern
	# -------------------------------------------------------------------------
	# Den Nutzer-Namen im kurzen 8.3-DOS-Format (~1) für den ANSI-Pfad zur Abwärtskompatibilität direkt über die Windows-API aus dem NTFS-Dateisystem auslesen und in eine Variable speichern.
	$UserFolder = "$env:USERPROFILE" # Pfad zum aktuellen Benutzerprofil-Ordner definieren.
	$FSO = New-Object -ComObject Scripting.FileSystemObject # Lädt das klassische Windows-Dateisystem-Werkzeug "Microsoft Scripting Runtime" mit dem darin enthaltenen FileSystemObject, da moderne PowerShell-Befehle den MS-DOS-Kurznamen nicht mehr nativ auslesen können.
	$FolderObject = $FSO.GetFolder($UserFolder) # Das FileSystemObject lädt tiefe System-Eigenschaften des Benutzerprofil-Ordners in die Variable $FolderObject
	$ShortName = $FolderObject.ShortName # Liest die im NTFS-Dateisystem hinterlegte 8.3-Namenskonvention (Kurzname) aus
	$UserNameANSIBytes = [System.Text.Encoding]::Default.GetBytes($ShortName) # Konvertiert mit Default (Windows-1252) den Benutzernamen in ein Byte-Array im ANSI Format.
	$UserNameANSIBytes += @(0x00) #Das abschließende Null-Zeichen (1 Byte für ANSI) hinzufügen
	$UserNameANSIHEX = ($UserNameANSIBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)
	# Dem User ANSI-Namen Nullbyte ",00" hinzufügen, falls Namenslänge Byte-Zahl ungerade ist.
	if (($UserNameANSIBytes.Length % 2) -ne 0) {
		$UserNameANSICalcHEX = $UserNameANSIHEX + ",00" # Ungerade: Nullbyte hinzufügen (+1 "00" Byte).
	} else {
		$UserNameANSICalcHEX = $UserNameANSIHEX # Gerade: Name bleibt.
	}
	# User ANSI-Namenslänge auf die nächste gerade Byte-Zahl aufrunden, falls notwendig.
	if (($UserNameANSIBytes.Length % 2) -ne 0) {
		$UserNameANSISize = $UserNameANSIBytes.Length + 1 # Ungerade: Aufrunden durch 1-Byte-Padding (+1 "00" Byte).
	} else {
		$UserNameANSISize = $UserNameANSIBytes.Length # Gerade: Länge passt.
	}

	# Nutzernamen in Unicode auslesen und in eine Variable speichern.
	$UserName = $env:USERNAME # Liest den Namen des aktuellen Benutzers aus.
	$UserNameUnicodeBytes = [System.Text.Encoding]::Unicode.GetBytes($UserName) # Konvertiert den Benutzernamen in ein Byte-Array im 16-Bit-Unicode Format (UTF-16 LE)
	$UserNameUnicodeBytes += @(0x00, 0x00) # Das abschließende Null-Zeichen (2 Byte für Unicode) hinzufügen.
	$UserNameUnicodeHEX = ($UserNameUnicodeBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)
	$UserNameUnicodeSize = $UserNameUnicodeBytes.Length

	# -------------------------------------------------------------------------
	# Punkt 3. Zeitstempeln auslesen und in Variablen speichern.
	# -------------------------------------------------------------------------
	# Den absoluten Pfad zum QuickLaunch Ordner des aktuellen Benutzers über das .NET-Dateisystem definieren
	$QuickLaunchPath = [System.IO.Path]::GetFullPath("$env:APPDATA\Microsoft\Internet Explorer\Quick Launch")
	$InfoQuickLaunchPath = New-Object System.IO.DirectoryInfo($QuickLaunchPath) # Zeitstempel-Objekte aus dem Dateisystem abgreifen

	# MS-DOS/FAT UTC-Zeitstempel > UTC Erstellungszeit (CreationTime) des Benutzerprofil-Ordners auslesenen und berechnen (nach oben runden).
	$UserProfilePath = $env:USERPROFILE # Dynamischen Pfad des aktuell angemeldeten Benutzers definieren
	$UTCUserCreationTime = (Get-Item $UserProfilePath).CreationTimeUtc # Die Erstellungszeit des User-Ordners an eine Variable speichern
	$SecondsCeil = if ($UTCUserCreationTime.Second % 2 -ne 0) { 1 } else { 2 } # Rundungsregel definieren > bei ungerader Zahl um 1, bei gerader um 2 erhöhen.
	$UserCreationCalcTime = $UTCUserCreationTime.AddSeconds($SecondsCeil) # Das gesamte Datum kaskadierend nach vorne durchrechnen lassen
	$UserTime = ([Math]::Min(29, [Math]::Round($UserCreationCalcTime.Second/2)) -bor ($UserCreationCalcTime.Minute -shl 5) -bor ($UserCreationCalcTime.Hour -shl 11)) # Konvertiert bitweise die Uhrzeit in ein 16-Bit-Zeitwort (WORD).
	$UserDate = ($UserCreationCalcTime.Day -bor ($UserCreationCalcTime.Month -shl 5) -bor (($UserCreationCalcTime.Year - 1980) -shl 9)) # Konvertiert bitweise das Datum in ein 16-Bit-Datumswort (WORD).
	$UserCreationCalcTimeHEX = "{0:x2},{1:x2},{2:x2},{3:x2}" -f ($UserDate -band 0xFF), ($UserDate -shr 8), ($UserTime -band 0xFF), ($UserTime -shr 8) # Konvertiert bitweise die Uhrzeit und das Datum in die komprimierte MS-DOS-32-Bit-Struktur (FAT-Zeitstempel).
	$UserCreationCalcTimeBytes = $UserCreationCalcTimeHEX -split ',' | ForEach-Object { [Convert]::ToByte($_, 16) } # Den kommagetrennten Hex-String wieder in ein Byte-Array umwandeln

	# FILETIME-Zeitstempel > UTC Erstellungszeit (CreationTime) des QuickLaunch Ordners auslesen.
	$QlFtCreationTime = $InfoQuickLaunchPath.CreationTimeUtc.ToFileTime() # UTC CreationTime auslesen
	$QlFtCreationTimeBytes = [System.BitConverter]::GetBytes($QlFtCreationTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
	$QlFtCreationTimeHEX = ($QlFtCreationTimeBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

	# FILETIME-Zeitstempel > UTC Zeitpunkt der letzten Änderung (WriteTime) vom QuickLaunch Ordner auslesen.
	$QlFtWriteTime = $InfoQuickLaunchPath.LastWriteTimeUtc.ToFileTime() # UTC WriteTime auslesen
	$QlFtWriteTimeBytes = [System.BitConverter]::GetBytes($QlFtWriteTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
	$QlFtWriteTimeHEX = ($QlFtWriteTimeBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

	# FILETIME-Zeitstempel > Letzten UTC Zugriffzeitpunkt (AccessTime) auf den QuickLaunch Ordner auslesen.
	$QlFtAccessTime = $InfoQuickLaunchPath.LastAccessTimeUtc.ToFileTime() # UTC AccessTime auslesen
	$QlFtAccessTimeBytes = [System.BitConverter]::GetBytes($QlFtAccessTime) # Konvertiert Datum und Uhrzeit in ein Byte-Array im Little-Endian Format.
	$QlFtAccessTimeHEX = ($QlFtAccessTimeBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

 	# MS-DOS/FAT Zeitstempel > UTC Zeitpunkt der letzten Änderung (WriteTime) vom QuickLaunch Ordner auslesen.
	$QlDosWriteTime = $InfoQuickLaunchPath.LastWriteTimeUtc
	$QlWTime = ([Math]::Min(29, [Math]::Round($QlDosWriteTime.Second/2)) -bor ($QlDosWriteTime.Minute -shl 5) -bor ($QlDosWriteTime.Hour -shl 11)) # Konvertiert bitweise die Uhrzeit in ein 16-Bit-Zeitwort (WORD).
	$QlWDate = ($QlDosWriteTime.Day -bor ($QlDosWriteTime.Month -shl 5) -bor (($QlDosWriteTime.Year - 1980) -shl 9)) # Konvertiert bitweise das Datum in ein 16-Bit-Datumswort (WORD).
	$QlDosWriteTimeHEX = "{0:x2},{1:x2},{2:x2},{3:x2}" -f ($QlWDate -band 0xFF), ($QlWDate -shr 8), ($QlWTime -band 0xFF), ($QlWTime -shr 8) # Konvertiert bitweise die Uhrzeit und das Datum in die komprimierte MS-DOS-32-Bit-Struktur (FAT-Zeitstempel).

	# -------------------------------------------------------------------------
	# Punkt 4. Gesamt-Bytegröße der PIDL-Struktur berechnen
	# -------------------------------------------------------------------------
	# Definiert die C#-Signaturen für den direkten Zugriff auf die nativen Funktionen der Windows-Systemdatei 'shell32.dll'.
	$Signature = '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr ILCreateFromPath(string pszPath); [DllImport("shell32.dll")] public static extern void ILFree(IntPtr pidl);'
	# Kompiliert die C#-Signaturen zur Laufzeit in den PowerShell-Speicher, falls die Klasse 'Win32Shell' dort noch nicht existiert.
	if (-not ("Win32Shell" -as [Type])) { Add-Type -MemberDefinition $Signature -Name "Win32Shell" -Namespace "Win32API" }
	$PidlPointer = [Win32API.Win32Shell]::ILCreateFromPath($QuickLaunchPath) # Ruft die Windows-API auf, um die binäre Pfadstruktur (IDList/PIDL) im Kernel-Speicher zu erstellen
	if ($PidlPointer -ne [IntPtr]::Zero) { # Stellt sicher, dass der vom Windows-Kernel zurückgegebene Speicherzeiger gültig ist und nicht Null ist.
		$Offset = 0 # Initialisiert den Byte-Zähler (Offset) bei 0, um die Speicheradresse der binären Struktur von Anfang an abzulaufen.
		# Schleife läuft so lange, wie das ausgelesene 2-Byte-Wort (Int16) an der aktuellen Speicheradresse ungleich 0 ist.
		while ([System.Runtime.InteropServices.Marshal]::ReadInt16($PidlPointer, $Offset) -ne 0) {
			$Offset += [System.Runtime.InteropServices.Marshal]::ReadInt16($PidlPointer, $Offset) # Liest die Größe des aktuellen Ordner-Blocks (2 Bytes) aus dem Speicher aus und addiert sie zum Gesamt-Offset hinzu.
		}
		$PidlLengthSize = $Offset + 2 # Berechnet die finale Bytegröße der PIDL-Struktur samt Terminal-Null
		$HexValue = "{0:x4}" -f $PidlLengthSize # Konvertiert die dezimale Byteanzahl in eine vierstellige HEX-Zeichenkette
		$PidlLengthHEX = $HexValue.Substring(2,2) + "," + $HexValue.Substring(0,2) # Dreht die HEX-Zeichenkette nach der Little-Endian-Regel um und trennt sie mit einem Komma.
		[Win32API.Win32Shell]::ILFree($PidlPointer) # Gibt den belegten Speicherbereich im Windows-Kernel wieder frei.
	}
	$PidlLengthHEXSize = ($PidlLengthHEX -split ',').Length

	# -------------------------------------------------------------------------
	# Punkt 5. Längen-Berechnung für User-Folder-Shell-Item (Benutzerprofil-Verzeichnis)
	# -------------------------------------------------------------------------
	# Größenberechnungen für User-Folder-Shell-Item (Benutzerprofil-Verzeichnis)
	$UserFoShellItemFullSize = $UserNameANSISize + 62 + $UserNameUnicodeSize # User-Folder-Shell-Item, Gesamtgröße berechnen nach Formel UserANSI-Name +1 (Byte bei Bedarf) + 62 (fixe Bytes) + UserUnicode-Name
	$UserFoShellItemPart1Size = $UserNameANSISize + 14 # User-Folder-Shell-Item, Größe für Block 1 berechnen nach Formel UserANSI-Name +1 (Byte bei Bedarf) + 14 (fixe Bytes)
	$UserFoShellItemPart2Size = $UserNameUnicodeSize + 48 # User-Folder-Shell-Item, Größe für Block 2 berechnen nach Formel UserUnicode-Name + 48 (fixe Bytes)

	# Größen in HEX-Werte umrechnen
	$UserFoShellItemFullSizeHEX = "{0:x2}" -f $UserFoShellItemFullSize # Gesamtgröße in HEX-Wert konvertieren.
	$UserFoShellItemFullSizeHEX = $UserFoShellItemFullSizeHEX + ",00" # Ungerade: Nullbyte hinzufügen
	$UserFoShellItemPart1SizeHEX = "{0:x2}" -f $UserFoShellItemPart1Size # Größe für Block 1 in HEX-Wert konvertieren.
	$UserFoShellItemPart1SizeHEX = $UserFoShellItemPart1SizeHEX + ",00" # Ungerade: Nullbyte hinzufügen
	$UserFoShellItemPart2SizeHEX = "{0:x2}" -f $UserFoShellItemPart2Size # Größe für Block 2 in HEX-Wert konvertieren.
	$UserFoShellItemPart2SizeHEX = $UserFoShellItemPart2SizeHEX + ",00" # Ungerade: Nullbyte hinzufügen
	
# -------------------------------------------------------------------------
# Punkt 6. MFT-Record-Index & MFT-Sequence-Nummer vom User-Ordner LIVE auslesen
# -------------------------------------------------------------------------
# C#-Code zur direkten Kommunikation mit der Windows-API definieren
if (-not ([System.Management.Automation.PSTypeName]'NtfsMftInfo').Type) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public class NtfsMftInfo {
    [StructLayout(LayoutKind.Sequential)]
    public struct BY_HANDLE_FILE_INFORMATION {
        public uint FileAttributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME CreationTime, LastAccessTime, LastWriteTime;
        public uint VolumeSerialNumber, FileSizeHigh, FileSizeLow, NumberOfLinks, FileIndexHigh, FileIndexLow;
    }
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern SafeFileHandle CreateFile(string lpFileName, uint dwDesiredAccess, uint dwShareMode, IntPtr lpSecurityAttributes, uint dwCreationDisposition, uint dwFlagsAndAttributes, IntPtr hTemplateFile);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetFileInformationByHandle(SafeFileHandle hFile, out BY_HANDLE_FILE_INFORMATION lpFileInformation);
}
"@
}
$UserPath = $env:USERPROFILE # Pfad zum Ordner definieren
$Handle = [NtfsMftInfo]::CreateFile($UserPath, 0x80, 7, [IntPtr]::Zero, 3, 0x02000000, [IntPtr]::Zero) # Öffnet den User-Ordner im Hintergrund und gibt eine Art „Zugriffsticket“ ($Handle) zurück
if (-not $Handle.IsInvalid) { # Prüft, ob das Ticket erfolgreich erstellt wurde
    try {
        $Info = New-Object NtfsMftInfo+BY_HANDLE_FILE_INFORMATION # Erstellt ein leeres Formular ($Info) mit passenden Feldern im Arbeitsspeicher
        if ([NtfsMftInfo]::GetFileInformationByHandle($Handle, [ref]$Info)) { # Reicht das Ticket ($Handle) und das leere Formular ([ref]$Info) zum Befüllen an Windows weiter
            [uint64]$FileRef = ([uint64]$Info.FileIndexHigh -shl 32) -bor [uint64]$Info.FileIndexLow # Fügt die zwei getrennten 32-Bit-Hälften (High & Low) zu einer einzigen 64-Bit-Zahl zusammen
            $Bytes = [BitConverter]::GetBytes($FileRef) # Zerlegt die 64-Bit-Zahl in ein 8-Byte-Array im Little-Endian-Format
            $MftIndexHEX    = ([BitConverter]::ToString($Bytes[0..5]) -replace '-', ',').ToLower() # Extrahiert die ersten 6 Bytes (MFT-Record-Index) und formatiert sie als HEX-String
            $SequenceNumHEX = ([BitConverter]::ToString($Bytes[6..7]) -replace '-', ',').ToLower() # Extrahiert die letzten 2 Bytes (Sequence-Number) und formatiert sie als HEX-String
            $UserMftRecordIdentHEX  = "$MftIndexHEX,$SequenceNumHEX" # Speichert MFT-Record-Index & Sequence-Number des User-Ordners als vollständigen HEX-String
            $UserMftRecordIdentSize = ($UserMftRecordIdentHEX -split ',').Length # Berechnet die Byte-Länge (8 Bytes)
        }
    }
    finally {
        $Handle.Dispose() # Schließt das Ticket ($Handle) sauber und gibt den Speicher wieder frei
    }
}

	# -------------------------------------------------------------------------
	# Punkt 7. User-Ordner NTFS-MFT-Eintragsnummer (Low-DWORD) aus der PIDL-Struktur auslesen.
	# -------------------------------------------------------------------------
	# Definiert die C#-Signaturen für den direkten Zugriff auf die nativen Funktionen der Windows-Systemdatei 'shell32.dll'.
	$Signature = '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr ILCreateFromPath(string pszPath); [DllImport("shell32.dll")] public static extern void ILFree(IntPtr pidl);'
	# Kompiliert die C#-Signaturen zur Laufzeit in den PowerShell-Speicher, falls die Klasse 'Win32Shell' dort noch nicht existiert.
	if (-not ("Win32Shell" -as [Type])) { Add-Type -MemberDefinition $Signature -Name "Win32Shell" -Namespace "Win32API" }
	# Ruft die kompilierte Win32-Funktion auf, um den Pfad des Benutzerprofils (C:\Users\Name) in eine unmanaged PIDL-Struktur umzuwandeln.
	$PidlPointer = [Win32API.Win32Shell]::ILCreateFromPath($env:USERPROFILE)
	if ($PidlPointer -ne [IntPtr]::Zero) { # # Prüft, ob das Erstellen des Pointers erfolgreich war, wenn der Wert ungleich Null (Zero).
		$Length = 0 # Initialisiert den Byte-Offset-Zähler auf 0 und deffiniert die Variable für die Gesamtgröße der PIDL-Struktur.
		while (($BlockSize = [System.Runtime.InteropServices.Marshal]::ReadInt16($PidlPointer, $Length)) -ne 0) {
			$Length += $BlockSize
		}
		$UserFullPidlBytes = New-Object Byte[] $Length # Erstellt im verwalteten PowerShell-Speicher ein neues, leeres Byte-Array mit der exakt berechneten Gesamtlänge der PIDL-Struktur.
		[System.Runtime.InteropServices.Marshal]::Copy($PidlPointer, $UserFullPidlBytes, 0, $Length) # Kopiert die gesamte PIDL-Struktur in die Variable $UserFullPidlBytes.
		[Win32API.Win32Shell]::ILFree($PidlPointer) # räumt den Windows-Speicher wieder auf
		for ($i = 0; $i -le ($UserFullPidlBytes.Length - $UserNameUnicodeBytes.Length); $i++) { # Direktes Scannen des Byte-Arrays nach der Namens-Sequenz
			$Match = $true
			for ($j = 0; $j -lt $UserNameUnicodeBytes.Length; $j++) {
				if ($UserFullPidlBytes[$i + $j] -ne $UserNameUnicodeBytes[$j]) {
					$Match = $false
					break
				}
			}
			if ($Match -and $i -ge 4) { # Bei Übereinstimmung die 4 Metadaten-Bytes unmittelbar vor dem Namen isolieren
				$PidlMftRecordBytes = $UserFullPidlBytes[($i - 4)..($i - 1)]
				$PidlMftRecordHEX = [System.BitConverter]::ToString($PidlMftRecordBytes) -replace '-' , ','
				$UserFullPidlHEX = [System.BitConverter]::ToString($UserFullPidlBytes) -replace '-' , ','
				break
			}
		}
	}

	# -------------------------------------------------------------------------
	# Punkt 8. User-Folder-Shell-Item anhand ausgelesener Werte nachbauen.
	# -------------------------------------------------------------------------
	$Part1 = $UserFoShellItemFullSizeHEX
	$Part2 = "31,00,00,00,00,00"
	$Part3 = $QlDosWriteTimeHEX
	$Part4 = "10,00"
	$Part5 = $UserNameANSICalcHEX
	$Part6 = $UserFoShellItemPart2SizeHEX
	$Part7 = "09,00,04,00,ef,be"
	$Part8 = $UserCreationCalcTimeHEX
	$Part9 = $QlDosWriteTimeHEX
	$Part10 = "2e,00,00,00"
	$Part11 = $UserMftRecordIdentHEX
	$Part12 = "00,00,00,00,00,00,00,00,00,00,00,00,00,00"
	$Part13 = $PidlMftRecordHEX
	$Part14 = $UserNameUnicodeHEX
	$Part15 = $UserFoShellItemPart1SizeHEX
	$UserFoShellHEXMod = @($Part1, $Part2, $Part3, $Part4, $Part5, $Part6, $Part7, $Part8, $Part9, $Part10, $Part11, $Part12, $Part13, $Part14, $Part15) -join ','

	# -------------------------------------------------------------------------
	# Punkt 9. Computernamen (Client) LIVE  auslesen einer Variablen speichern.
	# -------------------------------------------------------------------------
	$ClientName = $env:COMPUTERNAME # Den echten Computernamen des aktuellen Systems live als String holen.
	$ClientLower = $ClientName.ToLower() # Den String zwingend in Kleinbuchstaben konvertieren (Windows-Standard im Reg-Key).
	$ClientANSIBytes = [System.Text.Encoding]::ASCII.GetBytes($ClientLower) # Den String in ein ANSI (ASCII) Byte-Array umwandeln
	$ClientANSIBytes += @(0x00) #Das abschließende Null-Zeichen (1 Byte für ANSI) hinzufügen
	$ClientANSIHEX = ($ClientANSIBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)

	# -------------------------------------------------------------------------
	# Punkt 10. User-SID LIVE auslesen und in eine Variable speichern (inkl. Längen-Header und Null-Terminierung)
	# -------------------------------------------------------------------------
	$SIDString = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value # Die echte SID des aktuellen Benutzers als String holen
	$sidBytes = [System.Text.Encoding]::Unicode.GetBytes($SIDString) # Den String in ein UTF-16LE (Unicode) Byte-Array umwandeln
	$sidBytes += @(0x00, 0x00) # Das abschließende Null-Zeichen (2 Byte für Unicode) hinzufügen.
	$charCount = $sidBytes.Length / 2 # Die Zeichenlänge berechnen (Anzahl der Bytes geteilt durch 2)
	$headerBytes = [System.BitConverter]::GetBytes([uint32]$charCount) # Den 4-Byte-Längen-Header im Little-Endian-Format erzeugen
	$UserSIDBytes = $headerBytes + $sidBytes # Header und SID-Bytes zu dem exakten Segment zusammenfügen
	$UserSIDHEX = ($UserSIDBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien)


	# -------------------------------------------------------------------------
	# Punkt 11. Eindeutige Hardware-Identifikationsnummer (Volume-GUID) der Systempartition C: LIVE aus dem Windows-Kernel auslesen.
	# -------------------------------------------------------------------------
	$CDrive = Get-CimInstance Win32_Volume -Filter "DriveLetter = 'C:'" # 1. Abruf der systemspezifischen Partitions-ID des Systemlaufwerks C:
	if ($CDrive.DeviceID) { # Prüft, ob die ID für das Systemlaufwerk C: ausgelesen wurde.
		$CDrive.DeviceID -match '\{([^}]+)\}' | Out-Null # Isoliert die reine GUID (ID) aus dem geschweiften Klammerpaar des Kernel-Pfads.
		$CleanGuidString = $Matches[1]; $GuidObject = [Guid]$CleanGuidString # Konvertiert den ausgelesenen Text-String in ein .NET/Windows-Datenobjekt.
		$GuidBytes = $GuidObject.ToByteArray()  # Zerlegt die GUID in ein 16-Byte-Array und konvertiert die ersten drei Blöcke in das Little-Endian-Format.
		$GuidHEX = ($GuidBytes | ForEach-Object { "{0:x2}" -f $_ }) -join "," # Paarweise in HEX-Wert konvertieren (mit Komma getrennt, passend für Registry-Dateien).
		$GuidID = "{$($GuidObject.ToString().ToUpper())}" # Formatiert die GUID für die Kontrollanzeige in einen Text-String mit Großbuchstaben.	
	}

	# -------------------------------------------------------------------------
	# Punkt 12. Platzhaltern durch die erstellten HEX-Werte im Quick Launch Registry-Schlüssel ersetzen
	# -------------------------------------------------------------------------
	if ($TaskbarHex.Contains("UserFolderShellItem") -and `
		$TaskbarHex.Contains("QlFtCrTime") -and `
		$TaskbarHex.Contains("QlFtWrTime") -and `
		$TaskbarHex.Contains("QlFtAcTime") -and `
		$TaskbarHex.Contains("PIDLLength") -and `
		$TaskbarHex.Contains("UserCrTime") -and `
		$TaskbarHex.Contains("QlDsWrTime") -and `
		$TaskbarHex.Contains("ClientANSI") -and `
		$TaskbarHex.Contains("UserSID") -and `
		$TaskbarHex.Contains("VolumeGUID")
		) {
		$TaskbarHex = $TaskbarHex	-replace "UserFolderShellItem", $UserFoShellHEXMod `
									-replace "QlFtCrTime", $QlFtCreationTimeHEX `
									-replace "QlFtWrTime", $QlFtWriteTimeHEX `
									-replace "QlFtAcTime", $QlFtAccessTimeHEX `
									-replace "PIDLLength", $PidlLengthHEX `
									-replace "UserCrTime", $UserCreationCalcTimeHEX `
									-replace "QlDsWrTime", $QlDosWriteTimeHEX `
									-replace "ClientANSI", $ClientANSIHEX `
									-replace "UserSID", $UserSIDHEX `
									-replace "VolumeGUID", $GuidHEX
		}
}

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
