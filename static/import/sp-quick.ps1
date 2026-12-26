<#
This script gets the Revelation Records (gacha history) keys for the game
"Silver Palace" and builds an import string for TrackMyPulls.

The game does not keep its history links in a log or web cache, so the script asks
the game's servers for them, using the login the game saved on this PC:
  1. It finds the game's login data (SilverPalace\Saved\HeSDKGlobal\Data) and unlocks
     it. This only works on this PC, with the Windows user that plays the game.
  2. It sends that login to the game's own login server (login.elementagames.com) to
     look up your character and get a one-time ticket for each banner.
  3. It trades each ticket for a banner key on the gacha history server
     (pd-release-<region>-gacha.silverpalacegame.com), checks that the key works, and
     builds the import string. The string is a query string, so each part is named:
       uid=<UID>&world=<server>&region=<region>&host=<history server>&pool_<id>=<key>&...
     (there is one pool_ entry per banner)

Your saved login is only sent to the game's own login server. It is never shown, never
saved anywhere, never sent to TrackMyPulls, and it is not part of the import string.
The script asks for your permission first and reads nothing unless you type Y.

This is the automatic version. sp.ps1 gets the same keys without using your saved login:
it reads them through a temporary local proxy while you open the banners in game.

Note: If the script is unable to locate the game automatically, it will ask you for
the game folder.

Disclaimer: This script may stop working after a game update, or if the game has been
modified by third-party tools or mods. If you run into problems, join our Discord
server for help: https://discord.gg/DFKG4nqUD4
#>
[CmdletBinding()]
param()

# PowerShell 5.1 on older Windows may not enable TLS 1.2 by default
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$discordUrl = 'https://discord.gg/DFKG4nqUD4'
$importUrl = 'https://trackmypulls.com/en/sp/tracker/import'

# The login server, and the public key the game uses to encrypt what it sends there
$loginApi = 'https://login.elementagames.com/v3/api/v3/passport'
$loginPublicKey = 'MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEkd8yy112w3su3dipez5r14KmsZ1U7Yz4lWB6KOwQgbSg5i2/c6c1qwPaVvNngZq5TNw6itYAlIn7U5MrLcT5GQ=='
# Codes the login server answers with when the saved login is no longer valid
$loginExpiredCodes = @('401', '1001', '1028')

# The history page only opens for links signed with this value (it is the same for everyone)
$historySignKey = 'x8flJNZFMnUbEoJtueR2cyr0ytNEfs7h'
$listPath = '/server/index.php/gacha/get_list'

# Every banner gets its own key. Add new pool ids here when the game adds a banner type.
$banners = @(
    @{ PoolId = '2001'; Name = 'Limited-Time Repertoire' }
    @{ PoolId = '3001'; Name = 'Limited-Time Monologue' }
    @{ PoolId = '1001'; Name = 'Standard Repertoire' }
    @{ PoolId = '1002'; Name = 'Standard Monologue' }
    @{ PoolId = '4001'; Name = 'Debut Performance' }
)

# world_id -> region in the history host name, and the server's UTC offset in seconds
$servers = @{
    '976' = @{ Name = 'Asia'; Region = 'asia'; UtcOffset = 28800 }
    '977' = @{ Name = 'HK, MO, TW'; Region = 'hmt'; UtcOffset = 28800 }
    '978' = @{ Name = 'Europe'; Region = 'eu'; UtcOffset = 3600 }
    '979' = @{ Name = 'Americas'; Region = 'na'; UtcOffset = -18000 }
}

$helperSource = @'
using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text;

// Reads the game's key/value store (MMKV format): a data file, plus a .crc file that
// says how much of the data file is in use.
public static class TmpSpStore
{
    public static Dictionary<string, byte[]> Read(byte[] data, byte[] meta)
    {
        Dictionary<string, byte[]> values = new Dictionary<string, byte[]>();
        int end = 4 + UsedSize(data, meta);
        int pos = 4;
        int length;
        if (!TryReadLength(data, end, ref pos, out length)) return values;

        // Entries are only ever appended, so a later one replaces an earlier one
        while (pos < end)
        {
            byte[] key, value;
            if (!TryReadBlock(data, end, ref pos, out key) || !TryReadBlock(data, end, ref pos, out value)) break;
            if (key.Length == 0) break;
            string name = Encoding.UTF8.GetString(key);
            if (value.Length == 0) values.Remove(name);
            else values[name] = value;
        }
        return values;
    }

    // Text values carry their own length in front
    public static string Text(Dictionary<string, byte[]> values, string name)
    {
        byte[] value, text;
        int pos = 0;
        if (!values.TryGetValue(name, out value)) return "";
        return TryReadBlock(value, value.Length, ref pos, out text) ? Encoding.UTF8.GetString(text) : "";
    }

    // The size is stored in up to three places depending on the format version. Use the one
    // whose checksum matches; if the game is writing right now, settle for one that fits.
    private static int UsedSize(byte[] data, byte[] meta)
    {
        if (data.Length < 8 || meta.Length < 40) throw new InvalidOperationException("the login data file is incomplete");
        uint[] sizes = { BitConverter.ToUInt32(meta, 28), BitConverter.ToUInt32(data, 0), BitConverter.ToUInt32(meta, 32) };
        uint[] checksums = { BitConverter.ToUInt32(meta, 0), BitConverter.ToUInt32(meta, 0), BitConverter.ToUInt32(meta, 36) };
        int fallback = 0;
        for (int i = 0; i < sizes.Length; i++)
        {
            if (sizes[i] == 0 || sizes[i] > data.Length - 4) continue;
            if (Crc32(data, 4, (int)sizes[i]) == checksums[i]) return (int)sizes[i];
            if (fallback == 0) fallback = (int)sizes[i];
        }
        return fallback;
    }

    private static bool TryReadLength(byte[] data, int end, ref int pos, out int length)
    {
        long value = 0;
        length = 0;
        for (int shift = 0; shift < 35 && pos < end; shift += 7)
        {
            byte b = data[pos++];
            value |= (long)(b & 0x7F) << shift;
            if ((b & 0x80) != 0) continue;
            if (value > int.MaxValue) return false;
            length = (int)value;
            return true;
        }
        return false;
    }

    private static bool TryReadBlock(byte[] data, int end, ref int pos, out byte[] block)
    {
        int length;
        block = null;
        if (!TryReadLength(data, end, ref pos, out length) || length > end - pos) return false;
        block = new byte[length];
        Buffer.BlockCopy(data, pos, block, 0, length);
        pos += length;
        return true;
    }

    private static uint Crc32(byte[] data, int offset, int count)
    {
        uint crc = 0xFFFFFFFF;
        for (int i = offset; i < offset + count; i++)
        {
            crc ^= data[i];
            for (int bit = 0; bit < 8; bit++) crc = (crc >> 1) ^ ((crc & 1) * 0xEDB88320);
        }
        return ~crc;
    }
}

// AES-GCM, which Windows PowerShell 5.1 does not include. Messages are laid out as
// nonce (12 bytes), encrypted data, tag (16 bytes).
public static class TmpSpGcm
{
    private const int NonceSize = 12;
    private const int TagSize = 16;

    public static byte[] Encrypt(byte[] key, byte[] nonce, byte[] plain)
    {
        if (nonce.Length != NonceSize) throw new ArgumentException("nonce");
        byte[] message = new byte[NonceSize + plain.Length + TagSize];
        Buffer.BlockCopy(nonce, 0, message, 0, NonceSize);
        Buffer.BlockCopy(plain, 0, message, NonceSize, plain.Length);
        using (Aes aes = CreateBlockCipher(key))
        using (ICryptoTransform cipher = aes.CreateEncryptor())
        {
            ApplyKeystream(cipher, message, plain.Length);
            Buffer.BlockCopy(ComputeTag(cipher, message, plain.Length), 0, message, NonceSize + plain.Length, TagSize);
        }
        return message;
    }

    public static byte[] Decrypt(byte[] key, byte[] message)
    {
        int count = message.Length - NonceSize - TagSize;
        if (count < 0) throw new CryptographicException("The server's answer is too short.");
        byte[] work = (byte[])message.Clone();
        using (Aes aes = CreateBlockCipher(key))
        using (ICryptoTransform cipher = aes.CreateEncryptor())
        {
            byte[] tag = ComputeTag(cipher, work, count);
            int difference = 0;
            for (int i = 0; i < TagSize; i++) difference |= tag[i] ^ work[NonceSize + count + i];
            if (difference != 0) throw new CryptographicException("The server's answer could not be verified.");
            ApplyKeystream(cipher, work, count);
        }
        byte[] plain = new byte[count];
        Buffer.BlockCopy(work, NonceSize, plain, 0, count);
        return plain;
    }

    private static Aes CreateBlockCipher(byte[] key)
    {
        Aes aes = Aes.Create();
        aes.Mode = CipherMode.ECB;
        aes.Padding = PaddingMode.None;
        aes.Key = key;
        return aes;
    }

    private static byte[] EncryptCounter(ICryptoTransform cipher, byte[] message, uint counter)
    {
        byte[] block = new byte[16];
        Buffer.BlockCopy(message, 0, block, 0, NonceSize);
        for (int i = 0; i < 4; i++) block[15 - i] = (byte)(counter >> (8 * i));
        return cipher.TransformFinalBlock(block, 0, 16);
    }

    private static void ApplyKeystream(ICryptoTransform cipher, byte[] message, int count)
    {
        byte[] stream = null;
        for (int i = 0; i < count; i++)
        {
            // Counter 1 is reserved for the tag
            if (i % 16 == 0) stream = EncryptCounter(cipher, message, (uint)(i / 16) + 2);
            message[NonceSize + i] ^= stream[i % 16];
        }
    }

    private static byte[] ComputeTag(ICryptoTransform cipher, byte[] message, int count)
    {
        byte[] hashKey = cipher.TransformFinalBlock(new byte[16], 0, 16);
        ulong keyHigh = ReadBigEndian(hashKey, 0), keyLow = ReadBigEndian(hashKey, 8);
        ulong high = 0, low = 0;
        for (int offset = 0; offset < count; offset += 16)
        {
            byte[] block = new byte[16];
            Buffer.BlockCopy(message, NonceSize + offset, block, 0, Math.Min(16, count - offset));
            high ^= ReadBigEndian(block, 0);
            low ^= ReadBigEndian(block, 8);
            Multiply(ref high, ref low, keyHigh, keyLow);
        }
        low ^= (ulong)count * 8;
        Multiply(ref high, ref low, keyHigh, keyLow);

        byte[] tag = EncryptCounter(cipher, message, 1);
        for (int i = 0; i < 8; i++)
        {
            tag[i] ^= (byte)(high >> (56 - 8 * i));
            tag[8 + i] ^= (byte)(low >> (56 - 8 * i));
        }
        return tag;
    }

    // Multiplication in GF(2^128) as GCM defines it, first bit = highest bit
    private static void Multiply(ref ulong high, ref ulong low, ulong keyHigh, ulong keyLow)
    {
        ulong resultHigh = 0, resultLow = 0;
        for (int i = 0; i < 128; i++)
        {
            ulong bit = i < 64 ? high >> (63 - i) : low >> (127 - i);
            if ((bit & 1) != 0) { resultHigh ^= keyHigh; resultLow ^= keyLow; }
            bool carry = (keyLow & 1) != 0;
            keyLow = (keyLow >> 1) | (keyHigh << 63);
            keyHigh >>= 1;
            if (carry) keyHigh ^= 0xE100000000000000;
        }
        high = resultHigh;
        low = resultLow;
    }

    private static ulong ReadBigEndian(byte[] data, int offset)
    {
        ulong value = 0;
        for (int i = 0; i < 8; i++) value = (value << 8) | data[offset + i];
        return value;
    }
}
'@

# Shows only the first and last 4 characters so keys never end up whole in a screenshot
function Hide-Token {
    param ([string]$Token)

    if (-not $Token) {
        return ''
    }
    if ($Token.Length -le 8) {
        return '****'
    }
    return $Token.Substring(0, 4) + '...' + $Token.Substring($Token.Length - 4)
}

# The game may be running, so open its files without locking them
function Read-SharedFileBytes {
    param ([string]$Path)

    $stream = [System.IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite, Delete')
    try {
        $memory = New-Object System.IO.MemoryStream
        $stream.CopyTo($memory)
        return , $memory.ToArray()
    }
    finally {
        $stream.Dispose()
    }
}

# Returns the login data folder of a game installed in a folder or up to 3 levels below it.
# The depth covers the standard install, the launcher folder and the Epic Games version.
function Get-DataFolders {
    param ([string]$Folder)

    $level = @("$Folder".Trim().Trim('"').Replace('/', '\') | Where-Object { $_ })
    for ($depth = 0; $depth -le 3 -and $level.Count -gt 0; $depth++) {
        $found = @(foreach ($parent in $level) {
            foreach ($sub in @('Saved', 'SilverPalace\Saved')) {
                $data = "$($parent.TrimEnd('\'))\$sub\HeSDKGlobal\Data"
                if (@('HeSDK', 'HeSDK.crc', '.kv_mk.bin' | Where-Object { -not (Test-Path -LiteralPath "$data\$_") }).Count -eq 0) {
                    $data
                }
            }
        })
        if ($found.Count -gt 0) {
            return $found
        }
        $level = @($level | ForEach-Object { Get-ChildItem -LiteralPath $_ -Directory -ErrorAction SilentlyContinue } | ForEach-Object { $_.FullName })
    }
}

# Lists places the game may be installed in, most reliable first
function Get-InstallFolders {
    # The running game: <game>\SilverPalace\Binaries\Win64\<exe>
    Get-Process -Name 'SilverPalaceClient-Win64-Shipping' -ErrorAction SilentlyContinue |
        Where-Object { $_.Path } |
        ForEach-Object { Split-Path (Split-Path (Split-Path $_.Path)) }

    # The launcher remembers where it installed the game
    Get-ChildItem -Path "$env:APPDATA\*SilverPalaceLauncher*\game_install_binding.conf.dat" -ErrorAction SilentlyContinue |
        ForEach-Object {
            foreach ($match in [regex]::Matches([System.IO.File]::ReadAllText($_.FullName), '"SilverPalacer?Path"\s*:\s*("(?:[^"\\]|\\.)*")')) {
                # Decode the JSON string, which may contain escaped characters
                ConvertFrom-Json $match.Groups[1].Value
            }
        }

    # Installed programs
    Get-ItemProperty -ErrorAction SilentlyContinue -Path @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    ) | Where-Object { $_.DisplayName -like '*Silver*Palace*' } | ForEach-Object { $_.InstallLocation }

    # Common folders on every drive
    foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
        if ($drive.DriveType -ne 'Fixed' -or -not $drive.IsReady) {
            continue
        }
        foreach ($parent in @('', 'Program Files\', 'Program Files (x86)\', 'Games\', 'Epic Games\', 'Program Files\Epic Games\')) {
            Get-ChildItem -Path "$($drive.Name)$parent*Silver*Palace*" -Directory -ErrorAction SilentlyContinue |
                ForEach-Object { $_.FullName }
        }
    }
}

# Unlocks the saved login: Windows unlocks the master key, which then decrypts the login itself
function Unprotect-SavedLogin {
    param ([string]$DataFolder, [string]$Encrypted)

    $lockedKey = Read-SharedFileBytes (Join-Path $DataFolder '.kv_mk.bin')
    try {
        $masterKey = [System.Security.Cryptography.ProtectedData]::Unprotect($lockedKey, $null, 'CurrentUser')
    }
    catch {
        throw 'Windows could not unlock the saved login. Run this script on the PC and Windows user you play with, not as another user.'
    }

    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $hash = [BitConverter]::ToString($sha256.ComputeHash($masterKey)).Replace('-', '').ToLowerInvariant()
        $aes.Key = [System.Text.Encoding]::ASCII.GetBytes($hash.Substring(0, 24))
        $aes.IV = [System.Text.Encoding]::ASCII.GetBytes($hash.Substring(24, 16))
        $data = [Convert]::FromBase64String($Encrypted)
        $plain = $aes.CreateDecryptor().TransformFinalBlock($data, 0, $data.Length)
    }
    finally {
        $aes.Dispose()
        $sha256.Dispose()
    }
    return [System.Text.Encoding]::UTF8.GetString($plain) | ConvertFrom-Json
}

# Reads the saved login from a data folder, or returns $null if nobody is signed in there
function Read-SavedLogin {
    param ([string]$DataFolder)

    $store = [TmpSpStore]::Read(
        (Read-SharedFileBytes (Join-Path $DataFolder 'HeSDK')),
        (Read-SharedFileBytes (Join-Path $DataFolder 'HeSDK.crc'))
    )
    $encrypted = [TmpSpStore]::Text($store, 'HeSDKAccount.HeSDKUserInfo_onekey')
    if (-not $encrypted) {
        return $null
    }
    $login = Unprotect-SavedLogin $DataFolder $encrypted
    if (-not $login.ChannelToken -or -not $login.HeiToken) {
        return $null
    }

    $userId = [TmpSpStore]::Text($store, 'HeSDKUserInfo.HeSDKGameUserId')
    $gameVersion = [TmpSpStore]::Text($store, 'HeSDKMetaInfo.LastVersion')
    return @{
        ChannelToken = [string]$login.ChannelToken
        HeiToken     = [string]$login.HeiToken
        Channel      = if ($login.ChannelName) { [string]$login.ChannelName } else { 'email' }
        UserId       = if ($userId) { $userId } else { [string]$login.SdkUid }
        # The character that was played last on this PC
        RoleId       = [TmpSpStore]::Text($store, 'HeSDKUserInfo.HeSDKGameRoleId')
        WorldId      = [TmpSpStore]::Text($store, 'HeSDKUserInfo.HeSDKGameServerId')
        GameVersion  = if ($gameVersion) { $gameVersion } else { '1.0.1.0' }
        DeviceId     = Get-DeviceId
    }
}

# Finds the saved login, asking for the game folder if it is not in any known place
function Find-SavedLogin {
    $problem = $null
    $folders = @(Get-InstallFolders | ForEach-Object { Get-DataFolders $_ } | Select-Object -Unique)

    while ($true) {
        foreach ($folder in $folders) {
            try {
                $login = Read-SavedLogin $folder
                if ($login) {
                    Write-Host "Found your saved login in $folder" -ForegroundColor Green
                    return $login
                }
                $problem = 'Nobody is signed in to the game on this PC. Open the game, sign in, then run this command again.'
            }
            catch {
                $problem = $_.Exception.Message
            }
        }
        if ($problem) {
            throw $problem
        }

        Write-Host 'Could not find the game automatically.' -ForegroundColor Yellow
        $answer = Read-Host 'Enter the folder Silver Palace is installed in (or just press Enter to quit)'
        if (-not $answer) {
            throw 'The game folder was not found. Open the game and sign in at least once on this PC, then run this command again.'
        }
        $folders = @(Get-DataFolders $answer | Select-Object -Unique)
    }
}

# The launcher gives every PC an id, which the login server expects to see again
function Get-DeviceId {
    $deviceId = Get-ItemProperty -ErrorAction SilentlyContinue -Path @(
        'HKLM:\SOFTWARE\Happyelements\*'
        'HKCU:\SOFTWARE\Happyelements\*'
        'HKLM:\SOFTWARE\WOW6432Node\Happyelements\*'
    ) | Where-Object { $_.PSChildName -like '*SilverPalace*' -and $_.DeviceUDID } | Select-Object -First 1 -ExpandProperty DeviceUDID
    if (-not $deviceId) {
        throw 'Could not find the device id of the Silver Palace launcher. Open the launcher once, then run this command again.'
    }
    return [string]$deviceId
}

# Agrees on a one-time encryption key with the login server (ECDH on the P-256 curve)
function New-LoginSession {
    # A P-256 public key is a fixed 27-byte header followed by the 64-byte point. Windows
    # wants the same point behind its own 8-byte header ("ECK1", then the size of 32).
    $serverKey = [Convert]::FromBase64String($loginPublicKey)
    [byte[]]$windowsHeader = 0x45, 0x43, 0x4B, 0x31, 0x20, 0, 0, 0
    [byte[]]$serverBlob = $windowsHeader + $serverKey[27..90]
    $blobFormat = [System.Security.Cryptography.CngKeyBlobFormat]::EccPublicBlob

    $imported = [System.Security.Cryptography.CngKey]::Import($serverBlob, $blobFormat)
    $exchange = New-Object System.Security.Cryptography.ECDiffieHellmanCng 256
    try {
        $exchange.KeyDerivationFunction = 'Hash'
        $exchange.HashAlgorithm = [System.Security.Cryptography.CngAlgorithm]::Sha256
        $clientBlob = $exchange.Key.Export($blobFormat)
        return @{
            Key       = $exchange.DeriveKeyMaterial($imported)
            PublicKey = [Convert]::ToBase64String([byte[]]($serverKey[0..26] + $clientBlob[8..71]))
        }
    }
    finally {
        $exchange.Dispose()
        $imported.Dispose()
    }
}

# Calls the login server the way the game does and returns the decrypted answer
function Invoke-LoginApi {
    param ([string]$Path, [hashtable]$Body, [hashtable]$Login)

    $session = New-LoginSession
    $nonce = New-Object byte[] 12
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $random.GetBytes($nonce)
    $random.Dispose()

    $Body.channelToken = $Login.ChannelToken
    $Body.heiToken = $Login.HeiToken
    $json = [System.Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Compress))

    $response = Invoke-RestMethod -Uri "$loginApi/$Path" -Method Post -UseBasicParsing -TimeoutSec 20 `
        -ContentType 'application/json' -Body ([Convert]::ToBase64String([TmpSpGcm]::Encrypt($session.Key, $nonce, $json))) `
        -Headers @{
            'Lys-Service'               = 'app'
            'Lys-Client-Pub'            = $session.PublicKey
            'Lys-Request-Base64Encoded' = 'true'
            'Lys-DcAppId'               = 'silver_pcen_prod'
            'Lys-PageSource'            = 'login'
            'Lys-SessionId'             = [Guid]::NewGuid().ToString('N').ToUpperInvariant()
            'Lys-TraceId'               = [Guid]::NewGuid().ToString('N')
            'Sdk-AppId'                 = 'silver'
            'Sdk-Platform'              = 'windows'
            'Sdk-ChannelName'           = $Login.Channel
            'Sdk-GameVersion'           = $Login.GameVersion
            'Sdk-Udid'                  = $Login.DeviceId
        }

    if ([string]$response.code -in $loginExpiredCodes) {
        # Marked so the caller can tell it apart from a problem with a single banner
        $expired = New-Object System.UnauthorizedAccessException 'Your saved login has expired. Open the game, sign in again, then run this command again.'
        throw $expired
    }
    if ([string]$response.code -ne '0' -or -not $response.data) {
        throw "the login server answered with code $($response.code): $($response.message)"
    }

    $answer = [TmpSpGcm]::Decrypt($session.Key, [Convert]::FromBase64String([string]$response.data))
    return [System.Text.Encoding]::UTF8.GetString($answer) | ConvertFrom-Json
}

# Returns the account's characters, the one played last on this PC first
function Get-Characters {
    param ([hashtable]$Login)

    $lastPlayed = @{ RoleId = $Login.RoleId; WorldId = $Login.WorldId; UserId = $Login.UserId; Name = '' }
    try {
        $answer = Invoke-LoginApi 'role/query' @{ roleQueryScope = 'AUTO_ASSOCIATED' } $Login
    }
    catch [System.UnauthorizedAccessException] {
        throw
    }
    catch {
        # Without the list we can still use the character the game saved
        if ($lastPlayed.RoleId -and $lastPlayed.WorldId) {
            return , @($lastPlayed)
        }
        throw
    }

    $found = [ordered]@{}
    $roles = $answer.list | Where-Object { $_.appId -eq 'silver' -and $_.roleUid } |
        Sort-Object @{ Expression = { [string]$_.roleUid -eq $Login.RoleId -and [string]$_.serverId -eq $Login.WorldId }; Descending = $true },
            @{ Expression = { [long]$_.updatedAt }; Descending = $true }
    foreach ($role in $roles) {
        $id = "$($role.serverId)/$($role.roleUid)"
        if (-not $found.Contains($id)) {
            $found[$id] = @{
                RoleId  = [string]$role.roleUid
                WorldId = [string]$role.serverId
                UserId  = if ($role.sdkUid) { [string]$role.sdkUid } else { $Login.UserId }
                Name    = [string]$role.roleName
            }
        }
    }

    if ($found.Count -eq 0) {
        if (-not $lastPlayed.RoleId -or -not $lastPlayed.WorldId) {
            throw 'This account has no Silver Palace character yet.'
        }
        return , @($lastPlayed)
    }
    return , @($found.Values)
}

function Get-ServerName {
    param ([string]$WorldId)

    if ($servers.ContainsKey($WorldId)) {
        return $servers[$WorldId].Name
    }
    return "server $WorldId"
}

function Select-Character {
    param ([object[]]$Characters)

    if ($Characters.Count -eq 1) {
        return $Characters[0]
    }

    Write-Host "`nThis account has more than one character:" -ForegroundColor Yellow
    for ($i = 0; $i -lt $Characters.Count; $i++) {
        $character = $Characters[$i]
        Write-Host "  $($i + 1)) UID $($character.RoleId), $(Get-ServerName $character.WorldId)  $($character.Name)"
    }
    while ($true) {
        $answer = Read-Host "Which one do you want to import? (1-$($Characters.Count), Enter = 1)"
        if (-not $answer) {
            return $Characters[0]
        }
        $number = 0
        if ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $Characters.Count) {
            return $Characters[$number - 1]
        }
    }
}

# Opens a banner's history page the way the game does and reads the key from it
function Get-BannerKey {
    param ([string]$PoolId, [hashtable]$Character, [hashtable]$Login, [string]$GachaHost)

    $answer = Invoke-LoginApi 'authorize' @{ udid = $Login.DeviceId; channelName = $Login.Channel } $Login
    if (-not $answer.ticket) {
        throw 'the login server did not return a ticket'
    }

    # The signature covers the parameters in alphabetical order
    $server = $servers[$Character.WorldId]
    $query = @(
        'inapp=1'
        'lang=c_en'
        'packtype=release'
        "pool_id=$PoolId"
        "region=$($server.Region)"
        "role_id=$([Uri]::EscapeDataString($Character.RoleId))"
        "ticket=$([Uri]::EscapeDataString([string]$answer.ticket))"
        "timeoffset=$($server.UtcOffset)"
        "timestamp=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
        "udid=$([Uri]::EscapeDataString($Login.DeviceId))"
        "user_id=$([Uri]::EscapeDataString($Character.UserId))"
        "world_id=$([Uri]::EscapeDataString($Character.WorldId))"
    ) -join '&'
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $sign = [BitConverter]::ToString($md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($query + $historySignKey))).Replace('-', '').ToLowerInvariant()
    $md5.Dispose()

    $page = Invoke-WebRequest -Uri "https://$GachaHost/gacha/redirect?$query&sign=$sign" -UseBasicParsing -TimeoutSec 20
    if ([string]$page.Content -notmatch 'GACHA_ACCESS_TOKEN\s*=\s*["'']([^"'']+)["'']') {
        throw 'the history page did not contain a key'
    }
    return $Matches[1]
}

# Returns a short description ("<banner name>, <n> pages") if the key works, otherwise $null
function Test-GachaToken {
    param ([string]$GachaHost, [string]$Token)

    try {
        $t = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
        $response = Invoke-RestMethod -Uri "https://$GachaHost$($listPath)?page=1&cursor=&t=$t" `
            -Headers @{ Authorization = "Bearer $Token" } -UseBasicParsing -TimeoutSec 20
    }
    catch {
        return $null
    }

    if ($response.code -ne 0 -or -not $response.data) {
        return $null
    }

    $rows = @($response.data.log_data | Where-Object { $_ })
    if ($rows.Count -eq 0) {
        return 'no records yet'
    }
    return "$($rows[0].pool_type_name), $($response.data.total_page) pages"
}

# Gets a checked key for every banner. A banner that fails is skipped, so the rest still import.
function Get-BannerKeys {
    param ([hashtable]$Character, [hashtable]$Login, [string]$GachaHost)

    $keys = New-Object System.Collections.Generic.List[object]
    foreach ($banner in $banners) {
        try {
            $token = Get-BannerKey $banner.PoolId $Character $Login $GachaHost
            $info = Test-GachaToken $GachaHost $token
            if (-not $info) {
                throw 'the key did not work'
            }
        }
        catch [System.UnauthorizedAccessException] {
            throw
        }
        catch {
            Write-Host "  $($banner.Name): skipped, $($_.Exception.Message)" -ForegroundColor Yellow
            continue
        }
        $keys.Add(@{ PoolId = $banner.PoolId; Token = $token; Info = $info })
        Write-Host "  $($banner.Name): $info" -ForegroundColor Green
    }
    return , $keys.ToArray()
}

# The import string is a query string, so every part says what it is:
#   uid=3600152375                                   your in-game UID (role_id)
#   &world=976                                       your server (world_id)
#   &region=asia                                     server region
#   &host=pd-release-asia-gacha.silverpalacegame.com history server to call for this account
#   &pool_2001=<key>&pool_3001=<key>...              one key per banner: pool_<pool_id>=<Bearer key>
# The website calls https://<host>/server/index.php/gacha/get_list?page=N&cursor=<next_cursor>
# with "Authorization: Bearer <key>" for each pool_ entry.
function Get-ImportText {
    param ([hashtable]$Character, [string]$GachaHost, [object[]]$Keys)

    $parts = @(
        "uid=$([Uri]::EscapeDataString($Character.RoleId))"
        "world=$([Uri]::EscapeDataString($Character.WorldId))"
        "region=$($servers[$Character.WorldId].Region)"
        "host=$GachaHost"
    )
    foreach ($key in $Keys) {
        $parts += "pool_$($key.PoolId)=$([Uri]::EscapeDataString($key.Token))"
    }
    return ($parts -join '&')
}

function Copy-ToClipboard {
    param ([string]$Text)

    try {
        Set-Clipboard -Value $Text -ErrorAction Stop
        return $true
    }
    catch {
        try {
            $Text | clip.exe
            return ($LASTEXITCODE -eq 0)
        }
        catch {
            return $false
        }
    }
}

function Write-Result {
    param ([hashtable]$Character, [string]$GachaHost, [object[]]$Keys)

    # Explain each part of the import string, with keys shortened
    Write-Host "`nWhat the import string contains:"
    Write-Host ('  {0,-12} {1}' -f 'uid', "$($Character.RoleId)   (your in-game UID)") -ForegroundColor DarkGray
    Write-Host ('  {0,-12} {1}' -f 'world', "$($Character.WorldId)   (your server)") -ForegroundColor DarkGray
    Write-Host ('  {0,-12} {1}' -f 'region', "$($servers[$Character.WorldId].Region)   (server region)") -ForegroundColor DarkGray
    Write-Host ('  {0,-12} {1}' -f 'host', "$GachaHost   (history server)") -ForegroundColor DarkGray
    foreach ($key in $Keys) {
        Write-Host ('  {0,-12} {1}' -f "pool_$($key.PoolId)", "$(Hide-Token $key.Token)   (banner key: $($key.Info))") -ForegroundColor DarkGray
    }

    $importText = Get-ImportText $Character $GachaHost $Keys
    if (Copy-ToClipboard $importText) {
        Write-Host "`nImport string (banners included: $($Keys.Count)) copied to clipboard. Paste it into $importUrl and click 'Import Pulls'." -ForegroundColor Green
    }
    else {
        Write-Host "`nCould not copy to the clipboard. Copy the string below and paste it into $importUrl." -ForegroundColor Yellow
        Write-Host $importText -ForegroundColor Cyan
    }
    Write-Host 'This string contains keys that can read your gacha history: do not share it. The keys only work for a limited time.' -ForegroundColor DarkGray

    if ($Keys.Count -lt $banners.Count) {
        Write-Host "`nThis string is ready to import, but some banners were skipped. If you have pulls on them, run this command again in a few minutes." -ForegroundColor Yellow
    }
}

# Explains what the script is about to do. Only an explicit Y counts as permission.
function Confirm-LoginUse {
    Write-Host "`n`nThis script uses your saved Silver Palace login to get your gacha history keys." -ForegroundColor Yellow
    Write-Host '  - It reads the login the game saved on this PC. It does not ask for your password.'
    Write-Host "  - It sends that login only to the game's own login server (login.elementagames.com)."
    Write-Host '  - It never sends your login to TrackMyPulls, and never shows or saves it.'
    Write-Host '  - It copies an import string with your UID, server and history keys to your clipboard.'
    Write-Host 'TrackMyPulls is unofficial and not approved by Elementa Games. Use it at your own risk.' -ForegroundColor DarkGray

    $answer = Read-Host "`nType Y and press Enter to continue, or just press Enter to cancel"
    return ("$answer".Trim() -in @('y', 'yes'))
}

function Invoke-Main {
    $ErrorActionPreference = 'Stop'

    try {
        if (-not (Confirm-LoginUse)) {
            Write-Host "`nCancelled. Your login was not read and nothing was sent." -ForegroundColor Yellow
            return
        }

        Add-Type -AssemblyName System.Security
        if (-not ('TmpSpGcm' -as [type])) {
            Add-Type -TypeDefinition $helperSource -Language CSharp
        }

        Write-Host "`nLooking for your Silver Palace login on this PC..." -ForegroundColor Yellow
        $login = Find-SavedLogin
        $character = Select-Character (Get-Characters $login)
        if (-not $servers.ContainsKey($character.WorldId)) {
            throw "Server $($character.WorldId) is not supported yet."
        }
        Write-Host "Account: UID $($character.RoleId), $(Get-ServerName $character.WorldId)" -ForegroundColor Green

        Write-Host "`nGetting your banner keys from the game's servers..." -ForegroundColor Yellow
        $gachaHost = "pd-release-$($servers[$character.WorldId].Region)-gacha.silverpalacegame.com"
        $keys = Get-BannerKeys $character $login $gachaHost
        if ($keys.Count -eq 0) {
            throw 'No banner key could be fetched. Open the game, check that you are signed in, then run this command again.'
        }
        Write-Result $character $gachaHost $keys
    }
    catch {
        Write-Host "`n$($_.Exception.Message)" -ForegroundColor Red
        Write-Host "If you need help, take a screenshot of this window and ask on Discord: $discordUrl" -ForegroundColor Yellow
    }
}

Invoke-Main
Write-Host "`n"
