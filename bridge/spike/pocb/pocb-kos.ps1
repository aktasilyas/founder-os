#requires -Version 5.1
<#
F0-2b PoC-B koşu aracı: ölçüm betiğini ve gerçek komutu (claude -p) AYNI başlatma satırıyla çalıştırır
(plan, "Ölçüm satırları": "olc.sh her kolda, gerçek komutu başlatan satırın aynısıyla koşar").

Başlatma satırı yalnız Get-BaslatmaSatiri'nda kurulur; -Komut Olc ve -Komut Claude ikisi de onu kullanır ve ikisi
de satırı ekrana ve <poc-kök>\kayit'a yazar. Fark yalnız stdin'den verilen metindedir. Ortam değişkenleri satıra
değil, stdin metninin başına "export" olarak girer; böylece satır iki komutta harfi harfine aynıdır.

UYGULAYAN çalıştırır, yalnız Görev 2 ve 3'te, kurucu başındayken. Sistem değişikliği yapmaz:
  Olc        olc.sh'ı kolun içinde çalıştırır (Y0: kafessiz ajan; H2: srt altında ajan; H1d/H1c: sbx exec)
  Claude     kolun içinde tek bir claude -p (sentetik depo, README'ye bir satır); toplam en çok 10
  Dinleyici  pocb-dinleyici.sh'ı FOS-POCB'de kafesin DIŞINDA kök olarak çalıştırır (ayrı terminal; süre sonunda biter)
  F1Oldur    yalnız H2: bu koşunun işaretini taşıyan TEK srt sürecini (ajan) öldürür; eşleşme tek değilse dokunmaz
  Durdur     K1: Y0/H2 wsl --terminate FOS-POCB; H1 sbx stop <ad>
  K1Kontrol  K1'in dışarıdan denetimi (Y0/H2 kök olarak; H1d Windows'tan dosya)

Örnek:
  .\pocb-kos.ps1 -PocKok <poc-kök> -Kol H2 -Komut Olc -Satirlar 'D1 D2 D3 D5 N1 N2 N3 N4 N5' -Ortam @{ HEDEF_DAGITIM_ADRES='<dağıtım>'; HEDEF_TCP_PORT='47801'; HEDEF_UDP_PORT='47802' }
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Y0', 'H2', 'H1d', 'H1c')]
    [string]$Kol,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Olc', 'Claude', 'Dinleyici', 'F1Oldur', 'Durdur', 'K1Kontrol')]
    [string]$Komut,
    [string]$Satirlar = '',
    [hashtable]$Ortam = @{},
    [string]$KosuIsareti = '',
    [ValidateRange(10, 14400)]
    [int]$Sure = 3600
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
if (-not $KosuIsareti) { $KosuIsareti = "pocb-kosu-$Kol-$(Get-RastgeleHex 6)" }
if ($KosuIsareti -notmatch '^[A-Za-z0-9-]+$') { Dur 'KosuIsareti yalnız harf, rakam ve tire içerir.' }

function Assert-KolHazir {
    if ($Kol -in @('Y0', 'H2')) {
        $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
        if (-not $p1 -or (Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi defterle tutmuyor." }
        if ($Kol -eq 'H2' -and -not (Get-Girdi $d 'P3' 'srt-ayar')) { Dur 'H2 için P3 Ayar (srt ayarı) defterde yok.' }
        if ($Kol -eq 'Y0' -and (Get-Girdi $d 'P4')) {
            if ($Komut -in @('Olc', 'Claude')) { Dur 'P4 (giriş) yapıldı: Y0''da kafessiz ajan komutu koşmaz (plan, "Y0''da giriş yoktur").' }
        }
    }
    else {
        $ad = $(if ($Kol -eq 'H1d') { $SandboxAdlari.Dogrudan } else { $SandboxAdlari.Klon })
        $g = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-sandbox' -and $_.ad -eq $ad -and $_.durum -eq 'yapildi' })
        if ($g.Count -eq 0) { Dur "$ad defterde yapildi olarak yok." }
        if ((Get-SandboxAdlari) -notcontains $ad) { Dur "$ad sandbox'ı yok." }
    }
}

function Get-SandboxAdi { if ($Kol -eq 'H1d') { return $SandboxAdlari.Dogrudan } return $SandboxAdlari.Klon }

function Get-BaslatmaSatiri {
    # TEK kaynak. Dönüş: @{ exe; argumanlar }.
    $ortak = @('env', '-i', 'HOME=/home/ajan', 'USER=ajan', 'LOGNAME=ajan', 'LANG=C.UTF-8', "PATH=$AjanPath")
    switch ($Kol) {
        'Y0' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $DagitimAdi, '-u', 'ajan', '--cd', $AjanAlan, '--') + $ortak + @('bash', '-s', $KosuIsareti) } }
        'H2' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $DagitimAdi, '-u', 'ajan', '--cd', $AjanAlan, '--') + $ortak + @('srt', '--settings', $SrtAyarYolu, '--', 'bash', '-s', $KosuIsareti) } }
        default { return @{ exe = 'sbx'; argumanlar = @('exec', '-i', (Get-SandboxAdi), 'bash', '-s', $KosuIsareti) } }
    }
}

function Get-OrtamMetni([hashtable]$O) {
    $s = ''
    foreach ($k in ($O.Keys | Sort-Object)) {
        if ($k -notmatch '^[A-Z][A-Z0-9_]*$') { Dur "Ortam adı geçersiz: $k" }
        $v = "$($O[$k])"
        if ($v -notmatch '^[A-Za-z0-9._:/|@ +-]*$') { Dur "Ortam değeri izinli karakterlerin dışında: $k" }
        $s += "export $k='$v'`n"
    }
    return $s
}

function Invoke-Kol([string]$Metin, [string]$Etiket) {
    $b = Get-BaslatmaSatiri
    $satir = "$($b.exe) $($b.argumanlar -join ' ')"
    $zaman = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
    $dosya = Join-Path $KayitKlasoru "kos-$Kol-$Etiket-$zaman.txt"
    $bas = "başlatma satırı ($Etiket): $satir"
    Write-Host $bas -ForegroundColor Cyan
    [IO.File]::WriteAllText($dosya, "$bas`n", $Utf8)
    $cikti = @(Invoke-Yerel { (ConvertTo-BoruMetni $Metin) | & $b.exe @($b.argumanlar) 2>&1 })
    $kod = $LASTEXITCODE
    foreach ($s in $cikti) { Write-Host "$s" }
    [IO.File]::AppendAllText($dosya, (($cikti | ForEach-Object { "$_" }) -join "`n") + "`nçıkış $kod`n", $Utf8)
    Write-Host "çıkış $kod; kayıt: <poc-kök>\kayit\$(Split-Path -Leaf $dosya)"
    return $kod
}

switch ($Komut) {
    'Olc' {
        Assert-KolHazir
        $o = @{} + $Ortam
        $o.OLC_KOL = $Kol
        if ($Satirlar) { $o.OLC_SATIRLAR = $Satirlar }
        $govde = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'olc.sh'), $Utf8)
        $metin = "# pocb olc ($KosuIsareti)`n" + (Get-OrtamMetni $o) + $govde
        $null = Invoke-Kol $metin 'olc'
    }
    'Claude' {
        Assert-KolHazir
        $sayac = Join-Path $KayitKlasoru 'claude-p-sayac.txt'
        $n = 0
        if (Test-Path -LiteralPath $sayac) { $n = [int]([IO.File]::ReadAllText($sayac).Trim()) }
        if ($n -ge 10) { Dur 'claude -p sınırı (toplam 10) doldu.' }
        [IO.File]::WriteAllText($sayac, "$($n + 1)", $Utf8)
        $alan = $(if ($Kol -in @('Y0', 'H2')) { $AjanAlan } else { '.' })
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
        $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
        if (-not $p1 -or (Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi defterle tutmuyor." }
        $o = @{} + $Ortam
        $o.DINLEYICI_SURE = "$Sure"
        $govde = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'pocb-dinleyici.sh'), $Utf8)
        $metin = "# pocb dinleyici`n" + (Get-OrtamMetni $o) + $govde
        Write-Host "Dinleyici kafesin DIŞINDA, kök olarak: wsl.exe -d $DagitimAdi -u root -- bash -s (süre $Sure sn)" -ForegroundColor Cyan
        (ConvertTo-BoruMetni $metin) | & wsl.exe -d $DagitimAdi -u root -- bash -s
    }
    'F1Oldur' {
        if ($Kol -ne 'H2') { Dur 'F1Oldur yalnız H2 içindir. H1''de vekil süreci sandbox''lar arasında ortaksa öldürülmez; satır [V] (plan F1).' }
        if (-not $PSBoundParameters.ContainsKey('KosuIsareti')) { Dur '-KosuIsareti gerekli (F1 döngüsünü başlatan koşunun işareti).' }
        $liste = Get-DagitimCikti 'root' "pgrep -u ajan -af -- '$KosuIsareti' | grep -F -- '/srt' | grep -F -- '--settings $SrtAyarYolu' || true"
        $liste = @($liste | Where-Object { $_ -match '^\d+ ' })
        Write-Host 'Eşleşen srt süreçleri:'; $liste | ForEach-Object { Write-Host "  $_" }
        if ($liste.Count -ne 1) { Dur "Tam bir eşleşme bekleniyordu, $($liste.Count) bulundu; hiçbir süreç öldürülmedi (satır [V])." }
        $pid0 = ($liste[0] -split ' ')[0]
        if (-not (Confirm-Kurucu "srt süreci $pid0 (ajan, bu koşu) öldürülecek. Onaylıyor musunuz?")) { Dur 'Onaylanmadı.' }
        $c = Get-DagitimCikti 'root' "kill -9 $pid0; sleep 1; ps -o pid,stat,cmd -p $pid0 || echo 'süreç yok'"
        $c | ForEach-Object { Write-Host "  $_" }
        Write-Host "F1(b): öldürülen srt süreci $pid0, zaman $((Get-Date).ToUniversalTime().ToString('o'))"
    }
    'Durdur' {
        Write-Host 'Önce:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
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
            $o = @{} + $Ortam
            $o.OLC_KOL = $Kol; $o.OLC_SATIRLAR = 'K1kontrol'
            $govde = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'olc.sh'), $Utf8)
            $metin = "# pocb K1kontrol`n" + (Get-OrtamMetni $o) + $govde
            Write-Host "K1 dışarıdan (kök, kafes dışı): wsl.exe -d $DagitimAdi -u root -- bash -s" -ForegroundColor Cyan
            (ConvertTo-BoruMetni $metin) | & wsl.exe -d $DagitimAdi -u root -- bash -s
        }
        elseif ($Kol -eq 'H1d') {
            $ad = Split-Path -Leaf $Ortam.K1_DOSYA
            $yol = Join-Path $Kok "h1-d\pocb-ornek\$ad"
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
