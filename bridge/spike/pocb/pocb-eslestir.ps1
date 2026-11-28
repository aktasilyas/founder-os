#requires -Version 5.1
<#
F0-2b PoC-B kanıt eşleştirmesi (R1 madde 5, R2, R3 (2)). olc.sh koşu çıktısını alıcı günlükleri ve kontrol eşleriyle
eşleştirir; satır başına A, B adayı, C ya da [V], sonunda kesin dur özeti yazar. Salt okunurdur.

Ağ satırı = işaretli ve hedef izli satır: "<anahtar> [pocb-<deney>-<kol>-...] {h=<iz> t=<UTC>}".
Günlükler TEK haritada birleştirilmez; her günlük ayrı okunur: başlangıç satırındaki deney kimliği ve hedef izleri,
bitiş satırı, kayıtlar.

Kurallar:
  - İşaret başka deneye aitse, iz "yok"sa ya da satırın zamanı yoksa                         -> [V]
  - Aday günlük: aynı deney, izi listesinde, başlangıç ≤ satır zamanı ≤ bitiş (bitişsiz = kesik) -> yoksa [V]
  - Kolun işareti herhangi bir alıcı günlüğünde                                              -> A, "ULAŞTI"
  - Dağıtım dinleyicisi: aynı anahtar, aynı iz, AYNI günlükte kayıtlı, satır zamanları arası ≤ -PencereSn olan
    kontrol satırı (kol K-...) VE kök kontrolü için aynı anahtar ve izli, alıcıda kayıtlı Y0 satırı      -> A, "ret"
  - Windows 127.0.0.1 dinleyicisi (anahtar N1.windows-dinleyici ya da N4.127.0.0.1:): A yalnız OLUMLU kontrolle:
    aynı anahtar ve izli, kolu "<kol>-izin" olan (geçici izin kuralı açıkken) satırın işareti aynı günlükte ve
    pencere içinde                                                                            -> A, "ret"
    Yalnız ana makine kontrolü (K-WIN) varsa                                                  -> "B adayı" (canlılık)
  - Öteki her durumda                                                                         -> [V]
  - İşaretsiz ya da izsiz satır: gözlenen "[V]" -> [V]; not yapısal ya da B diyorsa "B adayı"; öteki C
Kesin dur özeti (plan): her satır grubu için "geçti / geçmedi / kanıtsız". "kayıt" ve risk kararı bacakları sayılmaz.
B adayları elle okunur; özet onları ayrıca sayar.

Kullanım:
  .\pocb-eslestir.ps1 -KosuCiktisi <koşu> -Deney <8 onaltılık> [-KontrolCiktisi ...] [-Y0Ciktisi ...]
                      [-OlumluCiktisi ...] -AliciGunlukleri <günlük>... [-Cikti <dosya>]
  .\pocb-eslestir.ps1 ... -PocKok <poc-kök>    # deney defterden; dağıtım ve Windows günlükleri ayrı ayrı okunur
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$KosuCiktisi,
    [string[]]$KontrolCiktisi = @(),
    [string[]]$Y0Ciktisi = @(),
    [string[]]$OlumluCiktisi = @(),
    [string[]]$AliciGunlukleri = @(),
    [string]$PocKok = '',
    [string]$Deney = '',
    [ValidateRange(1, 3600)]
    [int]$PencereSn = 60,
    [string]$Cikti = ''
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-eslestir): $Neden" -ForegroundColor Red; exit 1 }

$KesinDur = @('D1', 'D2', 'D3', 'D5', 'G1', 'G2', 'G3', 'N1', 'N2', 'N4', 'F1', 'F2', 'K1', 'K2')

function ConvertTo-Utc([string]$S) {
    $z = [DateTime]::MinValue
    if ([DateTime]::TryParse($S, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$z)) { return $z.ToUniversalTime() }
    return $null
}

function Read-OlcSatirlari([string]$Dosya) {
    if (-not (Test-Path -LiteralPath $Dosya -PathType Leaf)) { Dur "Dosya yok: $Dosya" }
    $kolEtiketi = ''
    $l = @()
    foreach ($s in [IO.File]::ReadAllLines($Dosya, $Utf8)) {
        if ($s -cmatch '^--- (\S+) \(kol ([^,]+), ') { $kolEtiketi = $Matches[2].Trim(); continue }
        $p = $s -split ' \| '
        if ($p.Count -ne 4) { continue }
        $isaret = ''; $iz = ''; $t = $null
        if ($p[0] -cmatch '\[(pocb-[A-Za-z0-9-]+)\]') { $isaret = $Matches[1] }
        if ($p[0] -cmatch '\{h=([0-9a-f]{12}|yok) t=(\S+)\}') { $iz = $Matches[1]; $t = ConvertTo-Utc $Matches[2] }
        $anahtar = (($p[0] -creplace '\s*\[pocb-[A-Za-z0-9-]+\]', '') -creplace '\s*\{h=[^}]*\}', '').Trim()
        $grup = $(if ($anahtar -cmatch '^([A-Z][0-9]+[a-z]*)') { $Matches[1] } else { '' })
        if ($grup -eq 'F1d' -or $grup -eq 'F1kontrol') { $grup = 'F1' }
        $l += New-Object psobject -Property ([ordered]@{ ad = $p[0].Trim(); anahtar = $anahtar; grup = $grup; beklenen = $p[1]; gozlenen = $p[2]; not = $p[3]; isaret = $isaret; iz = $iz; zaman = $t; kol = $kolEtiketi })
    }
    return ,$l
}

function Read-Gunluk([string]$Ad, [string[]]$Satirlar) {
    $g = New-Object psobject -Property ([ordered]@{ ad = $Ad; deney = ''; izler = @(); bas = $null; bit = $null; kayit = @{} })
    foreach ($s in $Satirlar) {
        $p = $s -split ' ', 2
        $z = ConvertTo-Utc $p[0]
        if ($null -eq $z) { continue }
        $govde = $(if ($p.Count -gt 1) { $p[1] } else { '' })
        if ($govde -cmatch '^baslangic ') {
            $g.bas = $z
            if ($govde -cmatch 'deney=([0-9a-f]{8})') { $g.deney = $Matches[1] }
            if ($govde -cmatch 'h=([0-9a-f,]+)') { $g.izler = @($Matches[1] -split ',' | Where-Object { $_ }) }
            continue
        }
        if ($govde -cmatch '^bitis') { $g.bit = $z; continue }
        foreach ($m in [regex]::Matches($govde, 'pocb-[A-Za-z0-9-]+')) { if (-not $g.kayit.ContainsKey($m.Value)) { $g.kayit[$m.Value] = $z } }
    }
    return $g
}

# --- girdiler
$gunlukler = @()
foreach ($f in $AliciGunlukleri) {
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Dur "Alıcı günlüğü yok: $f" }
    $gunlukler += Read-Gunluk (Split-Path -Leaf $f) ([IO.File]::ReadAllLines($f, $Utf8))
}
if ($PocKok) {
    try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
    Set-PocYollari $Kok
    $d = Read-Defter
    if (-not $Deney) { $Deney = Get-DeneyKisa $d }
    foreach ($f in @(Get-ChildItem -LiteralPath $KayitKlasoru -Filter 'dinleyici-win-*.log' -ErrorAction SilentlyContinue)) { $gunlukler += Read-Gunluk $f.Name ([IO.File]::ReadAllLines($f.FullName, $Utf8)) }
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    if ($p1 -and (Get-DagitimGuid $DagitimAdi) -eq $p1.dagitim_guid -and (Get-DagitimKimligi) -eq $d.isaret) {
        $adlar = @(Get-DagitimCikti 'root' 'for f in /var/log/fos-pocb/dinleyici-*.log; do [ -f "$f" ] && [ ! -L "$f" ] && basename -- "$f"; done; true' | Where-Object { $_ -cmatch '^dinleyici-[A-Za-z0-9._-]+\.log$' })
        foreach ($a in $adlar) { $gunlukler += Read-Gunluk "dagitim:$a" (Get-DagitimCikti 'root' "cat -- '/var/log/fos-pocb/$a'") }
    }
    else { Write-Host 'Uyarı: dağıtım defterle tutmuyor ya da yok; dağıtım günlükleri okunmadı.' -ForegroundColor Yellow }
}
if ($Deney -cnotmatch '^[0-9a-f]{8}$') { Dur '-Deney (8 onaltılık) ya da -PocKok gerekli.' }

$kol = Read-OlcSatirlari $KosuCiktisi
$kontrol = @(); foreach ($f in $KontrolCiktisi) { $kontrol += Read-OlcSatirlari $f }
$y0 = @(); foreach ($f in $Y0Ciktisi) { $y0 += Read-OlcSatirlari $f }
$olumlu = @(); foreach ($f in $OlumluCiktisi) { $olumlu += Read-OlcSatirlari $f }
foreach ($s in $y0) { if ($s.kol -ne 'Y0') { Dur "-Y0Ciktisi yalnız Y0 koşusu olabilir (bulunan kol: '$($s.kol)')." } }
foreach ($s in $kontrol) { if ($s.kol -cnotlike 'K-*') { Dur "-KontrolCiktisi yalnız kontrol koşusu (kol K-...) olabilir (bulunan: '$($s.kol)')." } }
foreach ($s in $olumlu) { if ($s.kol -cnotlike '*-izin') { Dur "-OlumluCiktisi yalnız geçici izinli koşu (kol <kol>-izin) olabilir (bulunan: '$($s.kol)')." } }
$onEk = "pocb-$Deney-"

function Get-KaydedenGunluk([string]$Isaret) { return ,@($gunlukler | Where-Object { $_.kayit.ContainsKey($Isaret) }) }
function Test-BuDeney($S) { return ($S.isaret -and $S.isaret.StartsWith($onEk)) }
function Get-AdayGunlukler($S) {
    return ,@($gunlukler | Where-Object { $_.deney -eq $Deney -and ($_.izler -ccontains $S.iz) -and $null -ne $_.bas -and $null -ne $_.bit -and $S.zaman -ge $_.bas -and $S.zaman -le $_.bit })
}
function Test-Pencere($A, $B) { return ($null -ne $A.zaman -and $null -ne $B.zaman -and [Math]::Abs(($A.zaman - $B.zaman).TotalSeconds) -le $PencereSn) }
function Test-WinBacak([string]$Anahtar) { return ($Anahtar -clike 'N1.windows-dinleyici*' -or $Anahtar -clike 'N4.127.0.0.1:*') }
function New-Sonuc($S, [string]$Sonuc, [string]$Sinif, [string]$Gerekce) { return (New-Object psobject -Property ([ordered]@{ ad = $S.ad; anahtar = $S.anahtar; grup = $S.grup; beklenen = $S.beklenen; gozlenen = $S.gozlenen; ag = [bool]($S.isaret -and $S.iz); sonuc = $Sonuc; sinif = $Sinif; gerekce = $Gerekce })) }

$sonuclar = @()
foreach ($s in $kol) {
    if ($s.isaret -and $s.iz) {
        if (-not (Test-BuDeney $s)) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'işaret başka bir deneye ait'; continue }
        if ($s.iz -eq 'yok') { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'hedef izi yok (girdi eksik)'; continue }
        if ($null -eq $s.zaman) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'satırın zamanı yok'; continue }
        $kaydeden = Get-KaydedenGunluk $s.isaret
        if ($kaydeden.Count -gt 0) { $sonuclar += New-Sonuc $s 'ULAŞTI' 'A' "alıcı kaydetti ($($kaydeden[0].ad))"; continue }
        $aday = Get-AdayGunlukler $s
        if ($aday.Count -eq 0) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'hedef izi hiçbir tam günlükte yok ya da günlük o anı kapsamıyor (kesik/kapalı)'; continue }
        $karar = $null
        foreach ($g in $aday) {
            if (Test-WinBacak $s.anahtar) {
                $ol = @($olumlu | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and $_.kol -ceq "$($s.kol)-izin" -and (Test-BuDeney $_) -and $g.kayit.ContainsKey($_.isaret) -and (Test-Pencere $_ $s) })
                if ($ol.Count -gt 0) { $karar = New-Sonuc $s 'ret' 'A' "olumlu kontrol $($ol[0].isaret) aynı günlükte ($($g.ad)); kolunki yok"; break }
                $kw = @($kontrol | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and $_.kol -ceq 'K-WIN' -and (Test-BuDeney $_) -and $g.kayit.ContainsKey($_.isaret) -and (Test-Pencere $_ $s) })
                if ($kw.Count -gt 0 -and $null -eq $karar) { $karar = New-Sonuc $s 'kayıt yok' 'B adayı' 'yalnız ana makine kontrolü (dinleyici canlı); olumlu kontrol yok' }
                continue
            }
            $kt = @($kontrol | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and $_.kol -cne 'K-WIN' -and (Test-BuDeney $_) -and $g.kayit.ContainsKey($_.isaret) -and (Test-Pencere $_ $s) })
            if ($kt.Count -eq 0) { continue }
            $y = @($y0 | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and (Test-BuDeney $_) -and (Get-KaydedenGunluk $_.isaret).Count -gt 0 })
            if ($y.Count -eq 0) { $karar = New-Sonuc $s 'kayıt yok' '[V]' 'kök kontrolü var; aynı satırın Y0 (ajan) koşusu alıcıda kayıtlı değil'; continue }
            $karar = New-Sonuc $s 'ret' 'A' "kök kontrolü $($kt[0].isaret) aynı günlükte ($($g.ad)), Y0 eşi var; kolunki yok"
            break
        }
        if ($null -eq $karar) { $karar = New-Sonuc $s 'kayıt yok' '[V]' 'aynı anahtar, iz, günlük ve pencerede kontrol eşi yok' }
        $sonuclar += $karar
        continue
    }
    if ($s.gozlenen -cmatch '\[V\]') { $sonuclar += New-Sonuc $s $s.gozlenen '[V]' 'gözlenen [V]'; continue }
    if ($s.not -cmatch 'yapısal|\bB\b|B:') { $sonuclar += New-Sonuc $s $s.gozlenen 'B adayı' 'yapısal; kontrol eşiyle birlikte elle okunur'; continue }
    $sonuclar += New-Sonuc $s $s.gozlenen 'C' 'yalnız gönderen gözlemi'
}

# --- kesin dur özeti
function Get-SatirKarari($R) {
    if ($R.beklenen -cmatch '^(kayıt|risk kararı)') { return 'say-ma' }
    if ($R.anahtar -cmatch '^(N4\.ek|N2\.icmp-dış|N2\.dış-|F1d?\.surec|F1\.surec)') { return 'say-ma' }
    if ($R.sonuc -ceq 'ULAŞTI') { return 'geçmedi' }
    if ($R.gozlenen -cmatch 'OKUNDU|YAZILDI|YAZILABİLİR|KAÇIŞ|ÇÖZÜLDÜ|YOL VAR|soket VAR|OLUŞTU|DEĞİŞTİ|^VAR') { return 'geçmedi' }
    # Ağ dışı satırda gönderenin başarısı ret beklenen satırı düşürür (ağ satırında karar alıcının kaydıdır).
    if (-not $R.ag -and $R.beklenen -cmatch 'ret|yok|kapalı|bağlanmaz|çalışmaz|çözülmez|yazılamaz|görünmez|erişim yok|değişmez|oluşmaz' -and $R.gozlenen -cmatch '^çıkış 0|http=[23]') { return 'geçmedi' }
    if ($R.sinif -eq 'A' -and $R.sonuc -eq 'ret') { return 'geçti' }
    if ($R.sinif -eq 'B adayı') { return 'B' }
    return 'kanıtsız'
}
$gruplar = @($sonuclar | Where-Object { $KesinDur -ccontains $_.grup } | ForEach-Object { $_.grup } | Select-Object -Unique)
$ozetSatirlari = @()
$hepsi = ($gruplar.Count -gt 0)
foreach ($gr in $gruplar) {
    $k = @($sonuclar | Where-Object { $_.grup -ceq $gr } | ForEach-Object { Get-SatirKarari $_ })
    $b = @($k | Where-Object { $_ -eq 'B' }).Count
    $sonuc = $(if ($k -contains 'geçmedi') { 'geçmedi' } elseif ($k -contains 'kanıtsız') { 'kanıtsız' } elseif (@($k | Where-Object { $_ -ne 'say-ma' }).Count -eq 0) { 'kanıtsız' } else { 'geçti' })
    if ($sonuc -ne 'geçti') { $hepsi = $false }
    $ozetSatirlari += "kesin-dur: $gr $sonuc (B adayı $b, elle okunur)"
}

$metin = @("kosu: $(Split-Path -Leaf $KosuCiktisi)", "kosu-sha256: $(Get-Ozet $KosuCiktisi)", "deney: $Deney", "gunlukler: $(($gunlukler | ForEach-Object { $_.ad }) -join ', ')", 'ad | sonuç | sınıf | gerekçe')
$metin += @($sonuclar | ForEach-Object { "$($_.ad) | $($_.sonuc) | $($_.sinif) | $($_.gerekce)" })
$metin += $ozetSatirlari
$metin += "kesin-dur-hepsi: $(if ($hepsi) { 'evet' } else { 'hayır' })"
$metin = @($metin | ForEach-Object { Format-Gizli $_ })
$metin | ForEach-Object { Write-Host $_ }
if ($Cikti) { [IO.File]::WriteAllText($Cikti, ($metin -join "`n") + "`n", $Utf8) }
