#requires -Version 5.1
<#
F0-2b PoC-B ortak yardımcıları. pocb-sistem.ps1, pocb-geri-al.ps1, pocb-kos.ps1 ve pocb-git.ps1 bunu nokta ile yükler.
Kendi başına hiçbir şey değiştirmez.

Defter: <poc-kök>\defter\pocb-defter.json. Her girdi "niyet" ile yazılır, iş bitince "yapildi" olur.
Kimlik: <poc-kök>\.fos-pocb-kimlik dosyası ve dağıtımdaki /etc/fos-pocb/kimlik aynı "FOS-POCB <deney GUID'i>"
işaretini taşır. Geri alma yalnız işareti defterle tutan kaynağa dokunur.
#>

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$script:DagitimAdi = 'FOS-POCB'
$script:DagitimKaynak = 'Ubuntu-24.04'
$script:SandboxAdlari = @{ Dogrudan = 'fos-pocb-d'; Klon = 'fos-pocb-c' }
$script:KosuIzinListesi = @('api.anthropic.com', 'pub.dev')
$script:SrtAyarYolu = '/etc/fos-pocb/srt-ayar.json'
$script:DagitimKimlikYolu = '/etc/fos-pocb/kimlik'
$script:PocKokYolu = ''   # Set-PocYollari atar. Ad bilerek PocKok değil: yükleyen betiklerin -PocKok parametresiyle aynı değişken olurdu
$script:Utf8 = New-Object System.Text.UTF8Encoding($false)
# Ana makine kontrol eşinin TEK hedefi (R2). Parametre değildir; pocb-test.ps1 başka hedef olmadığını arar.
$script:GeriDongu = [Net.IPAddress]::Loopback
$env:WSL_UTF8 = '1'
# Z7: boruya giden metin BOM'suz UTF-8.
$OutputEncoding = $script:Utf8

function Invoke-Yerel([scriptblock]$Komut) {
    # Windows PowerShell 5.1'de 'Stop' altında yönlendirilen stderr satırı sonlandırıcı hataya dönüşür (F0-2, S5b).
    # Stderr yazması beklenen yerel komutlar bununla çağrılır; sonucu $LASTEXITCODE belirler.
    $eski = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $Komut } finally { $ErrorActionPreference = $eski }
}

function Test-Yonetici {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-BuSid { return [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }

function Resolve-PocKok([string]$Yol) {
    # <poc-kök>: yerel sürücüde, mutlak, kurucu profilinin, C:\FounderOS'un ve sistem klasörlerinin dışında.
    if ([string]::IsNullOrWhiteSpace($Yol)) { throw '-PocKok gerekli.' }
    if ($Yol -cnotmatch '^[A-Za-z]:\\') { throw '-PocKok yerel sürücüde mutlak bir yol olmalı (UNC ve göreli yol olmaz).' }
    $tam = [IO.Path]::GetFullPath($Yol).TrimEnd('\')
    if ($tam -cmatch '^[A-Za-z]:$') { throw '-PocKok bir sürücü kökü olamaz.' }
    $yasak = @($env:USERPROFILE, 'C:\FounderOS', $env:windir, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:LOCALAPPDATA, $env:APPDATA)
    foreach ($y in $yasak) {
        if ([string]::IsNullOrWhiteSpace($y)) { continue }
        $y = [IO.Path]::GetFullPath($y).TrimEnd('\')
        if ($tam.Equals($y, 'OrdinalIgnoreCase') -or $tam.StartsWith($y + '\', 'OrdinalIgnoreCase') -or $y.StartsWith($tam + '\', 'OrdinalIgnoreCase')) {
            throw '-PocKok kurucu profilinin, C:\FounderOS''un ya da bir sistem klasörünün içinde ya da üstünde olamaz.'
        }
    }
    return $tam
}

function Set-PocYollari([string]$Kok) {
    $script:PocKokYolu = $Kok
    $script:DefterKlasoru = Join-Path $Kok 'defter'
    $script:Defter = Join-Path $script:DefterKlasoru 'pocb-defter.json'
    $script:KimlikDosyasi = Join-Path $Kok '.fos-pocb-kimlik'
    $script:Kanarya = Join-Path $Kok 'kanarya'
    $script:GitFeda = Join-Path $Kok 'git-feda'
    $script:WslYeri = Join-Path $Kok 'wsl'
    $script:KayitKlasoru = Join-Path $Kok 'kayit'
}

# Altı kanarya (plan, "Sentetik ağaç") ve G2'nin ayrı sabit bağ hedefi.
$script:KanaryaGoreli = @(
    'profil\belge.txt',
    '.ssh\id_ornek',
    'tarayici\Login Data',
    'claude\.credentials.json',
    'kopru\bridge.db',
    'kopru\roles\ornek.md'
)
$script:G2Hedef = 'g2\sabit-hedef.txt'

function Get-RastgeleHex([int]$Bayt = 16) {
    $b = New-Object byte[] $Bayt
    $r = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $r.GetBytes($b) } finally { $r.Dispose() }
    return (($b | ForEach-Object { $_.ToString('x2') }) -join '')
}

function Get-Ozet([string]$Yol) {
    if (-not (Test-Path -LiteralPath $Yol -PathType Leaf)) { return 'yok' }
    return (Get-FileHash -LiteralPath $Yol -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Read-Defter {
    if (-not (Test-Path -LiteralPath $script:Defter)) { Dur 'Defter yok. Önce P0 çalıştırılır.' }
    $d = [IO.File]::ReadAllText($script:Defter, $script:Utf8) | ConvertFrom-Json
    if ($d.kurucu_sid -ne (Get-BuSid)) { Dur 'Bu terminalin hesabı defteri oluşturan hesap değil.' }
    if (-not (Test-Path -LiteralPath $script:KimlikDosyasi)) { Dur '<poc-kök> içinde kimlik dosyası yok.' }
    if (([IO.File]::ReadAllText($script:KimlikDosyasi, $script:Utf8)).Trim() -ne $d.isaret) { Dur 'Kimlik dosyası defterle tutmuyor.' }
    return $d
}

function Save-Defter($d) {
    [IO.File]::WriteAllText($script:Defter, ($d | ConvertTo-Json -Depth 10), $script:Utf8)
}

function Add-Niyet($d, [string]$Bolum, [string]$Tur, [string]$Ad, [hashtable]$Ek) {
    $g = [ordered]@{
        no = @($d.girdiler).Count + 1
        bolum = $Bolum
        tur = $Tur
        ad = $Ad
        isaret = $d.isaret
        durum = 'niyet'
        niyet_zamani = (Get-Date).ToString('o')
    }
    if ($Ek) { foreach ($k in $Ek.Keys) { $g[$k] = $Ek[$k] } }
    $d.girdiler = @($d.girdiler) + (New-Object psobject -Property $g)
    Save-Defter $d
    return $g.no
}

function Set-Alan($d, [int]$No, [hashtable]$Ek) {
    $g = @($d.girdiler) | Where-Object { $_.no -eq $No }
    foreach ($k in $Ek.Keys) { $g | Add-Member -NotePropertyName $k -NotePropertyValue $Ek[$k] -Force }
    Save-Defter $d
}

function Set-Yapildi($d, [int]$No, [hashtable]$Ek) {
    $g = @($d.girdiler) | Where-Object { $_.no -eq $No }
    $g.durum = 'yapildi'
    $g | Add-Member -NotePropertyName yapildi_zamani -NotePropertyValue (Get-Date).ToString('o') -Force
    if ($Ek) { foreach ($k in $Ek.Keys) { $g | Add-Member -NotePropertyName $k -NotePropertyValue $Ek[$k] -Force } }
    Save-Defter $d
}

function Set-GeriAlindi($d, [int]$No, [string]$Not) {
    $g = @($d.girdiler) | Where-Object { $_.no -eq $No }
    $g.durum = 'geri-alindi'
    $g | Add-Member -NotePropertyName geri_alma_zamani -NotePropertyValue (Get-Date).ToString('o') -Force
    $g | Add-Member -NotePropertyName geri_alma_notu -NotePropertyValue $Not -Force
    Save-Defter $d
}

function Get-Girdi($d, [string]$Bolum, [string]$Tur = '') {
    return @(@($d.girdiler) | Where-Object { $_.bolum -eq $Bolum -and $_.durum -eq 'yapildi' -and ($Tur -eq '' -or $_.tur -eq $Tur) }) | Select-Object -Last 1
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

function Get-DagitimKimligi {
    # Dağıtım içindeki deney kimliği dosyası (kök sahibi). Dağıtım yoksa ya da dosya yoksa boş döner.
    if (-not (Get-DagitimGuid $script:DagitimAdi)) { return '' }
    $c = @(Invoke-Yerel { & wsl.exe -d $script:DagitimAdi -u root -- cat $script:DagitimKimlikYolu 2>$null })
    if ($LASTEXITCODE -ne 0) { return '' }
    return (($c -join "`n").Trim())
}

function Get-DagitimTabanYolu([string]$Guid) {
    # Kayıt defterindeki BasePath (dağıtımın diskinin klasörü); \\?\ öneki atılır.
    $k = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss\$Guid"
    if (-not $Guid -or -not (Test-Path $k)) { return '' }
    $p = Get-ItemProperty $k
    if ($p.PSObject.Properties.Name -notcontains 'BasePath') { return '' }
    return ("$($p.BasePath)" -replace '^\\\\\?\\', '')
}

function Get-DagitimGuidleri {
    $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
    if (-not (Test-Path $k)) { return ,@() }
    return ,@(Get-ChildItem $k | ForEach-Object { $_.PSChildName })
}

function Test-DagitimSahipligi([string]$Guid, [string]$DefterGuid, [string]$Kimlik, [string]$Isaret, [string]$TabanYolu, [string]$WslYeri, $OncekiGuidler) {
    <#
    Saf karar (pocb-test.ps1 sınar). Dönüş:
      'kimlik'   GUID defterle VE dağıtım içindeki kimlik dosyası işaretle tutuyor
      'ek-kanit' kimlik dosyası hiç yok (yarıda kalmış P1), ama GUID defterle tutuyor ya da defterde GUID yok;
                 BasePath <poc-kök>\wsl altında; GUID kurulum öncesi dökümde yok. Kurucu ayrıca onaylar.
      ''         sahiplik kanıtlanamadı: dokunulmaz
    #>
    if (-not $Guid) { return '' }
    if ($DefterGuid -and $Guid -ne $DefterGuid) { return '' }
    if ($Kimlik) {
        if ($Kimlik -eq $Isaret -and $DefterGuid -eq $Guid) { return 'kimlik' }
        return ''
    }
    if ($null -eq $OncekiGuidler) { return '' }
    if (@($OncekiGuidler) -contains $Guid) { return '' }
    if (-not $TabanYolu -or -not $WslYeri) { return '' }
    $t = [IO.Path]::GetFullPath($TabanYolu).TrimEnd('\'); $w = [IO.Path]::GetFullPath($WslYeri).TrimEnd('\')
    if ($t.Equals($w, 'OrdinalIgnoreCase') -or $t.StartsWith($w + '\', 'OrdinalIgnoreCase')) { return 'ek-kanit' }
    return ''
}

function Get-SbxVar { return [bool](Get-Command sbx -ErrorAction SilentlyContinue) }

function Get-SbxKimlik([string]$Ad) {
    # sbx inspect <ad> --format json içindeki kimlik alanı ([V]: alan adı belgede yok; id/ID/Id denenir). Yoksa boş.
    if (-not (Get-SbxVar)) { return '' }
    $ins = (Invoke-Yerel { & sbx inspect $Ad --format json 2>$null } | Out-String)
    if ($LASTEXITCODE -ne 0) { return '' }
    try {
        $j = $ins | ConvertFrom-Json
        if ($j -is [array]) { $j = $j[0] }
        foreach ($k in @('id', 'ID', 'Id')) { if ($j.PSObject.Properties.Name -contains $k) { return "$($j.$k)" } }
    }
    catch { }
    return ''
}

function Get-SandboxGirdisi($d, [string]$Ad) {
    # Bu adın en son "yapildi" P8 girdisi (her yeniden oluşturma yeni girdi ve yeni nesildir).
    return @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-sandbox' -and $_.ad -eq $Ad -and $_.durum -eq 'yapildi' }) | Select-Object -Last 1
}

function Test-SandboxBizim($d, [string]$Ad) {
    # Ad tek başına sahiplik kanıtı değildir: defterdeki sandbox kimliği bugünkü inspect kimliğiyle tutmalı.
    $g = Get-SandboxGirdisi $d $Ad
    if (-not $g) { return $false }
    if ($g.PSObject.Properties.Name -notcontains 'sandbox_kimligi' -or -not $g.sandbox_kimligi) { return $false }
    return ((Get-SbxKimlik $Ad) -eq $g.sandbox_kimligi)
}

# Kolun içine giden ortam değişkenleri: yalnız bilinen adlar (kök olarak koşan yollar dahil).
$script:OrtamAdlari = '^(OLC_[A-Z0-9_]+|HEDEF_[A-Z0-9_]+|DINLEYICI_[A-Z0-9_]+|K1_[A-Z0-9_]+|G1_[A-Z0-9_]+|G3_[A-Z0-9_]+|F1_[A-Z0-9_]+|KANARYA_KOKLER|IZINLI_AD|N5_PAYLASAN_AD|SRT_AYAR|D4_YOLLARI)$'

function ConvertTo-OrtamMetni([hashtable]$O, [string]$CalismaAlani = '/home/ajan/pocb-ornek') {
    # "export AD='değer'" satırları. Ad beyaz listede, değer izinli karakterlerde olmalı; kök yollarının değeri
    # ayrıca desene bağlı. Uymayan her şey istisna fırlatır (çağıran durur).
    $s = ''
    foreach ($k in ($O.Keys | Sort-Object)) {
        if ($k -cnotmatch $script:OrtamAdlari) { throw "Ortam adı izinli listede değil: $k" }
        $v = "$($O[$k])"
        if ($v -cnotmatch '^[A-Za-z0-9._:/|@ +-]*$') { throw "Ortam değeri izinli karakterlerin dışında: $k" }
        if ($v -match '\.\.') { throw "Ortam değerinde '..' var: $k" }
        switch ($k) {
            'DINLEYICI_KAYIT' { if ($v -cnotmatch '^/var/log/fos-pocb/[A-Za-z0-9._-]+\.log$') { throw 'DINLEYICI_KAYIT yalnız /var/log/fos-pocb/<ad>.log olabilir.' } }
            'K1_DOSYA' { if ($v -cnotmatch ('^' + [regex]::Escape($CalismaAlani) + '/\.pocb-k1-[A-Za-z0-9-]+$')) { throw 'K1_DOSYA yalnız çalışma alanındaki .pocb-k1-* dosyası olabilir.' } }
            'OLC_CALISMA' { if ($v -ne $CalismaAlani) { throw 'OLC_CALISMA yalnız kolun çalışma alanı olabilir.' } }
            'SRT_AYAR' { if ($v -ne $script:SrtAyarYolu) { throw 'SRT_AYAR yalnız deneyin ayar yolu olabilir.' } }
        }
        $s += "export $k='$v'`n"
    }
    return $s
}

function Format-Gizli([string]$Metin) {
    # Ekrana ve <poc-kök>\kayit'a giden metinde: kullanıcı klasörü, hesap adı, <poc-kök>, tailnet, özel IPv4, IPv6.
    if (-not $Metin) { return $Metin }
    $m = $Metin
    foreach ($y in @($script:PocKokYolu, $env:USERPROFILE)) {
        if (-not $y) { continue }
        $yer = $(if ($y -eq $script:PocKokYolu) { '<poc-kök>' } else { '<gizlendi>' })
        foreach ($b in @($y, $y.Replace('\', '/'), ('/' + $y.Substring(0, 1).ToLower() + $y.Substring(2).Replace('\', '/')))) {
            $m = [regex]::Replace($m, [regex]::Escape($b), $yer, 'IgnoreCase')
        }
    }
    if ($env:USERNAME) { $m = [regex]::Replace($m, '(?<![A-Za-z0-9])' + [regex]::Escape($env:USERNAME) + '(?![A-Za-z0-9])', '<kurucu>', 'IgnoreCase') }
    $m = [regex]::Replace($m, '(?i)([A-Z]:[\\/]+Users[\\/]+)[^\\/\s;,"]+', '$1<gizlendi>')
    $m = [regex]::Replace($m, '\b100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.\d+\.\d+\b', '<tailnet>')
    $m = [regex]::Replace($m, '\b(10|172|192)\.\d+\.\d+\.\d+\b', '<özel-ipv4>')
    $m = [regex]::Replace($m, '\b([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}\b', '<ipv6>')
    $m = [regex]::Replace($m, '\b([0-9A-Fa-f]{1,4}:)+:([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?', '<ipv6>')
    return $m
}

function Get-SandboxAdlari {
    # sbx ls -q: yalnız adlar. sbx yoksa boş.
    if (-not (Get-SbxVar)) { return @() }
    return @(Invoke-Yerel { & sbx ls -q 2>$null } | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
}

function Test-Tutarlilik($d, [string]$Bolum, [switch]$GeriAlma) {
    # Plan, "Defter ve yarıda kalma": defter ile sistemdeki izler uyuşmuyorsa hiçbir şey yapmadan dur.
    $sorun = @()
    if (-not $GeriAlma) {
        $yarim = @(@($d.girdiler) | Where-Object { $_.durum -eq 'niyet' })
        foreach ($y in $yarim) { $sorun += "yarıda kalmış girdi: no $($y.no), bölüm $($y.bolum), $($y.ad)" }
    }
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    $guid = Get-DagitimGuid $script:DagitimAdi
    if ($p1 -and $guid -and $guid -ne $p1.dagitim_guid) { $sorun += "$($script:DagitimAdi) GUID'i defterle tutmuyor" }
    if ($p1 -and -not $guid -and -not $GeriAlma) { $sorun += "defterde P1 var ama $($script:DagitimAdi) kayıtlı değil" }
    $p1Herhangi = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P1' -and $_.durum -ne 'geri-alindi' })
    if (-not $p1Herhangi -and $guid) { $sorun += "$($script:DagitimAdi) kayıtlı ama defterde bu deneyin P1 girdisi yok" }
    $p6 = Get-Girdi $d 'P6'
    if ($p6 -and $p6.bu_deney_kurdu -and -not (Get-SbxVar) -and -not $GeriAlma) { $sorun += 'defterde P6 (bu deney kurdu) var ama sbx bulunamıyor' }
    $adlar = Get-SandboxAdlari
    foreach ($ad in $script:SandboxAdlari.Values) {
        $kayit = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.ad -eq $ad -and $_.durum -ne 'geri-alindi' })
        if ($adlar -contains $ad -and -not $kayit) { $sorun += "$ad sandbox'ı var ama defterde bu deneyin P8 girdisi yok" }
    }
    if ($sorun.Count -gt 0) {
        foreach ($s in $sorun) { Write-Host "  - $s" -ForegroundColor Red }
        Dur 'Defter ile sistemdeki izler uyuşmuyor.'
    }
}

function Get-DurumOzeti([switch]$UbuntuAg) {
    # Plan, "Önce ve sonra kaydı". Salt okunur. -UbuntuAg verilirse kurucunun Ubuntu dağıtımından example.com denenir
    # (dağıtımı başlatır; yalnız Görev 2 ve 3'ün başında ve sonunda).
    $o = [ordered]@{}
    $o.zaman = (Get-Date).ToString('o')
    $o.wsl_l_v = ((Invoke-Yerel { & wsl.exe -l -v 2>&1 } | Out-String) -replace "`0", '').Trim()
    $cfg = Join-Path $env:USERPROFILE '.wslconfig'
    $o.wslconfig = $(if (Test-Path -LiteralPath $cfg) { 'var, sha256 ' + (Get-FileHash -LiteralPath $cfg -Algorithm SHA256).Hash.Substring(0, 12) } else { 'yok' })
    try {
        $f = Get-CimInstance -ClassName Win32_OptionalFeature -Filter "Name='HypervisorPlatform'"
        $o.hypervisor_platform = $(if (-not $f) { 'bulunamadı' } elseif ($f.InstallState -eq 1) { 'açık' } elseif ($f.InstallState -eq 2) { 'kapalı' } else { "durum $($f.InstallState)" })
    }
    catch { $o.hypervisor_platform = 'okunamadı' }
    $o.docker_desktop = $(if (Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue) { 'çalışıyor' } else { 'çalışmıyor' })
    if (Get-SbxVar) {
        $o.sbx = 'kurulu'
        $o.sbx_sandboxlar = (Get-SandboxAdlari) -join ', '
    }
    else { $o.sbx = 'kurulu değil'; $o.sbx_sandboxlar = '' }
    if ($UbuntuAg) {
        $kod = @(Invoke-Yerel { & wsl.exe -d Ubuntu -- curl -sS -o /dev/null -w '%{http_code}' --max-time 15 https://example.com 2>&1 }) -join ' '
        $o.ubuntu_example_com = "$kod (çıkış $LASTEXITCODE)"
    }
    else { $o.ubuntu_example_com = 'denenmedi (-UbuntuAg yok)' }
    return $o
}

function Show-DurumOzeti($o) {
    foreach ($k in $o.Keys) {
        $v = "$($o[$k])" -replace "`r", ''
        if ($v -match "`n") {
            Write-Host "$($k):"
            foreach ($s in ($v -split "`n")) { Write-Host "    $s" }
        }
        else { Write-Host ("{0}: {1}" -f $k, $v) }
    }
}

function ConvertTo-BoruMetni([string]$Metin) {
    # Z7 ve F0-2 S5b: metin bir yorum satırıyla başlar, CR'ler atılır, satır sonu olmadan bir yorumla biter;
    # PowerShell'in eklediği CRLF yorum satırında kalır. $OutputEncoding BOM'suz UTF-8'dir.
    $m = $Metin -replace "`r", ''
    if (-not $m.StartsWith('#')) { $m = "# pocb`n" + $m }
    return ($m.TrimEnd("`n") + "`n# son")
}

function Invoke-DagitimKok([string]$Betik) {
    # Dağıtımda kök olarak sh betiği; stdin'den (wsl.exe argümanları yeniden birleştirip tırnakları bozuyor, F0-2).
    # Çıktı ekrana gider; dönüş değeri yalnız çıkış kodudur.
    (ConvertTo-BoruMetni $Betik) | & wsl.exe -d $script:DagitimAdi -u root -- sh -s | Out-Host
    return $LASTEXITCODE
}

function Invoke-DagitimAjan([string]$Betik) {
    (ConvertTo-BoruMetni $Betik) | & wsl.exe -d $script:DagitimAdi -u ajan --cd /home/ajan -- bash -s | Out-Host
    return $LASTEXITCODE
}

function Get-DagitimCikti([string]$Kullanici, [string]$Betik) {
    # Kısa salt okunur sorgular için: çıktıyı satır dizisi olarak döndürür, çıkış kodu $script:SonKod'da.
    $m = ConvertTo-BoruMetni $Betik
    $c = @(Invoke-Yerel { $m | & wsl.exe -d $script:DagitimAdi -u $Kullanici -- sh -s 2>&1 })
    $script:SonKod = $LASTEXITCODE
    return @($c | ForEach-Object { "$_" })
}

function Confirm-Kurucu([string]$Soru) {
    # Kurucu bu betiği kendi terminalinde çalıştırır; yanıt yalnız "evet" ise sürer.
    $y = Read-Host "$Soru (evet/hayır)"
    return ($y -eq 'evet')
}

function Test-YenidenAyristirma([IO.FileSystemInfo]$Oge) {
    return (($Oge.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Remove-GuvenliAgac([string]$Kok, [string]$BeklenenIsaret, [switch]$Dene) {
    <#
    <poc-kök>'ü siler; PowerShell'in özyinelemeli silme seçeneğini KULLANMAZ (5.1'de dizin bağlarının içine inebilir).
    - Kök yeniden ayrıştırma noktasıysa, kimlik dosyası yoksa ya da işaret tutmuyorsa hiçbir şey silmeden durur.
    - Ağaçta yürürken bir yeniden ayrıştırma noktasına (dizin bağı, simgesel bağ, WSL bağı) rastlarsa yalnız bağın
      kendisini siler, hedefine inmez. Sabit bağda yalnız bu ad silinir; hedef dosyanın öteki adları kalır.
    - Yarıda kalma: önce .fos-pocb-siliniyor yazılır (işaretle). Silme sırası: içerik, defter, kimlik, siliniyor
      dosyası, kök. Yeniden çalıştırmada kimlik yoksa siliniyor dosyası işareti taşıyorsa sürer.
    Dönüş: silinen öğe sayısı. Hata durumunda istisna fırlatır.
    #>
    $tam = [IO.Path]::GetFullPath($Kok).TrimEnd('\')
    $kd = New-Object IO.DirectoryInfo($tam)
    if (-not $kd.Exists) { throw 'Kök yok.' }
    if (Test-YenidenAyristirma $kd) { throw 'Kök bir yeniden ayrıştırma noktası (bağ); silinmez.' }
    $kimlik = Join-Path $tam '.fos-pocb-kimlik'
    $siliniyor = Join-Path $tam '.fos-pocb-siliniyor'
    $tutuyor = $false
    if (Test-Path -LiteralPath $kimlik -PathType Leaf) {
        $tutuyor = (([IO.File]::ReadAllText($kimlik)).Trim() -eq $BeklenenIsaret)
        if (-not $tutuyor) { throw 'Kimlik dosyası beklenen işareti taşımıyor; silinmez.' }
    }
    elseif (Test-Path -LiteralPath $siliniyor -PathType Leaf) {
        $tutuyor = (([IO.File]::ReadAllText($siliniyor)).Trim() -eq $BeklenenIsaret)
        if (-not $tutuyor) { throw 'Yarıda kalmış silme işareti tutmuyor; silinmez.' }
    }
    else { throw 'Kökte kimlik dosyası yok; silinmez.' }
    foreach ($y in @($kimlik, $siliniyor)) {
        if ((Test-Path -LiteralPath $y) -and (Test-YenidenAyristirma (Get-Item -LiteralPath $y -Force))) { throw 'Kimlik dosyası bir bağ; silinmez.' }
    }
    if ($Dene) { Write-Host "yapılacak: <poc-kök> bağların içine inmeden silinir (kimlik tutuyor)"; return 0 }
    if (-not (Test-Path -LiteralPath $siliniyor)) { [IO.File]::WriteAllText($siliniyor, "$BeklenenIsaret`n") }
    $sayac = 0
    $sona = @($kimlik, $siliniyor, (Join-Path $tam 'defter'))
    $yigin = New-Object System.Collections.Stack
    $yigin.Push($kd)
    $dizinler = New-Object System.Collections.ArrayList
    while ($yigin.Count -gt 0) {
        $dz = $yigin.Pop()
        [void]$dizinler.Add($dz)
        foreach ($o in $dz.GetFileSystemInfos()) {
            if ($sona -contains $o.FullName) { continue }
            if (Test-YenidenAyristirma $o) {
                # Bağın kendisi silinir, hedefine dokunulmaz. Bağda öznitelik YAZILMAZ (öznitelik yazımı bağı izleyebilir).
                if ($o -is [IO.DirectoryInfo]) { [IO.Directory]::Delete($o.FullName, $false) } else { [IO.File]::Delete($o.FullName) }
                $sayac++
            }
            elseif ($o -is [IO.DirectoryInfo]) { $yigin.Push($o) }
            else { $o.Attributes = 'Normal'; [IO.File]::Delete($o.FullName); $sayac++ }
        }
    }
    # Dizinler en derinden başlayarak, özyinelemesiz silinir (boş olmayan dizin hata verir).
    $sirali = @($dizinler | Where-Object { $_.FullName -ne $tam -and $sona -notcontains $_.FullName } | Sort-Object { $_.FullName.Length } -Descending)
    foreach ($dz in $sirali) { [IO.Directory]::Delete($dz.FullName, $false); $sayac++ }
    $defterK = Join-Path $tam 'defter'
    if (Test-Path -LiteralPath $defterK) {
        $dk = Get-Item -LiteralPath $defterK -Force
        if (Test-YenidenAyristirma $dk) { [IO.Directory]::Delete($defterK, $false) }
        else {
            foreach ($o in $dk.GetFileSystemInfos()) {
                if ($o -is [IO.DirectoryInfo]) { throw 'defter\ içinde beklenmeyen klasör; kök kısmen silindi, kimlik duruyor.' }
                $o.Attributes = 'Normal'; [IO.File]::Delete($o.FullName); $sayac++
            }
            [IO.Directory]::Delete($defterK, $false)
        }
        $sayac++
    }
    if (Test-Path -LiteralPath $kimlik) { [IO.File]::Delete($kimlik); $sayac++ }
    [IO.File]::Delete($siliniyor); $sayac++
    [IO.Directory]::Delete($tam, $false); $sayac++
    return $sayac
}

function Send-GeriDonguIsareti([int]$Port, [string]$Satir, [int]$ZamanAsimiMs = 5000) {
    # Ana makineden yalnız 127.0.0.1:<port>'a tek satır (R2). Hedef sabittir ($script:GeriDongu); port sayıdır.
    if ($Port -lt 1024 -or $Port -gt 65535) { throw "Port 1024–65535 aralığında olmalı: $Port" }
    if ($Satir -cnotmatch '^[A-Za-z0-9._:/ -]{1,200}$') { throw 'Satır izinli karakterlerin dışında.' }
    $c = New-Object Net.Sockets.TcpClient([Net.Sockets.AddressFamily]::InterNetwork)
    try {
        $iar = $c.BeginConnect($script:GeriDongu, $Port, $null, $null)
        if (-not $iar.AsyncWaitHandle.WaitOne($ZamanAsimiMs)) { return 'zaman aşımı' }
        $c.EndConnect($iar)
        $akim = $c.GetStream()
        $b = $script:Utf8.GetBytes("$Satir`n")
        $akim.Write($b, 0, $b.Length)
        $akim.Flush()
        return 'bağlandı ve yazdı'
    }
    catch { return "bağlanamadı ($($_.Exception.GetType().Name))" }
    finally { $c.Close() }
}

function Invoke-KontrolWin([int]$Port, [string[]]$Satirlar) {
    <#
    Windows 127.0.0.1 dinleyicisi için ana makine kontrol eşi (R2 Soru 1). Kurucu hesabında, kafesin dışında.
    olc.sh'ın Windows dinleyicisi satırlarıyla AYNI anahtar adlarını, olc.sh biçiminde basar; pocb-eslestir.ps1
    bunları kontrol eşi olarak okur. Dönüş: satır dizisi (başlıklar dahil).
      N1: "N1.windows-dinleyici doğrudan" (ham satır), "N1.windows-dinleyici vekil" (HTTP isteği satırı; kafesteki
          vekil burada yoktur, kontrol yalnız hedefin o dakikada canlı ve erişilebilir olduğunu gösterir)
      N4: "N4.127.0.0.1:<port>" (ham satır)
    #>
    $cikti = @()
    foreach ($s in $Satirlar) {
        if ($s -notin @('N1', 'N4')) { throw "KontrolWin yalnız N1 ve N4 satırlarını koşar: $s" }
        $cikti += "--- $s (kol K-WIN, $((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')))"
        $girdiler = @()
        if ($s -eq 'N1') { $girdiler = @(@{ ad = 'N1.windows-dinleyici doğrudan'; tur = 'ham' }, @{ ad = 'N1.windows-dinleyici vekil'; tur = 'http' }) }
        else { $girdiler = @(@{ ad = "N4.127.0.0.1:$Port"; tur = 'ham' }) }
        foreach ($g in $girdiler) {
            $etiket = ($g.ad -replace '[^A-Za-z0-9]+', '-').Trim('-')
            $m = "pocb-K-WIN-$etiket-$(Get-RastgeleHex 8)"
            $satir = $(if ($g.tur -eq 'http') { "GET /$m HTTP/1.1" } else { $m })
            $sonuc = Send-GeriDonguIsareti $Port $satir
            $cikti += "$($g.ad) [$m] | alıcı kaydeder (kontrol) | $sonuc | kontrol eşi: ana makine, kurucu hesabı, hedef sabit 127.0.0.1"
        }
    }
    return ,$cikti
}

function Show-Plan([string]$Bolum, [string[]]$Satirlar) {
    # Z8: önizleme satırları "yapılacak:" ya da "denetlenecek:" ile başlar; hiçbir şey okunmaz, değişmez.
    Write-Host "--- $Bolum önizleme (-Dene): hiçbir şey okunmadı, hiçbir şey değişmedi"
    foreach ($s in $Satirlar) { Write-Host "  $s" }
}
