#requires -Version 5.1
<#
F0-2 deneme sistem paketi (plan: docs/superpowers/plans/2026-11-26-f0-2-dusuk-yetkili-deneme.md, Global Constraints).

YALNIZ KURUCU ÇALIŞTIRIR. Kendi hesabınızın yönetici terminalinde (S5a ve S5b yönetici olmayan terminalde), bölüm
bölüm, önce bölümü okuyarak. Uygulayan ajan bu betiği çalıştırmaz.

Sıra:  S3a -> S1 -> S3b -> S8 -> (Görev 3) S4a, S4b -> (Görev 4, isteğe bağlı) S5a, S5b, S4d, S4e
       -> (Görev 5) S4c, S6, S7
       S3a, S1'den önce gelir: kayıt dosyası S3a'nın klasöründedir ve o anda fos-ajan henüz yoktur.
       S8, Görev 3 Step 2'deki erişim matrisinden önce çalıştırılır.
       S9, Görev 3 Step 4'ten önce (S8 altında PowerShell tabanlı araçlar çalışmadığı için ayrı çalışma kökü).

Her bölüm üç adım yapar:
  1. Ön denetim. Nesne zaten varsa ya da değer beklenmeyense hiçbir şey değiştirmeden durur ("DUR").
  2. Niyet satırı: değişiklikten ÖNCE kayda "niyet" durumunda bir girdi yazılır. Kısmi başarısızlıkta geri alma bu
     girdiyle çalışır.
  3. Değişiklik, doğrulama ve kayıt: girdi "yapildi" olur; nesnenin tam kimliği (ad, SID ya da GUID, oluşturma
     zamanı) ve değiştirilen ayarın önceki değeri yazılır.

Kimlik işareti: her nesneye "FOS-F02 <çalıştırma GUID'i>" işareti konur (kullanıcı açıklaması, kural açıklaması ya da
görünen adı, klasördeki işaret dosyası). Geri alma (f02-geri-al.ps1) yalnız adı VE işareti kayıtla tutan nesneye
dokunur; joker kullanmaz.

Kayıt dosyası: C:\FounderOS\deneme-f02\arac\f02-kayit.json. ACL'i kalıtımsızdır; yalnız kurucu, SYSTEM ve
Administrators erişir (fos-ajan okuyamaz, yazamaz). Her yazımdan sonra ACL yeniden denetlenir. Kayıt yerel kalır,
depoya girmez (SID ve tailnet adresi içerir).

Parola: fos-ajan parolasını yalnız işletim sisteminin kendi istemine yazarsınız (net user ... *, schtasks /rp *).
Betik parolayı görmez, saklamaz, argümana koymaz. Kendi Windows parolanız hiçbir bölümde kullanılmaz.

Bölümler (değişiklik defteri, F0-2.md):
  S3a  C:\FounderOS\deneme-f02\ klasörü (arac, calisma, gitdirs), kalıtımsız ACL; kayıt dosyası      (defter S3)
  S1   yerel standart kullanıcı fos-ajan                                                             (defter S1)
  S3b  fos-ajan: calisma\ değiştirme, arac\ okuma-çalıştırma                                         (defter S3)
  S4a  FOS-F02-ajan-yerel-engel: fos-ajan'ın -Port'a giden TCP'si engel                              (defter S4)
  S4b  FOS-F02-ajan-dis-engel: fos-ajan'ın loopback dışı bütün giden trafiği engel                    (defter S4)
  S4c  FOS-F02-health-in: arac\F0Probe.exe, -Port, uzak 100.64.0.0/10, gelen izin                     (defter S4)
  S4f  FOS-F02-addr-in: arac\F0Probe.exe, -Port (5091), uzak 100.64.0.0/10, gelen izin. Ömrü yalnız Görev 3 Step 7.1:
       Step 7.1 bitince, Step 7.2'den önce f02-geri-al.ps1 -Bolum S4f ile kaldırılır                 (defter S4)
  S4d  FOS-F02-wsl-dis-engel: WSL sanal makinesinin -GecitAdres dışı giden trafiği engel (Hyper-V)    (defter S4)
  S4e  FOS-F02-wsl-tunel-izin: WSL'den -GecitAdres:-Port TCP izin (Hyper-V)                          (defter S4)
       UYARI (S4d, S4e): bütün WSL dağıtımları tek bir sanal makineyi paylaşır. Bu kurallar kurucunun öteki
       dağıtımlarına (Ubuntu, docker-desktop) da uygulanır; kural durduğu sürece onların dış ağı da kesilir.
  S8   C:\FounderOS üzerinde, kayıttaki fos-ajan SID'i için açık, kalıtımlı Deny FullControl         (defter S8)
       (deneme-f02 S3a'da kalıtımsız olduğu için kapsam dışında kalır)
  S9   C:\FOS-F02\ çalışma kökü: kalıtımsız; kurucu, SYSTEM, Administrators FullControl; fos-ajan Modify.  (defter S9)
       Klasör ACL'iyle tek adımda oluşturulur; içindeki işaret dosyası kalıtımsız, fos-ajan'a kapalı.
  S5a  WSL dağıtımı FOS-F02 (indirme; yönetici olmayan terminal)                                     (defter S5)
  S5b  FOS-F02 içinde sudo'suz ajan kullanıcısı ve /etc/wsl.conf (yönetici olmayan terminal)         (defter S5)
  S6   zamanlanmış görev FOS-F02-health (fos-ajan, açılışta)                                         (defter S6)
  S7   Tailscale gözetimsiz kip                                                                      (defter S7)
S2 (fos-ajan hesabında Claude girişi) betikle yapılmaz; elle yapılır ve defterde yazılır.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('S3a', 'S1', 'S3b', 'S4a', 'S4b', 'S4c', 'S4d', 'S4e', 'S4f', 'S5a', 'S5b', 'S6', 'S7', 'S8', 'S9')]
    [string]$Bolum,
    [ValidateRange(1024, 65535)]
    [int]$Port = 0,
    [string]$GecitAdres = '',
    [string]$Dagitim = 'Ubuntu-24.04'
)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

function Invoke-Yerel([scriptblock]$Komut) {
    # Windows PowerShell 5.1'de 'Stop' altında, 2> ile yönlendirilen bir stderr satırı sonlandırıcı hataya dönüşür.
    # Stderr yazması beklenen yerel komutlar (ör. "no such user") bununla çağrılır; sonucu $LASTEXITCODE belirler.
    $eski = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $Komut } finally { $ErrorActionPreference = $eski }
}

$Ad = 'fos-ajan'
$Kok = 'C:\FounderOS\deneme-f02'
$Arac = Join-Path $Kok 'arac'
$Calisma = Join-Path $Kok 'calisma'
$Gitdirs = Join-Path $Kok 'gitdirs'
$WslYeri = Join-Path $Kok 'wsl'
$Kayit = Join-Path $Arac 'f02-kayit.json'
$IsaretDosyasi = Join-Path $Kok '.fos-f02-kimlik'
$DagitimAdi = 'FOS-F02'
$GorevAdi = 'FOS-F02-health'
$SidSystem = 'S-1-5-18'
$SidAdmins = 'S-1-5-32-544'
$SidUsers = 'S-1-5-32-545'
$WslCreatorId = '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$env:WSL_UTF8 = '1'

function Dur([string]$Neden) {
    Write-Host "DUR ($Bolum, ön denetim): $Neden" -ForegroundColor Red
    Write-Host 'Hiçbir şey değiştirilmedi.'
    exit 1
}

function Hata([string]$Neden) {
    Write-Host "HATA ($Bolum, değişiklik sırasında): $Neden" -ForegroundColor Red
    if ($Bolum -eq 'S3a') {
        # S3a'da kayıt dosyası henüz oluşmamış ya da eksik olabilir; geri alma bu bölümü kapsamaz.
        Write-Host 'Kayıt henüz tam değil; f02-geri-al.ps1 bu bölümü kapsamaz. Oluşturulmuş olabilecek yollar:'
        foreach ($y in @($Kok, $Arac, $Calisma, $Gitdirs, $Kayit, $IsaretDosyasi)) {
            Write-Host ("  {0}: {1}" -f $y, $(if (Test-Path -LiteralPath $y) { 'VAR' } else { 'yok' }))
        }
        Write-Host "Klasörü silmek kurucunun kararıdır; komut (çalıştırılmadı): Remove-Item -LiteralPath '$Kok' -Recurse -Force"
        exit 2
    }
    Write-Host "Kayıtta bu bölümün 'niyet' girdisi duruyor. Geri almak için: .\f02-geri-al.ps1 -Bolum $Bolum"
    exit 2
}

function Test-Yonetici {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-BuSid { return [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }

function Get-HesapSinifi([string]$Sid, [string]$KurucuSid, [string]$AjanSid) {
    if ($Sid -eq $KurucuSid) { return 'kurucu' }
    if ($AjanSid -and $Sid -eq $AjanSid) { return 'fos-ajan' }
    switch ($Sid) {
        'S-1-5-18' { return 'SYSTEM' }
        'S-1-5-32-544' { return 'Administrators' }
        'S-1-5-32-545' { return 'Users' }
        'S-1-5-11' { return 'Authenticated Users' }
        'S-1-1-0' { return 'Everyone' }
        default { return 'başka' }
    }
}

function Show-Acl([string]$Yol, [string]$KurucuSid, [string]$AjanSid) {
    $acl = Get-Acl -LiteralPath $Yol
    Write-Host ("  {0}: kalıtım {1}" -f $Yol, $(if ($acl.AreAccessRulesProtected) { 'kesik' } else { 'açık' }))
    foreach ($r in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        Write-Host ("    {0}: {1} ({2}{3})" -f (Get-HesapSinifi $r.IdentityReference.Value $KurucuSid $AjanSid), $r.FileSystemRights,
            $r.AccessControlType, $(if ($r.IsInherited) { ', kalıtımla' } else { '' }))
    }
}

function Set-KorunanAcl([string]$Yol, [string]$KurucuSid, [bool]$Klasor) {
    if ($Klasor) {
        $acl = New-Object System.Security.AccessControl.DirectorySecurity
        $kal = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
    }
    else {
        $acl = New-Object System.Security.AccessControl.FileSecurity
        $kal = [System.Security.AccessControl.InheritanceFlags]::None
    }
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in @($KurucuSid, $SidSystem, $SidAdmins)) {
        $id = New-Object Security.Principal.SecurityIdentifier($sid)
        $kural = New-Object System.Security.AccessControl.FileSystemAccessRule($id, 'FullControl', $kal,
            [System.Security.AccessControl.PropagationFlags]::None, 'Allow')
        $acl.AddAccessRule($kural)
    }
    Set-Acl -LiteralPath $Yol -AclObject $acl
}

function Assert-KayitAcl([string]$KurucuSid) {
    $acl = Get-Acl -LiteralPath $Kayit
    if (-not $acl.AreAccessRulesProtected) { throw 'Kayıt dosyasının ACL kalıtımı açık.' }
    foreach ($r in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if (@($KurucuSid, $SidSystem, $SidAdmins) -notcontains $r.IdentityReference.Value) {
            throw "Kayıt dosyasının ACL'inde beklenmeyen hesap var: $(Get-HesapSinifi $r.IdentityReference.Value $KurucuSid '')"
        }
    }
}

function Read-Kayit {
    if (-not (Test-Path -LiteralPath $Kayit)) { Dur 'Kayıt dosyası yok. Önce S3a çalıştırılır.' }
    $r = [IO.File]::ReadAllText($Kayit, $Utf8) | ConvertFrom-Json
    if ($r.kurucu_sid -ne (Get-BuSid)) { Dur 'Bu terminalin hesabı kaydı oluşturan hesap değil.' }
    try { Assert-KayitAcl $r.kurucu_sid } catch { Dur $_.Exception.Message }
    return $r
}

function Save-Kayit($r) {
    # Yerinde yazılır: dosya değiştirilmediği için kalıtımsız ACL korunur.
    [IO.File]::WriteAllText($Kayit, ($r | ConvertTo-Json -Depth 8), $Utf8)
    Assert-KayitAcl $r.kurucu_sid
}

function Add-Niyet($r, [string]$Tur, [string]$NesneAdi, [hashtable]$Ek) {
    $g = [ordered]@{
        no = @($r.girdiler).Count + 1
        bolum = $Bolum
        tur = $Tur
        ad = $NesneAdi
        isaret = $r.isaret
        durum = 'niyet'
        niyet_zamani = (Get-Date).ToString('o')
    }
    if ($Ek) { foreach ($k in $Ek.Keys) { $g[$k] = $Ek[$k] } }
    $r.girdiler = @($r.girdiler) + (New-Object psobject -Property $g)
    Save-Kayit $r
    return $g.no
}

function Set-Yapildi($r, [int]$No, [hashtable]$Ek) {
    $g = @($r.girdiler) | Where-Object { $_.no -eq $No }
    $g.durum = 'yapildi'
    $g | Add-Member -NotePropertyName yapildi_zamani -NotePropertyValue (Get-Date).ToString('o') -Force
    if ($Ek) { foreach ($k in $Ek.Keys) { $g | Add-Member -NotePropertyName $k -NotePropertyValue $Ek[$k] -Force } }
    Save-Kayit $r
}

function Set-Alan($r, [int]$No, [hashtable]$Ek) {
    # Durumu değiştirmeden girdiye alan ekler (ör. değişiklikten hemen sonra nesnenin kimliği).
    $g = @($r.girdiler) | Where-Object { $_.no -eq $No }
    foreach ($k in $Ek.Keys) { $g | Add-Member -NotePropertyName $k -NotePropertyValue $Ek[$k] -Force }
    Save-Kayit $r
}

function Show-WslUyarisi {
    Write-Host 'UYARI: bütün WSL dağıtımları tek bir sanal makineyi paylaşır. Bu Hyper-V kuralı kurucunun öteki dağıtımlarına' -ForegroundColor Yellow
    Write-Host '(Ubuntu, docker-desktop) da uygulanır; kural durduğu sürece onların dış ağı da kesilir.' -ForegroundColor Yellow
}

function Get-Girdi($r, [string]$B) {
    return @(@($r.girdiler) | Where-Object { $_.bolum -eq $B -and $_.durum -eq 'yapildi' }) | Select-Object -First 1
}

function Get-AjanSid($r) {
    $g = Get-Girdi $r 'S1'
    if (-not $g) { Dur 'S1 kayıtta yapıldı olarak yok.' }
    $u = Get-LocalUser -SID $g.sid -ErrorAction SilentlyContinue
    if (-not $u -or $u.Name -ne $Ad -or $u.Description -ne $r.isaret) { Dur 'fos-ajan hesabının adı, SID ya da işareti kayıtla tutmuyor.' }
    return $g.sid
}

function Get-FwOnDenetim([string]$KuralAdi) {
    if (Get-NetFirewallRule -Name $KuralAdi -ErrorAction SilentlyContinue) { Dur "$KuralAdi adında bir kural zaten var." }
    if (Get-NetFirewallRule -DisplayName $KuralAdi -ErrorAction SilentlyContinue) { Dur "$KuralAdi görünen adlı bir kural zaten var." }
}

function New-FosKural($r, [string]$KuralAdi, [hashtable]$Parametre) {
    Get-FwOnDenetim $KuralAdi
    $no = Add-Niyet $r 'guvenlik-duvari' $KuralAdi @{}
    try {
        New-NetFirewallRule -Name $KuralAdi -DisplayName $KuralAdi -Description $r.isaret -Enabled True -Profile Any @Parametre | Out-Null
        $k = Get-NetFirewallRule -Name $KuralAdi
        if ($k.Description -ne $r.isaret) { throw 'Kuralın açıklaması işaretle tutmuyor.' }
    }
    catch { Hata $_.Exception.Message }
    Set-Yapildi $r $no @{ olusturma = (Get-Date).ToString('o') }
    Write-Host "Tamam: $KuralAdi (yön $($k.Direction), eylem $($k.Action))."
}

function Get-HvOnDenetim([string]$KuralAdi) {
    if (-not (Get-Command New-NetFirewallHyperVRule -ErrorAction SilentlyContinue)) { Dur 'Bu makinede Hyper-V güvenlik duvarı komutları yok.' }
    if (-not (Get-NetFirewallHyperVVMSetting -PolicyStore ActiveStore -Name $WslCreatorId -ErrorAction SilentlyContinue)) { Dur 'WSL için Hyper-V güvenlik duvarı ayarı bulunamadı.' }
    if (Get-NetFirewallHyperVRule -Name $KuralAdi -ErrorAction SilentlyContinue) { Dur "$KuralAdi adında bir Hyper-V kuralı zaten var." }
}

function Test-Ipv4([string]$A) {
    $ip = $null
    return ([Net.IPAddress]::TryParse($A, [ref]$ip) -and $ip.AddressFamily -eq 'InterNetwork')
}

function Get-Ipv4Disinda([string]$A) {
    # Bir IPv4 adresi dışındaki bütün IPv4 aralığı, iki aralık olarak.
    $b = ([Net.IPAddress]::Parse($A)).GetAddressBytes(); [Array]::Reverse($b)
    $n = [BitConverter]::ToUInt32($b, 0)
    $araliklar = @()
    if ($n -gt 0) { $araliklar += ('0.0.0.0-' + (ConvertTo-Ipv4 ($n - 1))) }
    if ($n -lt [uint32]::MaxValue) { $araliklar += ((ConvertTo-Ipv4 ($n + 1)) + '-255.255.255.255') }
    return $araliklar
}

function ConvertTo-Ipv4([uint32]$N) {
    $b = [BitConverter]::GetBytes($N); [Array]::Reverse($b)
    return ([Net.IPAddress]$b).ToString()
}

function Get-WslDurumu {
    $liste = (Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String)
    $ozet = [ordered]@{ var = $false; boyut = 0; sha256 = '' }
    $cfg = Join-Path $env:USERPROFILE '.wslconfig'
    if (Test-Path -LiteralPath $cfg) {
        $ozet.var = $true
        $ozet.boyut = (Get-Item -LiteralPath $cfg).Length
        $ozet.sha256 = (Get-FileHash -LiteralPath $cfg -Algorithm SHA256).Hash
    }
    return [ordered]@{ wsl_l_v = $liste.Trim(); wslconfig = (New-Object psobject -Property $ozet) }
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

function Get-TailscaleGozetimsiz {
    $j = (& tailscale.exe debug prefs | Out-String) | ConvertFrom-Json
    # Alan false iken çıktıda yer almaz (omitempty).
    return ($j.PSObject.Properties.Name -contains 'ForceDaemon' -and $j.ForceDaemon -eq $true)
}

# ---------------------------------------------------------------------------------------------------------------
$yoneticisiz = @('S5a', 'S5b')
if ($yoneticisiz -notcontains $Bolum -and -not (Test-Yonetici)) { Dur 'Bu bölüm yönetici terminali ister.' }
if ($yoneticisiz -contains $Bolum -and (Test-Yonetici)) { Dur 'Bu bölüm yönetici OLMAYAN terminalde çalıştırılır (WSL dağıtımı kullanıcıya aittir).' }
if ([Security.Principal.WindowsIdentity]::GetCurrent().Name -match "\\$([regex]::Escape($Ad))$") { Dur 'Bu betik fos-ajan hesabıyla çalıştırılmaz.' }

switch ($Bolum) {
    'S3a' {
        if (-not (Test-Path -LiteralPath 'C:\FounderOS')) { Dur 'C:\FounderOS yok; bu paket onu oluşturmaz.' }
        if (Test-Path -LiteralPath $Kok) { Dur "$Kok zaten var." }
        if (Get-LocalUser -Name $Ad -ErrorAction SilentlyContinue) { Dur "$Ad zaten var; sıra S3a, S1, S3b olmalı." }
        $kurucu = Get-BuSid
        $guid = [guid]::NewGuid().ToString()
        try {
            # fos-ajan henüz yok; klasör oluşturulduğu an ile ACL'in kesildiği an arasında erişebilecek ajan hesabı yoktur.
            New-Item -ItemType Directory -Path $Kok | Out-Null
            Set-KorunanAcl $Kok $kurucu $true
            foreach ($k in @($Arac, $Calisma, $Gitdirs)) { New-Item -ItemType Directory -Path $k | Out-Null }
            [IO.File]::WriteAllText($Kayit, '{}', $Utf8)
            Set-KorunanAcl $Kayit $kurucu $false
            [IO.File]::WriteAllText($IsaretDosyasi, "FOS-F02 $guid`n", $Utf8)
            $r = New-Object psobject -Property ([ordered]@{
                    surum = 1
                    calistirma = $guid
                    isaret = "FOS-F02 $guid"
                    kurucu_sid = $kurucu
                    olusturma = (Get-Date).ToString('o')
                    girdiler = @()
                })
            Save-Kayit $r
            $no = Add-Niyet $r 'klasor' $Kok @{ alt = @($Arac, $Calisma, $Gitdirs); isaret_dosyasi = $IsaretDosyasi }
            Set-Yapildi $r $no @{ olusturma_utc = (Get-Item -LiteralPath $Kok).CreationTimeUtc.ToString('o') }
        }
        catch { Hata $_.Exception.Message }
        Write-Host 'Tamam: klasör, kayıt ve işaret dosyası. ACL (yalnız hesap sınıfı):'
        foreach ($y in @($Kok, $Arac, $Calisma, $Gitdirs, $Kayit)) { Show-Acl $y $kurucu '' }
    }

    'S1' {
        $r = Read-Kayit
        if (Get-LocalUser -Name $Ad -ErrorAction SilentlyContinue) { Dur "$Ad adında bir hesap zaten var." }
        $profiller = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList').ProfilesDirectory
        if (Test-Path -LiteralPath (Join-Path ([Environment]::ExpandEnvironmentVariables($profiller)) $Ad)) { Dur "$Ad adında bir profil klasörü zaten var." }
        $no = Add-Niyet $r 'kullanici' $Ad @{}
        Write-Host "Şimdi net user parolayı soracak. fos-ajan için YENİ bir parola yazın (kendi parolanız değil)."
        & net.exe user $Ad * /add "/comment:$($r.isaret)" /passwordreq:yes
        if ($LASTEXITCODE -ne 0) { Hata "net user çıkış kodu $LASTEXITCODE" }
        try {
            $u = Get-LocalUser -Name $Ad
            if ($u.Description -ne $r.isaret) { throw 'Hesabın açıklaması işaretle tutmuyor.' }
            $sid = $u.SID.Value
            $yonetici = @(Get-LocalGroupMember -SID $SidAdmins | Where-Object { $_.SID.Value -eq $sid })
            $kullanici = @(Get-LocalGroupMember -SID $SidUsers | Where-Object { $_.SID.Value -eq $sid })
            if ($yonetici.Count -ne 0) { throw 'fos-ajan Administrators grubunda.' }
            if ($kullanici.Count -ne 1) { throw 'fos-ajan Users grubunda değil.' }
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ sid = $sid; olusturma = (Get-Date).ToString('o') }
        Write-Host 'Tamam: fos-ajan oluşturuldu; Users grubunda, Administrators grubunda değil.'
    }

    'S3b' {
        $r = Read-Kayit
        $ajan = Get-AjanSid $r
        if (-not (Get-Girdi $r 'S3a')) { Dur 'S3a kayıtta yok.' }
        if (([IO.File]::ReadAllText($IsaretDosyasi, $Utf8)).Trim() -ne $r.isaret) { Dur 'Klasörün işaret dosyası kayıtla tutmuyor.' }
        foreach ($y in @($Calisma, $Arac)) {
            $var = @((Get-Acl -LiteralPath $y).GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) |
                    Where-Object { $_.IdentityReference.Value -eq $ajan })
            if ($var.Count -ne 0) { Dur "$y üzerinde fos-ajan için zaten kural var." }
        }
        $onceki = @{}
        foreach ($y in @($Calisma, $Arac)) { $onceki[$y] = (Get-Acl -LiteralPath $y).Sddl }
        $no = Add-Niyet $r 'acl' 'fos-ajan klasör hakları' @{ sid = $ajan; yollar = @($Calisma, $Arac); onceki_sddl = (New-Object psobject -Property $onceki) }
        try {
            $id = New-Object Security.Principal.SecurityIdentifier($ajan)
            $kal = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
            $yay = [System.Security.AccessControl.PropagationFlags]::None
            $acl = Get-Acl -LiteralPath $Calisma
            $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($id, 'Modify', $kal, $yay, 'Allow')))
            Set-Acl -LiteralPath $Calisma -AclObject $acl
            $acl = Get-Acl -LiteralPath $Arac
            $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($id, 'ReadAndExecute', $kal, $yay, 'Allow')))
            Set-Acl -LiteralPath $Arac -AclObject $acl
            Assert-KayitAcl $r.kurucu_sid
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{}
        Write-Host 'Tamam. ACL (yalnız hesap sınıfı):'
        foreach ($y in @($Kok, $Arac, $Calisma, $Gitdirs, $Kayit)) { Show-Acl $y $r.kurucu_sid $ajan }
    }

    'S4a' {
        if ($Port -eq 0) { Dur '-Port gerekli (F0Probe addr portu).' }
        $r = Read-Kayit
        $ajan = Get-AjanSid $r
        New-FosKural $r 'FOS-F02-ajan-yerel-engel' @{
            Direction = 'Outbound'; Action = 'Block'; Protocol = 'TCP'; RemotePort = $Port; LocalUser = "D:(A;;CC;;;$ajan)"
        }
    }

    'S4b' {
        $r = Read-Kayit
        $ajan = Get-AjanSid $r
        # Loopback (127.0.0.0/8, ::1) dışındaki her uzak adres.
        New-FosKural $r 'FOS-F02-ajan-dis-engel' @{
            Direction = 'Outbound'; Action = 'Block'; LocalUser = "D:(A;;CC;;;$ajan)"
            RemoteAddress = @('0.0.0.0-126.255.255.255', '128.0.0.0-255.255.255.255', '::2-ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff')
        }
    }

    'S4c' {
        if ($Port -eq 0) { Dur '-Port gerekli (health portu).' }
        $r = Read-Kayit
        $program = Join-Path $Arac 'F0Probe.exe'
        if (-not (Test-Path -LiteralPath $program)) { Dur 'arac\F0Probe.exe yok; önce yayımlanır.' }
        New-FosKural $r 'FOS-F02-health-in' @{
            Direction = 'Inbound'; Action = 'Allow'; Protocol = 'TCP'; LocalPort = $Port; Program = $program; RemoteAddress = '100.64.0.0/10'
        }
    }

    'S4f' {
        if ($Port -eq 0) { Dur '-Port gerekli (F0Probe addr portu, 5091).' }
        $r = Read-Kayit
        $program = Join-Path $Arac 'F0Probe.exe'
        if (-not (Test-Path -LiteralPath $program)) { Dur 'arac\F0Probe.exe yok; önce yayımlanır.' }
        Write-Host 'Ömür: yalnız Görev 3 Step 7.1. Bitince .\f02-geri-al.ps1 -Bolum S4f ile kaldırılır.' -ForegroundColor Yellow
        New-FosKural $r 'FOS-F02-addr-in' @{
            Direction = 'Inbound'; Action = 'Allow'; Protocol = 'TCP'; LocalPort = $Port; Program = $program; RemoteAddress = '100.64.0.0/10'
        }
    }

    'S4d' {
        if (-not (Test-Ipv4 $GecitAdres)) { Dur '-GecitAdres gerekli (WSL içinden görülen ana makine ağ geçidi, IPv4).' }
        $r = Read-Kayit
        $adi = 'FOS-F02-wsl-dis-engel'
        Get-HvOnDenetim $adi
        Show-WslUyarisi
        $ayar = Get-NetFirewallHyperVVMSetting -PolicyStore ActiveStore -Name $WslCreatorId
        $no = Add-Niyet $r 'hyperv-kurali' $adi @{ onceki_vm_ayari = [ordered]@{ Enabled = "$($ayar.Enabled)"; DefaultOutboundAction = "$($ayar.DefaultOutboundAction)"; DefaultInboundAction = "$($ayar.DefaultInboundAction)" } }
        try {
            # Ağ geçidi dışındaki bütün IPv4 ve bütün IPv6. Ağ geçidinin öteki portları bu kuralla kapanmaz (Görev 4 Step 5 ölçer).
            New-NetFirewallHyperVRule -Name $adi -DisplayName "$adi [$($r.isaret)]" -Direction Outbound -Action Block `
                -VMCreatorId $WslCreatorId -RemoteAddresses ((Get-Ipv4Disinda $GecitAdres) + @('::-ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff')) | Out-Null
            $k = Get-NetFirewallHyperVRule -Name $adi
            if ($k.DisplayName -ne "$adi [$($r.isaret)]") { throw 'Kuralın görünen adı işaretle tutmuyor.' }
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ gecit = $GecitAdres; olusturma = (Get-Date).ToString('o') }
        Write-Host "Tamam: $adi."
    }

    'S4e' {
        if (-not (Test-Ipv4 $GecitAdres)) { Dur '-GecitAdres gerekli.' }
        if ($Port -eq 0) { Dur '-Port gerekli (tünel portu).' }
        $r = Read-Kayit
        $adi = 'FOS-F02-wsl-tunel-izin'
        Get-HvOnDenetim $adi
        Show-WslUyarisi
        $no = Add-Niyet $r 'hyperv-kurali' $adi @{}
        try {
            New-NetFirewallHyperVRule -Name $adi -DisplayName "$adi [$($r.isaret)]" -Direction Outbound -Action Allow `
                -VMCreatorId $WslCreatorId -Protocol TCP -RemoteAddresses $GecitAdres -RemotePorts $Port | Out-Null
            $k = Get-NetFirewallHyperVRule -Name $adi
            if ($k.DisplayName -ne "$adi [$($r.isaret)]") { throw 'Kuralın görünen adı işaretle tutmuyor.' }
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ gecit = $GecitAdres; port = $Port; olusturma = (Get-Date).ToString('o') }
        Write-Host "Tamam: $adi."
    }

    'S5a' {
        $r = Read-Kayit
        if (-not ((Invoke-Yerel { & wsl.exe --help 2>&1 } | Out-String) -match '--name')) { Dur 'Bu WSL sürümü --install --name desteklemiyor.' }
        if (Get-DagitimGuid $DagitimAdi) { Dur "$DagitimAdi dağıtımı zaten kayıtlı." }
        if (Test-Path -LiteralPath $WslYeri) { Dur "$WslYeri zaten var." }
        $once = Get-WslDurumu
        $no = Add-Niyet $r 'wsl-dagitim' $DagitimAdi @{ kaynak = $Dagitim; yer = $WslYeri; once = (New-Object psobject -Property $once) }
        Write-Host "İndirme: Microsoft'un $Dagitim dağıtımı. Kurucunun onayıyla."
        & wsl.exe --install -d $Dagitim --name $DagitimAdi --location $WslYeri --no-launch
        if ($LASTEXITCODE -ne 0) { Hata "wsl --install çıkış kodu $LASTEXITCODE" }
        $guid = Get-DagitimGuid $DagitimAdi
        if (-not $guid) { Hata 'Dağıtım kurulduktan sonra kayıt defterinde bulunamadı.' }
        Set-Yapildi $r $no @{ dagitim_guid = $guid; olusturma = (Get-Date).ToString('o') }
        Write-Host "Tamam: $DagitimAdi. Öteki dağıtımlar ve .wslconfig özeti kayıtta ('once')."
    }

    'S5b' {
        $r = Read-Kayit
        $g = Get-Girdi $r 'S5a'
        if (-not $g -or (Get-DagitimGuid $DagitimAdi) -ne $g.dagitim_guid) { Dur "$DagitimAdi kayıttaki GUID ile tutmuyor." }
        Invoke-Yerel { & wsl.exe -d $DagitimAdi -u root -- id -u ajan 2>$null | Out-Null }
        if ($LASTEXITCODE -eq 0) { Dur "$DagitimAdi içinde ajan kullanıcısı zaten var." }
        $no = Add-Niyet $r 'wsl-ic-ayar' "$DagitimAdi ajan ve wsl.conf" @{}
        $betik = @'
set -e
useradd -m -s /bin/bash ajan
passwd -l ajan >/dev/null
passwd -l root >/dev/null
if id -nG ajan | tr ' ' '\n' | grep -qx sudo; then echo "ajan sudo grubunda" >&2; exit 3; fi
printf '[automount]\nenabled=false\n\n[interop]\nenabled=false\nappendWindowsPath=false\n\n[user]\ndefault=ajan\n' > /etc/wsl.conf
chmod 644 /etc/wsl.conf
chown root:root /etc/wsl.conf
'@
        # PowerShell 5.1 boruya yazarken metnin sonuna CRLF ekler. Metin satır sonuyla bitseydi bu ayrı bir "\r" satırı
        # olur ve sh onu komut sayardı (127). Bu yüzden metin satır sonu olmadan bir yorumla biter; CR yorumda kalır.
        $betik = ($betik -replace "`r", '') + "`n# son"
        $betik | & wsl.exe -d $DagitimAdi -u root -- sh -s
        if ($LASTEXITCODE -ne 0) { Hata "dağıtım içi ayar çıkış kodu $LASTEXITCODE" }
        & wsl.exe --terminate $DagitimAdi | Out-Null
        Set-Yapildi $r $no @{ ozet = 'ajan (sudo yok, parola kilitli), root parolası kilitli, /etc/wsl.conf: automount kapalı, interop kapalı, appendWindowsPath kapalı, varsayılan ajan' }
        Write-Host "Tamam: $DagitimAdi içi ayar; dağıtım durduruldu."
    }

    'S6' {
        if ($Port -eq 0) { Dur '-Port gerekli (health portu).' }
        $r = Read-Kayit
        $null = Get-AjanSid $r
        $program = Join-Path $Arac 'F0Probe.exe'
        if (-not (Test-Path -LiteralPath $program)) { Dur 'arac\F0Probe.exe yok.' }
        if (Get-ScheduledTask -TaskName $GorevAdi -ErrorAction SilentlyContinue) { Dur "$GorevAdi adında bir görev zaten var." }
        $adres = @(Invoke-Yerel { & tailscale.exe ip -4 2>$null }) | Select-Object -First 1
        if (-not (Test-Ipv4 $adres) -or -not ($adres -like '100.*')) { Dur 'Tailscale IPv4 adresi bulunamadı.' }
        $no = Add-Niyet $r 'zamanlanmis-gorev' $GorevAdi @{ port = $Port }
        Write-Host 'Şimdi schtasks fos-ajan parolasını soracak (kendi parolanız değil).'
        & schtasks.exe /create /tn $GorevAdi /sc onstart /ru $Ad /rp * /tr "`"$program`" health $adres $Port --sure 30"
        if ($LASTEXITCODE -ne 0) { Hata "schtasks çıkış kodu $LASTEXITCODE" }
        try {
            # Kimlik hemen, hesap denetiminden önce kayda yazılır: geri alma yalnız bu kimlikle tutan görevi siler.
            $t = Get-ScheduledTask -TaskName $GorevAdi
            if ([string]::IsNullOrWhiteSpace("$($t.Date)")) { throw 'Görevin kayıt tarihi boş; kimlik kanıtlanamıyor.' }
            $eylem = @($t.Actions)[0]
            Set-Alan $r $no @{ hesap = "$($t.Principal.UserId)"; kayit_tarihi = "$($t.Date)"; eylem_yolu = "$($eylem.Execute)"; eylem_argumanlari = "$($eylem.Arguments)" }
            if (-not ($t.Principal.UserId -match "(^|\\)$([regex]::Escape($Ad))$")) { throw 'Görevin hesabı fos-ajan değil.' }
            if ($eylem.Execute -ne $program) { throw 'Görevin eylem yolu beklenen program değil.' }
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ program = $program; olusturma = (Get-Date).ToString('o') }
        Write-Host "Tamam: $GorevAdi (açılışta, fos-ajan)."
    }

    'S7' {
        $r = Read-Kayit
        $once = Get-TailscaleGozetimsiz
        if ($once) { Dur 'Tailscale gözetimsiz kip zaten açık; değişiklik gerekmiyor (defterde "değişmedi" yazılır).' }
        $no = Add-Niyet $r 'tailscale' 'gözetimsiz kip' @{ onceki = $once }
        & tailscale.exe set --unattended=true
        if ($LASTEXITCODE -ne 0) { Hata "tailscale set çıkış kodu $LASTEXITCODE" }
        if (-not (Get-TailscaleGozetimsiz)) { Hata 'Ayar açılmadı.' }
        Set-Yapildi $r $no @{ yeni = $true }
        Write-Host 'Tamam: Tailscale gözetimsiz kip açık (önceki: kapalı).'
    }

    'S8' {
        $r = Read-Kayit
        $ajan = Get-AjanSid $r
        $hedef = 'C:\FounderOS'
        if (-not (Get-Girdi $r 'S3a')) { Dur 'S3a kayıtta yok.' }
        if (-not (Get-Acl -LiteralPath $Kok).AreAccessRulesProtected) { Dur "$Kok kalıtımsız değil; Deny kuralı deneme klasörüne de iner." }
        $var = @((Get-Acl -LiteralPath $hedef).GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
                Where-Object { $_.IdentityReference.Value -eq $ajan })
        if ($var.Count -ne 0) { Dur "$hedef üzerinde fos-ajan için zaten açık kural var." }
        $onceki = (Get-Acl -LiteralPath $hedef).Sddl
        $no = Add-Niyet $r 'acl-deny' "$hedef fos-ajan Deny" @{ sid = $ajan; yol = $hedef; onceki_sddl = $onceki }
        Write-Host "Kural $hedef altındaki bütün klasörlere yayılır; büyük proje ağaçlarında birkaç dakika sürebilir."
        try {
            $id = New-Object Security.Principal.SecurityIdentifier($ajan)
            $kal = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
            $acl = Get-Acl -LiteralPath $hedef
            $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($id, 'FullControl', $kal,
                        [System.Security.AccessControl.PropagationFlags]::None, 'Deny')))
            Set-Acl -LiteralPath $hedef -AclObject $acl
            $kural = @((Get-Acl -LiteralPath $hedef).GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
                    Where-Object { $_.IdentityReference.Value -eq $ajan -and $_.AccessControlType -eq 'Deny' })
            if ($kural.Count -ne 1) { throw 'Deny kuralı doğrulanamadı.' }
            if (-not (Get-Acl -LiteralPath $Kok).AreAccessRulesProtected) { throw "$Kok kalıtımsızlığını kaybetti." }
            Assert-KayitAcl $r.kurucu_sid
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ olusturma = (Get-Date).ToString('o') }
        Write-Host 'Tamam. ACL (yalnız hesap sınıfı):'
        Show-Acl $hedef $r.kurucu_sid $ajan
        Show-Acl $Kok $r.kurucu_sid $ajan
    }

    'S9' {
        $r = Read-Kayit
        $ajan = Get-AjanSid $r
        if (-not (Get-Girdi $r 'S3a')) { Dur 'S3a kayıtta yok.' }
        $yol = 'C:\FOS-F02'
        $isaret = Join-Path $yol '.fos-f02-kimlik'
        if (Test-Path -LiteralPath $yol) { Dur "$yol zaten var." }
        # Niyet, oluşturmadan önce: kayıt deneme-f02\arac içinde, S3a'daki istisna burada yok.
        $no = Add-Niyet $r 'calisma-koku' $yol @{ sid = $ajan; isaret_dosyasi = $isaret }
        try {
            $kal = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
            $yay = [System.Security.AccessControl.PropagationFlags]::None
            $ds = New-Object System.Security.AccessControl.DirectorySecurity
            $ds.SetAccessRuleProtection($true, $false)
            foreach ($sid in @($r.kurucu_sid, $SidSystem, $SidAdmins)) {
                $ds.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
                            (New-Object Security.Principal.SecurityIdentifier($sid)), 'FullControl', $kal, $yay, 'Allow')))
            }
            $ds.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
                        (New-Object Security.Principal.SecurityIdentifier($ajan)), 'Modify', $kal, $yay, 'Allow')))
            # Klasör ACL'iyle tek adımda oluşur: kökten gelen Authenticated Users: Modify hiçbir an uygulanmaz.
            [void][IO.Directory]::CreateDirectory($yol, $ds)

            $fs = New-Object System.Security.AccessControl.FileSecurity
            $fs.SetAccessRuleProtection($true, $false)
            foreach ($sid in @($r.kurucu_sid, $SidSystem, $SidAdmins)) {
                $fs.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
                            (New-Object Security.Principal.SecurityIdentifier($sid)), 'FullControl', 'Allow')))
            }
            # İşaret dosyası da ACL'iyle tek adımda oluşur; fos-ajan'a kapalıdır.
            $akim = [IO.File]::Create($isaret, 4096, [IO.FileOptions]::None, $fs)
            try {
                $b = $Utf8.GetBytes("$($r.isaret)`n")
                $akim.Write($b, 0, $b.Length)
            }
            finally { $akim.Dispose() }

            $a = Get-Acl -LiteralPath $yol
            if (-not $a.AreAccessRulesProtected) { throw "$yol kalıtımsız değil." }
            $ajanKurali = @($a.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) |
                    Where-Object { $_.IdentityReference.Value -eq $ajan -and $_.AccessControlType -eq 'Allow' })
            if ($ajanKurali.Count -ne 1) { throw 'fos-ajan Modify kuralı doğrulanamadı.' }
            $ai = Get-Acl -LiteralPath $isaret
            if (-not $ai.AreAccessRulesProtected) { throw 'İşaret dosyası kalıtımsız değil.' }
            foreach ($k in $ai.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
                if (@($r.kurucu_sid, $SidSystem, $SidAdmins) -notcontains $k.IdentityReference.Value) { throw 'İşaret dosyasında beklenmeyen hesap var.' }
            }
            Assert-KayitAcl $r.kurucu_sid
        }
        catch { Hata $_.Exception.Message }
        Set-Yapildi $r $no @{ olusturma_utc = (Get-Item -LiteralPath $yol).CreationTimeUtc.ToString('o') }
        Write-Host 'Tamam. ACL (yalnız hesap sınıfı):'
        Show-Acl $yol $r.kurucu_sid $ajan
        Show-Acl $isaret $r.kurucu_sid $ajan
    }
}
