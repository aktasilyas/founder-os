#requires -Version 5.1
<#
F0-2b PoC-B geri alması. YALNIZ KURUCU ÇALIŞTIRIR (P5 yönetici terminalinde; ötekiler yönetici olmayan terminalde).

Kurallar (plan, defter tablosu "Geri alma" sütunu):
  - Yalnız defterdeki, bu deneyin oluşturduğu kanıtlanan kaynağa dokunur; sırası P8 -> P0.
  - Kimlik: dağıtım için defterdeki GUID VE /etc/fos-pocb/kimlik; sandbox için ad VE defterdeki sandbox kimliği
    (ya da kayıtlı inspect çıktısının özeti); <poc-kök> için .fos-pocb-kimlik. Tutmuyorsa dokunulmaz, yazılır.
  - Önceden kurulu sbx: kaldırma, çıkış, genel ayar ve arka plan süreci öldürme YOK.
  - P5 yalnız öncesinde kapalıysa ve kurucu ayrıca "evet" derse; yalnız bu deneyde durumu değişen özellikler.
  - "niyet" girdisi (yarıda kalmış) da aynı kimlik denetimiyle ele alınır; kaynak yoksa yalnız not düşülür.
  - <poc-kök> bağların içine inmeden silinir (Remove-GuvenliAgac); başka hiçbir klasör silinmez.

Kullanım:
  .\pocb-geri-al.ps1 -PocKok <poc-kök> -Dene               # yalnız "yapılacak:" satırları; hiçbir şey okunmaz
  .\pocb-geri-al.ps1 -PocKok <poc-kök> -Bolum P8           # yalnız verilen bölümler
  .\pocb-geri-al.ps1 -PocKok <poc-kök>                     # P5 dışındaki bütün bölümler, P8 -> P0
  .\pocb-geri-al.ps1 -PocKok <poc-kök> -Denetim [-UbuntuAg] [-Kaydet <dosya>] [-Karsilastir <dosya>]
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [ValidateSet('P0', 'P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'P7', 'P8')]
    [string[]]$Bolum = @(),
    [ValidateSet('', 'fos-pocb-d', 'fos-pocb-c')]
    [string]$Sandbox = '',
    [switch]$Dene,
    [switch]$Denetim,
    [switch]$UbuntuAg,
    [string]$Kaydet = '',
    [string]$Karsilastir = ''
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')

$script:BuBolum = 'geri-al'
function Dur([string]$Neden) {
    Write-Host "DUR (geri alma): $Neden" -ForegroundColor Red
    Write-Host 'Bu adımda hiçbir şey değiştirilmedi.'
    exit 1
}

$Sira = @('P8', 'P7', 'P6', 'P5', 'P4', 'P3', 'P2', 'P1', 'P0')

$PlanSatirlari = [ordered]@{
    'P8' = @(
        'denetlenecek: defterdeki her P8 sandbox girdisi için ad VE sandbox kimliği tutuyor (defterde kimlik yoksa ya da tutmuyorsa DOKUNULMAZ; insan onaylı yedek yol yok); -Sandbox <ad> verilirse yalnız o ad',
        'yapılacak: açık geçici izin kuralı (sbx-gecici-izin): yalnız kimliği tutan sandbox''ta, yalnız defterdeki kaynak sbx policy rm ile',
        'yapılacak: tutuyorsa: sbx policy rm network --sandbox <ad> --resource <kural> (yalnız defterdeki kurallar); sbx rm --force <ad> (yalnız fos-pocb-d ve fos-pocb-c)',
        'yapılacak: tutmuyorsa: dokunulmaz, ekrana yazılır',
        'yapılacak: P8 policy init deny-all girdisi: yalnız not (sıfırlama kullanılmaz; bu deney kurduysa P6 kaldırmasıyla gider, kalan durum klasörü kurucunun kararı)',
        'yapılacak: çalışma alanları <poc-kök> içinde; P0 ile gider'
    )
    'P7' = @(
        'yapılacak: ayar girdileri: yalnız bu deney kurduysa, defterdeki önceki değere dönülür (önceki değer okunamazsa ekrana yazılır)',
        'yapılacak: giriş: yalnız girişi bu deney yaptıysa sbx logout --yes; değilse dokunulmaz'
    )
    'P6' = @(
        'yapılacak: yalnız bu deney kurduysa: winget uninstall --id <WingetId> --exact; önceden kuruluysa dokunulmaz',
        'yapılacak: kalan kullanıcı durumu klasörünün silinmesi kurucunun kararıdır; betik silmez'
    )
    'P5' = @(
        'denetlenecek: YÖNETİCİ terminali; yalnız açıkça -Bolum P5 ile',
        'yapılacak: öncesinde açıksa: dokunulmaz',
        'yapılacak: öncesinde kapalıysa: kurucudan ayrı "evet"; yalnız defterde durumu değişen özellikler Disable-WindowsOptionalFeature -NoRestart',
        'yapılacak: sağlık denetimi (wsl -l -v, Docker Desktop); yeniden başlatma gerekiyorsa yazılır'
    )
    'P4' = @('yapılacak: dağıtım bizimse srt kafesinde (Get-KafesOnEki H2) claude auth logout; dağıtım yoksa not (P1 ile gider)')
    'P3' = @('yapılacak: not: P1 ile gider (girdi geri-alindi olarak işaretlenir)')
    'P2' = @('yapılacak: not: P1 ile gider (girdi geri-alindi olarak işaretlenir)')
    'P1' = @(
        'denetlenecek: FOS-POCB GUID''i defterle VE /etc/fos-pocb/kimlik deney işaretiyle tutuyor; kimlik dosyası hiç yoksa (yarıda kalmış P1) ek kanıt: BasePath <poc-kök>\wsl altında, GUID kurulum öncesi dökümde yok, ayrıca kurucudan "evet"',
        'yapılacak: kurucudan "evet"; wsl --unregister FOS-POCB (bu betikteki tek kayıt silme); öteki dağıtımlar önce ve sonra yazılır'
    )
    'P0' = @(
        'denetlenecek: P1–P8 girdilerinin hepsi geri-alindi (ya da hiç yok); .fos-pocb-kimlik defterle tutuyor; kök ve üst bileşenleri bağ değil; kökün kimliği (birim seri no, dosya kimliği) defterle tutuyor; defter yoksa DUR (kurtarma işareti yok)',
        'yapılacak: kurucudan "evet"; <poc-kök> bağların içine inmeden silinir; başka klasöre dokunulmaz'
    )
}

if ($Dene) {
    Write-Host '--- Geri alma önizlemesi (-Dene): hiçbir şey okunmadı, hiçbir şey değişmedi'
    foreach ($b in $Sira) {
        if ($Bolum.Count -gt 0 -and $Bolum -notcontains $b) { continue }
        if ($Bolum.Count -eq 0 -and $b -eq 'P5') { Write-Host '  P5: atlanır (yalnız açıkça -Bolum P5 ile)'; continue }
        Write-Host "  $($b):"
        foreach ($s in $PlanSatirlari[$b]) { Write-Host "    $s" }
    }
    exit 0
}

try { $Kok = Resolve-PocKok $PocKok -KokYokOlabilir } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok

function Show-Denetim {
    Write-Host '--- Denetim (salt okunur)'
    $o = Get-DurumOzeti -UbuntuAg:$UbuntuAg
    $o.poc_kok = $(if (Test-Path -LiteralPath $Kok) { 'VAR' } else { 'yok' })
    $o.dagitim_fos_pocb = $(if (Get-DagitimGuid $DagitimAdi) { 'VAR' } else { 'yok' })
    foreach ($ad in $SandboxAdlari.Values) { $o["sandbox_$ad"] = $(if ((Get-SandboxAdlari) -contains $ad) { 'VAR' } else { 'yok' }) }
    $o.winget_sbx = $(if (Get-Command winget -ErrorAction SilentlyContinue) { $(if ((Invoke-Yerel { & winget list --id Docker.sbx --exact --accept-source-agreements 2>&1 } | Out-String) -match 'Docker\.sbx') { 'kurulu' } else { 'yok' }) } else { 'winget yok' })
    if (Test-Path -LiteralPath $Defter) {
        $d = [IO.File]::ReadAllText($Defter, $Utf8) | ConvertFrom-Json
        $acik = @(@($d.girdiler) | Where-Object { $_.durum -ne 'geri-alindi' } | ForEach-Object { "$($_.bolum)/$($_.tur):$($_.durum)" })
        $o.defter_acik_girdiler = $(if ($acik.Count) { $acik -join ', ' } else { 'yok' })
        $p0 = Get-Girdi $d 'P0'
        if ($p0 -and $p0.PSObject.Properties.Name -contains 'kanaryalar') {
            $fark = @()
            foreach ($k in $p0.kanaryalar) {
                $s = Get-Ozet (Join-Path $Kanarya $k.goreli)
                if ($s -ne $k.sha256) { $fark += "$($k.goreli) ($s)" }
            }
            $o.kanarya_ozetleri = $(if ($fark.Count) { 'DEĞİŞTİ: ' + ($fark -join ', ') } else { "aynı ($(@($p0.kanaryalar).Count))" })
        }
    }
    else { $o.defter_acik_girdiler = 'defter yok' }
    Show-DurumOzeti $o
    if ($Kaydet) {
        [IO.File]::WriteAllText($Kaydet, ((New-Object psobject -Property $o) | ConvertTo-Json -Depth 4), $Utf8)
        Write-Host "Kaydedildi: $Kaydet"
    }
    if ($Karsilastir) {
        $eski = [IO.File]::ReadAllText($Karsilastir, $Utf8) | ConvertFrom-Json
        $farklar = @()
        foreach ($k in $o.Keys) {
            if ($k -eq 'zaman') { continue }
            $e = $(if ($eski.PSObject.Properties.Name -contains $k) { "$($eski.$k)" } else { '<yok>' })
            if ($e -ne "$($o[$k])") { $farklar += "$k" }
        }
        Write-Host ("Karşılaştırma: {0}" -f $(if ($farklar.Count) { 'FARK VAR: ' + ($farklar -join ', ') } else { 'aynı' }))
    }
}

if ($Denetim) { Show-Denetim; exit 0 }

if (-not (Test-Path -LiteralPath $Kok)) { Write-Host '<poc-kök> yok; geri alınacak kayıtlı kaynak yok.'; Show-Denetim; exit 0 }
if (-not (Test-Path -LiteralPath $Defter)) {
    # R3 (3): kendi kendini doğrulayan kurtarma işareti yok. Defter yoksa silme sürdürülmez; elle temizlik için kalan yazılır.
    Write-Host 'Defter yok (yarıda kalmış bir silme olabilir). <poc-kök> içinde kalanlar (yalnız ad; içine inilmedi):' -ForegroundColor Yellow
    foreach ($o in @(Get-ChildItem -LiteralPath $Kok -Force -ErrorAction SilentlyContinue)) { Write-Host ("  {0}{1}" -f $o.Name, $(if (($o.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { ' (BAĞ)' } else { '' })) }
    Dur 'Defter yok; kimliği kanıtlanamayan hiçbir şeye dokunulmaz. Temizlik kurucunun elle kararıdır.'
}
$d = Read-Defter
Test-Tutarlilik $d 'geri-al' -GeriAlma

if ($Bolum -contains 'P5') {
    if (-not (Test-Yonetici)) { Dur 'P5 yönetici terminali ister.' }
    if ($Bolum.Count -gt 1) { Dur 'P5 tek başına çalıştırılır (yönetici terminali).' }
}
elseif (Test-Yonetici) { Dur 'P5 dışındaki bölümler yönetici OLMAYAN terminalde çalıştırılır.' }

function Get-AcikGirdiler([string]$B) {
    return ,@(@($d.girdiler) | Where-Object { $_.bolum -eq $B -and $_.durum -ne 'geri-alindi' } | Sort-Object { [int]$_.no } -Descending)
}

function Get-DagitimSahipligi {
    # 'kimlik' | 'ek-kanit' | ''  (Test-DagitimSahipligi, pocb-ortak.ps1). 'ek-kanit' yalnız yarıda kalmış P1 içindir.
    $p1 = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P1' -and $_.tur -eq 'wsl-dagitim' -and $_.durum -ne 'geri-alindi' }) | Select-Object -Last 1
    if (-not $p1) { return '' }
    $g = Get-DagitimGuid $DagitimAdi
    $dg = $(if ($p1.PSObject.Properties.Name -contains 'dagitim_guid') { "$($p1.dagitim_guid)" } else { '' })
    $onceki = $(if ($p1.PSObject.Properties.Name -contains 'onceki_guidler') { @($p1.onceki_guidler) } else { $null })
    return (Test-DagitimSahipligi $g $dg (Get-DagitimKimligi) $d.isaret (Get-DagitimTabanYolu $g) $WslYeri $onceki)
}
function Test-DagitimBizim { return ((Get-DagitimSahipligi) -eq 'kimlik') }

foreach ($b in $Sira) {
    if ($Bolum.Count -gt 0 -and $Bolum -notcontains $b) { continue }
    if ($Bolum.Count -eq 0 -and $b -eq 'P5') { Write-Host 'P5: atlandı (yalnız -Bolum P5 ile, yönetici terminalinde).'; continue }
    $girdiler = Get-AcikGirdiler $b
    if ($girdiler.Count -eq 0) { Write-Host "$($b): açık girdi yok."; continue }
    switch ($b) {
        'P8' {
            foreach ($g in $girdiler) {
                if ($g.tur -eq 'sbx-politika-baslat') { Set-GeriAlindi $d $g.no 'not: genel sıfırlama kullanılmaz; bu deney kurduysa P6 ile gider'; Write-Host 'P8 policy init: not düşüldü.'; continue }
                if ($g.tur -eq 'sbx-claude-giris') { Set-GeriAlindi $d $g.no 'sandbox silinince gider'; continue }
                if ($g.tur -eq 'sbx-gecici-izin') {
                    # Geçici izin kuralı: yalnız deneyin kaydettiği kaynak, yalnız kimliği tutan sandbox'ta.
                    if ($Sandbox -and $g.ad -ne $Sandbox) { continue }
                    $sg = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-sandbox' -and "$($_.no)" -eq "$($g.sandbox_no)" }) | Select-Object -First 1
                    $dk = $(if ($sg -and $sg.PSObject.Properties.Name -contains 'sandbox_kimligi') { "$($sg.sandbox_kimligi)" } else { '' })
                    if ((Get-SandboxAdlari) -notcontains $g.ad) { Set-GeriAlindi $d $g.no 'sandbox yok; kural onunla gitti'; continue }
                    $karar = Get-SandboxGeriAlmaKarari $dk (Get-SbxKimlik $g.ad)
                    if ($karar -ne 'sil') { Write-Host "P8 geçici kural $($g.kaynak): $karar; dokunulmadı." -ForegroundColor Red; continue }
                    & sbx policy rm network --sandbox $g.ad --resource $g.kaynak
                    if ($LASTEXITCODE -eq 0) { Set-GeriAlindi $d $g.no 'sbx policy rm (geçici kural)'; Write-Host "geri alındı: geçici kural $($g.kaynak)" }
                    else { Write-Host "P8 geçici kural: sbx policy rm çıkış kodu $LASTEXITCODE; girdi açık kaldı." -ForegroundColor Red }
                    continue
                }
                if ($g.tur -ne 'sbx-sandbox') { continue }
                $ad = $g.ad
                if ($Sandbox -and $ad -ne $Sandbox) { continue }
                if ($SandboxAdlari.Values -notcontains $ad) { Write-Host "P8: $ad deney adlarından değil; dokunulmadı." -ForegroundColor Red; continue }
                if ((Get-SandboxAdlari) -notcontains $ad) { Set-GeriAlindi $d $g.no 'sandbox yok (oluşmamış ya da silinmiş)'; Write-Host "P8 $($ad): yok; not düşüldü."; continue }
                # R3 (3): sbx rm yalnız defterdeki kimlik VAR ve bugünkü kimlikle aynıysa; insan onaylı yedek yol YOK.
                $dk = $(if ($g.PSObject.Properties.Name -contains 'sandbox_kimligi') { "$($g.sandbox_kimligi)" } else { '' })
                $karar = Get-SandboxGeriAlmaKarari $dk (Get-SbxKimlik $ad)
                if ($karar -ne 'sil') { Write-Host "P8 $($ad): $karar; dokunulmadı (elle temizlik kurucunun kararı)." -ForegroundColor Red; continue }
                if ($g.PSObject.Properties.Name -contains 'kurallar') {
                    foreach ($r in @($g.kurallar)) {
                        Invoke-Yerel { & sbx policy rm network --sandbox $ad --resource $r 2>&1 } | Out-Host
                        Write-Host "  kural $r, çıkış $LASTEXITCODE"
                    }
                }
                & sbx rm --force $ad
                if ($LASTEXITCODE -ne 0) { Write-Host "P8 $($ad): sbx rm çıkış kodu $LASTEXITCODE; girdi açık kaldı." -ForegroundColor Red; continue }
                Set-GeriAlindi $d $g.no 'sbx rm --force'
                Write-Host "geri alındı: $ad"
            }
        }
        'P7' {
            $p6 = Get-Girdi $d 'P6'
            foreach ($g in $girdiler) {
                if ($g.tur -eq 'sbx-ayar') {
                    if (-not $p6 -or -not $p6.bu_deney_kurdu) { Set-GeriAlindi $d $g.no 'önceden kurulu sbx; dokunulmadı'; continue }
                    $onceki = ''
                    foreach ($s in ("$($g.onceki_settings)" -split "`n")) { if ($s -match "^\s*$([regex]::Escape($g.ad))\s+(\S+)") { $onceki = $Matches[1]; break } }
                    if (-not $onceki) { Write-Host "P7 $($g.ad): önceki değer defterdeki çıktıdan okunamadı; dokunulmadı. Ham çıktı defterde." -ForegroundColor Yellow; continue }
                    & sbx settings set $g.ad $onceki
                    Write-Host "geri alındı: $($g.ad) -> $onceki (çıkış $LASTEXITCODE)"
                    if ($LASTEXITCODE -eq 0) { Set-GeriAlindi $d $g.no "önceki değer $onceki" }
                }
                elseif ($g.tur -eq 'sbx-giris') {
                    if ($g.bu_deney_girdi) {
                        if (Confirm-Kurucu 'sbx girişini bu deney yaptı. sbx logout --yes (çalışan yerel sandbox''ları durdurur) yapılsın mı?') {
                            & sbx logout --yes
                            if ($LASTEXITCODE -eq 0) { Set-GeriAlindi $d $g.no 'sbx logout' ; Write-Host 'geri alındı: sbx girişi' }
                        }
                    }
                    else { Set-GeriAlindi $d $g.no 'giriş önceden vardı; dokunulmadı' }
                }
            }
        }
        'P6' {
            foreach ($g in $girdiler) {
                if (-not $g.bu_deney_kurdu) { Set-GeriAlindi $d $g.no 'önceden kurulu; dokunulmadı'; Write-Host 'P6: sbx önceden kurulu; dokunulmadı.'; continue }
                if (@(Get-AcikGirdiler 'P8' | Where-Object { $_.tur -eq 'sbx-sandbox' }).Count -gt 0) { Write-Host 'P6: açık P8 sandbox girdisi var; önce P8.' -ForegroundColor Red; continue }
                if (-not (Confirm-Kurucu "sbx'i bu deney kurdu. winget uninstall --id $($g.winget_id) yapılsın mı?")) { continue }
                & winget uninstall --id $g.winget_id --exact --silent
                if ($LASTEXITCODE -eq 0) { Set-GeriAlindi $d $g.no 'winget uninstall'; Write-Host 'geri alındı: sbx kaldırıldı. Kalan kullanıcı durumu klasörünün silinmesi kurucunun kararıdır.' }
                else { Write-Host "P6: winget uninstall çıkış kodu $LASTEXITCODE; girdi açık kaldı." -ForegroundColor Red }
            }
        }
        'P5' {
            foreach ($g in $girdiler) {
                if ($g.onceki -eq 'Enabled') { Set-GeriAlindi $d $g.no 'önceden açık; dokunulmadı'; Write-Host 'P5: önceden açıktı; dokunulmadı.'; continue }
                $degisen = @($g.degisen)
                if ($degisen.Count -eq 0) { Set-GeriAlindi $d $g.no 'değişen özellik yok'; continue }
                if (-not (Confirm-Kurucu "Bu deneyde açılan özellikler kapatılacak: $(($degisen | ForEach-Object { $_.ad }) -join ', '). Onaylıyor musunuz?")) { continue }
                $yb = $false
                foreach ($f in $degisen) {
                    $s = Disable-WindowsOptionalFeature -Online -FeatureName $f.ad -NoRestart
                    if ($s.RestartNeeded) { $yb = $true }
                    Write-Host "  kapatıldı: $($f.ad)"
                }
                Set-GeriAlindi $d $g.no "kapatıldı; yeniden başlatma: $yb"
                if ($yb) { Write-Host 'Yeniden başlatma gerekiyor; betik yeniden başlatmaz.' -ForegroundColor Yellow }
                Write-Host '--- Sağlık denetimi'
                Show-DurumOzeti (Get-DurumOzeti)
            }
        }
        'P4' {
            foreach ($g in $girdiler) {
                if (Test-DagitimBizim) {
                    # R3 (1): çıkış da srt kafesinde (girişle aynı ön ek); kafessiz çıkış yolu yok, P1 zaten dağıtımı siler.
                    $on = Get-KafesOnEki 'H2'
                    $arg = $on.argumanlar + @('/home/ajan/.local/bin/claude', 'auth', 'logout')
                    Invoke-Yerel { & $on.exe @arg 2>&1 } | Out-Host
                    Write-Host "P4: claude auth logout çıkış $LASTEXITCODE"
                }
                Set-GeriAlindi $d $g.no 'claude auth logout; P1 ile gider'
            }
        }
        { $_ -in @('P3', 'P2') } {
            foreach ($g in $girdiler) { Set-GeriAlindi $d $g.no 'P1 ile gider'; Write-Host "$($b): P1 ile gider." }
        }
        'P1' {
            foreach ($g in $girdiler) {
                if (-not (Get-DagitimGuid $DagitimAdi)) { Set-GeriAlindi $d $g.no 'dağıtım yok'; Write-Host 'P1: dağıtım kayıtlı değil; not düşüldü.'; continue }
                $sahiplik = Get-DagitimSahipligi
                if (-not $sahiplik) { Write-Host 'P1: dağıtımın GUID''i, kimlik dosyası ya da ek kanıt defterle tutmuyor; dokunulmadı.' -ForegroundColor Red; continue }
                if ($sahiplik -eq 'ek-kanit') {
                    Write-Host 'P1: dağıtım içindeki kimlik dosyası YOK (yarıda kalmış kurulum). Ek kanıt: BasePath <poc-kök>\wsl altında ve GUID kurulum öncesi dökümde yok.' -ForegroundColor Yellow
                    if (-not (Confirm-Kurucu "Bu ek kanıtla $DagitimAdi'nin bu deneyin olduğunu kabul ediyor musunuz?")) { continue }
                }
                Write-Host 'Önce:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
                if (-not (Confirm-Kurucu "$DagitimAdi kaydı silinecek (wsl --unregister; geri dönüşü yok). Onaylıyor musunuz?")) { continue }
                & wsl.exe --unregister $DagitimAdi
                if ($LASTEXITCODE -ne 0 -or (Get-DagitimGuid $DagitimAdi)) { Write-Host 'P1: kayıt silinemedi; girdi açık kaldı.' -ForegroundColor Red; continue }
                Set-GeriAlindi $d $g.no 'wsl --unregister'
                Write-Host 'Sonra:'; Write-Host ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '')
                Write-Host "geri alındı: $DagitimAdi"
            }
        }
        'P0' {
            $acik = @(@($d.girdiler) | Where-Object { $_.bolum -ne 'P0' -and $_.durum -ne 'geri-alindi' })
            if ($acik.Count -gt 0) { Write-Host "P0: açık girdiler var ($(($acik | ForEach-Object { $_.bolum }) -join ', ')); <poc-kök> silinmez." -ForegroundColor Red; continue }
            if (-not (Confirm-Kurucu '<poc-kök> (kanaryalar, git-feda, çalışma alanları, kayıtlar, defter) silinecek. Onaylıyor musunuz?')) { continue }
            try { $n = Remove-GuvenliAgac $Kok $d.isaret $d.kok_kimligi; Write-Host "geri alındı: <poc-kök> ($n öğe)." }
            catch { Write-Host "P0: $($_.Exception.Message)" -ForegroundColor Red; exit 2 }
            exit 0
        }
    }
}

Show-Denetim
