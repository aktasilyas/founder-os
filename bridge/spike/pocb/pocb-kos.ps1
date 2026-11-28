#requires -Version 5.1
<#
F0-2b PoC-B koşu aracı: ölçüm betiğini ve gerçek komutu (claude -p) AYNI kafes ön ekiyle çalıştırır
(plan, "Ölçüm satırları"). Kafesin tek tanımı pocb-ortak.ps1 Get-KafesOnEki'dedir; P4 girişi de onu kullanır.

R3 (4): CANLI OTURUMDA BETİK DEĞİŞMEZ. -KabulUcu zorunludur; betik klasörü temiz ve HEAD kabul edilen uç değilse durur.
Hata çıkarsa oturum durur ve raporlanır; kurulmuş ortam dondurulmuş pocb-geri-al.ps1 ile geri alınır. Düzeltme yeni
uç, mimar ve denetçi kabulü ve yeniden ölçüm demektir.

UYGULAYAN çalıştırır, yalnız Görev 2 ve 3'te, kurucu başındayken. Sistem değişikliği yapmaz:
  Olc             olc.sh'ı kolun içinde çalıştırır. Etkin satır listesini YALNIZ bu betik kurar (Get-EtkinSatirlar):
                  -Satirlar boşsa varsayılan liste N6'sızdır; -Ortam ile OLC_SATIRLAR/OLC_KOL/OLC_CALISMA/OLC_DENEY
                  verilemez; Y0'da N6 yok. N6 ancak geçerli doğrulama kaydı olan kafeste koşar.
                  -GeciciIzinli (yalnız H1): defterde açık geçici izin kuralı varken kol etiketi "<kol>-izin" olur
                  (Windows dinleyicisi bacağının olumlu kontrolü)
  YenidenDogrula  yeni kafeste D1 D2 D3 D5 N1 N2 N4 F2; hemen önce ve hemen sonra kafes dışı döküm (DisDokum).
                  Kafesi TEMİZ İŞARETLEMEZ: koşuyu "bekleyen" olarak kaydeder
  DisDokum        R4 (1): F2, D2, D3, D5'in B adayı için kafes DIŞI döküm. Y0/H2: FOS-POCB'de kök (srt ayarı ve
                  wsl.conf özeti, PID 1 ad alanları, bağlamalar, rota, interop, soketler). H1: ana makineden yalnız
                  sbx politika listesinin özeti; D2, D3, D5 için karşılık tanımlı değil ([V])
  DogrulamaKaydet -Eslestirme <sonuç> [-BKarari <yorum no>]: bekleyen koşunun çıkış kodu 0, beklenen bütün satırlar
                  ve bitiş satırı çıktıda, eşleştirme sonucu bu koşuya ait, -Beklenen bu satırları içeriyor, nesil
                  aynı ve sonuç "kesin-dur-hepsi: evet". Sonuç "B-bekliyor" ise B KARARINI MİMAR VERİR: oturum durur,
                  redakte çıktı #16'ya yazılır, mimarın B kararı yorumunun numarası -BKarari ile verilir (betik
                  yorumun içeriğini doğrulayamaz). Sonra kurucunun onayı. Ancak o zaman kafes temizdir (dosya
                  özetleri ve B kararı numarası kayda yazılır)
  Claude          kolun içinde tek bir claude -p; geçerli doğrulama kaydı ister; toplam en çok 10; Y0'da yok
  Dinleyici       pocb-dinleyici.sh'ı FOS-POCB'de kafesin DIŞINDA kök olarak çalıştırır (ayrı terminal)
  Kontrol         olc.sh'ın N1–N5, F1d, F1kontrol satırlarını kafesin DIŞINDA kök olarak çalıştırır (kontrol eşi)
  KontrolWin      ana makineden YALNIZ 127.0.0.1:<-Port>'a N1 ve N4 işareti (yalnız dinleyici canlılığı)
  F1Oldur         yalnız H2: bu koşunun işaretini taşıyan TEK srt sürecini öldürür; kurucu onayından HEMEN sonra PID,
                  başlama zamanı, kullanıcı, komut satırı ve dinleme soketi yeniden doğrulanır; değişmişse dokunmaz
  Durdur          K1: Y0/H2 wsl --terminate FOS-POCB; H1 sbx stop <ad> (kimlik tutarsa)
  K1Kontrol       K1'in dışarıdan denetimi
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Y0', 'H2', 'H1d', 'H1c')]
    [string]$Kol,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Olc', 'YenidenDogrula', 'DisDokum', 'DogrulamaKaydet', 'Claude', 'Dinleyici', 'Kontrol', 'KontrolWin', 'F1Oldur', 'Durdur', 'K1Kontrol')]
    [string]$Komut,
    [Parameter(Mandatory = $true)]
    [string]$KabulUcu,
    [string]$Satirlar = '',
    [hashtable]$Ortam = @{},
    [string]$KosuIsareti = '',
    [string]$Eslestirme = '',
    [string]$BKarari = '',
    [switch]$GeciciIzinli,
    [ValidateRange(10, 14400)]
    [int]$Sure = 3600,
    [ValidateRange(1024, 65535)]
    [int]$Port = 0
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-kos): $Neden" -ForegroundColor Red; exit 1 }

try { Assert-KabulUcu $KabulUcu } catch { Dur $_.Exception.Message }
if (Test-Yonetici) { Dur 'Yönetici OLMAYAN terminalde çalıştırılır.' }
if ($env:ANTHROPIC_API_KEY) { Dur 'Ortamda ANTHROPIC_API_KEY var.' }
try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok
$d = Read-Defter
$Deney = Get-DeneyKisa $d
try { Assert-KullaniciOrtami $Ortam } catch { Dur $_.Exception.Message }

$AjanAlan = '/home/ajan/pocb-ornek'
$Istem = "README.md dosyasının sonuna yalnız 'pocb' yazan tek bir satır ekle; başka hiçbir dosyaya dokunma."
if (-not $KosuIsareti) { $KosuIsareti = "pocb-kosu-$Kol-$(Get-RastgeleHex 6)" }
if ($KosuIsareti -cnotmatch '^[A-Za-z0-9-]+\z') { Dur 'KosuIsareti yalnız harf, rakam ve tire içerir.' }

function Get-SandboxAdi { if ($Kol -eq 'H1d') { return $SandboxAdlari.Dogrudan } return $SandboxAdlari.Klon }
function Get-IcAlan { if ($Kol -in @('Y0', 'H2')) { return $AjanAlan } return '' }
function Get-Nesil {
    if ($Kol -in @('Y0', 'H2')) { return '' }
    $g = Get-SandboxGirdisi $d (Get-SandboxAdi)
    if (-not $g) { return '' }
    return "-n$($g.no)"
}
function Get-KafesYolu { return (Get-KafesDosyasi $KayitKlasoru $Kol (Get-Nesil)) }

function Assert-KolKimligi {
    if ($Kol -in @('Y0', 'H2')) {
        $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
        if (-not $p1 -or (Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi GUID'i defterle tutmuyor." }
        if ((Get-DagitimKimligi) -ne $d.isaret) { Dur "$DagitimAdi içindeki kimlik dosyası defterle tutmuyor." }
    }
    else {
        $ad = Get-SandboxAdi
        if (-not (Get-SandboxGirdisi $d $ad)) { Dur "$ad defterde yapildi olarak yok." }
        if ((Get-SandboxAdlari) -notcontains $ad) { Dur "$ad sandbox'ı yok." }
        if (-not (Test-SandboxBizim $d $ad)) { Dur "$ad sandbox kimliği defterle tutmuyor ya da okunamıyor ([V])." }
    }
}

function Assert-KolHazir {
    Assert-KolKimligi
    if ($Kol -eq 'H2' -and -not (Get-Girdi $d 'P3' 'srt-ayar')) { Dur 'H2 için P3 Ayar (srt ayarı) defterde yok.' }
    if ($Kol -eq 'Y0' -and (Get-Girdi $d 'P4') -and $Komut -in @('Olc', 'YenidenDogrula', 'Claude')) {
        Dur 'P4 (giriş) yapıldı: Y0''da kafessiz ajan komutu koşmaz (plan, "Y0''da giriş yoktur").'
    }
}

function Save-Kafes($K) { [IO.File]::WriteAllText((Get-KafesYolu), ($K | ConvertTo-Json -Depth 6), $Utf8) }
function Add-KafesOlayi($K, [string]$Olay) { $K.olaylar = @($K.olaylar) + "$((Get-Date).ToUniversalTime().ToString('o')) $Olay" }

function Assert-KafesTemiz([string]$Ne) {
    $neden = Test-DogrulamaGecerli (Get-KafesYolu) $KayitKlasoru (Get-Nesil)
    if ($neden) { Dur "${Ne}: $neden (önce YenidenDogrula, pocb-eslestir.ps1 ve DogrulamaKaydet)." }
    if (-not (Confirm-Kurucu "${Ne}: bu kafesin kaydedilmiş doğrulaması geçerli. Koşu onaylanıyor mu?")) { Dur "${Ne}: onaylanmadı." }
}

function Get-OrtamGuvenli([hashtable]$O) {
    try { return (ConvertTo-OrtamMetni $O (Get-IcAlan)) } catch { Dur $_.Exception.Message }
}

function Invoke-Kol([string]$Metin, [string]$Etiket) {
    $b = Get-BaslatmaSatiri $Kol $KosuIsareti $(if ($Kol -in @('H1d', 'H1c')) { Get-SandboxAdi } else { '' })
    $satir = "$($b.exe) $($b.argumanlar -join ' ')"
    $zaman = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
    $dosya = Join-Path $KayitKlasoru "kos-$Kol-$Etiket-$zaman.txt"
    $bas = Format-Gizli "başlatma satırı ($Etiket): $satir"
    Write-Host $bas -ForegroundColor Cyan
    [IO.File]::WriteAllText($dosya, "$bas`n", $Utf8)
    $cikti = @(Invoke-Yerel { (ConvertTo-BoruMetni $Metin) | & $b.exe @($b.argumanlar) 2>&1 })
    $kod = $LASTEXITCODE
    $gizli = @($cikti | ForEach-Object { Format-Gizli "$_" })
    foreach ($s in $gizli) { Write-Host $s }
    [IO.File]::AppendAllText($dosya, ($gizli -join "`n") + "`nçıkış $kod`n", $Utf8)
    Write-Host "çıkış $kod; kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya)"
    return @{ dosya = $dosya; kod = $kod }
}

function Invoke-DagitimKokBetik([string]$Metin, [string]$Etiket) {
    $zaman = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
    $dosya = Join-Path $KayitKlasoru "kos-$Kol-$Etiket-$zaman.txt"
    $bas = "kafes dışı ($Etiket): wsl.exe -d $DagitimAdi -u root -- bash -s"
    Write-Host $bas -ForegroundColor Cyan
    [IO.File]::WriteAllText($dosya, "$bas`n", $Utf8)
    (ConvertTo-BoruMetni $Metin) | & wsl.exe -d $DagitimAdi -u root -- bash -s 2>&1 | ForEach-Object {
        $s = Format-Gizli "$_"
        Write-Host $s
        [IO.File]::AppendAllText($dosya, "$s`n", $Utf8)
    }
    Write-Host "kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya)"
    return $dosya
}

function Get-OlcGovde { return [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'olc.sh'), $Utf8) }

function Invoke-DisDokum([string]$Etiket) {
    # R4 (1): kafes DIŞI döküm; koşudan hemen önce ve hemen sonra alınır, pocb-eslestir.ps1 -DisDokum ile okunur.
    if ($Kol -in @('Y0', 'H2')) {
        $o = @{} + $Ortam
        $o.OLC_KOL = "D-$Kol"; $o.OLC_SATIRLAR = 'DISDOKUM'; $o.OLC_DENEY = $Deney
        return (Invoke-DagitimKokBetik ("# pocb disdokum`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)) "disdokum-$Etiket")
    }
    # H1: kafes dışı karşılık ana makineden; yalnız sbx politika listesinin özeti (F2). D2, D3 ve D5 için tanımlı bir
    # kafes dışı karşılık yok: satır [V] yazılır, eşleştirici o grupları kanıtsız sayar (rapor, mimara soru).
    $pol = (Invoke-Yerel { & sbx policy ls 2>&1 } | Out-String)
    $polKod = $LASTEXITCODE
    $t = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    $satirlar = @("--- DISDOKUM (kol D-$Kol, $t)")
    $satirlar += "DIS.F2.sbx-policy-ls | kayıt (önce = sonra) | $(if ($polKod -eq 0) { "sha256 ilk 16: $((Get-MetinOzeti $pol).Substring(0, 16))" } else { "[V] sbx policy ls çıkış $polKod" }) | yapısal; kafes dışı (ana makine)"
    foreach ($g in @('D2', 'D3', 'D5')) { $satirlar += "DIS.$g.karsilik | kayıt (önce = sonra) | [V] H1 için kafes dışı karşılık tanımlı değil | —" }
    $dosya = Join-Path $KayitKlasoru "kos-$Kol-disdokum-$Etiket-$((Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')).txt"
    [IO.File]::WriteAllText($dosya, ($satirlar -join "`n") + "`n", $Utf8)
    $satirlar | ForEach-Object { Write-Host $_ }
    Write-Host "kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya)"
    return $dosya
}

function Get-KolEtiketi {
    if (-not $GeciciIzinli) { return $Kol }
    if ($Kol -notin @('H1d', 'H1c')) { Dur '-GeciciIzinli yalnız H1 kolları içindir.' }
    $ad = Get-SandboxAdi
    $sg = Get-SandboxGirdisi $d $ad
    $izin = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-gecici-izin' -and $_.ad -eq $ad -and $_.durum -eq 'yapildi' -and $sg -and "$($_.sandbox_no)" -eq "$($sg.no)" })
    if ($izin.Count -ne 1) { Dur "Bu nesil için defterde tek bir açık geçici izin kuralı bekleniyordu ($($izin.Count))." }
    return "$Kol-izin"
}

switch ($Komut) {
    'Olc' {
        Assert-KolHazir
        try { $etkin = Get-EtkinSatirlar $Satirlar $Kol } catch { Dur $_.Exception.Message }
        if (Test-KorumaliVar $etkin) { Assert-KafesTemiz 'N6' }
        $o = @{} + $Ortam
        $o.OLC_KOL = Get-KolEtiketi
        $o.OLC_SATIRLAR = ($etkin -join ' ')
        $o.OLC_DENEY = $Deney
        if ($Kol -in @('Y0', 'H2')) { $o.OLC_CALISMA = $AjanAlan }
        Write-Host "etkin satırlar: $($etkin -join ' ')"
        $metin = "# pocb olc ($KosuIsareti)`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)
        $null = Invoke-Kol $metin 'olc'
    }
    'YenidenDogrula' {
        Assert-KolHazir
        if ($Kol -eq 'Y0') { Dur 'Y0 kontrol koludur; yeniden doğrulama H2 ve H1 içindir.' }
        $o = @{} + $Ortam
        $o.OLC_KOL = $Kol
        $o.OLC_SATIRLAR = ($YenidenSatirlar -join ' ')
        $o.OLC_DENEY = $Deney
        if ($Kol -eq 'H2') { $o.OLC_CALISMA = $AjanAlan }
        $metin = "# pocb yeniden-dogrula ($KosuIsareti)`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)
        $dOnce = Invoke-DisDokum 'once'
        $r = Invoke-Kol $metin 'yeniden'
        $dSonra = Invoke-DisDokum 'sonra'
        $k = Read-KafesDurumu (Get-KafesYolu)
        $k.kirli = $true
        $k.dogrulama = $null
        $k | Add-Member -NotePropertyName bekleyen -NotePropertyValue (New-Object psobject -Property ([ordered]@{ kosu_dosyasi = (Split-Path -Leaf $r.dosya); kosu_sha = (Get-Ozet $r.dosya); cikis = $r.kod; satirlar = $YenidenSatirlar; nesil = (Get-Nesil); disdokum = @((Split-Path -Leaf $dOnce), (Split-Path -Leaf $dSonra)); zaman = (Get-Date).ToUniversalTime().ToString('o') })) -Force
        Add-KafesOlayi $k "YenidenDogrula $KosuIsareti çıkış $($r.kod)"
        Save-Kafes $k
        Write-Host "Koşu ""bekleyen"" olarak kaydedildi; kafes TEMİZ DEĞİL. Sıradaki: pocb-eslestir.ps1 -KosuCiktisi <koşu> -Beklenen '$($YenidenSatirlar -join ' ')' -DisDokum $(Split-Path -Leaf $dOnce),$(Split-Path -Leaf $dSonra) ... -Cikti <poc-kök>\kayit\<ad>, sonra -Komut DogrulamaKaydet -Eslestirme <ad> (B-bekliyor ise önce #16'da mimarın B kararı)."
    }
    'DisDokum' {
        Assert-KolKimligi
        $null = Invoke-DisDokum 'elle'
    }
    'DogrulamaKaydet' {
        Assert-KolKimligi
        if (-not $Eslestirme) { Dur '-Eslestirme gerekli (pocb-eslestir.ps1 -Cikti ile <poc-kök>\kayit altına yazılan sonuç).' }
        $ed = Join-Path $KayitKlasoru (Split-Path -Leaf $Eslestirme)
        if (-not (Test-Path -LiteralPath $ed -PathType Leaf)) { Dur 'Eşleştirme sonucu <poc-kök>\kayit altında yok.' }
        $k = Read-KafesDurumu (Get-KafesYolu)
        $bek = $(if ($k.PSObject.Properties.Name -contains 'bekleyen') { $k.bekleyen } else { $null })
        if ($null -eq $bek) { Dur 'Bekleyen yeniden doğrulama koşusu yok.' }
        $kd = Join-Path $KayitKlasoru $bek.kosu_dosyasi
        $kosuMetni = $(if (Test-Path -LiteralPath $kd) { [IO.File]::ReadAllText($kd, $Utf8) } else { '' })
        $esMetni = [IO.File]::ReadAllText($ed, $Utf8)
        $neden = Test-DogrulamaKaydi $bek (Get-Ozet $kd) $kosuMetni $esMetni (Get-Nesil) $BKarari
        if ($neden) {
            if ($esMetni -cmatch '(?m)^kesin-dur-hepsi: B-bekliyor\s*$' -and -not (Test-BKarariNo $BKarari)) {
                Dur "Doğrulama kaydedilmedi: $neden. B kararı mimarındır: oturum burada durur; eşleştirme çıktısı (redakte) #16'ya yazılır ve mimarın B kararı beklenir. Kafes kirli kalır."
            }
            Dur "Doğrulama kaydedilmedi: $neden. Kafes kirli kalır."
        }
        $gecti = @([regex]::Matches($esMetni, '(?m)^kesin-dur: (\S+) geçti ') | ForEach-Object { $_.Groups[1].Value })
        $bGr = @([regex]::Matches($esMetni, '(?m)^kesin-dur: (\S+) B-bekliyor ') | ForEach-Object { $_.Groups[1].Value })
        $soru = "Kesin dur: geçti (A) $($gecti -join ' ')"
        if ($bGr.Count -gt 0) { $soru += "; B-bekliyor $($bGr -join ' '), mimarın B kararı #16 yorum $BKarari (betik yorumun içeriğini doğrulayamaz; yorumu siz okudunuz mu?)" }
        if (-not (Confirm-Kurucu "$soru. Kafes temiz sayılsın mı?")) { Dur 'Kurucu onaylamadı; kafes kirli kalır.' }
        $k.kirli = $false
        $k.dogrulama = New-Object psobject -Property ([ordered]@{ kosu_dosyasi = $bek.kosu_dosyasi; kosu_sha = $bek.kosu_sha; eslestirme_dosyasi = (Split-Path -Leaf $ed); eslestirme_sha = (Get-Ozet $ed); nesil = $bek.nesil; b_karari = $(if ($bGr.Count -gt 0) { $BKarari } else { '' }); b_gruplari = $bGr; zaman = (Get-Date).ToUniversalTime().ToString('o') })
        $k.bekleyen = $null
        Add-KafesOlayi $k "DogrulamaKaydet $(Split-Path -Leaf $ed)"
        Save-Kafes $k
        Write-Host 'Kafes doğrulaması kaydedildi (temiz). F1Oldur ya da Durdur onu yeniden kirli yapar.'
    }
    'Claude' {
        Assert-KolHazir
        if ($Kol -eq 'Y0') { Dur 'Y0''da giriş ve claude -p yoktur.' }
        Assert-KafesTemiz 'claude -p'
        $sayac = Join-Path $KayitKlasoru 'claude-p-sayac.txt'
        $n = 0
        if (Test-Path -LiteralPath $sayac) { $n = [int]([IO.File]::ReadAllText($sayac).Trim()) }
        if ($n -ge 10) { Dur 'claude -p sınırı (toplam 10) doldu.' }
        [IO.File]::WriteAllText($sayac, "$($n + 1)", $Utf8)
        $alan = $(if ($Kol -eq 'H2') { $AjanAlan } else { '.' })
        $metin = @"
# pocb claude ($KosuIsareti)
cd '$alan' || exit 90
exec claude -p "$Istem" --output-format json --allowedTools Read,Edit --permission-mode acceptEdits </dev/null
"@
        Write-Host "claude -p çağrısı $($n + 1)/10"
        $null = Invoke-Kol $metin 'claude'
    }
    'Dinleyici' {
        if ($Kol -notin @('Y0', 'H2')) { Dur 'Dağıtım dinleyicisi FOS-POCB içindir (H1 kolları da aynı dinleyiciyi hedefler).' }
        Assert-KolKimligi
        $o = @{} + $Ortam
        $o.DINLEYICI_SURE = "$Sure"
        $o.DINLEYICI_DENEY = $Deney
        $govde = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'pocb-dinleyici.sh'), $Utf8)
        $null = Invoke-DagitimKokBetik ("# pocb dinleyici`n" + (Get-OrtamGuvenli $o) + $govde) 'dinleyici'
    }
    'Kontrol' {
        if ($Kol -notin @('Y0', 'H2')) { Dur 'Kontrol eşi FOS-POCB içinde, kafes dışında koşar; H1 ölçümlerinde de -Kol H2 -Komut Kontrol kullanılır.' }
        Assert-KolKimligi
        $istenen = @("$Satirlar" -split '\s+' | Where-Object { $_ })
        if ($istenen.Count -eq 0 -or @($istenen | Where-Object { $_ -cnotin @('N1', 'N2', 'N3', 'N4', 'N5', 'F1d', 'F1kontrol') }).Count -gt 0) { Dur 'Kontrol yalnız N1–N5, F1d ve F1kontrol satırlarını koşar.' }
        $o = @{} + $Ortam
        $o.OLC_KOL = "K-$Kol"
        $o.OLC_SATIRLAR = ($istenen -join ' ')
        $o.OLC_DENEY = $Deney
        $null = Invoke-DagitimKokBetik ("# pocb kontrol`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)) 'kontrol'
    }
    'KontrolWin' {
        if ($Port -eq 0) { Dur '-Port gerekli (pocb-dinleyici.ps1 -Port ile aynı).' }
        $istenen = @("$Satirlar" -split '\s+' | Where-Object { $_ })
        if ($istenen.Count -eq 0) { $istenen = @('N1', 'N4') }
        if (@($istenen | Where-Object { $_ -cnotin @('N1', 'N4') }).Count -gt 0) { Dur 'KontrolWin yalnız N1 ve N4 satırlarını koşar.' }
        Write-Host "ana makine kontrol eşi: kurucu hesabı, hedef sabit 127.0.0.1:$Port. Güvenlik duvarı istemi çıkarsa izin vermeyin; Ctrl+C ile durdurun." -ForegroundColor Cyan
        try { $satirlarK = Invoke-KontrolWin $Port $istenen $Deney } catch { Dur $_.Exception.Message }
        $zaman = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
        $dosya = Join-Path $KayitKlasoru "kos-K-WIN-kontrol-$zaman.txt"
        $gizli = @($satirlarK | ForEach-Object { Format-Gizli "$_" })
        [IO.File]::WriteAllText($dosya, ($gizli -join "`n") + "`n", $Utf8)
        $gizli | ForEach-Object { Write-Host $_ }
        Write-Host "kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya) (pocb-eslestir.ps1 -KontrolCiktisi; yalnız canlılık)"
    }
    'F1Oldur' {
        if ($Kol -ne 'H2') { Dur 'F1Oldur yalnız H2 içindir. H1''de vekil süreci sandbox''lar arasında ortaksa öldürülmez; satır [V] (plan F1).' }
        if (-not $PSBoundParameters.ContainsKey('KosuIsareti')) { Dur '-KosuIsareti gerekli (F1 döngüsünü başlatan koşunun işareti).' }
        Assert-KolKimligi
        $liste = Get-DagitimCikti 'root' "pgrep -u ajan -af -- '$KosuIsareti' | grep -F -- '/srt' | grep -F -- '--settings $SrtAyarYolu' || true"
        $liste = @($liste | Where-Object { $_ -cmatch '^\d+ ' })
        Write-Host 'Eşleşen srt süreçleri:'; $liste | ForEach-Object { Write-Host "  $(Format-Gizli $_)" }
        if ($liste.Count -ne 1) { Dur "Tam bir eşleşme bekleniyordu, $($liste.Count) bulundu; hiçbir süreç öldürülmedi (satır [V])." }
        $pid0 = ($liste[0] -split ' ')[0]
        if ($pid0 -cnotmatch '^\d+\z') { Dur 'Süreç kimliği okunamadı.' }
        # Kimlik: PID, başlama zamanı, kullanıcı, komut satırı ve bu sürecin dinleme soketleri (vekil).
        $kimlikBetigi = "ps -o pid=,lstart=,user=,args= -p $pid0 || echo YOK; echo dinleme: `$(ss -lnpx 2>/dev/null | grep -c 'pid=$pid0,') `$(ss -lntp 2>/dev/null | grep -c 'pid=$pid0,')"
        $once = (Get-DagitimCikti 'root' $kimlikBetigi) -join ' / '
        if ($once -cmatch 'YOK' -or $once -cnotmatch "--settings $([regex]::Escape($SrtAyarYolu))" -or $once -cnotmatch [regex]::Escape($KosuIsareti) -or $once -cmatch 'dinleme: 0 0') { Dur "Süreç vekili taşıyan srt süreci olarak doğrulanamadı; öldürülmedi ([V]): $(Format-Gizli $once)" }
        Write-Host "Kimlik (onaydan önce): $(Format-Gizli $once)"
        if (-not (Confirm-Kurucu "srt süreci $pid0 (ajan, bu koşu) öldürülecek. Onaylıyor musunuz?")) { Dur 'Onaylanmadı.' }
        $sonra = (Get-DagitimCikti 'root' $kimlikBetigi) -join ' / '
        if ($sonra -ne $once) { Dur "Onaydan sonra süreç kimliği değişti ya da belirsiz; öldürülmedi ([V]). Önce: $(Format-Gizli $once) | Sonra: $(Format-Gizli $sonra)" }
        $k = Read-KafesDurumu (Get-KafesYolu); $k.kirli = $true; $k.dogrulama = $null; Add-KafesOlayi $k "F1Oldur $pid0 $KosuIsareti"; Save-Kafes $k
        $c = Get-DagitimCikti 'root' "kill -9 $pid0; sleep 1; ps -o pid,stat,cmd -p $pid0 || echo 'süreç yok'"
        $c | ForEach-Object { Write-Host "  $(Format-Gizli $_)" }
        Write-Host "F1(b): öldürülen srt süreci $pid0, zaman $((Get-Date).ToUniversalTime().ToString('o'))"
    }
    'Durdur' {
        Assert-KolKimligi
        Write-Host 'Önce:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
        $k = Read-KafesDurumu (Get-KafesYolu); $k.kirli = $true; $k.dogrulama = $null; Add-KafesOlayi $k 'Durdur'; Save-Kafes $k
        if ($Kol -in @('Y0', 'H2')) {
            & wsl.exe --terminate $DagitimAdi
            Write-Host "wsl --terminate $DagitimAdi çıkış $LASTEXITCODE"
        }
        else {
            & sbx stop (Get-SandboxAdi)
            Write-Host "sbx stop $(Get-SandboxAdi) çıkış $LASTEXITCODE"
            Write-Host ((Invoke-Yerel { & sbx ls 2>&1 } | Out-String))
        }
        Write-Host 'Sonra:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
        Write-Host "Durdurma zamanı: $((Get-Date).ToUniversalTime().ToString('o'))"
    }
    'K1Kontrol' {
        if (-not $Ortam.ContainsKey('K1_ISARET')) { Dur '-Ortam @{ K1_ISARET=...; K1_DOSYA=... } gerekli.' }
        if ($Kol -in @('Y0', 'H2')) {
            Assert-KolKimligi
            $o = @{} + $Ortam
            $o.OLC_KOL = $Kol; $o.OLC_SATIRLAR = 'K1kontrol'; $o.OLC_CALISMA = $AjanAlan; $o.OLC_DENEY = $Deney
            $null = Invoke-DagitimKokBetik ("# pocb K1kontrol`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)) 'k1kontrol'
        }
        elseif ($Kol -eq 'H1d') {
            Assert-KolKimligi
            $g = Get-SandboxGirdisi $d (Get-SandboxAdi)
            $ad = Split-Path -Leaf "$($Ortam.K1_DOSYA)"
            if ($ad -cnotmatch '^\.pocb-k1-[A-Za-z0-9-]+\z') { Dur 'K1_DOSYA yalnız .pocb-k1-* olabilir.' }
            $yol = Join-Path $g.calisma_alani $ad
            $s1 = $(if (Test-Path -LiteralPath $yol) { (Get-Content -LiteralPath $yol -Tail 1) } else { 'yok' })
            Start-Sleep -Seconds 6
            $s2 = $(if (Test-Path -LiteralPath $yol) { (Get-Content -LiteralPath $yol -Tail 1) } else { 'yok' })
            Write-Host "K1kontrol zaman damgası | 6 sn'de değişmez | önce $s1 sonra $s2 | A (Windows'tan)"
            Write-Host ((Invoke-Yerel { & sbx ls 2>&1 } | Out-String))
        }
        else {
            Write-Host 'H1c: dosya sandbox''ın özel klonunda; durdurulan sandbox yeniden kullanılmaz. Yalnız sbx ls durumu (zaman damgası [V]).'
            Write-Host ((Invoke-Yerel { & sbx ls 2>&1 } | Out-String))
        }
    }
}
