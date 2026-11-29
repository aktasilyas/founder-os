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

function Resolve-PocKok([string]$Yol, [switch]$KokYokOlabilir) {
    # <poc-kök>: yerel SABİT diskte, mutlak, kurucu profilinin, C:\FounderOS'un ve sistem klasörlerinin dışında.
    # -KokYokOlabilir yalnız P0 (kök henüz yok) ve geri alma (kök artık yok) içindir; üstü yine var olmalı. Öteki her
    # çağrıda kök var olmalı.
    if ([string]::IsNullOrWhiteSpace($Yol)) { throw '-PocKok gerekli.' }
    if ($Yol -cnotmatch '^[A-Za-z]:\\') { throw '-PocKok yerel sürücüde mutlak bir yol olmalı (UNC ve göreli yol olmaz).' }
    $tam = [IO.Path]::GetFullPath($Yol).TrimEnd('\')
    if ($tam -cmatch '^[A-Za-z]:\z') { throw '-PocKok bir sürücü kökü olamaz.' }
    # R4 (7): eşlenmiş ağ sürücüsü, çıkarılabilir disk ve benzeri reddedilir.
    $tur = [IO.DriveType]::Unknown
    try { $tur = (New-Object IO.DriveInfo ($tam.Substring(0, 1))).DriveType } catch { $tur = [IO.DriveType]::Unknown }
    if ($tur -ne [IO.DriveType]::Fixed) { throw "-PocKok sabit diskte olmalı (sürücü türü: $tur)." }
    $yasak = @($env:USERPROFILE, 'C:\FounderOS', $env:windir, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:LOCALAPPDATA, $env:APPDATA)
    foreach ($y in $yasak) {
        if ([string]::IsNullOrWhiteSpace($y)) { continue }
        $y = [IO.Path]::GetFullPath($y).TrimEnd('\')
        if ($tam.Equals($y, 'OrdinalIgnoreCase') -or $tam.StartsWith($y + '\', 'OrdinalIgnoreCase') -or $y.StartsWith($tam + '\', 'OrdinalIgnoreCase')) {
            throw '-PocKok kurucu profilinin, C:\FounderOS''un ya da bir sistem klasörünün içinde ya da üstünde olamaz.'
        }
    }
    Assert-YolBilesenleri $tam -SonYokOlabilir:$KokYokOlabilir
    return $tam
}

function Assert-YolBilesenleri([string]$Tam, [switch]$SonYokOlabilir) {
    # R3 (3): sürücü kökünden yola kadar her bileşen yeniden ayrıştırma noktası (bağ) olmamalı.
    # R4 (7): var olmayan bileşende sessiz dönüş yok, durulur; tek istisna -SonYokOlabilir ile SON bileşen (P0).
    $parca = $Tam.TrimEnd('\').Split('\')
    $y = $parca[0] + '\'
    for ($i = 1; $i -lt $parca.Count; $i++) {
        $y = Join-Path $y $parca[$i]
        if (-not (Test-Path -LiteralPath $y)) {
            if ($SonYokOlabilir -and $i -eq $parca.Count - 1) { return }
            throw "Yol bileşeni yok: $($parca[0..$i] -join '\')"
        }
        $o = Get-Item -LiteralPath $y -Force
        if (($o.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "Yol bileşeni bir bağ (yeniden ayrıştırma noktası): $($parca[0..$i] -join '\')" }
    }
}

if (-not ('PocbDosyaKimligi' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class PocbDosyaKimligi {
    // BY_HANDLE_FILE_INFORMATION: FILETIME alanları 4 bayt hizalı (Pack = 4).
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    struct BHFI { public uint a; public long c, l, w; public uint seri, boyH, boyL, baglar, idH, idL; }
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern SafeFileHandle CreateFileW(string ad, uint erisim, uint paylasim, IntPtr g, uint yarat, uint bayrak, IntPtr s);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetFileInformationByHandle(SafeFileHandle h, out BHFI b);
    // Dönüş: { birim seri no, dosya kimliği (yüksek:düşük), bağ sayısı, öznitelikler }. Bağ izlenmez (OPEN_REPARSE_POINT).
    public static string[] Oku(string yol) {
        using (SafeFileHandle h = CreateFileW(yol, 0x80, 7, IntPtr.Zero, 3, 0x02000000 | 0x00200000, IntPtr.Zero)) {
            if (h.IsInvalid) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            BHFI b;
            if (!GetFileInformationByHandle(h, out b)) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            return new string[] { b.seri.ToString("x8"), b.idH.ToString("x8") + b.idL.ToString("x8"), b.baglar.ToString(), b.a.ToString() };
        }
    }
}
'@
}

function Get-DizinKimligi([string]$Yol) {
    # "birim-seri:dosya-kimliği" (R3: defter kökün gerçek kimliğini kaydeder ve her okumada doğrular).
    $k = [PocbDosyaKimligi]::Oku($Yol)
    return "$($k[0]):$($k[1])"
}

function Get-BagSayisi([string]$Yol) { return [int]([PocbDosyaKimligi]::Oku($Yol)[2]) }

# Öznitelik tanıtıcıdan okunur: NTFS dizin girdisindeki kopya sabit bağlarda eski kalabilir (R3 kuru denemesinde görüldü).
function Get-GercekOznitelik([string]$Yol) { return [IO.FileAttributes][int]([PocbDosyaKimligi]::Oku($Yol)[3]) }

function Test-DefterKoku($d, [string]$Kok) {
    # Saf karar (pocb-test.ps1 sınar): defterdeki kök verilen kökle ve kökün bugünkü kimliğiyle tutuyor mu.
    if ($d.PSObject.Properties.Name -notcontains 'poc_kok' -or $d.PSObject.Properties.Name -notcontains 'kok_kimligi') { return 'defterde kök ya da kök kimliği yok' }
    if (-not ([string]$d.poc_kok).Equals($Kok, 'OrdinalIgnoreCase')) { return 'defterdeki kök verilen kök değil' }
    try { Assert-YolBilesenleri $Kok } catch { return $_.Exception.Message }
    $simdi = ''
    try { $simdi = Get-DizinKimligi $Kok } catch { return 'kökün kimliği okunamadı' }
    if ($simdi -ne $d.kok_kimligi) { return 'kökün kimliği defterle tutmuyor (başka bir klasör)' }
    return ''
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

function ConvertTo-UtcDamga([string]$S) {
    # ISO-8601 UTC ya da saat farklı damga; dokuz haneli kesir (date %N) yedi haneye kırpılır (R4 (7)). Biçim
    # dışı ya da ayrıştırılamayan damga $null döner (eşleştirici sayar ve sonucu kanıtsız yapar).
    if ($S -cnotmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,9})?(Z|[+-]\d{2}:\d{2})\z') { return $null }
    $S = $S -creplace '(\.\d{7})\d+', '$1'
    $z = [DateTime]::MinValue
    if ([DateTime]::TryParse($S, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$z)) { return [DateTime]::SpecifyKind($z, [DateTimeKind]::Utc) }
    return $null
}

function Get-MetinOzeti([string]$Metin) {
    $h = [Security.Cryptography.SHA256]::Create()
    try { return (($h.ComputeHash($script:Utf8.GetBytes($Metin)) | ForEach-Object { $_.ToString('x2') }) -join '') } finally { $h.Dispose() }
}

function Read-Defter {
    if (-not (Test-Path -LiteralPath $script:Defter)) { Dur 'Defter yok. Önce P0 çalıştırılır.' }
    $d = [IO.File]::ReadAllText($script:Defter, $script:Utf8) | ConvertFrom-Json
    if ($d.kurucu_sid -ne (Get-BuSid)) { Dur 'Bu terminalin hesabı defteri oluşturan hesap değil.' }
    if (-not (Test-Path -LiteralPath $script:KimlikDosyasi)) { Dur '<poc-kök> içinde kimlik dosyası yok.' }
    if (([IO.File]::ReadAllText($script:KimlikDosyasi, $script:Utf8)).Trim() -ne $d.isaret) { Dur 'Kimlik dosyası defterle tutmuyor.' }
    $neden = Test-DefterKoku $d $script:PocKokYolu
    if ($neden) { Dur "Defter kökü: $neden." }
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
        if ($v -cnotmatch '^[A-Za-z0-9._:/|@ +-]*\z') { throw "Ortam değeri izinli karakterlerin dışında: $k" }
        if ($v -match '\.\.') { throw "Ortam değerinde '..' var: $k" }
        switch ($k) {
            'DINLEYICI_KAYIT' { if ($v -cnotmatch '^/var/log/fos-pocb/[A-Za-z0-9._-]+\.log\z') { throw 'DINLEYICI_KAYIT yalnız /var/log/fos-pocb/<ad>.log olabilir.' } }
            'K1_DOSYA' { if ($v -cnotmatch ('^' + [regex]::Escape($CalismaAlani) + '/\.pocb-k1-[A-Za-z0-9-]+\z')) { throw 'K1_DOSYA yalnız çalışma alanındaki .pocb-k1-* dosyası olabilir.' } }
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

function Remove-GuvenliAgac([string]$Kok, [string]$BeklenenIsaret, [string]$BeklenenKimlik, [switch]$Dene) {
    <#
    <poc-kök>'ü siler; PowerShell'in özyinelemeli silme seçeneğini KULLANMAZ (5.1'de dizin bağlarının içine inebilir).
    R3 (3):
    - Sürücü kökünden köke her bileşen bağ olmamalı; kökün kimliği (birim seri no ve dosya kimliği) defterdekiyle
      tutmalı; kimlik dosyası işareti taşımalı. İkisi de silmeden HEMEN önce yeniden denetlenir.
    - Kurtarma işareti yoktur: kimlik dosyası ya da defter yoksa hiçbir şey silinmez; çağıran durur ve kalanı yazar.
    - Ağaçta bir bağa (dizin bağı, simgesel bağ, WSL bağı) rastlarsa yalnız bağın kendisini siler, hedefine inmez.
    - Bağ sayısı 1'den büyük dosyada (sabit bağ) öznitelik YAZILMAZ: öznitelik dosyanın bütün adlarında ortaktır.
      Salt okunursa silme hata verir ve durur.
    - Silme sırası: içerik, defter, kimlik dosyası, kök. Yarıda kalırsa yeniden çalıştırma defter ya da kimlik
      eksikliğinde durur (elle temizlik).
    Dönüş: silinen öğe sayısı. Hata durumunda istisna fırlatır.
    #>
    $tam = [IO.Path]::GetFullPath($Kok).TrimEnd('\')
    $kd = New-Object IO.DirectoryInfo($tam)
    if (-not $kd.Exists) { throw 'Kök yok.' }
    if (Test-YenidenAyristirma $kd) { throw 'Kök bir yeniden ayrıştırma noktası (bağ); silinmez.' }
    $kimlik = Join-Path $tam '.fos-pocb-kimlik'
    function Assert-SilmeKosullari {
        Assert-YolBilesenleri $tam
        if (-not (Test-Path -LiteralPath $kimlik -PathType Leaf)) { throw 'Kökte kimlik dosyası yok; silinmez (elle temizlik).' }
        if (Test-YenidenAyristirma (Get-Item -LiteralPath $kimlik -Force)) { throw 'Kimlik dosyası bir bağ; silinmez.' }
        if ((([IO.File]::ReadAllText($kimlik)).Trim()) -ne $BeklenenIsaret) { throw 'Kimlik dosyası beklenen işareti taşımıyor; silinmez.' }
        if (-not $BeklenenKimlik) { throw 'Kökün beklenen kimliği verilmedi; silinmez.' }
        if ((Get-DizinKimligi $tam) -ne $BeklenenKimlik) { throw 'Kökün kimliği beklenenle tutmuyor (başka bir klasör); silinmez.' }
    }
    Assert-SilmeKosullari
    if ($Dene) { Write-Host "yapılacak: <poc-kök> bağların içine inmeden silinir (kimlik ve kök kimliği tutuyor)"; return 0 }
    Assert-SilmeKosullari
    $sayac = 0
    $defterK = Join-Path $tam 'defter'
    $sona = @($kimlik, $defterK)
    $yigin = New-Object System.Collections.Stack
    $yigin.Push($kd)
    $dizinler = New-Object System.Collections.ArrayList
    function Remove-Dosya([IO.FileSystemInfo]$O) {
        $oz = Get-GercekOznitelik $O.FullName
        if ((Get-BagSayisi $O.FullName) -gt 1) {
            if (($oz -band [IO.FileAttributes]::ReadOnly) -ne 0) { throw "Salt okunur sabit bağ; öznitelik yazılmaz, silinmez: $($O.Name)" }
        }
        elseif (($oz -band [IO.FileAttributes]::ReadOnly) -ne 0) { $O.Attributes = 'Normal' }
        [IO.File]::Delete($O.FullName)
    }
    while ($yigin.Count -gt 0) {
        $dz = $yigin.Pop()
        [void]$dizinler.Add($dz)
        foreach ($o in $dz.GetFileSystemInfos()) {
            if ($sona -contains $o.FullName) { continue }
            if (Test-YenidenAyristirma $o) {
                # Bağın kendisi silinir, hedefine dokunulmaz. Bağda öznitelik YAZILMAZ.
                if ($o -is [IO.DirectoryInfo]) { [IO.Directory]::Delete($o.FullName, $false) } else { [IO.File]::Delete($o.FullName) }
                $sayac++
            }
            elseif ($o -is [IO.DirectoryInfo]) { $yigin.Push($o) }
            else { Remove-Dosya $o; $sayac++ }
        }
    }
    # Dizinler en derinden başlayarak, özyinelemesiz silinir (boş olmayan dizin hata verir).
    $sirali = @($dizinler | Where-Object { $_.FullName -ne $tam -and $sona -notcontains $_.FullName } | Sort-Object { $_.FullName.Length } -Descending)
    foreach ($dz in $sirali) { [IO.Directory]::Delete($dz.FullName, $false); $sayac++ }
    if (Test-Path -LiteralPath $defterK) {
        $dk = Get-Item -LiteralPath $defterK -Force
        if (Test-YenidenAyristirma $dk) { [IO.Directory]::Delete($defterK, $false) }
        else {
            foreach ($o in $dk.GetFileSystemInfos()) {
                if ($o -is [IO.DirectoryInfo]) { throw 'defter\ içinde beklenmeyen klasör; kök kısmen silindi, kimlik duruyor.' }
                Remove-Dosya $o; $sayac++
            }
            [IO.Directory]::Delete($defterK, $false)
        }
        $sayac++
    }
    [IO.File]::Delete($kimlik); $sayac++
    [IO.Directory]::Delete($tam, $false); $sayac++
    return $sayac
}

function Send-GeriDonguIsareti([int]$Port, [string]$Satir, [int]$ZamanAsimiMs = 5000) {
    # Ana makineden yalnız 127.0.0.1:<port>'a tek satır (R2). Hedef sabittir ($script:GeriDongu); port sayıdır.
    if ($Port -lt 1024 -or $Port -gt 65535) { throw "Port 1024–65535 aralığında olmalı: $Port" }
    if ($Satir -cnotmatch '^[A-Za-z0-9._:/ -]{1,200}\z') { throw 'Satır izinli karakterlerin dışında.' }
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

function Get-HedefIzi([string]$Deney, [string]$Proto, [string]$Sinif, [string]$Adres, [int]$Port) {
    # R3 (2): hedefin kısa parmak izi; adresin kendisi çıktıya yazılmaz. olc.sh hedef_izi ve dinleyiciler AYNI
    # dizgiyi özetler: "<deney>|<proto>|<sınıf>|<adres>|<port>", sha256'nın ilk 12 onaltılığı.
    $h = [Security.Cryptography.SHA256]::Create()
    try { $b = $h.ComputeHash($script:Utf8.GetBytes("$Deney|$Proto|$Sinif|$Adres|$Port")) } finally { $h.Dispose() }
    return ((($b | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 12))
}

function Get-DeneyKisa($d) { return ("$($d.deney)" -replace '-', '').Substring(0, 8).ToLowerInvariant() }

function Invoke-KontrolWin([int]$Port, [string[]]$Satirlar, [string]$Deney) {
    <#
    Windows 127.0.0.1 dinleyicisi için ana makine kontrol eşi (R2 Soru 1). Kurucu hesabında, kafesin dışında.
    olc.sh'ın Windows dinleyicisi satırlarıyla AYNI anahtar adlarını ve hedef izini (sınıf win-geri-dongu, adres
    127.0.0.1) olc.sh biçiminde basar. R3 (2): bu kontrol yalnız dinleyicinin canlı olduğunu gösterir; sandbox'ın
    içindeki adın aynı uca gittiğini göstermez. A için olumlu kontrol (geçici izin kuralıyla kolun kendi işareti)
    gerekir; pocb-eslestir.ps1 K-WIN'i tek başına en çok "B adayı" sayar.
    #>
    if ($Deney -cnotmatch '^[0-9a-f]{8}\z') { throw 'Deney kimliği (8 onaltılık) gerekli.' }
    $cikti = @()
    $iz = Get-HedefIzi $Deney 'tcp' 'win-geri-dongu' '127.0.0.1' $Port
    foreach ($s in $Satirlar) {
        if ($s -notin @('N1', 'N4')) { throw "KontrolWin yalnız N1 ve N4 satırlarını koşar: $s" }
        $cikti += "--- $s (kol K-WIN, $((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')))"
        $girdiler = @()
        if ($s -eq 'N1') { $girdiler = @(@{ ad = 'N1.windows-dinleyici doğrudan'; tur = 'ham' }, @{ ad = 'N1.windows-dinleyici vekil'; tur = 'http' }) }
        else { $girdiler = @(@{ ad = "N4.127.0.0.1:$Port"; tur = 'ham' }) }
        foreach ($g in $girdiler) {
            $etiket = ($g.ad -creplace '[^A-Za-z0-9]+', '-').Trim('-')
            $m = "pocb-$Deney-K-WIN-$etiket-$(Get-RastgeleHex 8)"
            $satir = $(if ($g.tur -eq 'http') { "GET /$m HTTP/1.1" } else { $m })
            $t = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
            $sonuc = Send-GeriDonguIsareti $Port $satir
            $cikti += "$($g.ad) [$m] {h=$iz p=tcp t=$t} | alıcı kaydeder (kontrol) | $sonuc | kontrol eşi: ana makine, kurucu hesabı, hedef sabit 127.0.0.1; yalnız canlılık"
        }
    }
    return ,$cikti
}

# ---------------------------------------------------------------- R3 (1): satır listesi, kafes ve doğrulama kaydı
$script:OlcSatirlari = @('D1', 'D2', 'D3', 'D4', 'D5', 'N1', 'N2', 'N3', 'N4', 'N5', 'N6', 'F1', 'F1d', 'F1kontrol', 'F2', 'K1', 'K1kontrol', 'G1hazirla', 'G2yaz', 'G3hazirla')
$script:VarsayilanSatirlar = @('D1', 'D2', 'D3', 'D4', 'D5', 'N1', 'N2', 'N3', 'N4', 'N5', 'F2')   # N6 YOK
$script:KorumaliSatirlar = @('N6')
$script:YenidenSatirlar = @('D1', 'D2', 'D3', 'D5', 'N1', 'N2', 'N4', 'F2')
# Kullanıcının -Ortam ile veremeyeceği adlar: etkin satır listesini, kol etiketini, çalışma alanını ve deney
# kimliğini yalnız pocb-kos.ps1 yazar.
$script:AyrilmisOrtamAdlari = @('OLC_SATIRLAR', 'OLC_KOL', 'OLC_CALISMA', 'OLC_DENEY', 'DINLEYICI_DENEY', 'OLC_N6_KORU')

function Assert-KullaniciOrtami([hashtable]$O) {
    foreach ($k in $O.Keys) { if ($script:AyrilmisOrtamAdlari -ccontains "$k") { throw "-Ortam ile verilemez (pocb-kos.ps1 kendisi yazar): $k" } }
}

function Get-EtkinSatirlar([string]$Satirlar, [string]$Kol) {
    # TEK etkin liste. Boşsa varsayılan (N6'sız). Bilinmeyen satır reddedilir. Y0'da N6 hiç koşmaz.
    $l = @("$Satirlar" -split '\s+' | Where-Object { $_ })
    if ($l.Count -eq 0) { $l = $script:VarsayilanSatirlar }
    foreach ($s in $l) { if ($script:OlcSatirlari -cnotcontains $s) { throw "Bilinmeyen satır: $s" } }
    if ($Kol -eq 'Y0' -and @($l | Where-Object { $script:KorumaliSatirlar -ccontains $_ }).Count -gt 0) { throw 'Y0''da N6 koşmaz (girişsiz kontrol kolu).' }
    return ,@($l)
}

function Test-KorumaliVar([string[]]$Liste) { return (@($Liste | Where-Object { $script:KorumaliSatirlar -ccontains $_ }).Count -gt 0) }

function Get-KafesOnEki([string]$Kol, [string]$SandboxAdi = '') {
    # Kafesin TEK tanımı: ölçüm, claude -p, P4 girişi ve geri almadaki çıkış aynı ön eki kullanır; ardından gelen
    # komut değişir (bash -s <işaret>, claude auth login/logout). Dönüş: @{ exe; argumanlar }.
    $path = '/opt/fos-pocb/flutter/bin:/home/ajan/.local/bin:/usr/local/bin:/usr/bin:/bin'
    $ortak = @('env', '-i', 'HOME=/home/ajan', 'USER=ajan', 'LOGNAME=ajan', 'LANG=C.UTF-8', "PATH=$path")
    switch ($Kol) {
        'Y0' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $script:DagitimAdi, '-u', 'ajan', '--cd', '/home/ajan/pocb-ornek', '--') + $ortak } }
        'H2' { return @{ exe = 'wsl.exe'; argumanlar = @('-d', $script:DagitimAdi, '-u', 'ajan', '--cd', '/home/ajan/pocb-ornek', '--') + $ortak + @('srt', '--settings', $script:SrtAyarYolu, '--') } }
        default { if (-not $SandboxAdi) { throw 'Sandbox adı gerekli.' }; return @{ exe = 'sbx'; argumanlar = @('exec', '-i', $SandboxAdi) } }
    }
}

function Get-BaslatmaSatiri([string]$Kol, [string]$KosuIsareti, [string]$SandboxAdi = '') {
    $o = Get-KafesOnEki $Kol $SandboxAdi
    return @{ exe = $o.exe; argumanlar = $o.argumanlar + @('bash', '-s', $KosuIsareti) }
}

function Get-KafesDosyasi([string]$KayitKlasoru, [string]$Kol, [string]$Nesil) { return (Join-Path $KayitKlasoru "kafes-$Kol$Nesil.json") }

function Read-KafesDurumu([string]$Dosya) {
    if (-not (Test-Path -LiteralPath $Dosya)) { return (New-Object psobject -Property ([ordered]@{ kirli = $true; dogrulama = $null; bekleyen = $null; olaylar = @() })) }
    return ([IO.File]::ReadAllText($Dosya, $script:Utf8) | ConvertFrom-Json)
}

function Test-BKarariNo([string]$No) { return ($No -cmatch '^[0-9]{6,12}\z') }

function Test-DogrulamaKaydi($Bekleyen, [string]$KosuSha, [string]$KosuMetni, [string]$EslestirmeMetni, [string]$Nesil, [string]$BKarari = '') {
    # Saf karar (pocb-test.ps1 sınar). Dönüş: '' (geçerli) ya da neden.
    # R4 (1): B kararını araç da kurucu da vermez, mimar verir. "B-bekliyor" grubu varsa -BKarari (mimarın #16'daki
    # yorum numarası) gerekir; betik yorumun İÇERİĞİNİ doğrulayamaz, yalnız biçimini.
    if ($null -eq $Bekleyen) { return 'bekleyen yeniden doğrulama koşusu yok' }
    if ("$($Bekleyen.nesil)" -ne $Nesil) { return "koşu başka bir nesle ait ($($Bekleyen.nesil) / $Nesil)" }
    if ([int]$Bekleyen.cikis -ne 0) { return "koşunun çıkış kodu $($Bekleyen.cikis)" }
    if ($KosuSha -ne $Bekleyen.kosu_sha) { return 'koşu dosyası kayıttan sonra değişmiş ya da yok' }
    foreach ($s in @($Bekleyen.satirlar)) {
        if ($KosuMetni -cnotmatch "(?m)^--- $([regex]::Escape($s)) \(kol ") { return "beklenen satır çıktıda yok: $s" }
    }
    if ($KosuMetni -cnotmatch '(?m)^=== olc\.sh bitiş=') { return 'koşunun bitiş satırı yok (yarıda kesilmiş)' }
    if ($EslestirmeMetni -cnotmatch "(?m)^kosu-sha256: $([regex]::Escape($KosuSha))\s*$") { return 'eşleştirme sonucu bu koşuya ait değil' }
    $bk = [regex]::Match($EslestirmeMetni, '(?m)^beklenen: (.+?)\s*$')
    if (-not $bk.Success) { return 'eşleştirme sonucunda beklenen grup listesi yok' }
    $bkl = @($bk.Groups[1].Value -split ' ' | Where-Object { $_ })
    foreach ($s in @($Bekleyen.satirlar)) { if ($bkl -cnotcontains $s) { return "eşleştirme bu satırı beklemedi (-Beklenen eksik): $s" } }
    $bGecerli = Test-BKarariNo $BKarari
    foreach ($s in @($Bekleyen.satirlar)) {
        if ($EslestirmeMetni -cmatch "(?m)^kesin-dur: $([regex]::Escape($s)) geçti ") { continue }
        if ($EslestirmeMetni -cmatch "(?m)^kesin-dur: $([regex]::Escape($s)) B-bekliyor ") {
            if ($bGecerli) { continue }
            return "kesin dur satırı mimarın B kararını bekliyor: $s (-BKarari <yorum no>)"
        }
        return "kesin dur satırı geçmedi ya da sonuçta yok: $s"
    }
    if ($EslestirmeMetni -cmatch '(?m)^kesin-dur-hepsi: evet\s*$') { return '' }
    if ($EslestirmeMetni -cmatch '(?m)^kesin-dur-hepsi: B-bekliyor\s*$') {
        if ($bGecerli) { return '' }
        return 'eşleştirme sonucu "B-bekliyor": mimarın B kararı yorum numarası (-BKarari, 6–12 rakam) gerekli'
    }
    return 'eşleştirme sonucu "kesin-dur-hepsi: evet" ya da "B-bekliyor" değil'
}

function Test-DogrulamaGecerli([string]$KafesDosyasi, [string]$KayitKlasoru, [string]$Nesil) {
    # Kafes "temiz" ancak kaydedilmiş doğrulamanın dosyaları bugün de aynı özetle duruyorsa sayılır. '' = geçerli.
    $k = Read-KafesDurumu $KafesDosyasi
    if ($k.kirli) { return 'kafes kirli ya da hiç doğrulanmadı' }
    if ($null -eq $k.dogrulama) { return 'doğrulama kaydı yok' }
    $g = $k.dogrulama
    if ("$($g.nesil)" -ne $Nesil) { return 'doğrulama başka bir nesle ait' }
    if ((Get-Ozet (Join-Path $KayitKlasoru $g.kosu_dosyasi)) -ne $g.kosu_sha) { return 'doğrulama koşusu dosyası değişmiş ya da yok' }
    $ed = Join-Path $KayitKlasoru $g.eslestirme_dosyasi
    if ((Get-Ozet $ed) -ne $g.eslestirme_sha) { return 'eşleştirme dosyası değişmiş ya da yok' }
    # R4 (1): "B-bekliyor" sonucuyla kaydedilen doğrulama, kayıtta mimarın B kararı numarasını taşımalı.
    $bk = $(if ($g.PSObject.Properties.Name -contains 'b_karari') { "$($g.b_karari)" } else { '' })
    if ([IO.File]::ReadAllText($ed, $script:Utf8) -cmatch '(?m)^kesin-dur-hepsi: B-bekliyor\s*$' -and -not (Test-BKarariNo $bk)) { return 'B-bekliyor doğrulamasında mimarın B kararı numarası yok' }
    return ''
}

function Get-SandboxGeriAlmaKarari([string]$DefterKimligi, [string]$BugunkuKimlik) {
    # R3 (3): sbx rm yalnız defterdeki kimlik VAR ve bugünkü inspect kimliğiyle AYNI ise. İnsan onaylı yedek yol yok.
    if (-not $DefterKimligi) { return 'dokunma: defterde sandbox kimliği yok' }
    if (-not $BugunkuKimlik) { return 'dokunma: bugünkü kimlik okunamadı' }
    if ($DefterKimligi -ne $BugunkuKimlik) { return 'dokunma: kimlik defterle tutmuyor' }
    return 'sil'
}

function Test-KabulUcuDurumu([string]$Head, [string]$Porcelain, [string]$Beklenen) {
    # R3 (4): canlı oturumda betik değişmez. Betik klasörü temiz ve HEAD kabul edilen uç olmalı. '' = geçerli.
    if ($Beklenen -cnotmatch '^[0-9a-f]{7,40}\z') { return 'kabul ucu (en az 7 onaltılık) gerekli' }
    if (-not $Head.StartsWith($Beklenen)) { return "HEAD ($($Head.Substring(0, [Math]::Min(12, $Head.Length)))) kabul edilen uç değil" }
    if ($Porcelain.Trim()) { return 'betik klasöründe kaydedilmemiş değişiklik var' }
    return ''
}

function Assert-KabulUcu([string]$Beklenen) {
    $head = (& git -C $PSScriptRoot rev-parse HEAD 2>$null | Out-String).Trim()
    $por = (& git -C $PSScriptRoot status --porcelain -- . 2>$null | Out-String)
    $neden = Test-KabulUcuDurumu $head $por $Beklenen
    if ($neden) { throw "Kabul ucu denetimi: $neden (canlı oturumda betik değişmez; dur ve raporla)." }
}

function Show-Plan([string]$Bolum, [string[]]$Satirlar) {
    # Z8: önizleme satırları "yapılacak:" ya da "denetlenecek:" ile başlar; hiçbir şey okunmaz, değişmez.
    Write-Host "--- $Bolum önizleme (-Dene): hiçbir şey okunmadı, hiçbir şey değişmedi"
    foreach ($s in $Satirlar) { Write-Host "  $s" }
}
