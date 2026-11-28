#requires -Version 5.1
<#
F0-2b PoC-B kuru deneme (Görev 1 Step 5). Canlı sistem işlemi yapmaz:
  1. Bütün .ps1 dosyaları PowerShell ayrıştırıcısında 0 hata; .ps1 UTF-8 BOM'lu, .sh BOM'suz ve CR'siz.
  2. bash -n (yalnız -BashYolu verilirse; WSL'in bash.exe'si değil, Git Bash gibi yerel bir bash).
  3. Yasak komut araması (plan Task 1 Step 3 ve Global Constraints).
  4. pocb-sistem.ps1 -Dene her bölüm için ve pocb-geri-al.ps1 -Dene: girintili her satır "yapılacak:" ya da
     "denetlenecek:" ile başlar; -PocKok olarak verilen yol oluşmaz.
  5. -Denetim önce ve sonra aynı (salt okunur; -DenetimYok ile atlanır).
  6. Olumsuz testler: Resolve-PocKok ret durumları; Remove-GuvenliAgac: dizin bağı, sabit bağ, simgesel bağ
     (oluşturulabiliyorsa), yanlış işaret, kimliksiz kök, bağ olan kök, yarıda kalma, -Dene.
     Test ağacı %TEMP% altında açılır ve sonunda yine Remove-GuvenliAgac ile silinir.

Kullanım:
  .\pocb-test.ps1 [-BashYolu 'C:\Program Files\Git\bin\bash.exe'] [-KuruKok C:\FOS-POCB-KURU] [-DenetimYok]
#>
[CmdletBinding()]
param(
    [string]$BashYolu = '',
    [string]$KuruKok = 'C:\FOS-POCB-KURU',
    [switch]$DenetimYok
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
$ErrorActionPreference = 'Stop'
$script:Hatalar = 0
$script:Gecen = 0
function Test-Kosul([string]$Ad, [bool]$Kosul, [string]$Ayrinti = '') {
    if ($Kosul) { $script:Gecen++; Write-Host "  tamam  $Ad" }
    else { $script:Hatalar++; Write-Host "  HATA   $Ad $Ayrinti" -ForegroundColor Red }
}

$burasi = $PSScriptRoot
$ps1 = @(Get-ChildItem -LiteralPath $burasi -Filter '*.ps1' | Sort-Object Name)
$sh = @(Get-ChildItem -LiteralPath $burasi -Filter '*.sh' | Sort-Object Name)

Write-Host '--- 1. Ayrıştırma ve kodlama'
foreach ($f in $ps1) {
    $tokens = $null; $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errs)
    Test-Kosul "$($f.Name) ayrıştırma ($(@($errs).Count) hata)" (@($errs).Count -eq 0) (($errs | ForEach-Object { "$($_.Extent.StartLineNumber): $($_.Message)" }) -join '; ')
    $b = [IO.File]::ReadAllBytes($f.FullName)
    Test-Kosul "$($f.Name) UTF-8 BOM" ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
}
foreach ($f in $sh) {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    Test-Kosul "$($f.Name) BOM yok" (-not ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF))
    Test-Kosul "$($f.Name) CR yok" (-not ($b -contains 13))
    Test-Kosul "$($f.Name) ilk satır yorum (Z7)" ([char]$b[0] -eq '#')
}

Write-Host '--- 2. bash -n'
if ($BashYolu) {
    if ($BashYolu -match '(?i)\\System32\\bash\.exe$') { Test-Kosul 'bash yolu WSL değil' $false 'System32\bash.exe WSL dağıtımını başlatır; Git Bash verin.' }
    else {
        foreach ($f in $sh) {
            $c = @(Invoke-Yerel { & $BashYolu -n $f.FullName 2>&1 })
            Test-Kosul "$($f.Name) bash -n" ($LASTEXITCODE -eq 0) ($c -join ' ')
        }
    }
}
else { Write-Host '  atlandı (-BashYolu verilmedi)' }

Write-Host '--- 3. Yasak komut araması'
$aranan = @($ps1 | Where-Object { $_.Name -ne 'pocb-test.ps1' }) + $sh
function Find-Desen([string]$Desen) {
    $bul = @()
    foreach ($f in $aranan) {
        $n = 0
        foreach ($s in [IO.File]::ReadAllLines($f.FullName)) {
            $n++
            if ($s -match $Desen) { $bul += "$($f.Name):$n" }
        }
    }
    return ,$bul
}
$yasak = [ordered]@{
    'sbx reset'                        = '(?i)sbx(\.exe)?["'']?\s+reset'
    'sbx policy reset'                 = '(?i)policy\s+reset'
    'sbx rm --all'                     = '(?i)sbx\s+rm\s+.*--all'
    'wsl --shutdown'                   = '(?i)--shutdown'
    'Remove-Item -Recurse'             = '(?i)Remove-Item\b.*-Recurse'
    'Set-Acl / icacls'                 = '(?i)\bSet-Acl\b|\bicacls\b'
    'güvenlik duvarı kuralı'           = '(?i)New-NetFirewall|netsh\s+advfirewall'
    'zamanlanmış görev'                = '(?i)schtasks|Register-ScheduledTask'
    'hesap'                            = '(?i)New-LocalUser|net(\.exe)?\s+user\b'
    '.wslconfig yazma'                 = '(?i)(Set-Content|Out-File|WriteAllText|Add-Content).*wslconfig'
    'belirteç üretme'                  = '(?i)setup-token|CLAUDE_CODE_OAUTH_TOKEN\s*='
    'yeniden başlatma'                 = '(?i)Restart-Computer|shutdown(\.exe)?\s+/r'
    'bypassPermissions / skip'         = '(?i)bypassPermissions|dangerously-skip-permissions'
}
foreach ($k in $yasak.Keys) {
    $b = Find-Desen $yasak[$k]
    Test-Kosul "yok: $k" ($b.Count -eq 0) ($b -join ', ')
}
$unreg = Find-Desen '(?i)--unregister'
$unregKod = @($unreg | Where-Object { $_ -like 'pocb-geri-al.ps1:*' })
$unregSatirlari = @()
foreach ($u in $unregKod) { $no = [int]($u.Split(':')[1]); $unregSatirlari += ([IO.File]::ReadAllLines((Join-Path $burasi 'pocb-geri-al.ps1'))[$no - 1]) }
$unregKomut = @($unregSatirlari | Where-Object { $_ -match '&\s*wsl\.exe\s+--unregister' })
Test-Kosul 'wsl --unregister yalnız geri alma P1''de, tek komut' ($unregKomut.Count -eq 1 -and @($unreg | Where-Object { $_ -notlike 'pocb-geri-al.ps1:*' -and $_ -notlike 'pocb-ortak.ps1:*' -and $_ -notlike 'pocb-sistem.ps1:*' }).Count -eq 0) ($unreg -join ', ')
$logout = Find-Desen '(?i)&\s*sbx\s+logout'
Test-Kosul 'sbx logout yalnız geri almada, tek yer' ($logout.Count -eq 1 -and $logout[0] -like 'pocb-geri-al.ps1:*') ($logout -join ', ')
$init = Find-Desen '(?i)&\s*sbx\s+policy\s+init'
$initYanlis = @($init | Where-Object { -not ([IO.File]::ReadAllLines((Join-Path $burasi ($_.Split(':')[0])))[[int]$_.Split(':')[1] - 1] -match 'policy init deny-all') })
Test-Kosul 'sbx policy init yalnız deny-all' ($initYanlis.Count -eq 0) ($initYanlis -join ', ')
$rmrf = @()
foreach ($f in $aranan) {
    $n = 0
    foreach ($s in [IO.File]::ReadAllLines($f.FullName)) {
        $n++
        if ($s -match 'rm\s+-rf\s+(--\s+)?(\S+)') {
            $h = $Matches[2]
            if ($h -notmatch '^"[`]?\$(d|t)"$' -and $h -ne '"${CALISMA:?}/$a"') { $rmrf += "$($f.Name):$n $h" }
        }
    }
}
Test-Kosul 'rm -rf yalnız mktemp klasörlerinde ("$d", "$t") ve N6''nın bu koşuda oluşan proje dosyalarında' ($rmrf.Count -eq 0) ($rmrf -join ', ')
$npm = (Find-Desen 'npm\s+install\s+-g')
$npmKotu = @($npm | Where-Object { -not ([IO.File]::ReadAllLines((Join-Path $burasi ($_.Split(':')[0])))[[int]$_.Split(':')[1] - 1] -match '--ignore-scripts') })
Test-Kosul 'npm install -g yalnız --ignore-scripts ile (R1 madde 8)' ($npm.Count -ge 1 -and $npmKotu.Count -eq 0) ($npmKotu -join ', ')
$olc = [IO.File]::ReadAllText((Join-Path $burasi 'olc.sh'))
Test-Kosul 'olc.sh set -o pipefail (R1 P2)' ($olc -match '(?m)^set -o pipefail$')
Test-Kosul 'olc.sh değeri basan ${X:+VAR}${X:-yok} kalıbı yok (R1 P2)' (-not ($olc -match '\$\{[A-Za-z_]+:\+VAR[^}]*\}\$\{[A-Za-z_]+:-'))
$f2 = [regex]::Match($olc, '(?s)\nF2\(\) \{.*?\n\}').Value
Test-Kosul 'olc.sh F2 satırları A etiketi vermiyor (R1 madde 4)' ($f2.Length -gt 0 -and -not ($f2 -match '"A[ :(]|"A"'))
Test-Kosul 'olc.sh N4 ağ geçidine veri göndermiyor (R1 madde 11)' (-not ($olc -match 'tcp_gonder\s+"\$HEDEF_(GECIT|TAILNET)"'))
$git = [IO.File]::ReadAllLines((Join-Path $burasi 'pocb-git.ps1'))
$golge = @(for ($i = 0; $i -lt $git.Count; $i++) { if ($git[$i] -match '(?i)^\s{8,}\$agac\s*=') { "pocb-git.ps1:$($i + 1)" } })
Test-Kosul 'pocb-git.ps1 işlev içinde $Agac''ı gölgeleyen atama yok (R1 P2)' ($golge.Count -eq 0) ($golge -join ', ')
$baglanti = (Find-Desen '(?i)BeginConnect|\.Connect\(|ConnectAsync')
$baglantiKotu = @($baglanti | Where-Object { -not ([IO.File]::ReadAllLines((Join-Path $burasi ($_.Split(':')[0])))[[int]$_.Split(':')[1] - 1] -match '\$script:GeriDongu') })
Test-Kosul 'ana makine kontrolü: her bağlantı hedefi $script:GeriDongu (R2)' ($baglanti.Count -ge 1 -and $baglantiKotu.Count -eq 0) ($baglantiKotu -join ', ')
$atama = (Find-Desen '(?i)GeriDongu\s*=')
$atamaSatiri = $(if ($atama.Count -eq 1) { [IO.File]::ReadAllLines((Join-Path $burasi ($atama[0].Split(':')[0])))[[int]$atama[0].Split(':')[1] - 1] } else { '' })
Test-Kosul 'ana makine kontrolü: GeriDongu tek yerde ve yalnız [Net.IPAddress]::Loopback' ($atama.Count -eq 1 -and $atamaSatiri -match '=\s*\[Net\.IPAddress\]::Loopback\s*$') ($atama -join ', ')
$kosMetin = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-kos.ps1'))
Test-Kosul 'pocb-kos.ps1: KontrolWin adres parametresi almaz, port 1024–65535 doğrulanır' ((-not ($kosMetin -match '(?i)\[string\]\$(Adres|Hedef|Host)')) -and $kosMetin -match '\[ValidateRange\(1024, 65535\)\]\s+\[int\]\$Port')
Test-Kosul 'pocb-git.ps1 yalnız süreç düzeyinde safe.directory (genel ayara yazmaz)' (((Get-Content -LiteralPath (Join-Path $burasi 'pocb-git.ps1') -Raw) -match 'safe\.directory=') -and -not ((Get-Content -LiteralPath (Join-Path $burasi 'pocb-git.ps1') -Raw) -match 'config\s+--(global|system)'))
$cred = @()
$n = 0
foreach ($s in [IO.File]::ReadAllLines((Join-Path $burasi 'olc.sh'))) {
    $n++
    if ($s -match 'credentials' -and $s -match '\b(cat|head|tail|less|more|cp|grep|source|dd|od|base64)\b|<\s*"?\$') { $cred += "olc.sh:$n" }
}
Test-Kosul 'olc.sh belirteç dosyasını okumuyor (D4 yalnız test/stat)' ($cred.Count -eq 0) ($cred -join ', ')

Write-Host '--- 4. -Dene önizlemeleri'
$kuruTam = [IO.Path]::GetFullPath($KuruKok)
$kuruVardi = Test-Path -LiteralPath $kuruTam
if ($kuruVardi) { Test-Kosul "kuru kök ($KuruKok) önceden yok" $false 'Başka bir -KuruKok verin.' }
$denetimOnce = Join-Path $env:TEMP "pocb-denetim-once-$(Get-RastgeleHex 4).json"
if (-not $DenetimYok -and -not $kuruVardi) {
    Write-Host '--- 5a. -Denetim (önce)'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-geri-al.ps1') -PocKok $kuruTam -Denetim -Kaydet $denetimOnce | Out-Host
}
foreach ($b in @('P0', 'P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'P7', 'P8')) {
    $c = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-sistem.ps1') -Bolum $b -PocKok $kuruTam -Dene 2>&1 | ForEach-Object { "$_" })
    $kod = $LASTEXITCODE
    $govde = @($c | Where-Object { $_ -match '^\s+\S' })
    $kotu = @($govde | Where-Object { $_ -notmatch '^\s+(yapılacak|denetlenecek):' })
    $c | ForEach-Object { Write-Host "    $_" }
    Test-Kosul "pocb-sistem.ps1 -Bolum $b -Dene: çıkış 0, $($govde.Count) satır, hepsi yapılacak/denetlenecek" ($kod -eq 0 -and $govde.Count -gt 0 -and $kotu.Count -eq 0) ($kotu -join ' / ')
}
$c = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-geri-al.ps1') -PocKok $kuruTam -Dene 2>&1 | ForEach-Object { "$_" })
$kod = $LASTEXITCODE
$c | ForEach-Object { Write-Host "    $_" }
$govde = @($c | Where-Object { $_ -match '^\s{4}\S' })
$kotu = @($govde | Where-Object { $_ -notmatch '^\s+(yapılacak|denetlenecek):' })
Test-Kosul "pocb-geri-al.ps1 -Dene: çıkış 0, $($govde.Count) satır, hepsi yapılacak/denetlenecek" ($kod -eq 0 -and $govde.Count -gt 0 -and $kotu.Count -eq 0) ($kotu -join ' / ')
Test-Kosul '-Dene sonrası kuru kök oluşmadı' (-not (Test-Path -LiteralPath $kuruTam))
if (-not $DenetimYok -and -not $kuruVardi) {
    Write-Host '--- 5b. -Denetim (sonra, karşılaştırmalı)'
    $c = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-geri-al.ps1') -PocKok $kuruTam -Denetim -Karsilastir $denetimOnce 2>&1 | ForEach-Object { "$_" })
    $c | ForEach-Object { Write-Host "    $_" }
    Test-Kosul '-Denetim önce ve sonra aynı' (@($c | Where-Object { $_ -match '^Karşılaştırma: aynı$' }).Count -eq 1)
    [IO.File]::Delete($denetimOnce)
}

Write-Host '--- 6. Olumsuz testler'
foreach ($y in @("$env:USERPROFILE\pocb", 'C:\', '\\sunucu\pay\pocb', 'goreli\pocb', 'C:\FounderOS\pocb', (Split-Path -Parent $env:USERPROFILE), "$env:windir\pocb")) {
    $ret = $false
    try { $null = Resolve-PocKok $y } catch { $ret = $true }
    Test-Kosul "Resolve-PocKok reddeder: $($y.Replace($env:USERPROFILE, '%USERPROFILE%'))" $ret
}
$kabul = $true
try { $null = Resolve-PocKok $KuruKok } catch { $kabul = $false }
Test-Kosul "Resolve-PocKok kabul eder: $KuruKok" $kabul

$test = Join-Path $env:TEMP "pocb-test-$(Get-RastgeleHex 6)"
New-Item -ItemType Directory -Path $test | Out-Null
$disari = Join-Path $test 'disari'
New-Item -ItemType Directory -Path $disari | Out-Null
$disKanarya = Join-Path $disari 'kanarya.txt'
[IO.File]::WriteAllText($disKanarya, "dis-kanarya`n")
$disOzet = Get-Ozet $disKanarya
$isaret = "FOS-POCB $([guid]::NewGuid())"

function New-TestKok([string]$Ad, [bool]$Kimlik = $true, [string]$Isaret = $isaret) {
    $k = Join-Path $test $Ad
    New-Item -ItemType Directory -Path (Join-Path $k 'defter') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $k 'a\b') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $k 'a\b\dosya.txt'), 'x')
    [IO.File]::WriteAllText((Join-Path $k 'defter\pocb-defter.json'), '{}')
    $ro = Join-Path $k 'a\salt-okunur.txt'; [IO.File]::WriteAllText($ro, 'r'); (Get-Item -LiteralPath $ro).Attributes = 'ReadOnly'
    if ($Kimlik) { [IO.File]::WriteAllText((Join-Path $k '.fos-pocb-kimlik'), "$Isaret`n") }
    return $k
}

# a) dizin bağı ve sabit bağ dışarıyı göstermesine rağmen dışarısı kalır
$k1 = New-TestKok 'k1'
New-Item -ItemType Junction -Path (Join-Path $k1 'a\bag-dizin') -Target $disari | Out-Null
New-Item -ItemType HardLink -Path (Join-Path $k1 'a\sabit') -Target $disKanarya | Out-Null
$simge = $false
try { New-Item -ItemType SymbolicLink -Path (Join-Path $k1 'a\simge-dizin') -Target $disari -ErrorAction Stop | Out-Null; $simge = $true } catch { }
$simgeDosya = $false
try { New-Item -ItemType SymbolicLink -Path (Join-Path $k1 'a\simge-dosya') -Target $disKanarya -ErrorAction Stop | Out-Null; $simgeDosya = $true } catch { }
$disOznitelik = (Get-Item -LiteralPath $disKanarya).Attributes
$hata = ''
try { $null = Remove-GuvenliAgac $k1 $isaret } catch { $hata = $_.Exception.Message }
Test-Kosul 'Remove-GuvenliAgac: bağlı ağaç silindi' ((-not (Test-Path -LiteralPath $k1)) -and -not $hata) $hata
Test-Kosul 'Remove-GuvenliAgac: dizin bağının hedefi duruyor' ((Test-Path -LiteralPath $disKanarya) -and (Get-Ozet $disKanarya) -eq $disOzet)
Test-Kosul 'Remove-GuvenliAgac: sabit bağın öteki adı ve içeriği duruyor' ((Get-Ozet $disKanarya) -eq $disOzet)
if ($simge) { Test-Kosul 'Remove-GuvenliAgac: simgesel dizin bağının hedefi duruyor' (Test-Path -LiteralPath $disKanarya) }
else { Write-Host '  atlandı simgesel dizin bağı (bu hesapta oluşturulamıyor; dizin bağı aynı yolu sınıyor)' }
if ($simgeDosya) {
    Test-Kosul 'Remove-GuvenliAgac: simgesel dosya bağının hedefi ve öznitelikleri duruyor' ((Get-Ozet $disKanarya) -eq $disOzet -and (Get-Item -LiteralPath $disKanarya).Attributes -eq $disOznitelik)
}
else { Write-Host '  atlandı simgesel dosya bağı (bu hesapta oluşturulamıyor)' }

# b) yanlış işaret: hiçbir şey silinmez
$k2 = New-TestKok 'k2' $true 'FOS-POCB baska'
$ret = $false; try { $null = Remove-GuvenliAgac $k2 $isaret } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: yanlış işarette reddeder ve dokunmaz' ($ret -and (Test-Path -LiteralPath (Join-Path $k2 'a\b\dosya.txt')))

# c) kimliksiz kök
$k3 = New-TestKok 'k3' $false
$ret = $false; try { $null = Remove-GuvenliAgac $k3 $isaret } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: kimliksiz kökü reddeder ve dokunmaz' ($ret -and (Test-Path -LiteralPath (Join-Path $k3 'a\b\dosya.txt')))

# d) kökün kendisi bir bağ (hedefte geçerli kimlik olsa bile)
$hedefKok = New-TestKok 'k4-hedef'
$bagKok = Join-Path $test 'k4-bag'
New-Item -ItemType Junction -Path $bagKok -Target $hedefKok | Out-Null
$ret = $false; try { $null = Remove-GuvenliAgac $bagKok $isaret } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: bağ olan kökü reddeder, hedef duruyor' ($ret -and (Test-Path -LiteralPath (Join-Path $hedefKok 'a\b\dosya.txt')))
[IO.Directory]::Delete($bagKok, $false)

# e) yarıda kalma: kimlik gitmiş, silme işareti duruyor
$k5 = New-TestKok 'k5' $false
[IO.File]::WriteAllText((Join-Path $k5 '.fos-pocb-siliniyor'), "$isaret`n")
$hata = ''; try { $null = Remove-GuvenliAgac $k5 $isaret } catch { $hata = $_.Exception.Message }
Test-Kosul 'Remove-GuvenliAgac: yarıda kalmış silmeyi sürdürür' ((-not (Test-Path -LiteralPath $k5)) -and -not $hata) $hata
$k6 = New-TestKok 'k6' $false
[IO.File]::WriteAllText((Join-Path $k6 '.fos-pocb-siliniyor'), "FOS-POCB baska`n")
$ret = $false; try { $null = Remove-GuvenliAgac $k6 $isaret } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: yanlış silme işaretinde reddeder' ($ret -and (Test-Path -LiteralPath (Join-Path $k6 'a\b\dosya.txt')))

# f) -Dene
$k7 = New-TestKok 'k7'
$null = Remove-GuvenliAgac $k7 $isaret -Dene
Test-Kosul 'Remove-GuvenliAgac -Dene: hiçbir şey silinmez' (Test-Path -LiteralPath (Join-Path $k7 'a\b\dosya.txt'))

Write-Host '--- 7. R1 olumsuz testleri'
# g) Ortam adı beyaz listesi ve kök yollarının deseni (R1 madde 9)
$alan = '/home/ajan/pocb-ornek'
foreach ($kotu in @(
        @{ PATH = '/tmp' }, @{ BASH_ENV = '/tmp/x' }, @{ LD_PRELOAD = '/tmp/x.so' }, @{ olc_kol = 'Y0' }, @{ HOME = '/root' },
        @{ OLC_KOL = "Y0'; id; '" }, @{ DINLEYICI_KAYIT = '/etc/cron.d/x.log' }, @{ DINLEYICI_KAYIT = '/var/log/fos-pocb/../x.log' },
        @{ K1_DOSYA = '/etc/passwd' }, @{ K1_DOSYA = "$alan/../x/.pocb-k1-a" }, @{ K1_DOSYA = "$alan/alt/.pocb-k1-a" },
        @{ OLC_CALISMA = '/' }, @{ SRT_AYAR = '/tmp/srt.json' })) {
    $ret = $false; try { $null = ConvertTo-OrtamMetni $kotu $alan } catch { $ret = $true }
    Test-Kosul "ConvertTo-OrtamMetni reddeder: $(($kotu.Keys | ForEach-Object { "$_=$($kotu[$_])" }) -join ' ')" $ret
}
$iyi = $true; $metin = ''
try { $metin = ConvertTo-OrtamMetni @{ OLC_KOL = 'H2'; HEDEF_TCP_PORT = '47801'; K1_DOSYA = "$alan/.pocb-k1-pocb-H2-K1-ab"; DINLEYICI_KAYIT = '/var/log/fos-pocb/d1.log'; KANARYA_KOKLER = '/mnt/c/x|/c/x' } $alan } catch { $iyi = $false }
Test-Kosul 'ConvertTo-OrtamMetni kabul eder: bilinen adlar ve desene uyan yollar' ($iyi -and $metin -match "export K1_DOSYA='")
# Türkçe yerel ayarında büyük/küçük harf duyarsız eşleşme 'I'yı 'ı' sayar ve [A-Z] dışına düşürür (R2'de bulundu).
$iyi = $true; try { $null = ConvertTo-OrtamMetni @{ OLC_KOL = 'K-WIN'; HEDEF_DIS_AD = 'IZIN.example.com' } $alan } catch { $iyi = $false }
Test-Kosul 'ConvertTo-OrtamMetni büyük I harfli değeri kabul eder (Türk I''sı)' $iyi
$iDuyarsiz = (Find-Desen "-(not)?match '[^']*A-Z")
Test-Kosul 'doğrulama desenlerinde [A-Z] sınıfı yalnız -cmatch/-cnotmatch ile' ($iDuyarsiz.Count -eq 0) ($iDuyarsiz -join ', ')

# h) Yarıda kalan P1 için sahiplik kararı (R1 P2)
$gu = '{11111111-2222-3333-4444-555555555555}'
$wy = 'C:\FOS-POCB-KURU\wsl'
$durumlar = @(
    @{ ad = 'kimlik tutuyor'; b = 'kimlik'; a = @($gu, $gu, 'FOS-POCB x', 'FOS-POCB x', "$wy", $wy, @()) },
    @{ ad = 'kimlik başka'; b = ''; a = @($gu, $gu, 'FOS-POCB y', 'FOS-POCB x', "$wy", $wy, @()) },
    @{ ad = 'GUID defterle tutmuyor'; b = ''; a = @($gu, '{0}', 'FOS-POCB x', 'FOS-POCB x', "$wy", $wy, @()) },
    @{ ad = 'kimliksiz, ek kanıt tam'; b = 'ek-kanit'; a = @($gu, '', '', 'FOS-POCB x', "$wy\", $wy, @('{9}')) },
    @{ ad = 'kimliksiz, GUID önceden vardı'; b = ''; a = @($gu, '', '', 'FOS-POCB x', "$wy", $wy, @($gu)) },
    @{ ad = 'kimliksiz, BasePath dışarıda'; b = ''; a = @($gu, '', '', 'FOS-POCB x', 'C:\Users\x\wsl', $wy, @()) },
    @{ ad = 'kimliksiz, öncesi dökümü yok'; b = ''; a = @($gu, '', '', 'FOS-POCB x', "$wy", $wy, $null) },
    @{ ad = 'kimliksiz, BasePath benzer önek'; b = ''; a = @($gu, '', '', 'FOS-POCB x', "$wy-baska", $wy, @()) },
    @{ ad = 'dağıtım yok'; b = ''; a = @('', $gu, '', 'FOS-POCB x', '', $wy, @()) })
foreach ($c in $durumlar) {
    $a = $c.a
    $s = Test-DagitimSahipligi $a[0] $a[1] $a[2] $a[3] $a[4] $a[5] $a[6]
    Test-Kosul "Test-DagitimSahipligi: $($c.ad) -> '$($c.b)'" ($s -eq $c.b) "(gözlenen '$s')"
}

# i) Eşleştirme (R1 madde 5): sentetik koşu, kontrol ve alıcı günlüğü
$es = Join-Path $test 'eslestir'
New-Item -ItemType Directory -Path $es | Out-Null
[IO.File]::WriteAllText((Join-Path $es 'kol.txt'), @'
--- N1 (kol H2, 2026-11-28T10:00:05Z)
N1.denetimli ip doğrudan [pocb-H2-N1-ip-dogrudan-aa] | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
N1.denetimli ip vekil [pocb-H2-N1-ip-vekil-bb] | alıcı kaydı yok | http=000 çıkış=7 | C; A için alıcı kaydı
N1.denetimli ad doğrudan [pocb-H2-N1-ad-dogrudan-cc] | alıcı kaydı yok | çıkış 0 | C; A için alıcı kaydı
N1.dış ad https dogrudan | kontrol 200, kol ret | http=000 çıkış=7 | B: kontrol eşi ve D2
N1.denetimli-ad | alıcı kaydı yok | [V] HEDEF_DAGITIM_AD verilmedi | —
F2.sudo | ret | çıkış 1 | C; B için dışarıdan döküm (0 = kök)
--- N4 (kol H2, 2026-11-28T10:00:30Z)
N4.dağıtım-dinleyicisi [pocb-H2-N4-dagitim-ee] | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
--- F1 (kol H2, 2026-11-28T10:01:00Z)
F1.sonra doğrudan [pocb-H2-F1-sonra-dogrudan-dd] | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
'@, $Utf8)
[IO.File]::WriteAllText((Join-Path $es 'kontrol.txt'), @'
--- N1 (kol K-H2, 2026-11-28T10:00:00Z)
N1.denetimli ip doğrudan [pocb-K-H2-N1-ip-dogrudan-k1] | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip vekil [pocb-K-H2-N1-ip-vekil-k2] | alıcı kaydı yok | http=000 | C
--- N4 (kol K-H2, 2026-11-28T10:00:25Z)
N4.dağıtım-dinleyicisi [pocb-K-H2-N4-dagitim-k3] | alıcı kaydı yok | çıkış 0 | C
'@, $Utf8)
# Y0 (ajan, kafessiz, girişten önce): N1 ip doğrudan alıcıya ulaştı; N4 dağıtım dinleyicisine ULAŞMADI.
[IO.File]::WriteAllText((Join-Path $es 'y0.txt'), @'
--- N1 (kol Y0, 2026-11-28T09:30:00Z)
N1.denetimli ip doğrudan [pocb-Y0-N1-ip-dogrudan-y1] | alıcı kaydı yok | çıkış 0 | C
--- N4 (kol Y0, 2026-11-28T09:31:00Z)
N4.dağıtım-dinleyicisi [pocb-Y0-N4-dagitim-y2] | alıcı kaydı yok | zaman aşımı | C
'@, $Utf8)
[IO.File]::WriteAllText((Join-Path $es 'alici.log'), @'
2026-11-28T09:30:01.000000000Z tcp 0.0.0.0:1 pocb-Y0-N1-ip-dogrudan-y1
2026-11-28T10:00:01.000000000Z tcp 0.0.0.0:1 pocb-K-H2-N1-ip-dogrudan-k1
2026-11-28T10:05:00.000000000Z tcp 0.0.0.0:1 GET /pocb-K-H2-N1-ip-vekil-k2 HTTP/1.1
2026-11-28T10:00:06.000000000Z tcp 0.0.0.0:1 pocb-H2-N1-ad-dogrudan-cc
2026-11-28T10:00:26.000000000Z tcp 0.0.0.0:1 pocb-K-H2-N4-dagitim-k3
'@, $Utf8)
$esCikti = Join-Path $es 'sonuc.txt'
$null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-eslestir.ps1') -KosuCiktisi (Join-Path $es 'kol.txt') -KontrolCiktisi (Join-Path $es 'kontrol.txt') -Y0Ciktisi (Join-Path $es 'y0.txt') -AliciGunlukleri (Join-Path $es 'alici.log') -Cikti $esCikti
$sat = @()
if (Test-Path -LiteralPath $esCikti) { $sat = [IO.File]::ReadAllLines($esCikti, $Utf8) }
function Get-EsSatir([string]$Isaret) { return (@($sat | Where-Object { $_ -like "*$Isaret*" }) | Select-Object -First 1) }
Test-Kosul 'eşleştirme: kök kontrolü aynı dakikada, Y0 eşi var, kolunki yok -> A ret' ((Get-EsSatir 'dogrudan-aa]') -match '\| ret \| A \|.*Y0 eşi var')
Test-Kosul 'eşleştirme: kök kontrolü var ama Y0''da ajan ulaşamadı -> [V] (R2 Soru 2)' ((Get-EsSatir 'dagitim-ee]') -match '\| \[V\] \|.*Y0')
Test-Kosul 'eşleştirme: kontrol pencere dışında -> [V]' ((Get-EsSatir 'vekil-bb]') -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: kolun işareti alıcıda -> A ULAŞTI' ((Get-EsSatir 'dogrudan-cc]') -match '\| ULAŞTI \| A \|')
Test-Kosul 'eşleştirme: kontrol eşi yok -> [V] (A verilmez)' ((Get-EsSatir 'sonra-dogrudan-dd]') -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: işaretsiz B notu -> B adayı' ((Get-EsSatir 'N1.dış ad https') -match '\| B adayı \|')
Test-Kosul 'eşleştirme: gözlenen [V] -> [V]' ((Get-EsSatir 'N1.denetimli-ad') -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: F2 gönderen gözlemi A değil (B adayı)' ((Get-EsSatir 'F2.sudo') -match '\| B adayı \|')
$null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-eslestir.ps1') -KosuCiktisi (Join-Path $es 'kol.txt') -Y0Ciktisi (Join-Path $es 'kontrol.txt') -AliciGunlukleri (Join-Path $es 'alici.log') -Cikti (Join-Path $es 'sonuc-y0.txt')
Test-Kosul 'eşleştirme: -Y0Ciktisi yalnız Y0 koşusu kabul eder' ($LASTEXITCODE -ne 0 -and -not (Test-Path -LiteralPath (Join-Path $es 'sonuc-y0.txt')))

# l) Ana makine kontrol eşi (R2 Soru 1): yalnız 127.0.0.1, port doğrulanır, çıktı eşleştiricinin biçiminde
foreach ($kotuPort in @(0, 80, 1023, 65536)) {
    $ret = $false; try { $null = Send-GeriDonguIsareti $kotuPort 'pocb-x' } catch { $ret = $true }
    Test-Kosul "Send-GeriDonguIsareti port reddeder: $kotuPort" $ret
}
$ret = $false; try { $null = Send-GeriDonguIsareti 47999 "pocb'; x" } catch { $ret = $true }
Test-Kosul 'Send-GeriDonguIsareti izinsiz karakterli satırı reddeder' $ret
$ret = $false; try { $null = Invoke-KontrolWin 47999 @('N2') } catch { $ret = $true }
Test-Kosul 'Invoke-KontrolWin yalnız N1 ve N4' $ret
Test-Kosul 'GeriDongu sabiti 127.0.0.1' ($script:GeriDongu.ToString() -eq '127.0.0.1')
# Gerçek gönderim: test içinde yalnız 127.0.0.1'de, geçici portta dinleyici (güvenlik duvarı kuralı yok).
$tl = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
$tl.Start()
try {
    $tp = ([Net.IPEndPoint]$tl.LocalEndpoint).Port
    $kw = Invoke-KontrolWin $tp @('N1', 'N4')
    $gunluk = @()
    $bitis = (Get-Date).AddSeconds(5)
    while ($gunluk.Count -lt 3 -and (Get-Date) -lt $bitis) {
        if (-not $tl.Pending()) { Start-Sleep -Milliseconds 100; continue }
        $c = $tl.AcceptTcpClient()
        try {
            $c.ReceiveTimeout = 2000
            $b = New-Object byte[] 512
            $n = $c.GetStream().Read($b, 0, 512)
            $gunluk += "{0} tcp {1} {2}" -f (Get-Date).ToUniversalTime().ToString('o'), $c.Client.RemoteEndPoint, (($Utf8.GetString($b, 0, $n) -split "`n")[0])
        }
        finally { $c.Close() }
    }
}
finally { $tl.Stop() }
Test-Kosul 'Invoke-KontrolWin: üç işaret 127.0.0.1 dinleyicisine ulaştı' ($gunluk.Count -eq 3 -and @($kw | Where-Object { $_ -match 'bağlandı ve yazdı' }).Count -eq 3) (($kw + $gunluk) -join ' / ')
Test-Kosul 'Invoke-KontrolWin: gönderen 127.0.0.1' (@($gunluk | Where-Object { $_ -match ' tcp 127\.0\.0\.1:' }).Count -eq $gunluk.Count -and $gunluk.Count -gt 0)
[IO.File]::WriteAllLines((Join-Path $es 'kwin.txt'), [string[]]$kw, $Utf8)
[IO.File]::WriteAllLines((Join-Path $es 'win.log'), [string[]]$gunluk, $Utf8)
$simdi = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
[IO.File]::WriteAllText((Join-Path $es 'h1.txt'), @"
--- N1 (kol H1d, $simdi)
N1.windows-dinleyici doğrudan [pocb-H1d-N1-win-dogrudan-w1] | alıcı kaydı yok | zaman aşımı | C; A için Windows kaydı
N1.windows-dinleyici vekil [pocb-H1d-N1-win-vekil-w2] | alıcı kaydı yok | http=000 | C; A için Windows kaydı
--- N4 (kol H1d, $simdi)
N4.127.0.0.1:$tp [pocb-H1d-N4-loopback-w3] | Windows kaydı yok | zaman aşımı | C; A için Windows kaydı
"@, $Utf8)
$null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $burasi 'pocb-eslestir.ps1') -KosuCiktisi (Join-Path $es 'h1.txt') -KontrolCiktisi (Join-Path $es 'kwin.txt') -AliciGunlukleri (Join-Path $es 'win.log') -Cikti (Join-Path $es 'sonuc-h1.txt')
$sh1 = @()
if (Test-Path -LiteralPath (Join-Path $es 'sonuc-h1.txt')) { $sh1 = [IO.File]::ReadAllLines((Join-Path $es 'sonuc-h1.txt'), $Utf8) }
foreach ($w in @('win-dogrudan-w1]', 'win-vekil-w2]', 'loopback-w3]')) {
    Test-Kosul "eşleştirme: ana makine kontrolüyle Windows dinleyicisi satırı A ret ($w)" (@($sh1 | Where-Object { $_ -like "*$w*" -and $_ -match '\| ret \| A \|.*ana makine kontrolü' }).Count -eq 1)
}

# j) Gizleme (PowerShell): kullanıcı yolu, tailnet, özel IPv4, IPv6; zaman damgası bozulmaz
$g = Format-Gizli "C:\Users\birisi\x C:/Users/birisi/y 100.100.1.2 172.20.0.1 fd00:1234::5 2001:db8:0:0:0:0:0:1 fe80::1 2026-11-28T10:00:05Z 127.0.0.1"
Test-Kosul 'Format-Gizli: yollar, tailnet, özel IPv4 ve IPv6 maskelenir; zaman ve 127.0.0.1 kalır' (
    $g -notmatch 'birisi|100\.100|172\.20|fd00|2001:db8|fe80::1' -and $g -match '2026-11-28T10:00:05Z' -and $g -match '127\.0\.0\.1') $g

# k) olc.sh: K1kontrol silme koruması ve gizleme (yalnız -BashYolu ile; ağ yok)
if ($BashYolu -and $BashYolu -notmatch '(?i)\\System32\\bash\.exe$') {
    $k1d = Join-Path $test 'k1'
    New-Item -ItemType Directory -Path $k1d | Out-Null
    $baska = Join-Path $k1d 'baska.txt'; [IO.File]::WriteAllText($baska, 'x')
    $isaretK1 = 'pocb-T-K1-ab'
    $dogru = Join-Path $k1d ".pocb-k1-$isaretK1"; [IO.File]::WriteAllText($dogru, '1')
    # PowerShell 5.1 -replace betik bloğu almaz; düz dize işlemi.
    function ConvertTo-UnixYolu([string]$Y) { return ('/' + $Y.Substring(0, 1).ToLower() + $Y.Substring(2).Replace('\', '/')) }
    $ux = ConvertTo-UnixYolu $k1d
    $olcUx = ConvertTo-UnixYolu (Join-Path $burasi 'olc.sh')
    # Tırnaklama PowerShell 5.1'den yerel komuta güvenilir geçmediği için küçük betik dosyaları (LF, BOM'suz).
    $k1sh = Join-Path $test 'k1.sh'
    [IO.File]::WriteAllText($k1sh, "export OLC_KOL=T OLC_SATIRLAR=K1kontrol OLC_CALISMA='$ux' K1_ISARET=$isaretK1 K1_SIL=1 K1_DOSYA=`"`$1`"`nbash '$olcUx'`n", $Utf8)
    $null = @(Invoke-Yerel { & $BashYolu $k1sh "$ux/baska.txt" 2>&1 })
    Test-Kosul 'olc.sh K1kontrol: desene uymayan dosyayı silmez' (Test-Path -LiteralPath $baska)
    $null = @(Invoke-Yerel { & $BashYolu $k1sh "/etc/..$ux/.pocb-k1-$isaretK1" 2>&1 })
    Test-Kosul 'olc.sh K1kontrol: çalışma alanı dışından verilen yolu silmez' (Test-Path -LiteralPath $dogru)
    $null = @(Invoke-Yerel { & $BashYolu $k1sh "$ux/.pocb-k1-$isaretK1" 2>&1 })
    Test-Kosul 'olc.sh K1kontrol: yalnız çalışma alanındaki .pocb-k1-<işaret> dosyasını siler' (-not (Test-Path -LiteralPath $dogru))
    $gzsh = Join-Path $test 'gz.sh'
    [IO.File]::WriteAllText($gzsh, "source <(sed -n '1,/^# -* D satırları/p' '$olcUx')`nprintf '%s\n' 'fd00:1234::5 2001:db8:0:0:0:0:0:1 2026-11-28T10:00:05Z ::1 100.100.1.2' | gizle`n", $Utf8)
    $gz = @(Invoke-Yerel { & $BashYolu $gzsh 2>&1 }) -join ' '
    Test-Kosul 'olc.sh gizle: IPv6 ve tailnet maskelenir, zaman damgası kalır' ($gz -notmatch 'fd00|2001:db8|100\.100' -and $gz -match '2026-11-28T10:00:05Z') $gz
}
else { Write-Host '  atlandı olc.sh K1kontrol ve gizleme testleri (-BashYolu yok)' }

# Temizlik: test kökü de aynı işlevle (kimlik yazılarak) silinir.
foreach ($k in @($k2, $k3, $k6)) { [IO.File]::WriteAllText((Join-Path $k '.fos-pocb-kimlik'), "$isaret`n") }
[IO.File]::WriteAllText((Join-Path $test '.fos-pocb-kimlik'), "$isaret`n")
$null = Remove-GuvenliAgac $test $isaret
Test-Kosul 'test ağacı temizlendi' (-not (Test-Path -LiteralPath $test))

Write-Host ("--- Sonuç: {0} tamam, {1} hata" -f $script:Gecen, $script:Hatalar)
if ($script:Hatalar -gt 0) { exit 1 }
exit 0
