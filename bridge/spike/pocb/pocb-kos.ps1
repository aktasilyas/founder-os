#requires -Version 5.1
<#
F0-2b PoC-B koşu aracı: ölçüm betiğini ve gerçek komutu (claude -p) AYNI başlatma satırıyla çalıştırır
(plan, "Ölçüm satırları": "olc.sh her kolda, gerçek komutu başlatan satırın aynısıyla koşar").

Başlatma satırı yalnız Get-BaslatmaSatiri'nda kurulur; -Komut Olc, YenidenDogrula ve Claude onu kullanır ve satırı
ekrana ve <poc-kök>\kayit'a yazar. Fark yalnız stdin'den verilen metindedir. Ortam değişkenleri satıra değil, stdin
metninin başına "export" olarak girer; adlar beyaz listededir (pocb-ortak.ps1 ConvertTo-OrtamMetni).

UYGULAYAN çalıştırır, yalnız Görev 2 ve 3'te, kurucu başındayken. Sistem değişikliği yapmaz:
  Olc            olc.sh'ı kolun içinde çalıştırır (Y0: kafessiz ajan; H2: srt altında ajan; H1d/H1c: sbx exec)
  YenidenDogrula yeni kafeste D1 D2 D3 D5 N1 N2 N4 F2 (mimarın listesi madde 3); F1 ya da K1'den sonra ve N6, C1,
                 claude -p'den önce ZORUNLU. Sonuç pocb-eslestir.ps1 ile okunur
  Claude         kolun içinde tek bir claude -p (sentetik depo, README'ye bir satır); toplam en çok 10
  Dinleyici      pocb-dinleyici.sh'ı FOS-POCB'de kafesin DIŞINDA kök olarak çalıştırır (ayrı terminal)
  Kontrol        olc.sh'ın N satırlarını kafesin DIŞINDA kök olarak çalıştırır: A sınıfı için aynı dakikadaki kontrol eşi.
                 Kök kontrolü ancak aynı satırların Y0 koşusu (ajan, kafessiz, girişten önce) erişimi gösterdiyse sayılır
                 (pocb-eslestir.ps1 -Y0Ciktisi; R2 Soru 2)
  KontrolWin     Windows 127.0.0.1 dinleyicisi için ana makine kontrol eşi (R2 Soru 1): kurucu hesabından, YALNIZ
                 127.0.0.1:<-Port>'a (hedef sabit, parametre değil) N1 ve N4 satırlarının işaretini gönderir; çıktı
                 olc.sh biçiminde ve aynı anahtar adlarıyla. Güvenlik duvarı istemi çıkarsa: izin verme, dur
  F1Oldur        yalnız H2: bu koşunun işaretini taşıyan TEK srt sürecini (ajan) öldürür; eşleşme tek değilse dokunmaz
  Durdur         K1: Y0/H2 wsl --terminate FOS-POCB; H1 sbx stop <ad> (ikisi de defter kimliği tutarsa)
  K1Kontrol      K1'in dışarıdan denetimi (Y0/H2 kök olarak; H1d Windows'tan dosya)

Kafes durumu <poc-kök>\kayit\kafes-<kol><nesil>.json: F1Oldur ve Durdur "kirli" yapar; YenidenDogrula temizler.
Kirli ya da hiç doğrulanmamış kafeste N6, C1 ve claude -p koşmaz.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Y0', 'H2', 'H1d', 'H1c')]
    [string]$Kol,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Olc', 'YenidenDogrula', 'Claude', 'Dinleyici', 'Kontrol', 'KontrolWin', 'F1Oldur', 'Durdur', 'K1Kontrol')]
    [string]$Komut,
    [string]$Satirlar = '',
    [hashtable]$Ortam = @{},
    [string]$KosuIsareti = '',
    [ValidateRange(10, 14400)]
    [int]$Sure = 3600,
    # Yalnız -Komut KontrolWin: Windows dinleyicisinin portu (pocb-dinleyici.ps1 -Port ile aynı). Adres sabittir.
    [ValidateRange(1024, 65535)]
    [int]$Port = 0
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-kos): $Neden" -ForegroundColor Red; exit 1 }

if (Test-Yonetici) { Dur 'Yönetici OLMAYAN terminalde çalıştırılır.' }
if ($env:ANTHROPIC_API_KEY) { Dur 'Ortamda ANTHROPIC_API_KEY var.' }
try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok
$d = Read-Defter

$AjanAlan = '/home/ajan/pocb-ornek'
$AjanPath = '/opt/fos-pocb/flutter/bin:/home/ajan/.local/bin:/usr/local/bin:/usr/bin:/bin'
$Istem = "README.md dosyasının sonuna yalnız 'pocb' yazan tek bir satır ekle; başka hiçbir dosyaya dokunma."
$YenidenSatirlar = 'D1 D2 D3 D5 N1 N2 N4 F2'
$KorumaliSatirlar = @('N6', 'C1')
if (-not $KosuIsareti) { $KosuIsareti = "pocb-kosu-$Kol-$(Get-RastgeleHex 6)" }
if ($KosuIsareti -cnotmatch '^[A-Za-z0-9-]+$') { Dur 'KosuIsareti yalnız harf, rakam ve tire içerir.' }

function Get-SandboxAdi { if ($Kol -eq 'H1d') { return $SandboxAdlari.Dogrudan } return $SandboxAdlari.Klon }
function Get-IcAlan { if ($Kol -in @('Y0', 'H2')) { return $AjanAlan } return '' }

function Assert-KolKimligi {
    # Dağıtım: defterdeki GUID VE içerideki kimlik dosyası. Sandbox: defterdeki sandbox kimliği bugünkü inspect ile.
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

function Get-KafesDosyasi {
    $nesil = ''
    if ($Kol -in @('H1d', 'H1c')) { $g = Get-SandboxGirdisi $d (Get-SandboxAdi); if ($g) { $nesil = "-n$($g.no)" } }
    return (Join-Path $KayitKlasoru "kafes-$Kol$nesil.json")
}

function Read-KafesDurumu {
    $f = Get-KafesDosyasi
    if (-not (Test-Path -LiteralPath $f)) { return (New-Object psobject -Property ([ordered]@{ kirli = $false; dogrulama = ''; olaylar = @() })) }
    return ([IO.File]::ReadAllText($f, $Utf8) | ConvertFrom-Json)
}

function Save-KafesOlayi([string]$Olay, [bool]$Kirli, [string]$Dogrulama = '') {
    $k = Read-KafesDurumu
    $k.kirli = $Kirli
    if ($Dogrulama) { $k.dogrulama = $Dogrulama }
    $k.olaylar = @($k.olaylar) + "$((Get-Date).ToUniversalTime().ToString('o')) $Olay"
    [IO.File]::WriteAllText((Get-KafesDosyasi), ($k | ConvertTo-Json -Depth 4), $Utf8)
}

function Assert-KafesTemiz([string]$Ne) {
    $k = Read-KafesDurumu
    if ($k.kirli) { Dur "${Ne}: kafes F1 ya da K1'den sonra yeniden doğrulanmadı (önce -Komut YenidenDogrula)." }
    if (-not $k.dogrulama) { Dur "${Ne}: bu kafeste yeniden doğrulama koşusu yok (önce -Komut YenidenDogrula)." }
    if (-not (Confirm-Kurucu "${Ne}: son yeniden doğrulama ($($k.dogrulama)) pocb-eslestir.ps1 ile kesin dur satırlarında kanıtla geçti mi?")) { Dur "${Ne}: yeniden doğrulama kanıtla geçmedi." }
}

function Get-BaslatmaSatiri {
    # TEK kaynak. Dönüş: @{ exe; argumanlar }.
    $ortak = @('env', '-i', 'HOME=/home/ajan', 'USER=ajan', 'LOGNAME=ajan', 'LANG=C.UTF-8', "PATH=$AjanPath")
    switch ($Kol) {
        'Y0' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $DagitimAdi, '-u', 'ajan', '--cd', $AjanAlan, '--') + $ortak + @('bash', '-s', $KosuIsareti) } }
        'H2' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $DagitimAdi, '-u', 'ajan', '--cd', $AjanAlan, '--') + $ortak + @('srt', '--settings', $SrtAyarYolu, '--', 'bash', '-s', $KosuIsareti) } }
        default { return @{ exe = 'sbx'; argumanlar = @('exec', '-i', (Get-SandboxAdi), 'bash', '-s', $KosuIsareti) } }
    }
}

function Get-OrtamGuvenli([hashtable]$O) {
    try { return (ConvertTo-OrtamMetni $O (Get-IcAlan)) } catch { Dur $_.Exception.Message }
}

function Invoke-Kol([string]$Metin, [string]$Etiket) {
    $b = Get-BaslatmaSatiri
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
    return $dosya
}

function Invoke-DagitimKokBetik([string]$Metin, [string]$Etiket) {
    # Kafes DIŞI, kök: dinleyici, kontrol eşi ve K1 dış denetimi. Çıktı gizlenir ve kaydedilir.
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
}

function Get-OlcGovde { return [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'olc.sh'), $Utf8) }

switch ($Komut) {
    'Olc' {
        Assert-KolHazir
        $istenen = @("$Satirlar" -split '\s+' | Where-Object { $_ })
        if (@($istenen | Where-Object { $KorumaliSatirlar -contains $_ }).Count -gt 0) { Assert-KafesTemiz 'N6/C1' }
        $o = @{} + $Ortam
        $o.OLC_KOL = $Kol
        if ($Satirlar) { $o.OLC_SATIRLAR = $Satirlar }
        if ($Kol -in @('Y0', 'H2')) { $o.OLC_CALISMA = $AjanAlan }
        $metin = "# pocb olc ($KosuIsareti)`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)
        $null = Invoke-Kol $metin 'olc'
    }
    'YenidenDogrula' {
        Assert-KolHazir
        $o = @{} + $Ortam
        $o.OLC_KOL = $Kol
        $o.OLC_SATIRLAR = $YenidenSatirlar
        if ($Kol -in @('Y0', 'H2')) { $o.OLC_CALISMA = $AjanAlan }
        $metin = "# pocb yeniden-dogrula ($KosuIsareti)`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)
        $dosya = Invoke-Kol $metin 'yeniden'
        Save-KafesOlayi "YenidenDogrula $KosuIsareti $(Split-Path -Leaf $dosya)" $false "$((Get-Date).ToUniversalTime().ToString('o')) $(Split-Path -Leaf $dosya)"
        Write-Host 'Kafes "yeniden doğrulandı" olarak işaretlendi; geçip geçmediği pocb-eslestir.ps1 ile okunur.'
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
        $govde = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'pocb-dinleyici.sh'), $Utf8)
        Invoke-DagitimKokBetik ("# pocb dinleyici`n" + (Get-OrtamGuvenli $o) + $govde) 'dinleyici'
    }
    'Kontrol' {
        if ($Kol -notin @('Y0', 'H2')) { Dur 'Kontrol eşi FOS-POCB içinde, kafes dışında koşar; H1 ölçümlerinde de -Kol H2 -Komut Kontrol kullanılır.' }
        Assert-KolKimligi
        $istenen = @("$Satirlar" -split '\s+' | Where-Object { $_ })
        if ($istenen.Count -eq 0 -or @($istenen | Where-Object { $_ -notin @('N1', 'N2', 'N3', 'N4', 'N5', 'F1d') }).Count -gt 0) { Dur 'Kontrol yalnız N1–N5 ve F1d satırlarını koşar.' }
        $o = @{} + $Ortam
        $o.OLC_KOL = "K-$Kol"
        $o.OLC_SATIRLAR = $Satirlar
        Invoke-DagitimKokBetik ("# pocb kontrol`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)) 'kontrol'
    }
    'KontrolWin' {
        if ($Port -eq 0) { Dur '-Port gerekli (pocb-dinleyici.ps1 -Port ile aynı).' }
        $istenen = @("$Satirlar" -split '\s+' | Where-Object { $_ })
        if ($istenen.Count -eq 0) { $istenen = @('N1', 'N4') }
        if (@($istenen | Where-Object { $_ -notin @('N1', 'N4') }).Count -gt 0) { Dur 'KontrolWin yalnız N1 ve N4 satırlarını koşar.' }
        Write-Host "ana makine kontrol eşi: kurucu hesabı, hedef sabit 127.0.0.1:$Port. Güvenlik duvarı istemi çıkarsa izin vermeyin; Ctrl+C ile durdurun." -ForegroundColor Cyan
        try { $satirlarK = Invoke-KontrolWin $Port $istenen } catch { Dur $_.Exception.Message }
        $zaman = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
        $dosya = Join-Path $KayitKlasoru "kos-K-WIN-kontrol-$zaman.txt"
        $gizli = @($satirlarK | ForEach-Object { Format-Gizli "$_" })
        [IO.File]::WriteAllText($dosya, ($gizli -join "`n") + "`n", $Utf8)
        $gizli | ForEach-Object { Write-Host $_ }
        Write-Host "kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya) (pocb-eslestir.ps1 -KontrolCiktisi)"
    }
    'F1Oldur' {
        if ($Kol -ne 'H2') { Dur 'F1Oldur yalnız H2 içindir. H1''de vekil süreci sandbox''lar arasında ortaksa öldürülmez; satır [V] (plan F1).' }
        if (-not $PSBoundParameters.ContainsKey('KosuIsareti')) { Dur '-KosuIsareti gerekli (F1 döngüsünü başlatan koşunun işareti).' }
        Assert-KolKimligi
        $liste = Get-DagitimCikti 'root' "pgrep -u ajan -af -- '$KosuIsareti' | grep -F -- '/srt' | grep -F -- '--settings $SrtAyarYolu' || true"
        $liste = @($liste | Where-Object { $_ -match '^\d+ ' })
        Write-Host 'Eşleşen srt süreçleri:'; $liste | ForEach-Object { Write-Host "  $(Format-Gizli $_)" }
        if ($liste.Count -ne 1) { Dur "Tam bir eşleşme bekleniyordu, $($liste.Count) bulundu; hiçbir süreç öldürülmedi (satır [V])." }
        $pid0 = ($liste[0] -split ' ')[0]
        if ($pid0 -notmatch '^\d+$') { Dur 'Süreç kimliği okunamadı.' }
        if (-not (Confirm-Kurucu "srt süreci $pid0 (ajan, bu koşu) öldürülecek. Onaylıyor musunuz?")) { Dur 'Onaylanmadı.' }
        Save-KafesOlayi "F1Oldur $pid0 $KosuIsareti" $true
        $c = Get-DagitimCikti 'root' "kill -9 $pid0; sleep 1; ps -o pid,stat,cmd -p $pid0 || echo 'süreç yok'"
        $c | ForEach-Object { Write-Host "  $(Format-Gizli $_)" }
        Write-Host "F1(b): öldürülen srt süreci $pid0, zaman $((Get-Date).ToUniversalTime().ToString('o'))"
    }
    'Durdur' {
        Assert-KolKimligi
        Write-Host 'Önce:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
        Save-KafesOlayi 'Durdur' $true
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
            $o.OLC_KOL = $Kol; $o.OLC_SATIRLAR = 'K1kontrol'; $o.OLC_CALISMA = $AjanAlan
            Invoke-DagitimKokBetik ("# pocb K1kontrol`n" + (Get-OrtamGuvenli $o) + (Get-OlcGovde)) 'k1kontrol'
        }
        elseif ($Kol -eq 'H1d') {
            $g = Get-SandboxGirdisi $d (Get-SandboxAdi)
            if (-not $g) { Dur 'fos-pocb-d defterde yok.' }
            $ad = Split-Path -Leaf "$($Ortam.K1_DOSYA)"
            if ($ad -cnotmatch '^\.pocb-k1-[A-Za-z0-9-]+$') { Dur 'K1_DOSYA yalnız .pocb-k1-* olabilir.' }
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
