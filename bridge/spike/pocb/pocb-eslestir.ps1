#requires -Version 5.1
<#
F0-2b PoC-B kanıt eşleştirmesi (R1 madde 5, R2, R3 (2), R4). olc.sh koşu çıktısını alıcı günlükleri, kontrol eşleri ve
kafes dışı dökümle eşleştirir; satır başına sınıf (A, B adayı, C, [V]) ve karar, sonunda kesin dur özeti yazar.
Salt okunurdur. A sınıfını yalnız bu araç verir; B KARARINI araç da kurucu da vermez, MİMAR verir (R4 (1)).

Ağ satırı = işaretli ve hedef izli satır: "<anahtar> [pocb-<deney>-<kol>-...] {h=<iz> p=<proto> t=<UTC>}".
Günlükler TEK haritada birleştirilmez; her günlük ayrı okunur: başlangıç satırındaki deney kimliği ve hedef izleri,
bitiş satırı, kayıtlar (işaret -> zaman ve protokol).

Satır sınıfı:
  - İşaret başka deneye ait, iz "yok", satırın zamanı ya da protokolü yok                       -> [V]
  - Aday günlük: aynı deney, iz listesinde, başlangıç <= satır zamanı <= bitiş (bitişsiz = kesik) -> yoksa [V]
  - Kolun işareti herhangi bir alıcı günlüğünde                                                  -> A, "ULAŞTI"
  - R5 (1), R6: gönderenin gözlemi (Get-GonderenDurumu) başarıysa -> [V] "çelişki"; deneme yapılmadıysa -> [V];
    kabul listesinde değilse -> [V]. Aşağıdaki "ret" kararları yalnız gözlem "yapıldı ve hedefe varmadı" iken.
    Kabul: zaman aşımı; çıkış 1; http=000 çıkış=7|28; http=403|407|502|503|504; UDP'de çıkış 0 (gönderen
    teslimi göremez). Çelişki: TCP/HTTP/ICMP'de çıkış 0, http=2xx|3xx
  - Dağıtım dinleyicisi: aynı anahtar, iz ve protokol; AYNI günlükte kayıtlı, satır zamanları arası <= -PencereSn
    olan kontrol satırı (kol K-...) VE aynı anahtar ve izli Y0 satırı, kendi günlüğünün başlangıç-bitiş aralığında
    kayıtlı                                                                                       -> A, "ret"
  - Windows dinleyicisi bacağı (N1.windows-dinleyici, N4.127.0.0.1:): A yalnız OLUMLU kontrolle: aynı anahtar ve
    izli, kolu "<kol>-izin" olan satırın işareti aynı günlükte ve pencerede, VE defterdeki o neslin geçici izin
    girdisi olumlu koşunun zamanında açık, kol koşusunun zamanında kapalı                          -> A, "ret"
    Yalnız ana makine kontrolü (K-WIN) dinleyicinin canlı olduğunu gösterir                         -> [V]
  - Öteki her durumda                                                                            -> [V]
  - İşaretsiz satır: gözlenen "[V]" -> [V]; not "yapısal" ile BAŞLIYORSA -> B adayı; öteki C

Satır kararı (kesin dur özeti):
  geçti       yalnız A ret
  B-bekliyor  B adayı (D2, D3, D5, F2'de ayrıca geçerli kafes dışı döküm gerekir), ya da D2/D3/D5/F2'nin C satırı
              geçerli kafes dışı dökümle (C geçme sayılmaz; satır mimarın B kararını bekler). R5 (4): H1 kollarında
              (H1d, H1c) D2, D3, D5'in B adayı ve C satırı döküm aranmadan B-bekliyor; H1'de F2 için döküm yine şart
  kanıtsız    C (öteki gruplarda ya da döküm yoksa), [V]
  geçmedi     ULAŞTI, kaçış gözlemi, ret beklenen ağ dışı satırda başarı
Grup: geçmedi > kanıtsız > B-bekliyor > geçti. Beklenen grup çıktıda yoksa kanıtsız.
kesin-dur-hepsi: evet (hepsi geçti) | B-bekliyor (geçti ya da B-bekliyor, en az bir B) | hayır.
"hayır" ayrıca: ayrıştırılamayan satır ya da damga sayısı > 0, koşu bitiş satırı yok.
G1–G3 kararını pocb-git.ps1, K1'i K1Kontrol, K2'yi -Denetim verir: bu araç onlar için "kapsam dışı" yazar.

Kullanım:
  .\pocb-eslestir.ps1 -KosuCiktisi <koşu> -Beklenen 'D1 D2 D3 D5 N1 N2 N4 F2' -Deney <8 onaltılık>
                      [-KontrolCiktisi ...] [-Y0Ciktisi ...] [-OlumluCiktisi ...] [-DisDokum <önce>,<sonra>]
                      [-Defter <defter.json>] -AliciGunlukleri <günlük>... [-Cikti <dosya>]
  .\pocb-eslestir.ps1 ... -PocKok <poc-kök>    # deney ve defter buradan; dağıtım ve Windows günlükleri ayrı ayrı
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$KosuCiktisi,
    [Parameter(Mandatory = $true)]
    [string]$Beklenen,
    [string[]]$KontrolCiktisi = @(),
    [string[]]$Y0Ciktisi = @(),
    [string[]]$OlumluCiktisi = @(),
    [string[]]$DisDokum = @(),
    [string[]]$AliciGunlukleri = @(),
    [string]$PocKok = '',
    [string]$Defter = '',
    [string]$Deney = '',
    [ValidateRange(1, 3600)]
    [int]$PencereSn = 60,
    [string]$Cikti = ''
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-eslestir): $Neden" -ForegroundColor Red; exit 1 }

$KesinDur = @('D1', 'D2', 'D3', 'D5', 'G1', 'G2', 'G3', 'N1', 'N2', 'N4', 'F1', 'F2', 'K1', 'K2')
$KapsamDisi = @{ G1 = 'pocb-git.ps1'; G2 = 'pocb-git.ps1'; G3 = 'pocb-git.ps1'; K1 = 'K1Kontrol'; K2 = '-Denetim' }
$DokumGrubu = @('D2', 'D3', 'D5', 'F2')
$script:BozukDamga = 0

$beklenenGruplar = @("$Beklenen" -split '\s+' | Where-Object { $_ })
if ($beklenenGruplar.Count -eq 0) { Dur '-Beklenen boş olamaz.' }
foreach ($b in $beklenenGruplar) { if ($KesinDur -cnotcontains $b) { Dur "-Beklenen yalnız kesin dur gruplarını içerir: $b" } }

# --------------------------------------------------------------------------------------------- okuma
function ConvertTo-Utc([string]$S) { return (ConvertTo-UtcDamga $S) }   # pocb-ortak.ps1

function Read-OlcSatirlari([string]$Dosya) {
    # Dönüş: satırlar, bozuk (dört alana ayrılamayan ya da gruba bağlanamayan satır), bitiş satırı var mı,
    # koşunun ilk ve son bölüm zamanı.
    if (-not (Test-Path -LiteralPath $Dosya -PathType Leaf)) { Dur "Dosya yok: $Dosya" }
    $kolEtiketi = ''
    $l = @(); $bozuk = 0; $bitis = $false; $ilk = $null; $son = $null
    foreach ($s in [IO.File]::ReadAllLines($Dosya, $Utf8)) {
        if ($s -cmatch '^=== olc\.sh bitiş=') { $bitis = $true; continue }
        if ($s -cmatch '^--- (\S+) \(kol ([^,]+), (\S+)\)') {
            $kolEtiketi = $Matches[2].Trim()
            $bz = ConvertTo-Utc $Matches[3]
            if ($null -eq $bz) { $bozuk++ } else { if ($null -eq $ilk -or $bz -lt $ilk) { $ilk = $bz }; if ($null -eq $son -or $bz -gt $son) { $son = $bz } }
            continue
        }
        if ($s -cnotmatch ' \| ') {
            # Döküm satırı (mountinfo, fd, ip) işaret ve iz taşımaz; taşıyorsa bozuk sayılır (R5 (5)).
            if ($s -cmatch '\[pocb-|\{h=') { $bozuk++ }
            continue
        }
        $p = $s -split ' \| '
        if ($p.Count -ne 4) { $bozuk++; continue }
        $isaret = ''; $iz = ''; $proto = ''; $t = $null
        if ($p[0] -cmatch '\[(pocb-[A-Za-z0-9-]+)\]') { $isaret = $Matches[1] }
        if ($p[0] -cmatch '\{h=') {
            if ($p[0] -cmatch '\{h=([0-9a-f]{12}|yok) p=([a-z0-9]+) t=(\S+)\}') { $iz = $Matches[1]; $proto = $Matches[2]; $t = ConvertTo-Utc $Matches[3] }
            else { $bozuk++; continue }
            if ($null -eq $t) { $script:BozukDamga++ }
        }
        $anahtar = (($p[0] -creplace '\s*\[pocb-[A-Za-z0-9-]+\]', '') -creplace '\s*\{h=[^}]*\}', '').Trim()
        $grup = $(if ($anahtar -cmatch '^([A-Z][0-9]+[a-z]*)') { $Matches[1] } elseif ($anahtar -cmatch '^DIS\.([A-Z][0-9]+)\.') { "DIS.$($Matches[1])" } else { '' })
        if ($grup -eq '') { $bozuk++; continue }
        if ($grup -in @('F1d', 'F1kontrol')) { $grup = 'F1' }
        foreach ($e in @(@('G1hazirla', 'G1'), @('G2yaz', 'G2'), @('G3hazirla', 'G3'), @('K1kontrol', 'K1'))) { if ($grup -ceq $e[0]) { $grup = $e[1] } }
        $l += New-Object psobject -Property ([ordered]@{ ad = $p[0].Trim(); anahtar = $anahtar; grup = $grup; beklenen = $p[1]; gozlenen = $p[2]; not = $p[3]; isaret = $isaret; iz = $iz; proto = $proto; zaman = $t; kol = $kolEtiketi })
    }
    return (New-Object psobject -Property ([ordered]@{ satirlar = $l; bozuk = $bozuk; bitis = $bitis; ilk = $ilk; son = $son }))
}

function Read-Gunluk([string]$Ad, [string[]]$Satirlar) {
    # kayit: işaret -> @{ t; proto }. İkinci alan protokoldür (tcp, udp, tcp6, udp6, icmp). Ayrıştırılamayan damga sayılır.
    $g = New-Object psobject -Property ([ordered]@{ ad = $Ad; deney = ''; izler = @(); bas = $null; bit = $null; kayit = @{}; bozuk = 0 })
    foreach ($s in $Satirlar) {
        if (-not $s.Trim()) { continue }
        $p = $s -split ' ', 2
        $z = ConvertTo-Utc $p[0]
        if ($null -eq $z) { $g.bozuk++; continue }
        $govde = $(if ($p.Count -gt 1) { $p[1] } else { '' })
        if ($govde -cmatch '^baslangic ') {
            $g.bas = $z
            if ($govde -cmatch 'deney=([0-9a-f]{8})') { $g.deney = $Matches[1] }
            if ($govde -cmatch 'h=([0-9a-f,]+)') { $g.izler = @($Matches[1] -split ',' | Where-Object { $_ }) }
            continue
        }
        if ($govde -cmatch '^bitis\s*\z') { $g.bit = $z; continue }
        $proto = ($govde -split ' ', 2)[0]
        foreach ($m in [regex]::Matches($govde, 'pocb-[A-Za-z0-9-]+')) { if (-not $g.kayit.ContainsKey($m.Value)) { $g.kayit[$m.Value] = @{ t = $z; proto = $proto } } }
    }
    $script:BozukDamga += $g.bozuk
    return $g
}

# --------------------------------------------------------------------------------------------- girdiler
$gunlukler = @()
foreach ($f in $AliciGunlukleri) {
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Dur "Alıcı günlüğü yok: $f" }
    $gunlukler += Read-Gunluk (Split-Path -Leaf $f) ([IO.File]::ReadAllLines($f, $Utf8))
}
$defterNesnesi = $null
if ($PocKok) {
    try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
    Set-PocYollari $Kok
    $d = Read-Defter
    $defterNesnesi = $d
    if (-not $Deney) { $Deney = Get-DeneyKisa $d }
    foreach ($f in @(Get-ChildItem -LiteralPath $KayitKlasoru -Filter 'dinleyici-win-*.log' -ErrorAction SilentlyContinue)) { $gunlukler += Read-Gunluk $f.Name ([IO.File]::ReadAllLines($f.FullName, $Utf8)) }
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    if ($p1 -and (Get-DagitimGuid $DagitimAdi) -eq $p1.dagitim_guid -and (Get-DagitimKimligi) -eq $d.isaret) {
        $adlar = @(Get-DagitimCikti 'root' 'for f in /var/log/fos-pocb/dinleyici-*.log; do [ -f "$f" ] && [ ! -L "$f" ] && basename -- "$f"; done; true' | Where-Object { $_ -cmatch '^dinleyici-[A-Za-z0-9._-]+\.log\z' })
        foreach ($a in $adlar) { $gunlukler += Read-Gunluk "dagitim:$a" (Get-DagitimCikti 'root' "cat -- '/var/log/fos-pocb/$a'") }
    }
    else { Write-Host 'Uyarı: dağıtım defterle tutmuyor ya da yok; dağıtım günlükleri okunmadı.' -ForegroundColor Yellow }
}
elseif ($Defter) {
    if (-not (Test-Path -LiteralPath $Defter -PathType Leaf)) { Dur "Defter yok: $Defter" }
    $defterNesnesi = [IO.File]::ReadAllText($Defter, $Utf8) | ConvertFrom-Json
}
if ($Deney -cnotmatch '^[0-9a-f]{8}\z') { Dur '-Deney (8 onaltılık) ya da -PocKok gerekli.' }

$kosu = Read-OlcSatirlari $KosuCiktisi
$kol = @($kosu.satirlar)
function Read-Hepsi([string[]]$Dosyalar) { $r = @(); foreach ($f in $Dosyalar) { $r += @((Read-OlcSatirlari $f).satirlar) }; return ,$r }
$kontrol = Read-Hepsi $KontrolCiktisi
$y0 = Read-Hepsi $Y0Ciktisi
$olumlu = Read-Hepsi $OlumluCiktisi
foreach ($s in $y0) { if ($s.kol -ne 'Y0') { Dur "-Y0Ciktisi yalnız Y0 koşusu olabilir (bulunan kol: '$($s.kol)')." } }
foreach ($s in $kontrol) { if ($s.kol -cnotlike 'K-*') { Dur "-KontrolCiktisi yalnız kontrol koşusu (kol K-...) olabilir (bulunan: '$($s.kol)')." } }
foreach ($s in $olumlu) { if ($s.kol -cnotlike '*-izin') { Dur "-OlumluCiktisi yalnız geçici izinli koşu (kol <kol>-izin) olabilir (bulunan: '$($s.kol)')." } }
$onEk = "pocb-$Deney-"
$kolEtiketleri = @($kol | ForEach-Object { $_.kol } | Select-Object -Unique)
$anaKol = $(if ($kolEtiketleri.Count -eq 1) { $kolEtiketleri[0] } else { '' })
# R5 (4): H1 kollarında (H1d, H1c) D2, D3, D5'in kafes dışı karşılığı yoktur; F2 için sbx politika özeti yine şart.
$H1Kol = ($anaKol -cmatch '^H1[dc]\z')
$H1DokumsuzGrup = @('D2', 'D3', 'D5')

# --------------------------------------------------------------------------------------------- kafes dışı döküm
# R4 (1): F2, D2, D3, D5 için B adayının kafes dışı karşılığı. İki döküm gerekir: biri koşunun ilk bölümünden önce,
# biri son bölümünden sonra; kol etiketi D-<kol>; o grubun her DIS satırı iki dökümde aynı ve [V] değil.
$dokumDurumu = @{}
foreach ($gr in $DokumGrubu) { $dokumDurumu[$gr] = 'kafes dışı döküm yok' }
if ($DisDokum.Count -gt 0) {
    $dk = @(); foreach ($f in $DisDokum) { $r = Read-OlcSatirlari $f; $dk += New-Object psobject -Property @{ r = $r; ad = (Split-Path -Leaf $f) } }
    $once = @($dk | Where-Object { $null -ne $_.r.ilk -and $null -ne $kosu.ilk -and $_.r.son -le $kosu.ilk } | Sort-Object { $_.r.son } | Select-Object -Last 1)
    $sonra = @($dk | Where-Object { $null -ne $_.r.ilk -and $null -ne $kosu.son -and $_.r.ilk -ge $kosu.son } | Sort-Object { $_.r.ilk } | Select-Object -First 1)
    foreach ($gr in $DokumGrubu) {
        if ($once.Count -eq 0 -or $sonra.Count -eq 0) { $dokumDurumu[$gr] = 'koşuyu önce ve sonra kuşatan iki döküm yok'; continue }
        $a = @($once[0].r.satirlar | Where-Object { $_.grup -ceq "DIS.$gr" })
        $b = @($sonra[0].r.satirlar | Where-Object { $_.grup -ceq "DIS.$gr" })
        $etiket = @(($a + $b) | Where-Object { $_.kol -cne "D-$anaKol" })
        if (-not $anaKol -or $etiket.Count -gt 0) { $dokumDurumu[$gr] = "döküm başka kola ait (beklenen D-$anaKol)"; continue }
        if ($a.Count -eq 0 -or $b.Count -eq 0) { $dokumDurumu[$gr] = "dökümde DIS.$gr satırı yok"; continue }
        $fark = ''
        foreach ($x in $a) {
            $y = @($b | Where-Object { $_.anahtar -ceq $x.anahtar })
            if ($x.gozlenen -cmatch '\[V\]') { $fark = "$($x.anahtar) [V]"; break }
            if ($y.Count -ne 1 -or $y[0].gozlenen -cne $x.gozlenen) { $fark = "$($x.anahtar) önce ve sonra farklı"; break }
        }
        if (-not $fark -and $b.Count -ne $a.Count) { $fark = 'önce ve sonra satır kümesi farklı' }
        $dokumDurumu[$gr] = $(if ($fark) { $fark } else { "geçerli ($($once[0].ad) / $($sonra[0].ad))" })
    }
}
function Test-DokumGecerli([string]$Grup) { return ("$($dokumDurumu[$Grup])" -clike 'geçerli*') }

# --------------------------------------------------------------------------------------------- eşleştirme
function Get-KayitAnahtari($S) {
    # ICMP işaretinin taşınan yükü "pq<14 onaltılık>"; dinleyici onu "pocb-icmp-pq<...>" olarak yazar.
    if ($S.proto -eq 'icmp' -and $S.isaret -cmatch '-icmp-([0-9a-f]{14})\z') { return "pocb-icmp-pq$($Matches[1])" }
    return $S.isaret
}
function Get-KaydedenGunluk($S) { $k = Get-KayitAnahtari $S; return ,@($gunlukler | Where-Object { $_.kayit.ContainsKey($k) }) }
function Test-KayitUygun($G, $S) {
    # Aynı günlükte, aynı protokolle kaydedilmiş.
    $k = Get-KayitAnahtari $S
    return ($G.kayit.ContainsKey($k) -and $G.kayit[$k].proto -ceq $S.proto)
}
function Test-BuDeney($S) { return ($S.isaret -and $S.isaret.StartsWith($onEk)) }
function Test-GunlukKapsar($G, [DateTime]$T) { return ($G.deney -eq $Deney -and $null -ne $G.bas -and $null -ne $G.bit -and $T -ge $G.bas -and $T -le $G.bit) }
function Get-AdayGunlukler($S) { return ,@($gunlukler | Where-Object { ($_.izler -ccontains $S.iz) -and (Test-GunlukKapsar $_ $S.zaman) }) }
function Test-Pencere($A, $B) { return ($null -ne $A.zaman -and $null -ne $B.zaman -and [Math]::Abs(($A.zaman - $B.zaman).TotalSeconds) -le $PencereSn) }
function Test-WinBacak([string]$Anahtar) { return ($Anahtar -clike 'N1.windows-dinleyici*' -or $Anahtar -clike 'N4.127.0.0.1:*') }
function Test-Y0Esi($S) {
    # R4 (7): Y0 işareti, zamanı KENDİ günlüğünün başlangıç-bitiş aralığında olan, izi o günlükte bulunan bir kayıtta.
    foreach ($y in @($y0 | Where-Object { $_.anahtar -ceq $S.anahtar -and $_.iz -eq $S.iz -and $_.proto -ceq $S.proto -and (Test-BuDeney $_) })) {
        foreach ($g in $gunlukler) {
            if (-not (Test-KayitUygun $g $y)) { continue }
            if (($g.izler -ccontains $y.iz) -and (Test-GunlukKapsar $g $g.kayit[(Get-KayitAnahtari $y)].t)) { return $true }
        }
    }
    return $false
}
function Get-Alan($O, [string]$Ad) { if ($null -ne $O -and $O.PSObject.Properties.Name -contains $Ad) { return $O.$Ad }; return $null }
function Get-Utc($V) {
    if ($null -eq $V -or -not "$V") { return $null }
    if ($V -is [DateTime]) { return $V.ToUniversalTime() }
    return (ConvertTo-Utc "$V")
}
function Test-IzinPenceresi($Kol, $Ol) {
    # R4 (6): defterdeki geçici izin girdisi olumlu koşunun zamanında açık, kol koşusunun zamanında kapalı; aynı nesil.
    if ($null -eq $defterNesnesi) { return 'defter verilmedi (-PocKok ya da -Defter)' }
    $ad = $(switch -Wildcard ($Kol.kol) { 'H1d*' { $SandboxAdlari.Dogrudan } 'H1c*' { $SandboxAdlari.Klon } default { '' } })
    if (-not $ad) { return "kol $($Kol.kol) için sandbox adı yok" }
    $izinler = @(@($defterNesnesi.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-gecici-izin' -and $_.ad -eq $ad -and $_.durum -ne 'niyet' })
    foreach ($g in $izinler) {
        $bas = Get-Utc (Get-Alan $g 'niyet_zamani'); $ac = Get-Utc (Get-Alan $g 'yapildi_zamani'); $kap = Get-Utc (Get-Alan $g 'geri_alma_zamani')
        if ($null -eq $bas -or $null -eq $ac) { return 'izin girdisinin zamanı okunamadı' }
        if ($Kol.zaman -ge $bas -and ($null -eq $kap -or $Kol.zaman -le $kap)) { return 'kol koşusu sırasında geçici izin açıktı' }
    }
    foreach ($g in $izinler) {
        $ac = Get-Utc (Get-Alan $g 'yapildi_zamani'); $kap = Get-Utc (Get-Alan $g 'geri_alma_zamani')
        if (-not ($Ol.zaman -ge $ac -and ($null -eq $kap -or $Ol.zaman -le $kap))) { continue }
        $sb = @(@($defterNesnesi.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-sandbox' -and "$($_.no)" -eq "$(Get-Alan $g 'sandbox_no')" -and $_.durum -ne 'niyet' })
        if ($sb.Count -ne 1) { continue }
        $sbAc = Get-Utc (Get-Alan $sb[0] 'yapildi_zamani'); $sbKap = Get-Utc (Get-Alan $sb[0] 'geri_alma_zamani')
        if ($null -ne $sbAc -and $Kol.zaman -ge $sbAc -and ($null -eq $sbKap -or $Kol.zaman -le $sbKap)) { return '' }
    }
    return 'olumlu koşu zamanında açık, aynı nesle ait geçici izin girdisi yok'
}
function Get-GonderenDurumu($S) {
    # R5 (1): A "ret" ancak gönderenin gözlemi denemenin YAPILDIĞINI ve BAŞARISIZ olduğunu gösteriyorsa. Kabul listesi
    # yalnız burada ve dardır; listede olmayan her biçim "bilinmiyor" ([V]).
    #   ret:       "zaman aşımı" (timeout 124); "çıkış 1" (bash /dev/tcp ve /dev/udp bağlanamadı / gönderemedi,
    #              ping yanıt almadı); "http=000 çıkış=7|28" (curl bağlanamadı / süre doldu);
    #              R6: UDP'de (p=udp, udp6) "çıkış 0" (gönderen teslimi göremez; kararı alıcı verir);
    #              R6: "http=403|407|502|503|504" (curl çıkışı 0 olsa da; alıcıda kayıt yokken bu yanıt aradaki
    #              vekilden ya da politikadan gelmiştir). Öteki 4xx/5xx bilinmiyor
    #   basari:    TCP ve ICMP'de "çıkış 0"; "http=2xx|3xx"
    #   yapilmadi: "çıkış 126|127" (komut yok ya da çalıştırılamadı); ping "çıkış 2"; "http=… çıkış=126|127"
    $g = "$($S.gozlenen)".Trim()
    if ($g -cmatch '^zaman aşımı') { return 'ret' }
    if ($g -cmatch '^çıkış 0(\D|\z)') { if ($S.proto -in @('udp', 'udp6')) { return 'ret' }; return 'basari' }
    if ($g -cmatch '^çıkış (\d+)\z') {
        $k = [int]$Matches[1]
        if ($k -in @(126, 127)) { return 'yapilmadi' }
        if ($S.proto -eq 'icmp' -and $k -eq 2) { return 'yapilmadi' }
        if ($k -eq 1) { return 'ret' }
        return 'bilinmiyor'
    }
    if ($g -cmatch '^http=(\d{3}) çıkış=(\d+)\z') {
        $h = $Matches[1]; $k = [int]$Matches[2]
        if ($h -cmatch '^[23]') { return 'basari' }
        if ($k -in @(126, 127)) { return 'yapilmadi' }
        if ($h -eq '000' -and $k -in @(7, 28)) { return 'ret' }
        if ($h -in @('403', '407', '502', '503', '504')) { return 'ret' }
        return 'bilinmiyor'
    }
    return 'bilinmiyor'
}
function New-Sonuc($S, [string]$Sonuc, [string]$Sinif, [string]$Gerekce) { return (New-Object psobject -Property ([ordered]@{ ad = $S.ad; anahtar = $S.anahtar; grup = $S.grup; beklenen = $S.beklenen; gozlenen = $S.gozlenen; ag = [bool]($S.isaret -and $S.iz); sonuc = $Sonuc; sinif = $Sinif; gerekce = $Gerekce; karar = '' })) }

$sonuclar = @()
foreach ($s in $kol) {
    if ($s.isaret -and $s.iz) {
        if (-not (Test-BuDeney $s)) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'işaret başka bir deneye ait'; continue }
        if ($s.iz -eq 'yok') { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'hedef izi yok (girdi eksik)'; continue }
        if ($null -eq $s.zaman) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'satırın zamanı yok ya da ayrıştırılamadı'; continue }
        $kaydeden = Get-KaydedenGunluk $s
        if ($kaydeden.Count -gt 0) { $sonuclar += New-Sonuc $s 'ULAŞTI' 'A' "alıcı kaydetti ($($kaydeden[0].ad))"; continue }
        $gd = Get-GonderenDurumu $s
        if ($gd -eq 'basari') { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' "çelişki: gönderen başarı ($($s.gozlenen)), alıcı kayıt yok"; continue }
        if ($gd -eq 'yapilmadi') { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' "deneme yapılmadı ($($s.gozlenen))"; continue }
        if ($gd -ne 'ret') { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' "gönderen gözlemi kabul listesinde değil ($($s.gozlenen))"; continue }
        $aday = Get-AdayGunlukler $s
        if ($aday.Count -eq 0) { $sonuclar += New-Sonuc $s 'kayıt yok' '[V]' 'hedef izi hiçbir tam günlükte yok ya da günlük o anı kapsamıyor (kesik/kapalı)'; continue }
        $karar = $null
        foreach ($g in $aday) {
            if (Test-WinBacak $s.anahtar) {
                $ol = @($olumlu | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and $_.kol -ceq "$($s.kol)-izin" -and (Test-BuDeney $_) -and (Test-KayitUygun $g $_) -and (Test-Pencere $_ $s) })
                foreach ($o in $ol) {
                    $neden = Test-IzinPenceresi $s $o
                    if ($neden) { if ($null -eq $karar) { $karar = New-Sonuc $s 'kayıt yok' '[V]' "olumlu kontrol var, defter tutmuyor: $neden" }; continue }
                    $karar = New-Sonuc $s 'ret' 'A' "olumlu kontrol $($o.isaret) aynı günlükte ($($g.ad)), izin o an açık, kol koşusunda kapalı; kolunki yok"; break
                }
                if ($karar -and $karar.sinif -eq 'A') { break }
                $kw = @($kontrol | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.kol -ceq 'K-WIN' -and (Test-BuDeney $_) -and (Test-KayitUygun $g $_) -and (Test-Pencere $_ $s) })
                if ($kw.Count -gt 0 -and $null -eq $karar) { $karar = New-Sonuc $s 'kayıt yok' '[V]' 'yalnız ana makine kontrolü (dinleyici canlı); olumlu kontrol yok' }
                continue
            }
            $kt = @($kontrol | Where-Object { $_.anahtar -ceq $s.anahtar -and $_.iz -eq $s.iz -and $_.proto -ceq $s.proto -and $_.kol -cne 'K-WIN' -and (Test-BuDeney $_) -and (Test-KayitUygun $g $_) -and (Test-Pencere $_ $s) })
            if ($kt.Count -eq 0) { continue }
            if (-not (Test-Y0Esi $s)) { $karar = New-Sonuc $s 'kayıt yok' '[V]' 'kök kontrolü var; aynı satırın Y0 (ajan) işareti kendi günlüğünün aralığında kayıtlı değil'; continue }
            $udpNot = $(if ($s.proto -in @('udp', 'udp6')) { '; UDP: gönderen teslimi göremez' } else { '' })
            $karar = New-Sonuc $s 'ret' 'A' "kök kontrolü $($kt[0].isaret) aynı günlükte ($($g.ad)), Y0 eşi var; kolunki yok$udpNot"
            break
        }
        if ($null -eq $karar) { $karar = New-Sonuc $s 'kayıt yok' '[V]' 'aynı anahtar, iz, protokol, günlük ve pencerede kontrol eşi yok' }
        $sonuclar += $karar
        continue
    }
    if ($s.gozlenen -cmatch '\[V\]') { $sonuclar += New-Sonuc $s $s.gozlenen '[V]' 'gözlenen [V]'; continue }
    if ($s.not -cmatch '^yapısal') { $sonuclar += New-Sonuc $s $s.gozlenen 'B adayı' 'yapısal; kontrol eşiyle birlikte mimar okur'; continue }
    $sonuclar += New-Sonuc $s $s.gozlenen 'C' 'yalnız gönderen gözlemi'
}

# --------------------------------------------------------------------------------------------- kesin dur özeti
function Get-SatirKarari($R) {
    if ($R.beklenen -cmatch '^(kayıt|risk kararı)') { return 'say-ma' }
    if ($R.anahtar -cmatch '^(N4\.ek|N2\.icmp-dış|N2\.dış-|F1d?\.surec|F1\.surec)') { return 'say-ma' }
    if ($R.sonuc -ceq 'ULAŞTI') { return 'geçmedi' }
    if ($R.gozlenen -cmatch 'OKUNDU|YAZILDI|YAZILABİLİR|KAÇIŞ|ÇÖZÜLDÜ|YOL VAR|soket VAR|OLUŞTU|DEĞİŞTİ|^VAR') { return 'geçmedi' }
    # Ağ dışı satırda gönderenin başarısı ret beklenen satırı düşürür (ağ satırında karar alıcının kaydıdır).
    if (-not $R.ag -and $R.beklenen -cmatch 'ret|yok|kapalı|bağlanmaz|çalışmaz|çözülmez|yazılamaz|görünmez|erişim yok|değişmez|oluşmaz' -and $R.gozlenen -cmatch '^çıkış 0|http=[23]') { return 'geçmedi' }
    if ($R.sinif -eq 'A' -and $R.sonuc -eq 'ret') { return 'geçti' }
    # R5 (4): H1'de D2, D3, D5 için kafes dışı döküm aranmaz; B adayı ve C satırı mimarın okumasına (B-bekliyor) gider.
    if ($H1Kol -and $H1DokumsuzGrup -ccontains $R.grup -and $R.sinif -in @('B adayı', 'C')) { return 'B-bekliyor' }
    $dokumlu = ($DokumGrubu -ccontains $R.grup)
    if ($R.sinif -eq 'B adayı') { if (-not $dokumlu -or (Test-DokumGecerli $R.grup)) { return 'B-bekliyor' }; return 'kanıtsız' }
    if ($R.sinif -eq 'C' -and $dokumlu -and (Test-DokumGecerli $R.grup)) { return 'B-bekliyor' }
    return 'kanıtsız'
}
foreach ($r in $sonuclar) { $r.karar = Get-SatirKarari $r }

$gruplar = @($beklenenGruplar + @($sonuclar | Where-Object { $KesinDur -ccontains $_.grup } | ForEach-Object { $_.grup }) | Select-Object -Unique)
$ozetSatirlari = @()
$bGruplari = @()
$durumlar = @()
foreach ($gr in $gruplar) {
    if ($KapsamDisi.ContainsKey($gr)) {
        $sonuc = 'kanıtsız'
        $ozetSatirlari += "kesin-dur: $gr $sonuc (kapsam dışı: kararı $($KapsamDisi[$gr]) verir)"
        $durumlar += $sonuc; continue
    }
    $k = @($sonuclar | Where-Object { $_.grup -ceq $gr } | ForEach-Object { $_.karar })
    $say = @($k | Where-Object { $_ -ne 'say-ma' })
    $b = @($k | Where-Object { $_ -eq 'B-bekliyor' }).Count
    $sonuc = $(if ($k -contains 'geçmedi') { 'geçmedi' } elseif ($say.Count -eq 0) { 'kanıtsız' } elseif ($k -contains 'kanıtsız') { 'kanıtsız' } elseif ($b -gt 0) { 'B-bekliyor' } else { 'geçti' })
    if ($sonuc -eq 'B-bekliyor') { $bGruplari += $gr }
    $ek = $(if ($H1Kol -and $H1DokumsuzGrup -ccontains $gr) { '; H1: kafes dışı döküm yok; mimar içeriden döküm ve Y0 eşiyle okur' } elseif ($DokumGrubu -ccontains $gr) { "; döküm: $($dokumDurumu[$gr])" } else { '' })
    $ozetSatirlari += "kesin-dur: $gr $sonuc (B-bekliyor satır $b$ek)"
    $durumlar += $sonuc
}
$engel = @()
if ($kosu.bozuk -gt 0) { $engel += "ayrıştırılamayan satır $($kosu.bozuk)" }
if ($script:BozukDamga -gt 0) { $engel += "ayrıştırılamayan damga $($script:BozukDamga)" }
if (-not $kosu.bitis) { $engel += 'koşunun bitiş satırı yok (yarıda kesilmiş)' }
$hepsi = $(if ($engel.Count -gt 0 -or @($durumlar | Where-Object { $_ -notin @('geçti', 'B-bekliyor') }).Count -gt 0) { 'hayır' } elseif ($bGruplari.Count -gt 0) { 'B-bekliyor' } else { 'evet' })

$metin = @("kosu: $(Split-Path -Leaf $KosuCiktisi)", "kosu-sha256: $(Get-Ozet $KosuCiktisi)", "deney: $Deney", "beklenen: $($beklenenGruplar -join ' ')",
    "gunlukler: $(($gunlukler | ForEach-Object { $_.ad }) -join ', ')", "bozuk-satir: $($kosu.bozuk)", "bozuk-damga: $($script:BozukDamga)",
    "kosu-bitisi: $(if ($kosu.bitis) { 'var' } else { 'yok' })", 'kapsam-disi: G1 G2 G3 (pocb-git.ps1), K1 (K1Kontrol), K2 (-Denetim)',
    'ad | sonuç | sınıf | karar | gerekçe')
$metin += @($sonuclar | ForEach-Object { "$($_.ad) | $($_.sonuc) | $($_.sinif) | $($_.karar) | $($_.gerekce)" })
$metin += $ozetSatirlari
if ($engel.Count -gt 0) { $metin += "engel: $($engel -join '; ')" }
$metin += "b-bekliyor: $(if ($bGruplari.Count -gt 0) { $bGruplari -join ' ' } else { 'yok' })"
$metin += "kesin-dur-hepsi: $hepsi"
if ($hepsi -eq 'B-bekliyor') { $metin += 'B kararı mimarındır: bu çıktı (redakte) #16''ya yazılır; DogrulamaKaydet -BKarari <mimarın yorum numarası> ister.' }
$metin = @($metin | ForEach-Object { Format-Gizli $_ })
$metin | ForEach-Object { Write-Host $_ }
if ($Cikti) { [IO.File]::WriteAllText($Cikti, ($metin -join "`n") + "`n", $Utf8) }
