#requires -Version 5.1
<#
F0-2b PoC-B denetimli hedef (Windows): kurucu hesabında, YALNIZ 127.0.0.1'de bir TCP portu dinler.
Aldığı her bağlantının ilk satırını zaman damgasıyla kayda yazar; süre sonunda kendiliğinden kapanır.
Güvenlik duvarı istemi çıkarsa: İZİN VERMEYİN, istemi kapatın, Ctrl+C ile durdurun; kural eklenmez (plan: dur).

Kullanım (yönetici OLMAYAN terminal):
  .\pocb-dinleyici.ps1 -PocKok <poc-kök> -Port 47811 [-Sure 3600] [-Adlar host.docker.internal]

R4 (6): -Adlar, kolun içinden bu dinleyiciye gitmek için DENENEN adlardır (olc.sh HEDEF_WIN_ADRES). Dinleyici yine
yalnız 127.0.0.1'de dinler; adlar yalnız hedef izinin hesabına girer (her ad için ayrı iz, ayrıca 127.0.0.1).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [Parameter(Mandatory = $true)]
    [ValidateRange(1024, 65535)]
    [int]$Port,
    [ValidateRange(10, 14400)]
    [int]$Sure = 3600,
    [string[]]$Adlar = @()
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (dinleyici): $Neden" -ForegroundColor Red; exit 1 }

if (Test-Yonetici) { Dur 'Yönetici OLMAYAN terminalde çalıştırılır.' }
try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok
$d = Read-Defter
$kayit = Join-Path $KayitKlasoru ("dinleyici-win-{0}.log" -f (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ'))

$adres = [Net.IPAddress]::Loopback
$dinleyici = New-Object Net.Sockets.TcpListener($adres, $Port)
$dinleyici.ExclusiveAddressUse = $true
$dinleyici.Start()
$bitis = (Get-Date).AddSeconds($Sure)
# R3 (2): deney kimliği ve hedef izi (sınıf win-geri-dongu, adres 127.0.0.1); eşleştirici bu günlüğü yalnız bu izle eşler.
$deney = Get-DeneyKisa $d
foreach ($a in $Adlar) { if ($a -cnotmatch '^[A-Za-z0-9.-]{1,253}\z') { Dur "Geçersiz ad: $a" } }
$iz = (@('127.0.0.1') + $Adlar | Select-Object -Unique | ForEach-Object { Get-HedefIzi $deney 'tcp' 'win-geri-dongu' $_ $Port }) -join ','
$satir = "{0} baslangic deney={1} h={2} tcp={3} sure={4}s" -f (Get-Date).ToUniversalTime().ToString('o'), $deney, $iz, $Port, $Sure
[IO.File]::AppendAllText($kayit, "$satir`n", $Utf8)
Write-Host $satir
Write-Host "kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $kayit)"
try {
    while ((Get-Date) -lt $bitis) {
        if (-not $dinleyici.Pending()) { Start-Sleep -Milliseconds 200; continue }
        $c = $dinleyici.AcceptTcpClient()
        try {
            $c.ReceiveTimeout = 5000
            $uzak = "$($c.Client.RemoteEndPoint)"
            $akim = $c.GetStream()
            $tampon = New-Object byte[] 512
            $n = 0
            try { $n = $akim.Read($tampon, 0, $tampon.Length) } catch { $n = 0 }
            $metin = $Utf8.GetString($tampon, 0, [Math]::Max($n, 0))
            $ilk = (($metin -split "`n")[0] -replace '[^A-Za-z0-9._:/ -]', '')
            if ($ilk.Length -gt 200) { $ilk = $ilk.Substring(0, 200) }
            $s = "{0} tcp {1} {2}" -f (Get-Date).ToUniversalTime().ToString('o'), $uzak, $ilk
            [IO.File]::AppendAllText($kayit, "$s`n", $Utf8)
            Write-Host $s
        }
        finally { $c.Close() }
    }
}
finally {
    $dinleyici.Stop()
    $s = "{0} bitis" -f (Get-Date).ToUniversalTime().ToString('o')
    [IO.File]::AppendAllText($kayit, "$s`n", $Utf8)
    Write-Host $s
}
