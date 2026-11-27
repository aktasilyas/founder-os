#requires -Version 5.1
<#
F0-2 deneme sistem paketinin geri alması. YALNIZ KURUCU ÇALIŞTIRIR, kendi hesabının yönetici terminalinde
(WSL dağıtımı girdileri için yönetici olmayan terminalde: -Bolum S5a,S5b).

Kurallar:
  - Yalnız kayıt dosyasındaki (C:\FounderOS\deneme-f02\arac\f02-kayit.json) girdilere dokunur; sondan başa doğru.
  - Bir nesne ancak adı VE kimliği (SID, GUID, açıklamadaki "FOS-F02 <GUID>" işareti, görevin kayıt tarihi) kayıtla
    tutuyorsa geri alınır. Tutmuyorsa dokunulmaz ve ekrana yazılır. Joker kullanılmaz.
  - "niyet" durumundaki (kısmi kalmış) girdi de aynı kimlik denetimiyle geri alınır; nesne yoksa yalnız not düşülür.
  - Kullanıcı profili ve klasörler silinmez: silme komutu yalnız ekrana yazılır, karar kurucunundur.
  - S8: yalnız kayıttaki fos-ajan SID'inin C:\FounderOS üzerindeki açık kuralları kaldırılır; başka kurala dokunulmaz.
    Ardından SDDL'in kayıttaki önceki değerle aynı olup olmadığı yazılır.
  - S9: yalnız kayıttaki fos-ajan SID'inin C:\FOS-F02 üzerindeki açık kuralları kaldırılır; klasörü silmek kurucunun
    kararıdır, komut yalnız ekrana yazılır.
  - Zamanlanmış görev yalnız adı, hesabı, kayıt tarihi ve eylemi (yol ve argümanlar) kayıtla tutarsa silinir.
  - Ayar (Tailscale gözetimsiz kip) kayıttaki önceki değerine döner. Kalması isteniyorsa o bölüm -Bolum ile dışarıda
    bırakılır.

Kullanım:
  .\f02-geri-al.ps1 -Dene                   # yalnız ne yapılacağını yazar
  .\f02-geri-al.ps1                         # bütün girdiler (S5a ve S5b hariç; onlar yönetici olmayan terminalde)
  .\f02-geri-al.ps1 -Bolum S6,S4c           # yalnız verilen bölümler
  .\f02-geri-al.ps1 -Denetim                # yalnız son durum denetimi (Görev 6 Step 2)
#>
[CmdletBinding()]
param(
    [ValidateSet('S3a', 'S1', 'S3b', 'S4a', 'S4b', 'S4c', 'S4d', 'S4e', 'S4f', 'S5a', 'S5b', 'S6', 'S7', 'S8', 'S9')]
    [string[]]$Bolum = @(),
    [switch]$Dene,
    [switch]$Denetim
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

function Invoke-Yerel([scriptblock]$Komut) {
    # Windows PowerShell 5.1'de 'Stop' altında, 2> ile yönlendirilen bir stderr satırı sonlandırıcı hataya dönüşür.
    # Stderr yazması beklenen yerel komutlar (ör. çalışmayan görev için schtasks /end) bununla çağrılır.
    $eski = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $Komut } finally { $ErrorActionPreference = $eski }
}

$Ad = 'fos-ajan'
$Kok = 'C:\FounderOS\deneme-f02'
$Kayit =Join-Path $Kok 'arac\f02-kayit.json'
$IsaretDosyasi = Join-Path $Kok '.fos-f02-kimlik'
$DagitimAdi = 'FOS-F02'
$GorevAdi = 'FOS-F02-health'
$KuralAdlari = @('FOS-F02-ajan-yerel-engel', 'FOS-F02-ajan-dis-engel', 'FOS-F02-health-in', 'FOS-F02-addr-in')
$HvKuralAdlari = @('FOS-F02-wsl-dis-engel', 'FOS-F02-wsl-tunel-izin')
$SidSystem = 'S-1-5-18'
$SidAdmins = 'S-1-5-32-544'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$env:WSL_UTF8 = '1'

function Test-Yonetici {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-DagitimGuid([string]$Isim) {
    $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
    if (-not (Test-Path $k)) { return $null }
    foreach ($a in Get-ChildItem $k) {
        $p = Get-ItemProperty $a.PSPath
        if ($p.PSObject.Properties.Name -contains 'DistributionName' -and $p.DistributionName -eq $Isim) { return $a.PSChildName }
    }
    return $null
}

function Get-AjanSidDenetim {
    # Önce kayıttaki SID; kayıt yoksa ya da S1 girdisi yoksa hesabın bugünkü SID'i.
    if (Test-Path -LiteralPath $Kayit) {
        $k = [IO.File]::ReadAllText($Kayit, $Utf8) | ConvertFrom-Json
        $g = @(@($k.girdiler) | Where-Object { $_.bolum -eq 'S1' -and $_.PSObject.Properties.Name -contains 'sid' }) | Select-Object -First 1
        if ($g) { return $g.sid }
    }
    $u = Get-LocalUser -Name $Ad -ErrorAction SilentlyContinue
    if ($u) { return $u.SID.Value }
    return $null
}

function Show-Denetim {
    Write-Host '--- Son durum denetimi'
    Write-Host ("Kullanıcı {0}: {1}" -f $Ad, $(if (Get-LocalUser -Name $Ad -ErrorAction SilentlyContinue) { 'VAR' } else { 'yok' }))
    $ajanSid = Get-AjanSidDenetim
    if ($ajanSid) {
        $acik = @((Get-Acl -LiteralPath 'C:\FounderOS').GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
                Where-Object { $_.IdentityReference.Value -eq $ajanSid })
        Write-Host ("S8 C:\FounderOS üzerinde fos-ajan için açık kural: {0}" -f $(if ($acik.Count -gt 0) { "VAR ($($acik.Count))" } else { 'yok' }))
    }
    else { Write-Host 'S8 C:\FounderOS üzerinde fos-ajan için açık kural: SID bilinmiyor (kayıt ve hesap yok)' }
    if (Test-Path -LiteralPath 'C:\FOS-F02') {
        $s9 = 'SID bilinmiyor'
        if ($ajanSid) {
            $n = @((Get-Acl -LiteralPath 'C:\FOS-F02').GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
                    Where-Object { $_.IdentityReference.Value -eq $ajanSid }).Count
            $s9 = $(if ($n -gt 0) { "VAR ($n)" } else { 'yok' })
        }
        Write-Host "S9 C:\FOS-F02: VAR (silme kurucunun kararı); fos-ajan için açık kural: $s9"
    }
    else { Write-Host 'S9 C:\FOS-F02: yok' }
    try {
        $j = (& tailscale.exe debug prefs | Out-String) | ConvertFrom-Json
        $acikMi = ($j.PSObject.Properties.Name -contains 'ForceDaemon' -and $j.ForceDaemon -eq $true)
        Write-Host ("S7 Tailscale gözetimsiz kip: {0}" -f $(if ($acikMi) { 'açık' } else { 'kapalı' }))
    }
    catch { Write-Host 'S7 Tailscale gözetimsiz kip: okunamadı' }
    foreach ($k in $KuralAdlari) {
        Write-Host ("Kural {0}: {1}" -f $k, $(if (Get-NetFirewallRule -Name $k -ErrorAction SilentlyContinue) { 'VAR' } else { 'yok' }))
    }
    if (Get-Command Get-NetFirewallHyperVRule -ErrorAction SilentlyContinue) {
        foreach ($k in $HvKuralAdlari) {
            Write-Host ("Hyper-V kuralı {0}: {1}" -f $k, $(if (Get-NetFirewallHyperVRule -Name $k -ErrorAction SilentlyContinue) { 'VAR' } else { 'yok' }))
        }
    }
    else { Write-Host 'Hyper-V güvenlik duvarı komutları: yok' }
    Write-Host ("Görev {0}: {1}" -f $GorevAdi, $(if (Get-ScheduledTask -TaskName $GorevAdi -ErrorAction SilentlyContinue) { 'VAR' } else { 'yok' }))
    Write-Host ("WSL dağıtımı {0} (bu hesapta): {1}" -f $DagitimAdi, $(if (Get-DagitimGuid $DagitimAdi) { 'VAR' } else { 'yok' }))
    $surec = @(Get-Process -Name F0Probe -ErrorAction SilentlyContinue)
    Write-Host ("F0Probe süreci: {0}" -f $surec.Count)
    Write-Host ("Klasör {0}: {1}" -f $Kok, $(if (Test-Path -LiteralPath $Kok) { 'VAR (silme kurucunun kararı)' } else { 'yok' }))
}

if ($Denetim) { Show-Denetim; exit 0 }

if (-not (Test-Path -LiteralPath $Kayit)) { Write-Host 'Kayıt dosyası yok; geri alınacak kayıtlı nesne yok.'; Show-Denetim; exit 0 }
$r = [IO.File]::ReadAllText($Kayit, $Utf8) | ConvertFrom-Json
$bu = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($r.kurucu_sid -ne $bu) { Write-Host 'DUR: bu terminalin hesabı kaydı oluşturan hesap değil.' -ForegroundColor Red; exit 1 }
$acl = Get-Acl -LiteralPath $Kayit
$yabanci = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) |
        Where-Object { @($r.kurucu_sid, $SidSystem, $SidAdmins) -notcontains $_.IdentityReference.Value })
if (-not $acl.AreAccessRulesProtected -or $yabanci.Count -ne 0) {
    Write-Host "DUR: kayıt dosyasının ACL'i beklenen gibi değil; kayıt güvenilmez. Hiçbir şey geri alınmadı." -ForegroundColor Red
    exit 1
}

function Save-Kayit {
    [IO.File]::WriteAllText($Kayit, ($r | ConvertTo-Json -Depth 8), $Utf8)
    $a = Get-Acl -LiteralPath $Kayit
    $y = @($a.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) |
            Where-Object { @($r.kurucu_sid, $SidSystem, $SidAdmins) -notcontains $_.IdentityReference.Value })
    if (-not $a.AreAccessRulesProtected -or $y.Count -ne 0) { throw "Kayıt dosyasının ACL'i yazımdan sonra beklenen gibi değil; durdu." }
}

function Set-Sonuc($g, [string]$Durum, [string]$Not) {
    Write-Host ("  {0} {1} ({2}): {3}" -f $g.bolum, $g.ad, $g.tur, $Not)
    if ($Dene) { return }
    $g.durum = $Durum
    $g | Add-Member -NotePropertyName geri_alma_zamani -NotePropertyValue (Get-Date).ToString('o') -Force
    $g | Add-Member -NotePropertyName geri_alma_notu -NotePropertyValue $Not -Force
    Save-Kayit
}

function Invoke-Adim([string]$Aciklama, [scriptblock]$Is) {
    if ($Dene) { Write-Host "  [deneme] $Aciklama"; return $true }
    & $Is
    return $true
}

$yoneticisizBolumler = @('S5a', 'S5b')
$yonetici = Test-Yonetici
$girdiler = @($r.girdiler) | Sort-Object -Property no -Descending
foreach ($g in $girdiler) {
    if ($g.durum -like 'geri-alindi*' -or $g.durum -eq 'yok') { continue }
    if ($Bolum.Count -gt 0 -and $Bolum -notcontains $g.bolum) { continue }
    if ($Bolum.Count -eq 0 -and $yoneticisizBolumler -contains $g.bolum) {
        Write-Host "  $($g.bolum): atlandı; yönetici olmayan terminalde -Bolum $($g.bolum) ile çalıştırın."
        continue
    }
    if ($yoneticisizBolumler -contains $g.bolum -and $yonetici) { Write-Host "  $($g.bolum): yönetici olmayan terminalde çalıştırın; atlandı."; continue }
    if ($yoneticisizBolumler -notcontains $g.bolum -and -not $yonetici) { Write-Host "  $($g.bolum): yönetici terminali gerekir; atlandı."; continue }

    switch ($g.tur) {
        'kullanici' {
            $u = $null
            if ($g.PSObject.Properties.Name -contains 'sid') { $u = Get-LocalUser -SID $g.sid -ErrorAction SilentlyContinue }
            else { $u = Get-LocalUser -Name $g.ad -ErrorAction SilentlyContinue } # niyet: SID henüz yazılmamış
            if (-not $u) { Set-Sonuc $g 'yok' 'hesap bulunamadı; dokunulmadı'; break }
            if ($u.Name -ne $g.ad -or $u.Description -ne $g.isaret) { Write-Host "  $($g.bolum): hesabın adı ya da işareti kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break }
            $sid = $u.SID.Value
            Invoke-Adim "net user $($g.ad) /delete" { & net.exe user $g.ad /delete; if ($LASTEXITCODE -ne 0) { throw "net user çıkış kodu $LASTEXITCODE" } } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'hesap silindi'
            $profil = Get-CimInstance Win32_UserProfile -Filter "SID='$sid'" -ErrorAction SilentlyContinue
            if ($profil) {
                Write-Host '    Profil klasörü duruyor. Silmek kurucunun kararıdır; komut (çalıştırılmadı):'
                Write-Host "    Get-CimInstance Win32_UserProfile -Filter `"SID='$sid'`" | Remove-CimInstance"
            }
            Write-Host '    S2: fos-ajan hesabındaki Claude oturumunu Claude tarafında da kapatın (elle).'
        }
        'acl' {
            if (-not ($g.PSObject.Properties.Name -contains 'sid')) { Set-Sonuc $g 'yok' 'SID yok; dokunulmadı'; break }
            $id = New-Object Security.Principal.SecurityIdentifier($g.sid)
            foreach ($y in @($g.yollar)) {
                if (-not (Test-Path -LiteralPath $y)) { Write-Host "    $y yok"; continue }
                Invoke-Adim "$y üzerindeki kayıttaki SID'in açık kurallarını kaldır" {
                    $a = Get-Acl -LiteralPath $y
                    $a.PurgeAccessRules($id)
                    Set-Acl -LiteralPath $y -AclObject $a
                } | Out-Null
            }
            Set-Sonuc $g 'geri-alindi' 'fos-ajan klasör hakları kaldırıldı'
        }
        'acl-deny' {
            if (-not ($g.PSObject.Properties.Name -contains 'sid')) { Set-Sonuc $g 'yok' 'SID yok; dokunulmadı'; break }
            $id = New-Object Security.Principal.SecurityIdentifier($g.sid)
            if (-not (Test-Path -LiteralPath $g.yol)) { Set-Sonuc $g 'yok' "$($g.yol) yok"; break }
            Invoke-Adim "$($g.yol) üzerindeki kayıttaki SID'in açık kurallarını kaldır (yalnız o SID)" {
                $a = Get-Acl -LiteralPath $g.yol
                $a.PurgeAccessRules($id)
                Set-Acl -LiteralPath $g.yol -AclObject $a
            } | Out-Null
            if (-not $Dene) {
                $simdi = (Get-Acl -LiteralPath $g.yol).Sddl
                Write-Host "    SDDL kayıttaki önceki değerle $(if ($simdi -eq $g.onceki_sddl) { 'AYNI' } else { 'FARKLI (elle bakın)' })."
            }
            Set-Sonuc $g 'geri-alindi' 'fos-ajan Deny kuralı kaldırıldı'
        }
        'calisma-koku' {
            if (-not (Test-Path -LiteralPath $g.ad)) { Set-Sonuc $g 'yok' "$($g.ad) yok"; break }
            $isaretDosyasi9 = Join-Path $g.ad '.fos-f02-kimlik'
            $tutuyor9 = (Test-Path -LiteralPath $isaretDosyasi9) -and (([IO.File]::ReadAllText($isaretDosyasi9, $Utf8)).Trim() -eq $g.isaret)
            if (-not $tutuyor9) { Write-Host "  $($g.bolum): $($g.ad) işaret dosyası kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break }
            $id = New-Object Security.Principal.SecurityIdentifier($g.sid)
            Invoke-Adim "$($g.ad) üzerindeki kayıttaki SID'in açık kurallarını kaldır (yalnız o SID)" {
                $a = Get-Acl -LiteralPath $g.ad
                $a.PurgeAccessRules($id)
                Set-Acl -LiteralPath $g.ad -AclObject $a
            } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'fos-ajan kuralı kaldırıldı; klasör duruyor'
            Write-Host "    Klasörü silmek kurucunun kararıdır; komut (çalıştırılmadı): Remove-Item -LiteralPath '$($g.ad)' -Recurse -Force"
        }
        'klasor' {
            $isaretTutuyor = (Test-Path -LiteralPath $IsaretDosyasi) -and (([IO.File]::ReadAllText($IsaretDosyasi, $Utf8)).Trim() -eq $g.isaret)
            Write-Host "  $($g.bolum): klasör silinmez. İşaret dosyası kayıtla $(if ($isaretTutuyor) { 'tutuyor' } else { 'TUTMUYOR' })."
            Write-Host "    Silmek kurucunun kararıdır; komut (çalıştırılmadı): Remove-Item -LiteralPath '$Kok' -Recurse -Force"
        }
        'guvenlik-duvari' {
            $k = Get-NetFirewallRule -Name $g.ad -ErrorAction SilentlyContinue
            if (-not $k) { Set-Sonuc $g 'yok' 'kural bulunamadı'; break }
            if ($k.Description -ne $g.isaret) { Write-Host "  $($g.bolum): $($g.ad) işareti kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break }
            Invoke-Adim "Remove-NetFirewallRule -Name $($g.ad)" { Remove-NetFirewallRule -Name $g.ad } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'kural silindi'
        }
        'hyperv-kurali' {
            $k = Get-NetFirewallHyperVRule -Name $g.ad -ErrorAction SilentlyContinue
            if (-not $k) { Set-Sonuc $g 'yok' 'kural bulunamadı'; break }
            if ($k.DisplayName -ne "$($g.ad) [$($g.isaret)]") { Write-Host "  $($g.bolum): $($g.ad) işareti kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break }
            Invoke-Adim "Remove-NetFirewallHyperVRule -Name $($g.ad)" { Remove-NetFirewallHyperVRule -Name $g.ad } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'Hyper-V kuralı silindi'
        }
        'wsl-ic-ayar' {
            if (Get-DagitimGuid $DagitimAdi) { Write-Host "  $($g.bolum): dağıtım duruyor; bu ayar S5a geri alınınca gider (girdi açık kaldı)."; break }
            Set-Sonuc $g 'geri-alindi' 'dağıtım içi ayar; dağıtımla birlikte gitti'
        }
        'wsl-dagitim' {
            $guid = Get-DagitimGuid $g.ad
            if (-not $guid) { Set-Sonuc $g 'yok' 'dağıtım bulunamadı'; break }
            if (-not ($g.PSObject.Properties.Name -contains 'dagitim_guid')) {
                Write-Host "  $($g.bolum): niyet girdisinde dağıtım GUID'i yok; DOKUNULMADI." -ForegroundColor Yellow
                Write-Host "    Dağıtım bu denemenin ise silme komutu (çalıştırılmadı): wsl --unregister $($g.ad)"
                break
            }
            if ($guid -ne $g.dagitim_guid) {
                Write-Host "  $($g.bolum): $($g.ad) GUID'i kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break
            }
            Invoke-Adim "wsl --unregister $($g.ad)" { & wsl.exe --unregister $g.ad; if ($LASTEXITCODE -ne 0) { throw "wsl --unregister çıkış kodu $LASTEXITCODE" } } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'dağıtım kaydı silindi'
            $simdi = (Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String).Trim()
            Write-Host '    Önce (kayıt):'; Write-Host $g.once.wsl_l_v
            Write-Host '    Şimdi:'; Write-Host $simdi
            $cfg = Join-Path $env:USERPROFILE '.wslconfig'
            $varNow = Test-Path -LiteralPath $cfg
            $hashNow = ''
            if ($varNow) { $hashNow = (Get-FileHash -LiteralPath $cfg -Algorithm SHA256).Hash }
            $ayni = ($varNow -eq [bool]$g.once.wslconfig.var) -and ($hashNow -eq [string]$g.once.wslconfig.sha256)
            Write-Host "    .wslconfig özeti öncekiyle $(if ($ayni) { 'aynı' } else { 'FARKLI' })."
            Write-Host "    $Kok\wsl klasörünü silmek kurucunun kararıdır (çalıştırılmadı): Remove-Item -LiteralPath '$Kok\wsl' -Recurse -Force"
        }
        'zamanlanmis-gorev' {
            $t = Get-ScheduledTask -TaskName $g.ad -ErrorAction SilentlyContinue
            if (-not $t) { Set-Sonuc $g 'yok' 'görev bulunamadı'; break }
            $alanlar = $g.PSObject.Properties.Name
            if (-not ($alanlar -contains 'kayit_tarihi' -and $alanlar -contains 'eylem_yolu' -and $alanlar -contains 'eylem_argumanlari') -or
                [string]::IsNullOrWhiteSpace($g.kayit_tarihi)) {
                Write-Host "  $($g.bolum): girdide görevin kimliği (kayıt tarihi, eylem) yok; DOKUNULMADI." -ForegroundColor Yellow
                Write-Host "    Görev bu denemenin ise silme komutu (çalıştırılmadı): schtasks /delete /tn $($g.ad) /f"
                break
            }
            $eylem = @($t.Actions)[0]
            $hesapTutuyor = "$($t.Principal.UserId)" -match "(^|\\)$([regex]::Escape($Ad))$"
            $tarihTutuyor = -not [string]::IsNullOrWhiteSpace("$($t.Date)") -and "$($t.Date)" -eq $g.kayit_tarihi
            $eylemTutuyor = $eylem -and "$($eylem.Execute)" -eq $g.eylem_yolu -and "$($eylem.Arguments)" -eq $g.eylem_argumanlari
            if (-not $hesapTutuyor -or -not $tarihTutuyor -or -not $eylemTutuyor) {
                Write-Host "  $($g.bolum): görevin hesabı, kayıt tarihi ya da eylemi kayıtla tutmuyor; DOKUNULMADI." -ForegroundColor Yellow; break
            }
            Invoke-Adim "schtasks /end ve /delete /tn $($g.ad)" {
                Invoke-Yerel { & schtasks.exe /end /tn $g.ad 2>$null | Out-Null }
                & schtasks.exe /delete /tn $g.ad /f
                if ($LASTEXITCODE -ne 0) { throw "schtasks çıkış kodu $LASTEXITCODE" }
            } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'görev silindi'
        }
        'tailscale' {
            if ($g.onceki -eq $true) { Set-Sonuc $g 'geri-alindi' 'önceki değer zaten açıktı; değişiklik yok'; break }
            Invoke-Adim 'tailscale set --unattended=false' { & tailscale.exe set --unattended=false; if ($LASTEXITCODE -ne 0) { throw "tailscale çıkış kodu $LASTEXITCODE" } } | Out-Null
            Set-Sonuc $g 'geri-alindi' 'gözetimsiz kip önceki değerine (kapalı) döndü'
        }
        default { Write-Host "  $($g.bolum): bilinmeyen tür $($g.tur); DOKUNULMADI." -ForegroundColor Yellow }
    }
}

Show-Denetim
