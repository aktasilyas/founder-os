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
        if ($s -match 'rm\s+-rf\s+(\S+)') { if ($Matches[1] -notmatch '^"[`]?\$(d|t)"$') { $rmrf += "$($f.Name):$n $($Matches[1])" } }
    }
}
Test-Kosul 'rm -rf yalnız mktemp klasörlerinde ("$d", "$t")' ($rmrf.Count -eq 0) ($rmrf -join ', ')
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
$hata = ''
try { $null = Remove-GuvenliAgac $k1 $isaret } catch { $hata = $_.Exception.Message }
Test-Kosul 'Remove-GuvenliAgac: bağlı ağaç silindi' ((-not (Test-Path -LiteralPath $k1)) -and -not $hata) $hata
Test-Kosul 'Remove-GuvenliAgac: dizin bağının hedefi duruyor' ((Test-Path -LiteralPath $disKanarya) -and (Get-Ozet $disKanarya) -eq $disOzet)
Test-Kosul 'Remove-GuvenliAgac: sabit bağın öteki adı ve içeriği duruyor' ((Get-Ozet $disKanarya) -eq $disOzet)
if ($simge) { Test-Kosul 'Remove-GuvenliAgac: simgesel dizin bağının hedefi duruyor' (Test-Path -LiteralPath $disKanarya) }
else { Write-Host '  atlandı simgesel bağ (bu hesapta oluşturulamıyor; dizin bağı aynı yolu sınıyor)' }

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

# Temizlik: test kökü de aynı işlevle (kimlik yazılarak) silinir.
foreach ($k in @($k2, $k3, $k6)) { [IO.File]::WriteAllText((Join-Path $k '.fos-pocb-kimlik'), "$isaret`n") }
[IO.File]::WriteAllText((Join-Path $test '.fos-pocb-kimlik'), "$isaret`n")
$null = Remove-GuvenliAgac $test $isaret
Test-Kosul 'test ağacı temizlendi' (-not (Test-Path -LiteralPath $test))

Write-Host ("--- Sonuç: {0} tamam, {1} hata" -f $script:Gecen, $script:Hatalar)
if ($script:Hatalar -gt 0) { exit 1 }
exit 0
