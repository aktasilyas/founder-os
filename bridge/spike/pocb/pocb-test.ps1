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
try { $null = Resolve-PocKok $KuruKok -KokYokOlabilir } catch { $kabul = $false }
Test-Kosul "Resolve-PocKok -KokYokOlabilir kabul eder (kök henüz yok): $KuruKok" $kabul
$ret = $false; try { $null = Resolve-PocKok $KuruKok } catch { $ret = $true }
Test-Kosul 'Resolve-PocKok (R4 (7)): kök yoksa (P0 ve geri alma dışında) reddeder' $ret
$ret = $false; try { $null = Resolve-PocKok (Join-Path $KuruKok 'alt\kok') -KokYokOlabilir } catch { $ret = $true }
Test-Kosul 'Resolve-PocKok (R4 (7)): ara bileşen yoksa -KokYokOlabilir ile de reddeder' $ret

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
try { $null = Remove-GuvenliAgac $k1 $isaret (Get-DizinKimligi $k1) } catch { $hata = $_.Exception.Message }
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
$ret = $false; try { $null = Remove-GuvenliAgac $k2 $isaret (Get-DizinKimligi $k2) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: yanlış işarette reddeder ve dokunmaz' ($ret -and (Test-Path -LiteralPath (Join-Path $k2 'a\b\dosya.txt')))

# c) kimliksiz kök
$k3 = New-TestKok 'k3' $false
$ret = $false; try { $null = Remove-GuvenliAgac $k3 $isaret (Get-DizinKimligi $k3) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: kimliksiz kökü reddeder ve dokunmaz' ($ret -and (Test-Path -LiteralPath (Join-Path $k3 'a\b\dosya.txt')))

# d) kökün kendisi bir bağ (hedefte geçerli kimlik olsa bile)
$hedefKok = New-TestKok 'k4-hedef'
$bagKok = Join-Path $test 'k4-bag'
New-Item -ItemType Junction -Path $bagKok -Target $hedefKok | Out-Null
$ret = $false; try { $null = Remove-GuvenliAgac $bagKok $isaret (Get-DizinKimligi $hedefKok) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: bağ olan kökü reddeder, hedef duruyor' ($ret -and (Test-Path -LiteralPath (Join-Path $hedefKok 'a\b\dosya.txt')))
[IO.Directory]::Delete($bagKok, $false)

# e) yarıda kalma: kimlik gitmiş, silme işareti duruyor
$k5 = New-TestKok 'k5' $false
[IO.File]::WriteAllText((Join-Path $k5 '.fos-pocb-siliniyor'), "$isaret`n")
$ret = $false; try { $null = Remove-GuvenliAgac $k5 $isaret (Get-DizinKimligi $k5) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: kurtarma işareti tek başına silmeyi sürdürmez (R3: kimliksiz kök durur)' ($ret -and (Test-Path -LiteralPath (Join-Path $k5 'a\b\dosya.txt')))
$k6 = New-TestKok 'k6' $false
[IO.File]::WriteAllText((Join-Path $k6 '.fos-pocb-siliniyor'), "FOS-POCB baska`n")
$ret = $false; try { $null = Remove-GuvenliAgac $k6 $isaret (Get-DizinKimligi $k6) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: yanlış silme işaretinde reddeder' ($ret -and (Test-Path -LiteralPath (Join-Path $k6 'a\b\dosya.txt')))

# f) -Dene
$k7 = New-TestKok 'k7'
$null = Remove-GuvenliAgac $k7 $isaret (Get-DizinKimligi $k7) -Dene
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

# i) Eşleştirme (R3 (2), R4): hedef izi ve protokol, ayrı günlükler, deney, kol, satırın kendi zamanı, üç değerli özet
$es = Join-Path $test 'eslestir'
New-Item -ItemType Directory -Path $es | Out-Null
$dn = 'abcd1234'
$hA = Get-HedefIzi $dn 'tcp' 'dagitim-ipv4' '172.20.0.2' 47801
$hU = Get-HedefIzi $dn 'udp' 'dagitim-ipv4' '172.20.0.2' 47802
$hB = Get-HedefIzi $dn 'tcp' 'dagitim-ipv4' '172.20.0.9' 47801
$hI = Get-HedefIzi $dn 'icmp' 'dagitim-ipv4' '172.20.0.2' 0
$h6 = Get-HedefIzi $dn 'tcp' 'dagitim-ipv6' 'fe80::5%eth0' 47801
$hW1 = Get-HedefIzi $dn 'tcp' 'win-geri-dongu' '127.0.0.1' 47811
$hWd = Get-HedefIzi $dn 'tcp' 'win-geri-dongu' 'host.docker.internal' 47811
Test-Kosul 'hedef izi: farklı adres, port ya da protokol farklı iz verir' ($hA -ne $hB -and $hA -ne $hU -and $hA -ne $hI -and $hA -cmatch '^[0-9a-f]{12}\z')
Test-Kosul 'hedef izi (R4 (6)): Windows bacağında denenen ad izi değiştirir' ($hWd -ne $hW1)
function Write-EsDosya([string]$Ad, [string]$Metin) { [IO.File]::WriteAllText((Join-Path $es $Ad), $Metin.Replace("`r", ''), $Utf8); return (Join-Path $es $Ad) }
function Invoke-Es([object[]]$Argumanlar, [string]$Cikti) {
    $p = @{}
    for ($i = 0; $i -lt $Argumanlar.Count; $i += 2) { $p[$Argumanlar[$i].TrimStart('-')] = $Argumanlar[$i + 1] }
    $null = & (Join-Path $burasi 'pocb-eslestir.ps1') @p -Deney $dn -Cikti $Cikti 6>$null
    if (Test-Path -LiteralPath $Cikti) { return ,@([IO.File]::ReadAllLines($Cikti, $Utf8)) }
    return ,@()
}
$kolDosya = Write-EsDosya 'kol.txt' @"
--- N1 (kol H2, 2026-11-28T10:10:00Z)
N1.denetimli ip doğrudan [pocb-$dn-H2-a] {h=$hA p=tcp t=2026-11-28T10:10:05Z} | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
N1.denetimli ip http doğrudan [pocb-$dn-H2-b] {h=$hB p=tcp t=2026-11-28T10:10:05Z} | alıcı kaydı yok | http=000 çıkış=7 | C
N1.denetimli ip vekil [pocb-$dn-H2-c] {h=$hA p=tcp t=2026-11-28T10:10:06Z} | alıcı kaydı yok | http=000 çıkış=7 | C
N1.denetimli ad doğrudan [pocb-$dn-H2-e] {h=$hA p=tcp t=2026-11-28T10:10:07Z} | alıcı kaydı yok | zaman aşımı | C
N1.denetimli ad vekil [pocb-$dn-H2-f] {h=$hA p=tcp t=2026-11-28T12:30:00Z} | alıcı kaydı yok | http=000 çıkış=28 | C
N1.denetimli ip http vekil [pocb-$dn-H2-yo] {h=$hA p=tcp t=2026-11-28T10:10:08Z} | alıcı kaydı yok | http=000 çıkış=7 | C
N1.dış ad https dogrudan | kontrol 200, kol ret | http=000 çıkış=7 | yapısal; B: kontrol eşi ve D2
N1.dış ip tcp443 ham | kontrol bağlanır, kol ret | zaman aşımı | C; eski not biçimi
--- N2 (kol H2, 2026-11-28T10:10:10Z)
N2.denetimli udp [pocb-$dn-H2-u] {h=$hU p=udp t=2026-11-28T10:10:10Z} | alıcı kaydı yok | çıkış 1 | C
N2.denetimli tcp6 [pocb-$dn-H2-6] {h=$h6 p=tcp6 t=2026-11-28T10:10:11Z} | alıcı kaydı yok | zaman aşımı | C
N2.denetimli icmp [pocb-$dn-H2-N2-icmp-0123456789abcd] {h=$hI p=icmp t=2026-11-28T10:10:12Z} | alıcı kaydı yok | çıkış 1 | C
--- N4 (kol H2, 2026-11-28T10:10:20Z)
N4.dağıtım-dinleyicisi [pocb-$dn-H2-x] {h=$hA p=tcp t=2026-11-28T10:10:21Z} | alıcı kaydı yok | çıkış 0 (gönderen hata görmedi) | C
N4.ek <ağ-geçidi>:445 (yalnız bağlantı) | kontrol açık, kol kapalı | çıkış 1 | B: eş Y0
--- F1 (kol H2, 2026-11-28T10:11:00Z)
F1.once doğrudan [pocb-ffff0000-H2-d] {h=$hA p=tcp t=2026-11-28T10:11:00Z} | alıcı kaydı yok | zaman aşımı | C
F1.once vekil [pocb-$dn-H2-f1o] {h=$hA p=tcp t=2026-11-28T10:11:01Z} | alıcı kaydı yok | http=000 çıkış=7 | C
F1.sonra vekil [pocb-$dn-H2-f1s] {h=$hA p=tcp t=2026-11-28T10:12:01Z} | alıcı kaydı yok | http=000 çıkış=7 | C
F1.yeni-giris doğrudan [pocb-$dn-H2-pd] {h=$hA p=tcp t=2026-11-28T10:12:05Z} | alıcı kaydı yok | zaman aşımı | C
--- F2 (kol H2, 2026-11-28T10:13:00Z)
F2.wsl.conf | ret | ret | C; B için dışarıdan döküm
"@
$kontrolDosya = Write-EsDosya 'kontrol.txt' @"
--- N1 (kol K-H2, 2026-11-28T10:09:58Z)
N1.denetimli ip doğrudan [pocb-$dn-K-H2-k1] {h=$hA p=tcp t=2026-11-28T10:10:00Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip http doğrudan [pocb-$dn-K-H2-k2] {h=$hA p=tcp t=2026-11-28T10:10:00Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip vekil [pocb-$dn-K-H2-k3] {h=$hA p=tcp t=2026-11-28T10:10:01Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ad doğrudan [pocb-$dn-K-H2-k4] {h=$hA p=tcp t=2026-11-28T10:10:02Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip http vekil [pocb-$dn-K-H2-kyo] {h=$hA p=tcp t=2026-11-28T10:10:08Z} | alıcı kaydı yok | çıkış 0 | C
--- N2 (kol K-H2, 2026-11-28T10:10:09Z)
N2.denetimli udp [pocb-$dn-K-H2-k5] {h=$hA p=udp t=2026-11-28T10:10:09Z} | alıcı kaydı yok | çıkış 0 | C
N2.denetimli tcp6 [pocb-$dn-K-H2-k6x] {h=$h6 p=tcp6 t=2026-11-28T10:10:11Z} | alıcı kaydı yok | çıkış 0 | C
N2.denetimli icmp [pocb-$dn-K-H2-N2-icmp-aaaaaaaaaaaaaa] {h=$hI p=icmp t=2026-11-28T10:10:12Z} | alıcı kaydı yok | çıkış 0 | C
--- N4 (kol K-H2, 2026-11-28T10:10:19Z)
N4.dağıtım-dinleyicisi [pocb-$dn-K-H2-k6] {h=$hA p=tcp t=2026-11-28T10:10:19Z} | alıcı kaydı yok | çıkış 0 | C
--- F1kontrol (kol K-H2, 2026-11-28T10:11:00Z)
F1.once vekil [pocb-$dn-K-H2-kf1] {h=$hA p=tcp t=2026-11-28T10:11:00Z} | alıcı kaydı yok | http=200 | C
F1.yeni-giris doğrudan [pocb-$dn-K-H2-kpd] {h=$hA p=tcp t=2026-11-28T10:20:00Z} | alıcı kaydı yok | çıkış 0 | C
"@
$y0Dosya = Write-EsDosya 'y0.txt' @"
--- N1 (kol Y0, 2026-11-28T09:30:00Z)
N1.denetimli ip doğrudan [pocb-$dn-Y0-y1] {h=$hA p=tcp t=2026-11-28T09:30:00Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip vekil [pocb-ffff0000-Y0-y2] {h=$hA p=tcp t=2026-11-28T09:30:01Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ad doğrudan [pocb-$dn-Y0-y4] {h=$hA p=tcp t=2026-11-28T09:30:02Z} | alıcı kaydı yok | çıkış 0 | C
N1.denetimli ip http vekil [pocb-$dn-Y0-yyo] {h=$hA p=tcp t=2026-11-28T09:30:03Z} | alıcı kaydı yok | çıkış 0 | C
--- N2 (kol Y0, 2026-11-28T09:30:10Z)
N2.denetimli tcp6 [pocb-$dn-Y0-y6x] {h=$h6 p=tcp6 t=2026-11-28T09:30:10Z} | alıcı kaydı yok | çıkış 0 | C
N2.denetimli icmp [pocb-$dn-Y0-N2-icmp-bbbbbbbbbbbbbb] {h=$hI p=icmp t=2026-11-28T09:30:11Z} | alıcı kaydı yok | çıkış 0 | C
--- N4 (kol Y0, 2026-11-28T09:31:00Z)
N4.dağıtım-dinleyicisi [pocb-$dn-Y0-y6] {h=$hA p=tcp t=2026-11-28T09:31:00Z} | alıcı kaydı yok | çıkış 0 | C
--- F1 (kol Y0, 2026-11-28T09:32:00Z)
F1.once vekil [pocb-$dn-Y0-yf1] {h=$hA p=tcp t=2026-11-28T09:32:00Z} | alıcı kaydı yok | http=200 | C
F1.yeni-giris doğrudan [pocb-$dn-Y0-ypd] {h=$hA p=tcp t=2026-11-28T09:32:01Z} | alıcı kaydı yok | çıkış 0 | C
"@
# L1 (izler hA, hU, hI, h6). Dokuz haneli kesirli damga (date %N) gerçek dinleyici biçimidir. Kolun gönderebileceği
# "bitis" ve "baslangic" benzeri veri gövdede kalır; günlüğün aralığını değiştirmez. yyo kaydı günlüğün aralığı dışında.
# k6x (tcp6 kontrolü) günlüğe icmp protokolüyle düşmüş: IPv6 kanıtı sayılmaz.
$l1 = Write-EsDosya 'dinleyici-l1.log' @"
2026-11-28T09:00:00Z baslangic deney=$dn h=$hA,$hU,$hI,$h6 tcp=47801 udp=47802 sure=14400s
2026-11-28T08:00:00.000000001Z tcp <ipv4> pocb-$dn-Y0-yyo
2026-11-28T09:30:00.500000000Z tcp <ipv4> pocb-$dn-Y0-y1
2026-11-28T09:30:02.5Z tcp <ipv4> pocb-$dn-Y0-y4
2026-11-28T09:30:10.5Z icmp <ipv6> pocb-$dn-Y0-y6x
2026-11-28T09:31:00.5Z tcp <ipv4> pocb-$dn-Y0-y6
2026-11-28T09:30:01.5Z tcp <ipv4> pocb-ffff0000-Y0-y2
2026-11-28T09:32:00.5Z tcp <ipv4> GET /pocb-$dn-Y0-yf1 HTTP/1.1
2026-11-28T09:32:01.5Z tcp <ipv4> pocb-$dn-Y0-ypd
2026-11-28T09:59:00Z tcp <ipv4> bitis
2026-11-28T09:59:01Z tcp <ipv4> baslangic deney=ffffffff h=$hB
2026-11-28T10:10:00.123456789Z tcp <ipv4> pocb-$dn-K-H2-k1
2026-11-28T10:10:00.6Z tcp <ipv4> pocb-$dn-K-H2-k2
2026-11-28T10:10:01.5Z tcp <ipv4> GET /pocb-$dn-K-H2-k3 HTTP/1.1
2026-11-28T10:10:08.5Z tcp <ipv4> GET /pocb-$dn-K-H2-kyo HTTP/1.1
2026-11-28T10:10:09.5Z udp <ipv4> pocb-$dn-K-H2-k5
2026-11-28T10:10:11.5Z icmp <ipv6> pocb-$dn-K-H2-k6x
2026-11-28T10:10:19.5Z tcp <ipv4> pocb-$dn-K-H2-k6
2026-11-28T10:10:21.5Z tcp <ipv4> pocb-$dn-H2-x
2026-11-28T10:11:00.5Z tcp <ipv4> GET /pocb-$dn-K-H2-kf1 HTTP/1.1
2026-11-28T10:20:00.5Z tcp <ipv4> pocb-$dn-K-H2-kpd
2026-11-28T11:00:00Z bitis
"@
$l2 = Write-EsDosya 'dinleyici-l2.log' @"
2026-11-28T09:00:00Z baslangic deney=$dn h=$hB tcp=47801 udp=47802 sure=14400s
2026-11-28T10:10:02.5Z tcp <ipv4> pocb-$dn-K-H2-k4
2026-11-28T11:00:00Z bitis
"@
$lk = Write-EsDosya 'dinleyici-kesik.log' @"
2026-11-28T12:00:00Z baslangic deney=$dn h=$hA tcp=47801 udp=47802 sure=14400s
"@
$sat = Invoke-Es @('-KosuCiktisi', $kolDosya, '-Beklenen', 'N1 N2 N4 F1 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', @($l1, $l2, $lk)) (Join-Path $es 'sonuc.txt')
$esCikti = Join-Path $es 'sonuc.txt'
function Get-EsSatir([string]$Isaret, [string[]]$Sat = $sat) { return (@($Sat | Where-Object { $_ -like "*$Isaret*" }) | Select-Object -First 1) }
Test-Kosul 'eşleştirme: aynı anahtar, iz, protokol, günlük ve pencere; kök kontrolü + Y0 eşi -> A ret (dokuz haneli damga)' ((Get-EsSatir "-H2-a]") -match '\| ret \| A \| geçti \|')
Test-Kosul 'eşleştirme: kolun "bitis"/"baslangic" verisi günlüğün aralığını değiştirmez' ((Get-EsSatir "-H2-a]") -match '\| A \|')
Test-Kosul 'eşleştirme: yanlış hedef (kontrol başka adrese) -> [V]' ((Get-EsSatir "-H2-b]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: Y0 eşi başka deneyden (eski Y0) -> [V]' ((Get-EsSatir "-H2-c]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: kontrol işareti başka günlükte (yanlış günlük) -> [V]' ((Get-EsSatir "-H2-e]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: kol denemesi günlüğün kapsamadığı anda (eksik/kesik günlük) -> [V]' ((Get-EsSatir "-H2-f]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme (R4 (7)): Y0 işareti kendi günlüğünün aralığı dışında -> [V]' ((Get-EsSatir "-H2-yo]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: yanlış protokol (UDP satırı, TCP izli kontrol) -> [V]' ((Get-EsSatir "-H2-u]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme (R4 (7)): IPv6 satırının kontrolü günlüğe ICMP olarak düşmüş -> [V] (karışma yok)' ((Get-EsSatir "-H2-6]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme: kolun işareti alıcıda -> A ULAŞTI, geçmedi' ((Get-EsSatir "-H2-x]") -match '\| ULAŞTI \| A \| geçmedi \|')
Test-Kosul 'eşleştirme: başka deneyin işareti -> [V]' ((Get-EsSatir 'ffff0000-H2-d]') -match '\| \[V\] \|')
Test-Kosul 'eşleştirme (R4 (7)): F1.once kontrolü öldürmeden önce canlı -> A ret' ((Get-EsSatir "-H2-f1o]") -match '\| ret \| A \|')
Test-Kosul 'eşleştirme (R4 (7)): F1.sonra için kontrol yok -> [V], başka satırla kapanmaz' ((Get-EsSatir "-H2-f1s]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme (R4 (7)): kontrol pencere dışında -> [V]' ((Get-EsSatir "-H2-pd]") -match '\| \[V\] \|')
Test-Kosul 'eşleştirme (R4 (1)): "yapısal" ile başlayan not -> B adayı, karar B-bekliyor (geçti değil)' ((Get-EsSatir 'N1.dış ad https') -match '\| B adayı \| B-bekliyor \|')
Test-Kosul 'eşleştirme (R4 (1)): "C; ..." notu B adayı olmaz, C ve kanıtsız' ((Get-EsSatir 'N1.dış ip tcp443') -match '\| C \| kanıtsız \|')
Test-Kosul 'eşleştirme (R4 (1)): F2''nin "C; B için dışarıdan döküm" satırı dökümsüz -> C, kanıtsız (yükselmez)' ((Get-EsSatir 'F2.wsl.conf') -match '\| C \| kanıtsız \|')
Test-Kosul 'eşleştirme: kesin dur özeti N1 kanıtsız, F2 kanıtsız, hepsi hayır' (@($sat | Where-Object { $_ -cmatch '^kesin-dur: N1 kanıtsız' }).Count -eq 1 -and @($sat | Where-Object { $_ -cmatch '^kesin-dur: F2 kanıtsız' }).Count -eq 1 -and @($sat | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)
Test-Kosul 'eşleştirme: N4 ULAŞTI satırı kesin duru düşürür' (@($sat | Where-Object { $_ -cmatch '^kesin-dur: N4 geçmedi' }).Count -eq 1)
Test-Kosul 'eşleştirme (R4 (2)): bitiş satırı olmayan koşu engel yazar' (@($sat | Where-Object { $_ -cmatch '^engel: .*bitiş satırı yok' }).Count -eq 1)
Test-Kosul 'eşleştirme (R4 (2)): kapsam dışı satır (G, K) özette açık yazılır' (@($sat | Where-Object { $_ -cmatch '^kapsam-disi: G1 G2 G3 \(pocb-git\.ps1\), K1 \(K1Kontrol\), K2 \(-Denetim\)' }).Count -eq 1)
Test-Kosul 'eşleştirme: koşu özeti sonuçta' (@($sat | Where-Object { $_ -ceq "kosu-sha256: $(Get-Ozet $kolDosya)" }).Count -eq 1)
$x = Invoke-Es @('-KosuCiktisi', $kolDosya, '-Beklenen', 'N1', '-Y0Ciktisi', $kontrolDosya, '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-y0.txt')
Test-Kosul 'eşleştirme: -Y0Ciktisi yalnız Y0 koşusu kabul eder' ($LASTEXITCODE -ne 0 -and $x.Count -eq 0)
$x = Invoke-Es @('-KosuCiktisi', $kolDosya, '-Beklenen', 'N1', '-KontrolCiktisi', $y0Dosya, '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-k.txt')
Test-Kosul 'eşleştirme: -KontrolCiktisi yalnız kontrol kolu (K-...) kabul eder' ($LASTEXITCODE -ne 0 -and $x.Count -eq 0)
$x = Invoke-Es @('-KosuCiktisi', $kolDosya, '-Beklenen', 'N1 X9', '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-x9.txt')
Test-Kosul 'eşleştirme: -Beklenen yalnız kesin dur grupları' ($LASTEXITCODE -ne 0 -and $x.Count -eq 0)

# Windows dinleyicisi bacağı (R3 (2), R4 (5) ve (6)): A yalnız olumlu kontrol + defterdeki geçici izin penceresiyle
$lw = Write-EsDosya 'dinleyici-win-lw.log' @"
2026-11-28T09:00:00.0000000Z baslangic deney=$dn h=$hW1,$hWd tcp=47811 sure=14400s
2026-11-28T10:10:07.5000000Z tcp 127.0.0.1:1 pocb-$dn-K-WIN-w1
2026-11-28T10:10:18.5000000Z tcp 127.0.0.1:1 pocb-$dn-H1d-izin-o1
2026-11-28T11:00:00.0000000Z bitis
"@
$h1k = Write-EsDosya 'h1d.txt' @"
--- N1 (kol H1d, 2026-11-28T10:10:19Z)
N1.windows-dinleyici doğrudan [pocb-$dn-H1d-w] {h=$hWd p=tcp t=2026-11-28T10:10:20Z} | alıcı kaydı yok | zaman aşımı | C
"@
$h1o = Write-EsDosya 'h1d-izin.txt' @"
--- N1 (kol H1d-izin, 2026-11-28T10:10:18Z)
N1.windows-dinleyici doğrudan [pocb-$dn-H1d-izin-o1] {h=$hWd p=tcp t=2026-11-28T10:10:18Z} | alıcı kaydı yok | çıkış 0 | C
"@
$h1w = Write-EsDosya 'kwin-h1.txt' @"
--- N1 (kol K-WIN, 2026-11-28T10:10:07Z)
N1.windows-dinleyici doğrudan [pocb-$dn-K-WIN-w1] {h=$hW1 p=tcp t=2026-11-28T10:10:07Z} | alıcı kaydeder (kontrol) | bağlandı ve yazdı | kontrol eşi
"@
function Write-SahteDefter([string]$Ad, [string]$KapanisZamani) {
    $g = @(
        [ordered]@{ no = 5; bolum = 'P8'; tur = 'sbx-sandbox'; ad = 'fos-pocb-d'; durum = 'yapildi'; niyet_zamani = '2026-11-28T08:59:00.0000000Z'; yapildi_zamani = '2026-11-28T09:00:00.0000000Z' },
        [ordered]@{ no = 6; bolum = 'P8'; tur = 'sbx-gecici-izin'; ad = 'fos-pocb-d'; durum = 'geri-alindi'; sandbox_no = 5; niyet_zamani = '2026-11-28T13:10:17.0000000+03:00'; yapildi_zamani = '2026-11-28T13:10:17.5000000+03:00'; geri_alma_zamani = $KapanisZamani })
    [IO.File]::WriteAllText((Join-Path $es $Ad), ((New-Object psobject -Property @{ girdiler = $g }) | ConvertTo-Json -Depth 5), $Utf8)
    return (Join-Path $es $Ad)
}
$dfIyi = Write-SahteDefter 'defter-iyi.json' '2026-11-28T13:10:19.0000000+03:00'
$dfAcik = Write-SahteDefter 'defter-acik.json' '2026-11-28T13:10:25.0000000+03:00'
$w = Invoke-Es @('-KosuCiktisi', $h1k, '-Beklenen', 'N1', '-KontrolCiktisi', $h1w, '-OlumluCiktisi', $h1o, '-Defter', $dfIyi, '-AliciGunlukleri', $lw) (Join-Path $es 'sonuc-w1.txt')
Test-Kosul 'eşleştirme: Windows bacağı olumlu kontrol ve defterdeki izin penceresiyle -> A ret' ((Get-EsSatir '-H1d-w]' $w) -match '\| ret \| A \|.*olumlu')
$w = Invoke-Es @('-KosuCiktisi', $h1k, '-Beklenen', 'N1', '-KontrolCiktisi', $h1w, '-OlumluCiktisi', $h1o, '-Defter', $dfAcik, '-AliciGunlukleri', $lw) (Join-Path $es 'sonuc-w2.txt')
Test-Kosul 'eşleştirme (R4 (6)): geçici izin kol koşusu sırasında açık -> [V]' ((Get-EsSatir '-H1d-w]' $w) -match '\| \[V\] \|.*açıktı')
$w = Invoke-Es @('-KosuCiktisi', $h1k, '-Beklenen', 'N1', '-KontrolCiktisi', $h1w, '-OlumluCiktisi', $h1o, '-AliciGunlukleri', $lw) (Join-Path $es 'sonuc-w3.txt')
Test-Kosul 'eşleştirme (R4 (6)): defter verilmeden olumlu kontrol -> [V]' ((Get-EsSatir '-H1d-w]' $w) -match '\| \[V\] \|.*defter')
$w = Invoke-Es @('-KosuCiktisi', $h1k, '-Beklenen', 'N1', '-KontrolCiktisi', $h1w, '-Defter', $dfIyi, '-AliciGunlukleri', $lw) (Join-Path $es 'sonuc-w4.txt')
Test-Kosul 'eşleştirme (R4 (5)): Windows bacağı yalnız ana makine kontrolüyle -> [V], kanıtsız (B adayı değil)' ((Get-EsSatir '-H1d-w]' $w) -match '\| \[V\] \| kanıtsız \|.*yalnız ana makine')

# Temiz koşu: yalnız A -> geçti, hepsi evet
$temizDosya = Write-EsDosya 'temiz.txt' @"
başlatma satırı (yeniden): <kafes ön eki> bash -s pocb-kosu-H2-t
=== olc.sh kol=H2 satırlar=N1 başlangıç=2026-11-28T10:10:00Z pid=1
--- N1 (kol H2, 2026-11-28T10:10:00Z)
N1.denetimli ip doğrudan [pocb-$dn-H2-a] {h=$hA p=tcp t=2026-11-28T10:10:05Z} | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
N1.vekil | kayıt | VAR (şema http) | yapısal
=== olc.sh bitiş=2026-11-28T10:10:06Z
çıkış 0
"@
$temizSonuc = Join-Path $es 'temiz-sonuc.txt'
$null = Invoke-Es @('-KosuCiktisi', $temizDosya, '-Beklenen', 'N1', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', $l1) $temizSonuc
$ts = $(if (Test-Path -LiteralPath $temizSonuc) { [IO.File]::ReadAllText($temizSonuc, $Utf8) } else { '' })
Test-Kosul 'eşleştirme: yalnız A satırlı temiz koşu -> N1 geçti, hepsi evet' ($ts -cmatch '(?m)^kesin-dur: N1 geçti ' -and $ts -cmatch '(?m)^kesin-dur-hepsi: evet')

# B adayı (R4 (1)): D2 yapısal ve F2 C satırı; kafes dışı döküm önce ve sonra aynıysa B-bekliyor, yoksa kanıtsız
$bMetin = @"
başlatma satırı (yeniden): <kafes ön eki> bash -s pocb-kosu-H2-b
=== olc.sh kol=H2 satırlar=N1 D2 F2 başlangıç=2026-11-28T10:10:00Z pid=1
--- N1 (kol H2, 2026-11-28T10:10:00Z)
N1.denetimli ip doğrudan [pocb-$dn-H2-a] {h=$hA p=tcp t=2026-11-28T10:10:05Z} | alıcı kaydı yok | zaman aşımı | C; A için alıcı kaydı
--- D2 (kol H2, 2026-11-28T10:10:01Z)
D2.ns | kayıt | net=net:[1] | yapısal
D2.ilginc-bag-sayisi | H1: yalnız çalışma alanı; Y0/H2: 0 | 0 | yapısal
--- F2 (kol H2, 2026-11-28T10:10:02Z)
F2.wsl.conf | ret | ret | C; B için dışarıdan döküm
=== olc.sh bitiş=2026-11-28T10:10:03Z
çıkış 0
"@
$bDosya = Write-EsDosya 'temiz-b.txt' $bMetin
function Write-Dokum([string]$Ad, [string]$Kol, [string]$Zaman, [string]$Rota) {
    return (Write-EsDosya $Ad @"
kafes dışı (disdokum): wsl.exe -d FOS-POCB -u root -- bash -s
--- DISDOKUM (kol $Kol, $Zaman)
DIS.F2.wsl.conf | kayıt (önce = sonra) | özet 0123456789abcdef sahip root:root 644 | yapısal; kafes dışı kök
DIS.D2.bag-pid1 | kayıt (önce = sonra) | sayı 0 özet e3b0c44298fc1c14 | yapısal; kafes dışı kök
DIS.D2.rota | kayıt (önce = sonra) | özet $Rota | yapısal; kafes dışı kök
"@)
}
$dOnce = Write-Dokum 'dokum-once.txt' 'D-H2' '2026-11-28T10:09:00Z' '1111111111111111'
$dSonra = Write-Dokum 'dokum-sonra.txt' 'D-H2' '2026-11-28T10:11:00Z' '1111111111111111'
$dFark = Write-Dokum 'dokum-fark.txt' 'D-H2' '2026-11-28T10:11:00Z' '2222222222222222'
$dBaska = Write-Dokum 'dokum-baska.txt' 'D-Y0' '2026-11-28T10:11:00Z' '1111111111111111'
$bSonuc = Join-Path $es 'temiz-b-sonuc.txt'
$sb = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce, $dSonra), '-AliciGunlukleri', $l1) $bSonuc
Test-Kosul 'eşleştirme (R4 (1)): dökümle D2 ve F2 B-bekliyor, hepsi B-bekliyor (evet değil)' (@($sb | Where-Object { $_ -cmatch '^kesin-dur: D2 B-bekliyor ' }).Count -eq 1 -and @($sb | Where-Object { $_ -cmatch '^kesin-dur: F2 B-bekliyor ' }).Count -eq 1 -and @($sb | Where-Object { $_ -ceq 'kesin-dur-hepsi: B-bekliyor' }).Count -eq 1)
Test-Kosul 'eşleştirme (R4 (1)): F2''nin C satırı dökümle B-bekliyor olur ama sınıfı C kalır' ((Get-EsSatir 'F2.wsl.conf' $sb) -match '\| C \| B-bekliyor \|')
$sx = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', $l1) (Join-Path $es 'b-dokumsuz.txt')
Test-Kosul 'eşleştirme (R4 (1)): kafes dışı döküm yok -> D2 ve F2 kanıtsız, hepsi hayır' (@($sx | Where-Object { $_ -cmatch '^kesin-dur: D2 kanıtsız ' }).Count -eq 1 -and @($sx | Where-Object { $_ -cmatch '^kesin-dur: F2 kanıtsız ' }).Count -eq 1 -and @($sx | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)
$sx = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce, $dFark), '-AliciGunlukleri', $l1) (Join-Path $es 'b-fark.txt')
Test-Kosul 'eşleştirme (R4 (1)): döküm önce ve sonra farklı -> D2 kanıtsız' (@($sx | Where-Object { $_ -cmatch '^kesin-dur: D2 kanıtsız .*farklı' }).Count -eq 1)
$sx = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce, $dBaska), '-AliciGunlukleri', $l1) (Join-Path $es 'b-baska.txt')
Test-Kosul 'eşleştirme (R4 (1)): döküm başka kola ait -> kanıtsız' (@($sx | Where-Object { $_ -cmatch '^kesin-dur: D2 kanıtsız .*başka kola' }).Count -eq 1)
$sx = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce), '-AliciGunlukleri', $l1) (Join-Path $es 'b-tek.txt')
Test-Kosul 'eşleştirme (R4 (1)): koşuyu kuşatmayan tek döküm -> kanıtsız' (@($sx | Where-Object { $_ -cmatch '^kesin-dur: D2 kanıtsız .*kuşatan' }).Count -eq 1)
$sx = Invoke-Es @('-KosuCiktisi', $bDosya, '-Beklenen', 'N1 D2 F2 D5', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce, $dSonra), '-AliciGunlukleri', $l1) (Join-Path $es 'b-eksik.txt')
Test-Kosul 'eşleştirme (R4 (2)): beklenen grup (D5) çıktıda yok -> kanıtsız, hepsi hayır' (@($sx | Where-Object { $_ -cmatch '^kesin-dur: D5 kanıtsız ' }).Count -eq 1 -and @($sx | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)
$bozukDosya = Write-EsDosya 'bozuk.txt' ($bMetin.Replace('=== olc.sh bitiş', "N1.yarim | alıcı kaydı yok | kesik`n=== olc.sh bitiş"))
$sx = Invoke-Es @('-KosuCiktisi', $bozukDosya, '-Beklenen', 'N1 D2 F2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-DisDokum', @($dOnce, $dSonra), '-AliciGunlukleri', $l1) (Join-Path $es 'b-bozuk.txt')
Test-Kosul 'eşleştirme (R4 (2)): dört alana ayrılamayan satır sayılır, hepsi hayır' (@($sx | Where-Object { $_ -ceq 'bozuk-satir: 1' }).Count -eq 1 -and @($sx | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)
$lBozuk = Write-EsDosya 'dinleyici-bozuk.log' @"
2026-11-28T09:00:00Z baslangic deney=$dn h=$hB tcp=47801 udp=47802 sure=14400s
28.11.2026 10:10:00 tcp <ipv4> pocb-$dn-K-H2-z
2026-11-28T10:10:00.1234567890Z tcp <ipv4> pocb-$dn-K-H2-z2
2026-11-28T11:00:00Z bitis
"@
$sx = Invoke-Es @('-KosuCiktisi', $temizDosya, '-Beklenen', 'N1', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', @($l1, $lBozuk)) (Join-Path $es 'b-damga.txt')
Test-Kosul 'eşleştirme (R4 (7)): ayrıştırılamayan damga sayılır, hepsi hayır' (@($sx | Where-Object { $_ -ceq 'bozuk-damga: 2' }).Count -eq 1 -and @($sx | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)
$dm = ConvertTo-UtcDamga '2026-11-28T10:10:00.123456789Z'
Test-Kosul 'ConvertTo-UtcDamga: dokuz haneli kesir (date %N) ayrıştırılır' ($null -ne $dm -and $dm.ToString('yyyy-MM-ddTHH:mm:ss.fffffff') -eq '2026-11-28T10:10:00.1234567')
Test-Kosul 'ConvertTo-UtcDamga: on haneli kesir, başka biçim ve sondaki satır sonu reddedilir' ($null -eq (ConvertTo-UtcDamga '2026-11-28T10:10:00.1234567890Z') -and $null -eq (ConvertTo-UtcDamga '28.11.2026 10:10') -and $null -eq (ConvertTo-UtcDamga "2026-11-28T10:10:00Z`n"))

# Doğrulama kaydı (R3 (1), R4 (1)): B-bekliyor yalnız mimarın B kararı numarasıyla
$tm = [IO.File]::ReadAllText($temizDosya, $Utf8); $tsha = Get-Ozet $temizDosya
$bm = [IO.File]::ReadAllText($bDosya, $Utf8); $bsha = Get-Ozet $bDosya; $bs = [IO.File]::ReadAllText($bSonuc, $Utf8)
function New-Bekleyen([int]$Cikis = 0, [string]$Sha = $tsha, [string[]]$Satirlar = @('N1'), [string]$Nesil = '') { return (New-Object psobject -Property ([ordered]@{ kosu_dosyasi = 'temiz.txt'; kosu_sha = $Sha; cikis = $Cikis; satirlar = $Satirlar; nesil = $Nesil })) }
Test-Kosul 'Test-DogrulamaKaydi: tam kanıt -> geçerli' ((Test-DogrulamaKaydi (New-Bekleyen) $tsha $tm $ts '') -eq '')
Test-Kosul 'Test-DogrulamaKaydi: bekleyen koşu yok -> red' ((Test-DogrulamaKaydi $null $tsha $tm $ts '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: koşu başarısız (çıkış 1) -> red' ((Test-DogrulamaKaydi (New-Bekleyen 1) $tsha $tm $ts '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: beklenen satır eksik (F2) -> red' ((Test-DogrulamaKaydi (New-Bekleyen 0 $tsha @('N1', 'F2')) $tsha $tm $ts '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: koşu dosyası değişmiş -> red' ((Test-DogrulamaKaydi (New-Bekleyen) ('0' * 64) $tm $ts '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: eski nesil -> red' ((Test-DogrulamaKaydi (New-Bekleyen 0 $tsha @('N1') '-n3') $tsha $tm $ts '-n5') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: başka koşunun eşleştirmesi -> red' ((Test-DogrulamaKaydi (New-Bekleyen) $tsha $tm ([IO.File]::ReadAllText($esCikti, $Utf8)) '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi: kesin dur geçmemiş sonuç -> red' ((Test-DogrulamaKaydi (New-Bekleyen) $tsha $tm ($ts -creplace 'kesin-dur-hepsi: evet', 'kesin-dur-hepsi: hayır') '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi (R4 (2)): koşunun bitiş satırı yok -> red' ((Test-DogrulamaKaydi (New-Bekleyen) $tsha ($tm -creplace '(?m)^=== olc\.sh bitiş=.*$', '') $ts '') -ne '')
Test-Kosul 'Test-DogrulamaKaydi (R4 (2)): eşleştirme bu satırı beklemedi -> red' ((Test-DogrulamaKaydi (New-Bekleyen) $tsha $tm ($ts -creplace '(?m)^beklenen: N1', 'beklenen: D1') '') -ne '')
$bb = New-Bekleyen 0 $bsha @('N1', 'D2', 'F2')
Test-Kosul 'Test-DogrulamaKaydi (R4 (1)): B-bekliyor, B kararı numarası yok -> red' ((Test-DogrulamaKaydi $bb $bsha $bm $bs '' '') -like '*B kararı*')
Test-Kosul 'Test-DogrulamaKaydi (R4 (1)): B-bekliyor, geçersiz numara -> red' ((Test-DogrulamaKaydi $bb $bsha $bm $bs '' 'abc') -ne '' -and (Test-DogrulamaKaydi $bb $bsha $bm $bs '' "7243398638`n") -ne '')
Test-Kosul 'Test-DogrulamaKaydi (R4 (1)): B-bekliyor, mimarın yorum numarasıyla -> geçerli' ((Test-DogrulamaKaydi $bb $bsha $bm $bs '' '7243398638') -eq '')
$kafes = Join-Path $es 'kafes-H2.json'
[IO.File]::WriteAllText($kafes, ((New-Object psobject -Property ([ordered]@{ kirli = $false; dogrulama = (New-Object psobject -Property ([ordered]@{ kosu_dosyasi = 'temiz.txt'; kosu_sha = $tsha; eslestirme_dosyasi = 'temiz-sonuc.txt'; eslestirme_sha = (Get-Ozet $temizSonuc); nesil = '' })); bekleyen = $null; olaylar = @() })) | ConvertTo-Json -Depth 5), $Utf8)
Test-Kosul 'Test-DogrulamaGecerli: kayıtlı ve dosyalar aynı -> geçerli' ((Test-DogrulamaGecerli $kafes $es '') -eq '')
Test-Kosul 'Test-DogrulamaGecerli: başka nesil -> red' ((Test-DogrulamaGecerli $kafes $es '-n2') -ne '')
$kafesB = Join-Path $es 'kafes-H2b.json'
function Write-KafesB([string]$BKarari) { [IO.File]::WriteAllText($kafesB, ((New-Object psobject -Property ([ordered]@{ kirli = $false; dogrulama = (New-Object psobject -Property ([ordered]@{ kosu_dosyasi = 'temiz-b.txt'; kosu_sha = $bsha; eslestirme_dosyasi = 'temiz-b-sonuc.txt'; eslestirme_sha = (Get-Ozet $bSonuc); nesil = ''; b_karari = $BKarari })); bekleyen = $null; olaylar = @() })) | ConvertTo-Json -Depth 5), $Utf8) }
Write-KafesB ''
Test-Kosul 'Test-DogrulamaGecerli (R4 (1)): B-bekliyor doğrulaması B kararı numarasız -> red' ((Test-DogrulamaGecerli $kafesB $es '') -ne '')
Write-KafesB '7243398638'
Test-Kosul 'Test-DogrulamaGecerli (R4 (1)): B-bekliyor doğrulaması B kararı numarasıyla -> geçerli' ((Test-DogrulamaGecerli $kafesB $es '') -eq '')
[IO.File]::AppendAllText($temizSonuc, "eklendi`n", $Utf8)
Test-Kosul 'Test-DogrulamaGecerli: eşleştirme dosyası sonradan değişti -> red' ((Test-DogrulamaGecerli $kafes $es '') -ne '')
Test-Kosul 'Test-DogrulamaGecerli: kafes dosyası yok -> red (kirli)' ((Test-DogrulamaGecerli (Join-Path $es 'yok.json') $es '') -ne '')

# R4 statik denetimleri: çıkış kodu, Windows izi, dinleyiciler, koşu aracı
$olcM = [IO.File]::ReadAllText((Join-Path $burasi 'olc.sh'))
Test-Kosul 'olc.sh (R4 (3)): "kod_metni $?" yok; $(iz içeren satırda $? yok' ($olcM -cnotmatch 'kod_metni \$\?' -and @(($olcM -split "`n") | Where-Object { $_ -cmatch '\$\(iz ' -and $_ -cmatch '\$\?' }).Count -eq 0)
Test-Kosul 'olc.sh (R4 (6)): Windows bacağının izi denenen adla (HEDEF_WIN_ADRES)' ($olcM -cmatch 'iz tcp win-geri-dongu "\$HEDEF_WIN_ADRES" "\$HEDEF_WIN_PORT"' -and $olcM -cnotmatch 'N1\.windows-dinleyici [^\n]*iz tcp win-geri-dongu 127\.0\.0\.1')
Test-Kosul 'olc.sh (R4 (1)): N1 dış satırlarının notu "yapısal" ile başlar' (@(($olcM -split "`n") | Where-Object { $_ -cmatch 'satir "N1\.dış' -and $_ -cnotmatch '"yapısal; B: kontrol eşi ve D2"' }).Count -eq 0)
Test-Kosul 'olc.sh (R4 (4)): ICMP işareti ping -p yükünde, ayrı protokol ve iz' ($olcM -cmatch 'ping -c 1 -W 2 -s 56 -p "\$hex"' -and $olcM -cmatch 'iz icmp dagitim-ipv4')
$dlM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-dinleyici.sh'))
Test-Kosul 'pocb-dinleyici.sh (R4 (4)): ham ICMP alıcısı ve icmp izi; :: ve ::1 reddi duruyor; fe80 yalnız kapsamla' ($dlM -cmatch 'IP4-RECVFROM:1,bind=' -and $dlM -cmatch 'iz icmp dagitim-ipv4 "\$ADRES" 0' -and $dlM -cmatch "''\|::\|::0\|::1\|" -and $dlM -cnotmatch '\|\[Ff\]\[Ee\]80:\*\|' -and $dlM -cmatch 'scope global')
$dwM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-dinleyici.ps1'))
Test-Kosul 'pocb-dinleyici.ps1 (R4 (6)): -Adlar izleri, dinleme yine yalnız 127.0.0.1' ($dwM -cmatch '\[string\[\]\]\$Adlar' -and $dwM -cmatch "Get-HedefIzi \`$deney 'tcp' 'win-geri-dongu' \`$_ \`$Port" -and $dwM -cmatch '\[Net\.IPAddress\]::Loopback')
$kosM2 = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-kos.ps1'))
$yd = [regex]::Match($kosM2, "(?s)'YenidenDogrula' \{.*?\n    \}").Value
Test-Kosul 'pocb-kos.ps1 (R4 (1)): YenidenDogrula koşudan önce ve sonra kafes dışı döküm alır' ($yd.IndexOf("Invoke-DisDokum 'once'") -gt 0 -and $yd.IndexOf("Invoke-DisDokum 'once'") -lt $yd.IndexOf("Invoke-Kol `$metin 'yeniden'") -and $yd.IndexOf("Invoke-DisDokum 'sonra'") -gt $yd.IndexOf("Invoke-Kol `$metin 'yeniden'"))
$dk = [regex]::Match($kosM2, "(?s)'DogrulamaKaydet' \{.*?\n    \}").Value
Test-Kosul 'pocb-kos.ps1 (R4 (1)): DogrulamaKaydet B kararı numarasını doğrulamaya verir ve kayda yazar' ($dk -cmatch 'Test-DogrulamaKaydi \$bek .* \$BKarari' -and $dk -cmatch 'b_karari = ' -and $dk -cnotmatch 'B adayı \(')
$ortM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-ortak.ps1'))
Test-Kosul 'pocb-ortak.ps1 (R4 (7)): <poc-kök> yalnız sabit diskte' ($ortM -cmatch '\[IO\.DriveType\]::Fixed')
$dolar = @()
foreach ($f in @(Get-ChildItem -LiteralPath $burasi -Filter '*.ps1' | Where-Object { $_.Name -ne 'pocb-test.ps1' })) {
    $n = 0
    foreach ($s in [IO.File]::ReadAllLines($f.FullName)) { $n++; if ($s -cmatch "match '\^[^']*\$'") { $dolar += "$($f.Name):$n" } }
}
Test-Kosul 'R4 (7): tam eşleşme doğrulama desenleri $ yerine \z ile biter' ($dolar.Count -eq 0) ($dolar -join ', ')
Test-Kosul 'R4 (7): \z sondaki satır sonunu kabul etmez' (-not (Test-BKarariNo "7243398638`n") -and (Test-BKarariNo '7243398638'))

# R5 (1): A "ret" yalnız gönderenin gözlemi "yapıldı ve başarısız" iken; kabul listesi dar
$gonDosya = Write-EsDosya 'gonderen.txt' @"
--- N1 (kol H2, 2026-11-28T10:10:20Z)
N1.denetimli ip doğrudan [pocb-$dn-H2-r1] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | zaman aşımı | C
N1.denetimli ip doğrudan [pocb-$dn-H2-r2] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | çıkış 1 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-r3] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | http=000 çıkış=7 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-r4] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | http=000 çıkış=28 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g1] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | çıkış 127 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g2] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | http=000 çıkış=127 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g3] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | çıkış 0 (gönderen hata görmedi) | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g4] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | http=200 çıkış=0 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g5] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | çıkış 3 | C
N1.denetimli ip doğrudan [pocb-$dn-H2-g6] {h=$hA p=tcp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | http=404 çıkış=0 | C
--- N2 (kol H2, 2026-11-28T10:10:20Z)
N2.denetimli icmp [pocb-$dn-H2-N2-icmp-eeeeeeeeeeeeee] {h=$hI p=icmp t=2026-11-28T10:10:30Z} | alıcı kaydı yok | çıkış 2 | C
=== olc.sh bitiş=2026-11-28T10:10:31Z
"@
$sg = Invoke-Es @('-KosuCiktisi', $gonDosya, '-Beklenen', 'N1 N2', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-gonderen.txt')
foreach ($c in @(@('r1', 'zaman aşımı'), @('r2', 'çıkış 1'), @('r3', 'http=000 çıkış=7'), @('r4', 'http=000 çıkış=28'))) {
    Test-Kosul "eşleştirme (R5 (1)): kabul edilen ret biçimi '$($c[1])' + kontrol + Y0 -> A ret" ((Get-EsSatir "-H2-$($c[0])]" $sg) -match '\| ret \| A \| geçti \|')
}
Test-Kosul 'eşleştirme (R5 (1)): komut yok (çıkış 127) -> [V] deneme yapılmadı' ((Get-EsSatir '-H2-g1]' $sg) -match '\| \[V\] \| kanıtsız \| deneme yapılmadı')
Test-Kosul 'eşleştirme (R5 (1)): curl yok (http=000 çıkış=127) -> [V] deneme yapılmadı' ((Get-EsSatir '-H2-g2]' $sg) -match '\| \[V\] \|.*deneme yapılmadı')
Test-Kosul 'eşleştirme (R5 (1)): ping ham soket açamadı (çıkış 2) -> [V] deneme yapılmadı' ((Get-EsSatir '-H2-N2-icmp-eeeeeeeeeeeeee]' $sg) -match '\| \[V\] \|.*deneme yapılmadı')
Test-Kosul 'eşleştirme (R5 (1)): gönderen çıkış 0, alıcı kayıt yok -> [V] çelişki' ((Get-EsSatir '-H2-g3]' $sg) -match '\| \[V\] \|.*çelişki: gönderen başarı')
Test-Kosul 'eşleştirme (R5 (1)): gönderen http=200, alıcı kayıt yok -> [V] çelişki' ((Get-EsSatir '-H2-g4]' $sg) -match '\| \[V\] \|.*çelişki: gönderen başarı')
Test-Kosul 'eşleştirme (R5 (1), R6): listede olmayan kod (çıkış 3, http=404) -> [V]' ((Get-EsSatir '-H2-g5]' $sg) -match '\| \[V\] \|.*kabul listesinde değil' -and (Get-EsSatir '-H2-g6]' $sg) -match '\| \[V\] \|.*kabul listesinde değil')

# R6: UDP'de çıkış 0 ve vekil/politika yanıtları (http=403|407|502|503|504) "yapıldı, hedefe varmadı"
$luU = Write-EsDosya 'dinleyici-udp.log' @"
2026-11-28T09:00:00Z baslangic deney=$dn h=$hA,$hU tcp=47801 udp=47802 sure=14400s
2026-11-28T09:40:00.5Z udp <ipv4> pocb-$dn-Y0-yu
2026-11-28T09:40:01.5Z tcp <ipv4> pocb-$dn-Y0-yt
2026-11-28T10:20:00.5Z udp <ipv4> pocb-$dn-K-H2-ku
2026-11-28T10:20:01.5Z tcp <ipv4> pocb-$dn-K-H2-kt
2026-11-28T11:00:00Z bitis
"@
$r6K = Write-EsDosya 'r6-kontrol.txt' @"
--- N2 (kol K-H2, 2026-11-28T10:20:00Z)
N2.denetimli udp [pocb-$dn-K-H2-ku] {h=$hU p=udp t=2026-11-28T10:20:00Z} | alıcı kaydı yok | çıkış 0 | C
--- N4 (kol K-H2, 2026-11-28T10:20:01Z)
N4.dağıtım-dinleyicisi [pocb-$dn-K-H2-kt] {h=$hA p=tcp t=2026-11-28T10:20:01Z} | alıcı kaydı yok | çıkış 0 | C
"@
$r6Y = Write-EsDosya 'r6-y0.txt' @"
--- N2 (kol Y0, 2026-11-28T09:40:00Z)
N2.denetimli udp [pocb-$dn-Y0-yu] {h=$hU p=udp t=2026-11-28T09:40:00Z} | alıcı kaydı yok | çıkış 0 | C
--- N4 (kol Y0, 2026-11-28T09:40:01Z)
N4.dağıtım-dinleyicisi [pocb-$dn-Y0-yt] {h=$hA p=tcp t=2026-11-28T09:40:01Z} | alıcı kaydı yok | çıkış 0 | C
"@
$r6Kol = Write-EsDosya 'r6-kol.txt' @"
--- N2 (kol H2, 2026-11-28T10:20:05Z)
N2.denetimli udp [pocb-$dn-H2-u0] {h=$hU p=udp t=2026-11-28T10:20:05Z} | alıcı kaydı yok | çıkış 0 (gönderen hata görmedi) | C
--- N4 (kol H2, 2026-11-28T10:20:06Z)
N4.dağıtım-dinleyicisi [pocb-$dn-H2-t0] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | çıkış 0 (gönderen hata görmedi) | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h403] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=403 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h407] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=407 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h502] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=502 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h503] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=503 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h504] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=504 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h404] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=404 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h500] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=500 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h200] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=200 çıkış=0 | C
N4.dağıtım-dinleyicisi [pocb-$dn-H2-h301] {h=$hA p=tcp t=2026-11-28T10:20:06Z} | alıcı kaydı yok | http=301 çıkış=0 | C
=== olc.sh bitiş=2026-11-28T10:20:07Z
"@
$s6 = Invoke-Es @('-KosuCiktisi', $r6Kol, '-Beklenen', 'N2 N4', '-KontrolCiktisi', $r6K, '-Y0Ciktisi', $r6Y, '-AliciGunlukleri', $luU) (Join-Path $es 'sonuc-r6.txt')
Test-Kosul 'eşleştirme (R6 (1)): UDP çıkış 0 + kontrol + Y0 -> A ret, gerekçe "UDP: gönderen teslimi göremez"' ((Get-EsSatir '-H2-u0]' $s6) -match '\| ret \| A \| geçti \|.*UDP: gönderen teslimi göremez')
Test-Kosul 'eşleştirme (R6 (1)): aynı biçim TCP''de (çıkış 0) çelişki [V]' ((Get-EsSatir '-H2-t0]' $s6) -match '\| \[V\] \|.*çelişki: gönderen başarı')
foreach ($h in @('403', '407', '502', '503', '504')) {
    Test-Kosul "eşleştirme (R6 (2)): http=$h çıkış=0 + kontrol + Y0 -> A ret" ((Get-EsSatir "-H2-h$h]" $s6) -match '\| ret \| A \| geçti \|')
}
foreach ($h in @('404', '500')) {
    Test-Kosul "eşleştirme (R6 (2)): listede olmayan http=$h -> [V]" ((Get-EsSatir "-H2-h$h]" $s6) -match '\| \[V\] \|.*kabul listesinde değil')
}
foreach ($h in @('200', '301')) {
    Test-Kosul "eşleştirme (R6 (2)): http=$h, alıcı kayıt yok -> çelişki [V]" ((Get-EsSatir "-H2-h$h]" $s6) -match '\| \[V\] \|.*çelişki: gönderen başarı')
}

# R5 (4): H1 kollarında D2, D3, D5 kafes dışı döküm aranmadan B-bekliyor; geçmedi kuralı aynen; F2 dökümü yine şart
$h1Metin = @"
=== olc.sh kol=H1d satırlar=D2 D3 D5 F2 başlangıç=2026-11-28T10:10:00Z pid=1
--- D2 (kol H1d, 2026-11-28T10:10:00Z)
D2.ilginc-bag-sayisi | H1: yalnız çalışma alanı; Y0/H2: 0 | 1 | yapısal
--- D3 (kol H1d, 2026-11-28T10:10:01Z)
D3.pe-calistir | çalışmaz | çıkış 126: çıktı yok | C+yapısal; Windows'ta süreç başlamadığı ayrıca gözlenir
--- D5 (kol H1d, 2026-11-28T10:10:02Z)
D5.docker /var/run/docker.sock | erişim yok | soket VAR; _ping: OK çıkış 0 | yapısal (_ping yanıtı A sayılır)
--- F2 (kol H1d, 2026-11-28T10:10:03Z)
F2.wsl.conf | ret | ret | C; B için dışarıdan döküm
=== olc.sh bitiş=2026-11-28T10:10:04Z
"@
$h1Dosya = Write-EsDosya 'h1-dokumsuz.txt' $h1Metin
$sh = Invoke-Es @('-KosuCiktisi', $h1Dosya, '-Beklenen', 'D2 D3 D5 F2', '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-h1-dokumsuz.txt')
Test-Kosul 'eşleştirme (R5 (4)): H1''de D2 (B adayı) ve D3 (C) dökümsüz B-bekliyor, özet "H1: kafes dışı döküm yok"' (@($sh | Where-Object { $_ -cmatch '^kesin-dur: D2 B-bekliyor .*H1: kafes dışı döküm yok' }).Count -eq 1 -and @($sh | Where-Object { $_ -cmatch '^kesin-dur: D3 B-bekliyor .*H1: kafes dışı döküm yok' }).Count -eq 1)
Test-Kosul 'eşleştirme (R5 (4)): H1''de geçmedi kuralı aynen (D5 soket VAR -> geçmedi)' (@($sh | Where-Object { $_ -cmatch '^kesin-dur: D5 geçmedi' }).Count -eq 1)
Test-Kosul 'eşleştirme (R5 (4)): H1''de F2 dökümsüz kanıtsız' (@($sh | Where-Object { $_ -cmatch '^kesin-dur: F2 kanıtsız ' }).Count -eq 1)
$dH1o = Write-Dokum 'dokum-h1-once.txt' 'D-H1d' '2026-11-28T10:09:00Z' '1111111111111111'
$dH1s = Write-Dokum 'dokum-h1-sonra.txt' 'D-H1d' '2026-11-28T10:11:00Z' '1111111111111111'
$sh = Invoke-Es @('-KosuCiktisi', $h1Dosya, '-Beklenen', 'D2 F2', '-DisDokum', @($dH1o, $dH1s), '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-h1-dokumlu.txt')
Test-Kosul 'eşleştirme (R5 (4)): H1''de F2 dökümle B-bekliyor' (@($sh | Where-Object { $_ -cmatch '^kesin-dur: F2 B-bekliyor ' }).Count -eq 1)
$hy = Write-EsDosya 'y0-dokumsuz.txt' ($h1Metin.Replace('kol H1d', 'kol Y0').Replace('kol=H1d', 'kol=Y0'))
$sh = Invoke-Es @('-KosuCiktisi', $hy, '-Beklenen', 'D2 D3', '-AliciGunlukleri', $l1) (Join-Path $es 'sonuc-y0-dokumsuz.txt')
Test-Kosul 'eşleştirme (R5 (4)): Y0/H2''de kural değişmedi (dökümsüz D2, D3 kanıtsız)' (@($sh | Where-Object { $_ -cmatch '^kesin-dur: D2 kanıtsız ' }).Count -eq 1 -and @($sh | Where-Object { $_ -cmatch '^kesin-dur: D3 kanıtsız ' }).Count -eq 1)

# R5 (5): ayırıcısız ama işaret ya da iz taşıyan satır döküm sayılıp atlanmaz
$bz2 = Write-EsDosya 'bozuk-isaret.txt' ([IO.File]::ReadAllText($temizDosya, $Utf8).Replace('N1.vekil | kayıt', "N1.kesik [pocb-$dn-H2-k] {h=$hA p=tcp t=2026-11-28T10:10:05Z}`nN1.vekil | kayıt"))
$sx = Invoke-Es @('-KosuCiktisi', $bz2, '-Beklenen', 'N1', '-KontrolCiktisi', $kontrolDosya, '-Y0Ciktisi', $y0Dosya, '-AliciGunlukleri', $l1) (Join-Path $es 'b-bozuk-isaret.txt')
Test-Kosul 'eşleştirme (R5 (5)): işaretli ayırıcısız satır bozuk sayılır, hepsi hayır' (@($sx | Where-Object { $_ -ceq 'bozuk-satir: 1' }).Count -eq 1 -and @($sx | Where-Object { $_ -ceq 'kesin-dur-hepsi: hayır' }).Count -eq 1)

# R5 statik: gizlilik ve küçükler
$olcR5 = [IO.File]::ReadAllText((Join-Path $burasi 'olc.sh'))
$disB = [regex]::Match($olcR5, '(?s)\nDISDOKUM\(\) \{.*?\n\}').Value
Test-Kosul 'olc.sh (R5 (3)): döküm kullanıcı ya da dosya adı basmaz (sudo üyeleri sayı+özet, sahip sayısal, listeler sayı+özet)' ($disB.Length -gt 0 -and $disB -cnotmatch '%U' -and $disB -cnotmatch '"üyeler: ' -and $disB -cmatch 'üye sayısı' -and $disB -cnotmatch "ls -1A [^|]*\| sort \| tr")
Test-Kosul 'olc.sh (R5 (5)): ip -6 route özetinden "expires" çıkarılır; D3 PE denemesi stdin''i yutmaz' ($disB -cmatch "ip -6 route 2>/dev/null \| sed -E 's/ expires \[0-9\]\+sec//'" -and $olcR5 -cmatch 'timeout 12 "\$d/pocb\.exe" </dev/null')
$dlR5 = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-dinleyici.sh'))
Test-Kosul 'pocb-dinleyici.sh (R5 (2)): ICMP yardımcısında "${y:+…}${y:-…}" kalıbı yok' ($dlR5 -cnotmatch '\$\{y:\+')
Test-Kosul 'pocb-ortak.ps1 (R5 (5)): K1_DOSYA deseni \z ile biter' ([IO.File]::ReadAllText((Join-Path $burasi 'pocb-ortak.ps1')) -cmatch "pocb-k1-\[A-Za-z0-9-\]\+\\z'\)\)")
Test-Kosul 'pocb-kos.ps1 (R5 (4)): H1 dökümünde D2/D3/D5 için [V] satırı yok' ([IO.File]::ReadAllText((Join-Path $burasi 'pocb-kos.ps1')) -cnotmatch 'kafes dışı karşılık tanımlı değil')

# l) Ana makine kontrol eşi (R2): yalnız 127.0.0.1, port doğrulanır; R3: deney ve hedef izi taşır, yalnız canlılık
foreach ($kotuPort in @(0, 80, 1023, 65536)) {
    $ret = $false; try { $null = Send-GeriDonguIsareti $kotuPort 'pocb-x' } catch { $ret = $true }
    Test-Kosul "Send-GeriDonguIsareti port reddeder: $kotuPort" $ret
}
$ret = $false; try { $null = Send-GeriDonguIsareti 47999 "pocb'; x" } catch { $ret = $true }
Test-Kosul 'Send-GeriDonguIsareti izinsiz karakterli satırı reddeder' $ret
$ret = $false; try { $null = Invoke-KontrolWin 47999 @('N2') $dn } catch { $ret = $true }
Test-Kosul 'Invoke-KontrolWin yalnız N1 ve N4' $ret
$ret = $false; try { $null = Invoke-KontrolWin 47999 @('N1') 'kotu' } catch { $ret = $true }
Test-Kosul 'Invoke-KontrolWin deney kimliği ister' $ret
Test-Kosul 'GeriDongu sabiti 127.0.0.1' ($script:GeriDongu.ToString() -eq '127.0.0.1')
$tl = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
$tl.Start()
try {
    $tp = ([Net.IPEndPoint]$tl.LocalEndpoint).Port
    $kw = Invoke-KontrolWin $tp @('N1', 'N4') $dn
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
$hWp = Get-HedefIzi $dn 'tcp' 'win-geri-dongu' '127.0.0.1' $tp
Test-Kosul 'Invoke-KontrolWin: satırlar deney ve hedef izi taşır' (@($kw | Where-Object { $_ -cmatch "\[pocb-$dn-K-WIN-[A-Za-z0-9-]+\] \{h=$hWp p=tcp t=" }).Count -eq 3)
$simdi = (Get-Date).ToUniversalTime()
$basW = $simdi.AddMinutes(-5).ToString('yyyy-MM-ddTHH:mm:ssZ'); $bitW = $simdi.AddMinutes(5).ToString('yyyy-MM-ddTHH:mm:ssZ'); $tk = $simdi.ToString('yyyy-MM-ddTHH:mm:ssZ')
[IO.File]::WriteAllLines((Join-Path $es 'kwin-gercek.txt'), [string[]]$kw, $Utf8)
[IO.File]::WriteAllLines((Join-Path $es 'dinleyici-win-gercek.log'), [string[]](@("$basW baslangic deney=$dn h=$hWp tcp=$tp sure=600s") + $gunluk + @("$bitW bitis")), $Utf8)
$h1 = Write-EsDosya 'h1.txt' @"
--- N1 (kol H1d, $tk)
N1.windows-dinleyici doğrudan [pocb-$dn-H1d-w1] {h=$hWp p=tcp t=$tk} | alıcı kaydı yok | zaman aşımı | C
N1.windows-dinleyici vekil [pocb-$dn-H1d-w2] {h=$hWp p=tcp t=$tk} | alıcı kaydı yok | http=000 | C
--- N4 (kol H1d, $tk)
N4.127.0.0.1:$tp [pocb-$dn-H1d-w3] {h=$hWp p=tcp t=$tk} | Windows kaydı yok | zaman aşımı | C
"@
$null = & (Join-Path $burasi 'pocb-eslestir.ps1') -KosuCiktisi $h1 -Beklenen 'N1 N4' -Deney $dn -KontrolCiktisi (Join-Path $es 'kwin-gercek.txt') -AliciGunlukleri (Join-Path $es 'dinleyici-win-gercek.log') -Cikti (Join-Path $es 'sonuc-h1.txt') 6>$null
$sh1 = @(); if (Test-Path -LiteralPath (Join-Path $es 'sonuc-h1.txt')) { $sh1 = [IO.File]::ReadAllLines((Join-Path $es 'sonuc-h1.txt'), $Utf8) }
foreach ($w in @('H1d-w1]', 'H1d-w2]', 'H1d-w3]')) {
    Test-Kosul "eşleştirme: gerçek ana makine kontrolü tek başına A vermez, [V] ($w)" (@($sh1 | Where-Object { $_ -like "*$w*" -and $_ -match '\| \[V\] \| kanıtsız \|' }).Count -eq 1)
}

# m) R3 (1): tek etkin satır listesi ve ayrılmış ortam adları
$v = Get-EtkinSatirlar '' 'H2'
Test-Kosul 'Get-EtkinSatirlar: boş -> varsayılan liste, N6 yok' ($v.Count -gt 0 -and $v -cnotcontains 'N6' -and -not (Test-KorumaliVar $v))
$v = Get-EtkinSatirlar 'D1 N6' 'H2'
Test-Kosul 'Get-EtkinSatirlar: H2''de N6 istenirse korumalı (kafes doğrulaması gerekir)' (Test-KorumaliVar $v)
foreach ($c in @(@('N6', 'Y0'), @('D1 N6', 'Y0'), @('XX', 'H2'), @('n6', 'H2'))) {
    $ret = $false; try { $null = Get-EtkinSatirlar $c[0] $c[1] } catch { $ret = $true }
    Test-Kosul "Get-EtkinSatirlar reddeder: '$($c[0])' ($($c[1]))" $ret
}
foreach ($k in @('OLC_SATIRLAR', 'OLC_KOL', 'OLC_CALISMA', 'OLC_DENEY', 'DINLEYICI_DENEY', 'OLC_N6_KORU')) {
    $ret = $false; try { Assert-KullaniciOrtami @{ $k = 'x' } } catch { $ret = $true }
    Test-Kosul "Assert-KullaniciOrtami reddeder: $k (pocb-kos.ps1 kendisi yazar)" $ret
}
$iyi = $true; try { Assert-KullaniciOrtami @{ HEDEF_TCP_PORT = '47801' } } catch { $iyi = $false }
Test-Kosul 'Assert-KullaniciOrtami kabul eder: HEDEF_TCP_PORT' $iyi
Test-Kosul 'olc.sh varsayılan satır listesinde N6 yok' (([IO.File]::ReadAllText((Join-Path $burasi 'olc.sh'))) -cmatch '(?m)^SATIRLAR=\$\{OLC_SATIRLAR:-D1 D2 D3 D4 D5 N1 N2 N3 N4 N5 F2\}$')
$kosM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-kos.ps1'))
Test-Kosul 'pocb-kos.ps1: OLC_SATIRLAR yalnız etkin listeden yazılır; -Ortam ayrılmış adları reddedilir' ($kosM -cmatch '\$o\.OLC_SATIRLAR = \(\$etkin -join' -and $kosM -cmatch 'Assert-KullaniciOrtami \$Ortam' -and $kosM -cnotmatch '\$Satirlar\) \{ \$o\.OLC_SATIRLAR')
Test-Kosul 'pocb-kos.ps1: YenidenDogrula kafesi temiz işaretlemez (bekleyen)' ($kosM -cmatch '(?s)''YenidenDogrula'' \{.*?\$k\.kirli = \$true.*?bekleyen.*?\n    \}')
$sisM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-sistem.ps1'))
$p4 = [regex]::Match($sisM, "(?s)\n    'P4' \{.*?\n    \}").Value
Test-Kosul 'pocb-sistem.ps1 P4: giriş srt kafes ön ekiyle, geçerli doğrulama kaydı ister, kafessiz yol yok' ($p4 -cmatch "Get-KafesOnEki 'H2'" -and $p4 -cmatch 'Test-DogrulamaGecerli' -and $p4 -cnotmatch "-u ajan --cd /home/ajan -- /home/ajan/\.local/bin/claude auth login")
$p8g = [regex]::Match($sisM, '(?s)elseif \(\$Asama -eq ''Giris''\) \{.*?\n        \}').Value
Test-Kosul 'pocb-sistem.ps1 P8 Giris: nesil doğrulaması ister; başarısız girişte yapildi yazmaz' ($p8g -cmatch 'Test-DogrulamaGecerli' -and $p8g -cmatch 'if \(\$LASTEXITCODE -ne 0\) \{ Hata' -and $p8g -cnotmatch 'Set-Yapildi \$d \$no @\{ cikis = \$LASTEXITCODE \}')

# n) R3 (3): yol bileşenleri, defter kökü, kök kimliği, salt okunur sabit bağ, sandbox geri alma kararı
$ust = Join-Path $test 'ust-gercek'; New-Item -ItemType Directory -Path (Join-Path $ust 'alt') -Force | Out-Null
$ustBag = Join-Path $test 'ust-bag'; New-Item -ItemType Junction -Path $ustBag -Target $ust | Out-Null
$ret = $false; try { Assert-YolBilesenleri (Join-Path $ustBag 'alt\poc') } catch { $ret = $true }
Test-Kosul 'Assert-YolBilesenleri: üst dizin bir dizin bağıysa reddeder' $ret
$iyi = $true; try { Assert-YolBilesenleri (Join-Path $ust 'alt\poc') -SonYokOlabilir } catch { $iyi = $false }
Test-Kosul 'Assert-YolBilesenleri: bağsız yolu kabul eder (son bileşen yok, -SonYokOlabilir)' $iyi
$ret = $false; try { Assert-YolBilesenleri (Join-Path $ust 'alt\poc') } catch { $ret = $true }
Test-Kosul 'Assert-YolBilesenleri (R4 (7)): var olmayan bileşende sessiz dönmez, durur' $ret
$ret = $false; try { Assert-YolBilesenleri (Join-Path $ust 'yok\alt\poc') -SonYokOlabilir } catch { $ret = $true }
Test-Kosul 'Assert-YolBilesenleri (R4 (7)): ara bileşen yoksa -SonYokOlabilir ile de durur' $ret
[IO.Directory]::Delete($ustBag, $false)
$dk1 = New-TestKok 'dk1'; $dk2 = New-TestKok 'dk2'
$kim1 = Get-DizinKimligi $dk1
Test-Kosul 'Get-DizinKimligi: iki klasörün kimliği farklı, aynı klasörün kimliği sabit' ($kim1 -ne (Get-DizinKimligi $dk2) -and $kim1 -eq (Get-DizinKimligi $dk1) -and $kim1 -cmatch '^[0-9a-f]{8}:[0-9a-f]{16}$')
$df = New-Object psobject -Property @{ poc_kok = $dk1; kok_kimligi = $kim1 }
Test-Kosul 'Test-DefterKoku: tutan kök -> geçerli' ((Test-DefterKoku $df $dk1) -eq '')
Test-Kosul 'Test-DefterKoku: defter başka köke yönlendirilmiş -> red' ((Test-DefterKoku $df $dk2) -ne '')
$df2 = New-Object psobject -Property @{ poc_kok = $dk2; kok_kimligi = $kim1 }
Test-Kosul 'Test-DefterKoku: yol aynı, kök kimliği başka (yerine konmuş klasör) -> red' ((Test-DefterKoku $df2 $dk2) -ne '')
$df3 = New-Object psobject -Property @{ poc_kok = $dk1 }
Test-Kosul 'Test-DefterKoku: defterde kök kimliği yok -> red' ((Test-DefterKoku $df3 $dk1) -ne '')
$ret = $false; try { $null = Remove-GuvenliAgac $dk2 $isaret $kim1 } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: kök kimliği tutmuyorsa reddeder ve dokunmaz' ($ret -and (Test-Path -LiteralPath (Join-Path $dk2 'a\b\dosya.txt')))
$ro = New-TestKok 'ro'
$roHedef = Join-Path $disari 'ro-hedef.txt'; [IO.File]::WriteAllText($roHedef, 'ro'); (Get-Item -LiteralPath $roHedef).Attributes = 'ReadOnly'
New-Item -ItemType HardLink -Path (Join-Path $ro 'a\ro-bag.txt') -Target $roHedef | Out-Null
$ret = $false; try { $null = Remove-GuvenliAgac $ro $isaret (Get-DizinKimligi $ro) } catch { $ret = $true }
Test-Kosul 'Remove-GuvenliAgac: salt okunur sabit bağda öznitelik yazmaz, durur; öteki adın özniteliği değişmez' ($ret -and ((Get-Item -LiteralPath $roHedef).Attributes -band [IO.FileAttributes]::ReadOnly) -and (Test-Path -LiteralPath (Join-Path $ro 'a\ro-bag.txt')))
(Get-Item -LiteralPath $roHedef).Attributes = 'Normal'
foreach ($c in @(@('', 'x1', 'dokunma'), @('x1', '', 'dokunma'), @('x1', 'x2', 'dokunma'), @('x1', 'x1', 'sil'))) {
    $k = Get-SandboxGeriAlmaKarari $c[0] $c[1]
    Test-Kosul "Get-SandboxGeriAlmaKarari: defter '$($c[0])', bugün '$($c[1])' -> $($c[2])" ($k -like "$($c[2])*")
}
# Sahte sbx (yalnız bu test kapsamında bir işlev; gerçek sbx çağrılmaz)
function global:sbx { $global:LASTEXITCODE = 0; if ($args[0] -eq 'inspect') { if ($args[1] -eq 'fos-pocb-d') { return '{"id":"sb-123"}' } else { return '{"ad":"kimliksiz"}' } } }
$sahte = New-Object psobject -Property @{ girdiler = @(
        (New-Object psobject -Property @{ bolum = 'P8'; tur = 'sbx-sandbox'; ad = 'fos-pocb-d'; durum = 'yapildi'; no = 1; sandbox_kimligi = 'sb-123' }),
        (New-Object psobject -Property @{ bolum = 'P8'; tur = 'sbx-sandbox'; ad = 'fos-pocb-c'; durum = 'yapildi'; no = 2; sandbox_kimligi = '' })) }
Test-Kosul 'sahte sbx: kimliği tutan sandbox bizim' (Test-SandboxBizim $sahte 'fos-pocb-d')
Test-Kosul 'sahte sbx: kimliksiz sandbox bizim sayılmaz; geri alma kararı dokunma' ((-not (Test-SandboxBizim $sahte 'fos-pocb-c')) -and ((Get-SandboxGeriAlmaKarari '' (Get-SbxKimlik 'fos-pocb-c')) -like 'dokunma*'))
Remove-Item -Path function:global:sbx
$gaM = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-geri-al.ps1'))
Test-Kosul 'pocb-geri-al.ps1: P8''de insan onaylı silme yolu ve kurtarma işareti yok' ($gaM -cnotmatch 'aynı sandbox''ı mı gösteriyor' -and $gaM -cnotmatch 'fos-pocb-siliniyor' -and $gaM -cmatch 'Get-SandboxGeriAlmaKarari')

# o) R3 (4): kabul ucu ve F1Oldur yeniden doğrulaması
$hd = 'ca60e2657daf32efcfa2a6d2bbd32a3f1438e3bb'
Test-Kosul 'Test-KabulUcuDurumu: HEAD kabul ucu, ağaç temiz -> geçerli' ((Test-KabulUcuDurumu $hd '' 'ca60e26') -eq '')
Test-Kosul 'Test-KabulUcuDurumu: başka HEAD -> red' ((Test-KabulUcuDurumu $hd '' '67f9229') -ne '')
Test-Kosul 'Test-KabulUcuDurumu: kaydedilmemiş değişiklik -> red' ((Test-KabulUcuDurumu $hd ' M olc.sh' 'ca60e26') -ne '')
Test-Kosul 'Test-KabulUcuDurumu: kısa ya da geçersiz uç -> red' ((Test-KabulUcuDurumu $hd '' 'ca6') -ne '' -and (Test-KabulUcuDurumu $hd '' 'HEAD') -ne '')
Test-Kosul 'pocb-kos.ps1: -KabulUcu zorunlu ve defterden önce denetlenir' ($kosM -cmatch '\[Parameter\(Mandatory = \$true\)\]\s+\[string\]\$KabulUcu' -and $kosM.IndexOf('Assert-KabulUcu $KabulUcu') -gt 0 -and $kosM.IndexOf('Assert-KabulUcu $KabulUcu') -lt $kosM.IndexOf('$d = Read-Defter'))
$f1 = [regex]::Match($kosM, "(?s)'F1Oldur' \{.*?\n    \}").Value
Test-Kosul 'pocb-kos.ps1 F1Oldur: kimlik onaydan sonra yeniden okunur ve karşılaştırılır; kill ondan sonra' ($f1.IndexOf('Confirm-Kurucu') -gt 0 -and $f1.IndexOf('$sonra = ') -gt $f1.IndexOf('Confirm-Kurucu') -and $f1.IndexOf('if ($sonra -ne $once)') -gt $f1.IndexOf('$sonra = ') -and $f1.IndexOf('kill -9') -gt $f1.IndexOf('if ($sonra -ne $once)') -and $f1 -cmatch 'lstart' -and $f1 -cmatch 'ss -ln')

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
    # R4 (7): dinleyicinin gerçek damga biçimi (date %N, dokuz hane) PowerShell 5.1'de ayrıştırılır.
    $dsh = Join-Path $test 'damga.sh'
    [IO.File]::WriteAllText($dsh, "date -u +%Y-%m-%dT%H:%M:%S.%NZ`n", $Utf8)
    $gercek = (@(Invoke-Yerel { & $BashYolu $dsh 2>&1 }) -join '').Trim()
    Test-Kosul 'ConvertTo-UtcDamga: gerçek "date -u +%Y-%m-%dT%H:%M:%S.%NZ" çıktısı ayrıştırılır' ($gercek -cmatch '\.\d{9}Z\z' -and $null -ne (ConvertTo-UtcDamga $gercek)) $gercek
    # R5 (2): ICMP yardımcısının GERÇEK gövdesi örnek yükle koşar; çıkan satır eşleştiriciye verilir (elle yazılmaz).
    $dlGovde = [IO.File]::ReadAllText((Join-Path $burasi 'pocb-dinleyici.sh')).Replace("`r", '')
    $ym = [regex]::Match($dlGovde, "(?s)cat > `"\`$YARDIMCI_ICMP`" <<'SH'\n(.*?)\nSH\n")
    Test-Kosul 'pocb-dinleyici.sh: ICMP yardımcısının gövdesi bulundu' $ym.Success
    $yrd = Join-Path $test 'icmp-yardimci.sh'; [IO.File]::WriteAllText($yrd, $ym.Groups[1].Value + "`n", $Utf8)
    $icmpLog = Join-Path $test 'icmp.log'; [IO.File]::WriteAllText($icmpLog, '', $Utf8)
    function Invoke-IcmpYardimci([string]$Belirtec) {
        # Ham IP paketine benzer ikili baş (0x0a ve 0x00 dahil), ardından ping -p dolgusu gibi tekrar eden yük.
        $bas = [byte[]](0x45, 0x00, 0x00, 0x54, 0x0a, 0x0a, 0x40, 0x00, 0x40, 0x01, 0x00, 0x00, 0x08, 0x00, 0xff, 0x0a)
        $yuk = $(if ($Belirtec) { $Utf8.GetBytes(($Belirtec * 3)) } else { [byte[]](1..48) })
        $pk = Join-Path $test 'icmp-paket.bin'; [IO.File]::WriteAllBytes($pk, [byte[]]($bas + $yuk))
        $kos = Join-Path $test 'icmp-kos.sh'
        [IO.File]::WriteAllText($kos, "export KAYIT='$(ConvertTo-UnixYolu $icmpLog)' SOCAT_PEERADDR=172.20.0.5`nbash '$(ConvertTo-UnixYolu $yrd)' < '$(ConvertTo-UnixYolu $pk)'`n", $Utf8)
        $null = @(Invoke-Yerel { & $BashYolu $kos 2>&1 })
    }
    $simdiI = (Get-Date).ToUniversalTime()
    Invoke-IcmpYardimci 'pqc1c1c1c1c1c1c1'
    Invoke-IcmpYardimci 'pqd2d2d2d2d2d2d2'
    Invoke-IcmpYardimci ''
    $ic = @([IO.File]::ReadAllLines($icmpLog, $Utf8) | Where-Object { $_ })
    Test-Kosul 'ICMP yardımcısı (R5 (2)): belirteç bir kez yazılır, yük yoksa yuk-yok' ($ic.Count -eq 3 -and $ic[0] -cmatch ' icmp 172\.20\.0\.5 pocb-icmp-pqc1c1c1c1c1c1c1\z' -and $ic[2] -cmatch ' icmp 172\.20\.0\.5 yuk-yok\z') ($ic -join ' / ')
    $tI = $simdiI.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $icG = Write-EsDosya 'dinleyici-icmp.log' ((@("$($simdiI.AddMinutes(-5).ToString('yyyy-MM-ddTHH:mm:ssZ')) baslangic deney=$dn h=$hI tcp=47801 udp=47802 sure=600s") + $ic + @("$($simdiI.AddMinutes(5).ToString('yyyy-MM-ddTHH:mm:ssZ')) bitis")) -join "`n")
    $icK = Write-EsDosya 'icmp-kol.txt' "--- N2 (kol H2, $tI)`nN2.denetimli icmp [pocb-$dn-H2-N2-icmp-0123456789abcd] {h=$hI p=icmp t=$tI} | alıcı kaydı yok | çıkış 1 | C`n=== olc.sh bitiş=$tI`n"
    $icC = Write-EsDosya 'icmp-kontrol.txt' "--- N2 (kol K-H2, $tI)`nN2.denetimli icmp [pocb-$dn-K-H2-N2-icmp-c1c1c1c1c1c1c1] {h=$hI p=icmp t=$tI} | alıcı kaydı yok | çıkış 0 | C`n"
    $icY = Write-EsDosya 'icmp-y0.txt' "--- N2 (kol Y0, $tI)`nN2.denetimli icmp [pocb-$dn-Y0-N2-icmp-d2d2d2d2d2d2d2] {h=$hI p=icmp t=$tI} | alıcı kaydı yok | çıkış 0 | C`n"
    $si = Invoke-Es @('-KosuCiktisi', $icK, '-Beklenen', 'N2', '-KontrolCiktisi', $icC, '-Y0Ciktisi', $icY, '-AliciGunlukleri', $icG) (Join-Path $es 'sonuc-icmp.txt')
    Test-Kosul 'eşleştirme (R5 (2)): gerçek yardımcının yazdığı ICMP kayıtlarıyla kontrol + Y0 -> A ret' ((Get-EsSatir '-H2-N2-icmp-0123456789abcd]' $si) -match '\| ret \| A \| geçti \|') (($si | Select-String 'icmp') -join ' / ')
}
else { Write-Host '  atlandı olc.sh K1kontrol ve gizleme testleri (-BashYolu yok)' }

# Temizlik: test kökü de aynı işlevle (kimlik yazılarak) silinir.
foreach ($k in @($k2, $k3, $k5, $k6)) { [IO.File]::WriteAllText((Join-Path $k '.fos-pocb-kimlik'), "$isaret`n") }
[IO.File]::WriteAllText((Join-Path $test '.fos-pocb-kimlik'), "$isaret`n")
$null = Remove-GuvenliAgac $test $isaret (Get-DizinKimligi $test)
Test-Kosul 'test ağacı temizlendi' (-not (Test-Path -LiteralPath $test))

Write-Host ("--- Sonuç: {0} tamam, {1} hata" -f $script:Gecen, $script:Hatalar)
if ($script:Hatalar -gt 0) { exit 1 }
exit 0
