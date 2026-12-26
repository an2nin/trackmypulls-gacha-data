<#
This script helps locate the Convene History URL for the game "Wuthering Waves".
It searches various locations on your system to find the game installation directory
and then looks for the log files containing the Convene History URL.
If the URL is found, it copies it to your clipboard for easy access.

Note: If the script is unable to locate the URL automatically, it will prompt you
to manually enter the game installation path.

Disclaimer: This script may not work correctly if the game has been modified by
third-party tools or mods. If you encounter any issues, please join our Discord
server for assistance: https://discord.gg/DFKG4nqUD4
#>

Add-Type -AssemblyName System.Web

# Define registry paths to search
$registryPaths = @(
    "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

# Attempt to find the game installation path automatically
Write-Host "`n`nAttempting to locate the game installation directory..." -ForegroundColor Yellow

function Decrypt-ClientLog {
    param (
        [byte[]]$Data
    )

    $result = New-Object byte[] $Data.Length

    for ($i = 0; $i -lt $Data.Length; $i++) {
        $b = $Data[$i]

        if ((($b -band 0x0F) % 2) -eq 1) {
            $result[$i] = $b -bxor 0xA5
        }
        else {
            $result[$i] = $b -bxor 0xEF
        }
    }

    return $result
}

function Read-SharedFileBytes {
    param (
        [string]$Path
    )

    $stream = $null

    try {
        $stream = [System.IO.File]::Open(
            $Path,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            [System.IO.FileShare]::ReadWrite
        )

        $memoryStream = New-Object System.IO.MemoryStream
        $stream.CopyTo($memoryStream)
        return $memoryStream.ToArray()
    }
    finally {
        if ($stream) {
            $stream.Dispose()
        }
    }
}

# Returns the Client.log path for an install folder, or nothing if it has no log.
# Accepts both the outer folder and the "Wuthering Waves Game" folder inside it.
function Find-ClientLog {
    param (
        [string]$Path
    )

    $root = $Path.Trim().Trim('"', "'").TrimEnd('\', '/')
    if (!$root) {
        return
    }

    foreach ($folder in @($root, "$root\Wuthering Waves Game")) {
        $logPath = "$folder\Client\Saved\Logs\Client.log"
        try {
            if (Test-Path -LiteralPath $logPath -PathType Leaf -ErrorAction Stop) {
                return $logPath
            }
        }
        catch {
            # Not a readable path, keep looking
        }
    }
}

# Returns the Steam folder and every library folder added in Steam
function Get-SteamLibraryPaths {
    $steamPaths = @(
        (Get-ItemProperty -Path "Registry::HKEY_CURRENT_USER\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
        (Get-ItemProperty -Path "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Valve\Steam" -ErrorAction SilentlyContinue).InstallPath
    ) | Where-Object { $_ }

    foreach ($steamPath in $steamPaths) {
        $steamPath = $steamPath -replace '/', '\'
        $steamPath

        $libraryFile = "$steamPath\steamapps\libraryfolders.vdf"
        try {
            $libraryText = Get-Content -LiteralPath $libraryFile -Raw -Encoding UTF8 -ErrorAction Stop
            foreach ($match in [regex]::Matches($libraryText, '"path"\s+"([^"]+)"')) {
                $match.Groups[1].Value -replace '\\\\', '\'
            }
        }
        catch {
            # Library list missing or unreadable, the Steam folder itself is still searched
        }
    }
}

# Collect every folder the game might be installed in
$candidatePaths = @()

# Search registry entries for game installation path (Steam uses InstallLocation)
foreach ($regPath in $registryPaths) {
    try {
        $installedEntries = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "*wuthering*" }
        foreach ($entry in $installedEntries) {
            $candidatePaths += $entry.InstallPath
            $candidatePaths += $entry.InstallLocation
        }
    }
    catch {
        # Continue searching other registry paths
    }
}

# Search MUI cache for game installation path
$muiCachePath = "Registry::HKEY_CURRENT_USER\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache"
$muiCache = Get-ItemProperty -Path $muiCachePath -ErrorAction SilentlyContinue
if ($muiCache) {
    $filteredEntries = $muiCache.PSObject.Properties | Where-Object { $_.Value -like "*wuthering*" -and $_.Name -like "*client-win64-shipping.exe*" }
    foreach ($entry in $filteredEntries) {
        $candidatePaths += ($entry.Name -split '\\client\\')[0]
    }
}

# Search firewall rules for game installation path
$firewallPath = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules"
$firewallRules = Get-ItemProperty -Path $firewallPath -ErrorAction SilentlyContinue
if ($firewallRules) {
    $filteredEntries = $firewallRules.PSObject.Properties | Where-Object { $_.Value -like "*wuthering*" -and $_.Name -like "*client-win64-shipping*" }
    foreach ($entry in $filteredEntries) {
        $candidatePaths += (($entry.Value -split 'App=')[1] -split '\\client\\')[0]
    }
}

# Search every Steam library, including ones on other drives
foreach ($libraryPath in Get-SteamLibraryPaths) {
    $candidatePaths += "$libraryPath\steamapps\common\Wuthering Waves"
}

# Search common installation paths
$diskLetters = (Get-PSDrive).Name -match '^[a-z]$'
foreach ($diskLetter in $diskLetters) {
    $candidatePaths += "$diskLetter`:\Wuthering Waves"
    $candidatePaths += "$diskLetter`:\Wuthering Waves Game"
    $candidatePaths += "$diskLetter`:\Program Files\Epic Games\WutheringWavesj3oFh"
    $candidatePaths += "$diskLetter`:\SteamLibrary\steamapps\common\Wuthering Waves"
    $candidatePaths += "$diskLetter`:\Steam\steamapps\common\Wuthering Waves"
}

# If there is more than one install, use the one that was played last
$gachaLogPath = $candidatePaths |
    ForEach-Object { Find-ClientLog $_ } |
    Sort-Object { (Get-Item -LiteralPath $_).LastWriteTime } -Descending |
    Select-Object -First 1

# Prompt user for manual input if game installation path not found
while (!$gachaLogPath) {
    Write-Host "Game installation directory not found or log files missing. Please enter the game installation path or join our Discord server for assistance: https://discord.gg/DFKG4nqUD4"
    Write-Host "Common installation paths:" -ForegroundColor Yellow
    Write-Host "  C:\Wuthering Waves"
    Write-Host "  C:\Wuthering Waves\Wuthering Waves Game"
    Write-Host "  C:\Program Files\Epic Games\WutheringWavesj3oFh"
    Write-Host "  D:\SteamLibrary\steamapps\common\Wuthering Waves"
    $manualPath = Read-Host "Path"

    if ($manualPath) {
        $gachaLogPath = Find-ClientLog $manualPath
        if (!$gachaLogPath) {
            Write-Host "Could not find log files in the specified path. Please try again or join our Discord server for assistance." -ForegroundColor Red
        }
    }
    else {
        Write-Host "Invalid path entered. Please try again or join our Discord server for assistance." -ForegroundColor Red
    }
}

# Search for Convene History URL in log files
$gachaUrlEntry = $null

if (Test-Path -LiteralPath $gachaLogPath) {
    try {
        $encryptedBytes = Read-SharedFileBytes $gachaLogPath
        $decryptedBytes = Decrypt-ClientLog $encryptedBytes
    }
    catch {
        Write-Host "`nUnable to read the log file while the game is running. Close the game and try again, or rerun after the log is flushed." -ForegroundColor Red
        $decryptedBytes = $null
    }

    if ($decryptedBytes) {
        $text = [System.Text.Encoding]::UTF8.GetString($decryptedBytes)

        $gachaUrlEntry = [regex]::Matches(
            $text,
            'https://aki-gm-resources-oversea\.aki-game\.(?:net|com)[^\s"<>]+'
        ) |
            Select-Object -Last 1
    }
}

# Determine which URL to use and copy to clipboard
if ($gachaUrlEntry) {
    $urlToCopy = $gachaUrlEntry.Value

    if ([string]::IsNullOrWhiteSpace($urlToCopy)) {
        Write-Host "`nConvene History URL not found in the log files. Please ensure that Convene History is open in game" -ForegroundColor Red
    }
    else {
        Write-Host "`nThe Convene History URL was found inside the game's log file:"
        Write-Host "$gachaLogPath" -ForegroundColor Cyan

        Write-Host "`nConvene History URL:"
        Write-Host "$urlToCopy" -ForegroundColor Cyan
        Set-Clipboard $urlToCopy
        Write-Host "`nURL copied to clipboard. You can now paste it into https://trackmypulls.com/en/wuwa/tracker/import and click the 'Import' button." -ForegroundColor Green
    }
}
else {
    Write-Host "`nConvene History URL not found in the log files. Please ensure that Convene History is open in game." -ForegroundColor Red
}

Write-Host "`n"
