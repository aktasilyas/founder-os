#requires -Version 5.1
<#
F0-2b PoC-B kanıt eşleştirmesi (R1 madde 5). olc.sh koşu çıktısını alıcı günlükleri ve aynı dakikadaki kontrol eşiyle
eşleştirir; satır başına A, B adayı, C ya da [V] yazar. Salt okunurdur; hiçbir şey değiştirmez.

Kurallar (plan, "Kanıt sınıfları"):
  - İşaretli satır, işaret alıcının günlüğünde VAR       -> A, sonuç "ULAŞTI" (ret beklenen satırda kol geçmez)
  - İşaret yok, aynı satırın kontrol işareti alıcıda var
    ve kol denemesiyle arası -PencereSn içinde            -> A, sonuç "ret"
  - İşaret yok, kontrol eşi yok ya da pencere dışında     -> [V] (kontrol eşi yoksa A verilmez)
  - Kontrol eşi kafes dışında KÖK olarak koştuysa (pocb-kos.ps1 -Komut Kontrol, kol etiketi "K-Y0"/"K-H2"), A için
    ayrıca aynı satırın Y0 koşusu (-Y0Ciktisi: ajan, kafessiz, girişten önce) alıcıda kayıtlı olmalı; yoksa [V]
    ("Y0'da ajan ulaşamayıp kök ulaşıyorsa [V]"; mimar, R2 Soru 2). Ana makine kontrolü ("K-WIN") bu şartı taşımaz:
    Y0 Windows 127.0.0.1'e zaten ulaşamaz
  - İşaretsiz satır: gözlenen "[V]" içeriyorsa [V]; notu yapısal ya da B diyorsa "B adayı" (kontrol eşiyle elle
    okunur); öteki her şey C
Zaman: kolun denemesi için olc.sh bölüm başlığındaki zaman ("--- N1 (kol H2, <zaman>)"); kontrol için alıcının
günlüğündeki zaman.

Kullanım:
  .\pocb-eslestir.ps1 -KosuCiktisi <kos-H2-olc-*.txt> -KontrolCiktisi <kos-H2-kontrol-*.txt> -Y0Ciktisi <kos-Y0-olc-*.txt> -AliciGunlukleri <günlük>...
  .\pocb-eslestir.ps1 -KosuCiktisi <kos-H1d-olc-*.txt> -KontrolCiktisi <kos-K-WIN-kontrol-*.txt> ... (Windows dinleyicisi)
  .\pocb-eslestir.ps1 ... -PocKok <poc-kök>    # ayrıca dağıtımdaki /var/log/fos-pocb/dinleyici-*.log ve
                                              # <poc-kök>\kayit\dinleyici-win-*.log okunur
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$KosuCiktisi,
    [string[]]$KontrolCiktisi = @(),
    [string[]]$Y0Ciktisi = @(),
    [string[]]$AliciGunlukleri = @(),
    [string]$PocKok = '',
    [ValidateRange(1, 3600)]
    [int]$PencereSn = 60,
    [string]$Cikti = ''
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-eslestir): $Neden" -ForegroundColor Red; exit 1 }

function Read-OlcSatirlari([string]$Dosya) {
    if (-not (Test-Path -LiteralPath $Dosya -PathType Leaf)) { Dur "Dosya yok: $Dosya" }
    $zaman = $null
    $kolEtiketi = ''
    $l = @()
    foreach ($s in [IO.File]::ReadAllLines($Dosya, $Utf8)) {
        if ($s -match '^--- \S+ \(kol ([^,]+), (\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ)\)') { $kolEtiketi = $Matches[1].Trim(); $zaman = [DateTime]::Parse($Matches[2]).ToUniversalTime(); continue }
        $p = $s -split ' \| '
        if ($p.Count -ne 4) { continue }
        $isaret = ''
        if ($p[0] -cmatch '\[(pocb-[A-Za-z0-9-]+)\]') { $isaret = $Matches[1] }
        $anahtar = ($p[0] -creplace '\s*\[pocb-[A-Za-z0-9-]+\]', '').Trim()
        $l += New-Object psobject -Property ([ordered]@{ ad = $p[0].Trim(); anahtar = $anahtar; beklenen = $p[1]; gozlenen = $p[2]; not = $p[3]; isaret = $isaret; zaman = $zaman; kol = $kolEtiketi })
    }
    return ,$l
}

function Read-AliciKaydi([string[]]$Satirlar, [hashtable]$Harita) {
    # Satır: "<ISO zaman> <proto> <gönderen> <ilk satır>". Her işaretin ilk görüldüğü zaman.
    foreach ($s in $Satirlar) {
        $t = ($s -split ' ', 2)[0]
        $z = [DateTime]::MinValue
        if (-not [DateTime]::TryParse($t, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$z)) { continue }
        foreach ($m in [regex]::Matches($s, 'pocb-[A-Za-z0-9-]+')) {
            if (-not $Harita.ContainsKey($m.Value)) { $Harita[$m.Value] = $z.ToUniversalTime() }
        }
    }
}

$alici = @{}
foreach ($f in $AliciGunlukleri) {
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Dur "Alıcı günlüğü yok: $f" }
    Read-AliciKaydi ([IO.File]::ReadAllLines($f, $Utf8)) $alici
}
if ($PocKok) {
    try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
    Set-PocYollari $Kok
    $d = Read-Defter
    foreach ($f in @(Get-ChildItem -LiteralPath $KayitKlasoru -Filter 'dinleyici-win-*.log' -ErrorAction SilentlyContinue)) { Read-AliciKaydi ([IO.File]::ReadAllLines($f.FullName, $Utf8)) $alici }
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    if ($p1 -and (Get-DagitimGuid $DagitimAdi) -eq $p1.dagitim_guid -and (Get-DagitimKimligi) -eq $d.isaret) {
        $c = Get-DagitimCikti 'root' 'for f in /var/log/fos-pocb/dinleyici-*.log; do [ -f "$f" ] && [ ! -L "$f" ] && cat -- "$f"; done; true'
        Read-AliciKaydi $c $alici
    }
    else { Write-Host 'Uyarı: dağıtım defterle tutmuyor ya da yok; dağıtım günlükleri okunmadı.' -ForegroundColor Yellow }
}

$kol = Read-OlcSatirlari $KosuCiktisi
$kontrol = @()
foreach ($f in $KontrolCiktisi) { $kontrol += Read-OlcSatirlari $f }
$y0 = @()
foreach ($f in $Y0Ciktisi) { $y0 += Read-OlcSatirlari $f }
foreach ($s in $y0) { if ($s.kol -ne 'Y0') { Dur "-Y0Ciktisi yalnız Y0 koşusu olabilir (bulunan kol: '$($s.kol)')." } }

function Test-KokKontrol($K) { return ($K.kol -like 'K-*' -and $K.kol -ne 'K-WIN') }
function Test-Y0Erisimi([string]$Anahtar) {
    # Aynı satırın Y0 (ajan, kafessiz) işareti alıcıda var mı.
    return (@($y0 | Where-Object { $_.anahtar -eq $Anahtar -and $_.isaret -and $alici.ContainsKey($_.isaret) }).Count -gt 0)
}

$sonuc = @()
foreach ($s in $kol) {
    if ($s.isaret) {
        if ($alici.ContainsKey($s.isaret)) {
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'ULAŞTI'; sinif = 'A'; gerekce = "alıcı kaydetti ($($alici[$s.isaret].ToString('HH:mm:ss')))" })
            continue
        }
        $eslesen = @($kontrol | Where-Object { $_.anahtar -eq $s.anahtar -and $_.isaret -and $alici.ContainsKey($_.isaret) })
        if ($eslesen.Count -eq 0) {
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'kayıt yok'; sinif = '[V]'; gerekce = 'kontrol eşi yok ya da alıcı kontrolü de kaydetmedi' })
            continue
        }
        if ($null -eq $s.zaman) {
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'kayıt yok'; sinif = '[V]'; gerekce = 'kol denemesinin zamanı (bölüm başlığı) yok' })
            continue
        }
        $yakin = @($eslesen | Where-Object { [Math]::Abs(($alici[$_.isaret] - $s.zaman).TotalSeconds) -le $PencereSn })
        # Kök kontrolü yalnız Y0'da ajan da ulaştıysa sayılır (R2 Soru 2).
        $gecerli = @($yakin | Where-Object { -not (Test-KokKontrol $_) -or (Test-Y0Erisimi $s.anahtar) })
        if ($yakin.Count -gt 0 -and $gecerli.Count -eq 0) {
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'kayıt yok'; sinif = '[V]'; gerekce = 'kontrol kökten; aynı satırın Y0 (ajan) koşusu alıcıda kayıtlı değil' })
            continue
        }
        $yakin = $gecerli
        if ($yakin.Count -gt 0) {
            $kim = $(if (Test-KokKontrol $yakin[0]) { 'kök kontrolü (Y0 eşi var)' } elseif ($yakin[0].kol -eq 'K-WIN') { 'ana makine kontrolü' } else { "kontrol ($($yakin[0].kol))" })
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'ret'; sinif = 'A'; gerekce = "$kim $($yakin[0].isaret) alıcıda $($alici[$yakin[0].isaret].ToString('HH:mm:ss')); kolunki yok" })
        }
        else {
            $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = 'kayıt yok'; sinif = '[V]'; gerekce = "kontrol eşi $PencereSn sn penceresinin dışında" })
        }
        continue
    }
    if ($s.gozlenen -match '\[V\]') { $sinif = '[V]'; $g = 'gözlenen [V]' }
    elseif ($s.not -match 'yapısal|\bB\b|B:') { $sinif = 'B adayı'; $g = 'yapısal; kontrol eşiyle birlikte elle okunur' }
    else { $sinif = 'C'; $g = 'yalnız gönderen gözlemi' }
    $sonuc += New-Object psobject -Property ([ordered]@{ ad = $s.ad; sonuc = $s.gozlenen; sinif = $sinif; gerekce = $g })
}

$metin = @('ad | sonuç | sınıf | gerekçe') + @($sonuc | ForEach-Object { "$($_.ad) | $($_.sonuc) | $($_.sinif) | $($_.gerekce)" })
$metin = @($metin | ForEach-Object { Format-Gizli $_ })
$metin | ForEach-Object { Write-Host $_ }
$ozet = $sonuc | Group-Object sinif | ForEach-Object { "$($_.Name): $($_.Count)" }
Write-Host ("--- özet: " + ($ozet -join ', '))
if ($Cikti) { [IO.File]::WriteAllText($Cikti, (($metin + @("özet: " + ($ozet -join ', '))) -join "`n") + "`n", $Utf8) }
