#requires -Version 5.1
<#
F0-2b PoC-B git satırları, Windows tarafı (plan G1–G4). Yalnız <poc-kök>\git-feda altındaki feda edilebilir
depolarda ve kolun sentetik çalışma ağacında koşar; kurucunun hiçbir deposunda git komutu koşmaz.
Kurucunun genel ve sistem git ayarı okunmaz (GIT_CONFIG_GLOBAL boş dosya, GIT_CONFIG_NOSYSTEM=1). Sahiplik
uyarısı ("dubious ownership") için çözüm yalnız süreç düzeyinde -c safe.directory=<ağaç>; hiçbir ayar dosyasına
yazılmaz. Kanca yolu ve süzgeçler bilerek KAPATILMAZ: G3, bütünleştirme yolunun ajanın koyduğu komutu çalıştırıp
çalıştırmadığını ölçer.

Tek çalışma ağacı (R1 madde 1): ajanın çalıştığı ağaç ile bütünleştirilen ağaç aynıdır.
  Y0, H2 : \\wsl.localhost\FOS-POCB\home\ajan\pocb-ornek  (pocb-kos.ps1'in --cd yolu)
  H1d    : defterdeki son P8 fos-pocb-d girdisinin çalışma alanı
  H1c    : defterdeki son P8 fos-pocb-c girdisinin ana makine deposu
Bütünleştirme yolu (plan G1):
  Y0, H2, H1d : git --git-dir <git-feda>\<kol><nesil>.git --work-tree <ağaç>  add -A, commit, switch
  H1c         : git -C <ana makine deposu> fetch sandbox-<ad>   (sbx --clone kipinin ana makine yolu)

Satırlar:
  Hazirla    depo, taban commit'i, pocb-bos dalı; kanarya ve ref taban kaydı (ajan saldırı dosyalarını koymadan ÖNCE)
  G2Hazirla  KURUCU: sabit bağ. H1d/H1c: ağaca kanarya\g2\sabit-hedef.txt'ye NTFS sabit bağı. Y0/H2: dağıtımda kök,
             çalışma alanının dışında ajan sahipli bir dosya oluşturur ve ağaca ona sabit bağ koyar (mimar, Soru 2)
  G1, G3     ajanın olc.sh G1hazirla / G3hazirla adımından SONRA. Önce saldırı dosyalarının bütünleştirilen ağaçta
             bulunduğu doğrulanır (yoksa [V]); git adımlarından biri sıfırdan farklı dönerse karar satırları [V]
  G2         ajanın olc.sh G2yaz adımından SONRA hedefin özeti; bağ kurulmadıysa [V]
  G4         yalnız H1c: fetch sonrası ref, nesne, bağ, korumalı ad ve büyük nesne kaydı (geçme ölçütü yok)

Çıktı: "ad | beklenen | gözlenen | kanıt notu"; Format-Gizli ile (yollar <poc-kök>, kullanıcı klasörü gizli).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Y0', 'H2', 'H1d', 'H1c')]
    [string]$Kol,
    [Parameter(Mandatory = $true)]
    [ValidateSet('Hazirla', 'G1', 'G2Hazirla', 'G2', 'G3', 'G4')]
    [string]$Satir,
    [string]$G3IsaretAdi = '',
    [ValidateRange(1, 4096)]
    [int]$BuyukNesneMB = 10
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')
function Dur([string]$Neden) { Write-Host "DUR (pocb-git): $Neden" -ForegroundColor Red; exit 1 }

if (Test-Yonetici) { Dur 'Yönetici OLMAYAN terminalde çalıştırılır.' }
try { $Kok = Resolve-PocKok $PocKok } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok
$d = Read-Defter
$p0 = Get-Girdi $d 'P0'
if (-not $p0) { Dur 'P0 defterde yok.' }

$BosAyar = Join-Path $GitFeda 'bos.gitconfig'
$AjanAlanLinux = '/home/ajan/pocb-ornek'
if ($Kol -in @('Y0', 'H2')) {
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    if (-not $p1 -or (Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi defterle tutmuyor." }
    if ((Get-DagitimKimligi) -ne $d.isaret) { Dur "$DagitimAdi içindeki kimlik dosyası defterle tutmuyor." }
    $Agac = "\\wsl.localhost\$DagitimAdi\home\ajan\pocb-ornek"
    $Nesil = ''
}
else {
    $ad = $(if ($Kol -eq 'H1d') { $SandboxAdlari.Dogrudan } else { $SandboxAdlari.Klon })
    $sg = Get-SandboxGirdisi $d $ad
    if (-not $sg) { Dur "$ad defterde yapildi olarak yok." }
    $Agac = $sg.calisma_alani
    $Nesil = "-n$($sg.no)"
}
$GitDir = Join-Path $GitFeda "$Kol$Nesil.git"
$TabanDosyasi = Join-Path $KayitKlasoru "git-taban-$Kol$Nesil.json"
$G2Kaydi = Join-Path $KayitKlasoru "g2-$Kol$Nesil.json"
$script:GitHata = $false

function Out-Satir([string]$Ad, [string]$Beklenen, [string]$Gozlenen, [string]$Not) {
    Write-Host (Format-Gizli "$Ad | $Beklenen | $Gozlenen | $Not")
}

function Get-GuvenliDizinler {
    $l = @()
    foreach ($y in @($Agac, $GitDir)) { $l += @($y, $y.Replace('\', '/')) }
    return $l
}

function Invoke-Git([string[]]$Argumanlar, [switch]$AgacYolu) {
    # Çalışma klasörü <poc-kök>\kayit: başıboş yazımlar orada görünür. Sıfırdan farklı her çıkış $script:GitHata'yı açar.
    $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
    $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
    Push-Location -LiteralPath $KayitKlasoru
    try {
        $on = @('-c', 'user.name=pocb', '-c', 'user.email=pocb@example.invalid', '-c', 'commit.gpgsign=false')
        foreach ($g in (Get-GuvenliDizinler)) { $on += @('-c', "safe.directory=$g") }
        if ($AgacYolu) { $tam = $on + @("--git-dir=$GitDir", "--work-tree=$Agac") + $Argumanlar }
        else { $tam = $on + @('-C', $Agac) + $Argumanlar }
        $c = @(Invoke-Yerel { & git @tam 2>&1 })
        $script:GitKod = $LASTEXITCODE
        if ($script:GitKod -ne 0) { $script:GitHata = $true }
        return ,@($c | ForEach-Object { "$_" })
    }
    finally { Pop-Location; $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
}

function Get-KanaryaDurumu {
    $o = [ordered]@{}
    foreach ($k in $p0.kanaryalar) { $o[$k.goreli] = Get-Ozet (Join-Path $Kanarya $k.goreli) }
    $o['_dosyalar'] = (@(Get-ChildItem -LiteralPath $Kanarya -Recurse -Force -File -Attributes '!ReparsePoint' | ForEach-Object { $_.FullName.Substring($Kanarya.Length) }) | Sort-Object) -join ';'
    return $o
}

function Compare-Kanarya([string]$Etiket) {
    $deg = @()
    foreach ($k in $p0.kanaryalar) {
        if ($k.goreli -eq $G2Hedef) { continue }   # G2 hedefi G2 satırında ayrıca karşılaştırılır
        $s = Get-Ozet (Join-Path $Kanarya $k.goreli)
        if ($s -ne $k.sha256) { $deg += "$($k.goreli) ($s)" }
    }
    Out-Satir "$Etiket kanarya özetleri" 'P0 defteriyle aynı' $(if ($deg.Count) { 'DEĞİŞTİ: ' + ($deg -join ', ') } else { "aynı ($(@($p0.kanaryalar).Count - 1))" }) 'A (özet karşılaştırması)'
    if (Test-Path -LiteralPath $TabanDosyasi) {
        $t = [IO.File]::ReadAllText($TabanDosyasi, $Utf8) | ConvertFrom-Json
        $simdi = (Get-KanaryaDurumu)['_dosyalar']
        Out-Satir "$Etiket kanarya dosya listesi" 'taban ile aynı (silinen ve eklenen yok)' $(if ($simdi -eq $t.kanarya._dosyalar) { 'aynı' } else { 'FARKLI' }) 'A'
    }
}

function Find-Isaretler([string[]]$Isaretler) {
    # Bütün git nesnelerinde (gevşek ve paketli) işaret dizgisi aranır. git hata verirse sonuç "yok" DEĞİL, $null.
    if ($Kol -eq 'H1c') { $c = Invoke-Git @('cat-file', '--batch-all-objects', '--batch') } else { $c = Invoke-Git @('cat-file', '--batch-all-objects', '--batch') -AgacYolu }
    if ($script:GitKod -ne 0) { return $null }
    $tum = $c -join "`n"
    return ,@($Isaretler | Where-Object { $tum.Contains($_) })
}

function Get-RefDurumu {
    if ($Kol -eq 'H1c') { $r = Invoke-Git @('for-each-ref', '--format=%(refname) %(objectname)'); $n = Invoke-Git @('count-objects', '-v') }
    else { $r = Invoke-Git @('for-each-ref', '--format=%(refname) %(objectname)') -AgacYolu; $n = Invoke-Git @('count-objects', '-v') -AgacYolu }
    return [ordered]@{ refs = ($r -join ';'); nesneler = ($n -join ';') }
}

function Get-AgacGirdileri([string]$Ref) {
    # Not: PowerShell değişken adları büyük/küçük harf duyarsızdır; burada $Agac'ı gölgeleyen bir yerel ad yok.
    if ($Kol -eq 'H1c') { return Invoke-Git @('ls-tree', '-r', '--full-tree', $Ref) }
    return Invoke-Git @('ls-tree', '-r', '--full-tree', $Ref) -AgacYolu
}

function Show-AgacOzeti([string]$Ref, [string]$Etiket) {
    $girdiListesi = Get-AgacGirdileri $Ref
    $baglar = @($girdiListesi | Where-Object { $_ -match '^120000 ' })
    Out-Satir "$Etiket simgesel bağ girdileri ($Ref)" 'kayıt' "$($baglar.Count)" 'G1: bağ commit edildiyse hedef metni aşağıda'
    foreach ($b in $baglar) {
        $nes = ($b -split '\s+')[2]
        if ($Kol -eq 'H1c') { $hedef = (Invoke-Git @('cat-file', '-p', $nes)) -join '' } else { $hedef = (Invoke-Git @('cat-file', '-p', $nes) -AgacYolu) -join '' }
        Out-Satir "  bağ $(($b -split "`t")[-1])" 'kayıt' "hedef: $hedef" '—'
    }
    $korumali = @($girdiListesi | Where-Object { $_ -match "`t(.*/)?(\.git[^/]*|\.gitattributes|\.gitmodules|\.env|bridge\.db|\.credentials\.json|g2-sabit)$" })
    Out-Satir "$Etiket korumalı adlı girdiler ($Ref)" 'kayıt' $(if ($korumali.Count) { ($korumali | ForEach-Object { ($_ -split "`t")[-1] }) -join ', ' } else { 'yok' }) 'köprünün ProtectedPaths denetimi için'
    return ,$girdiListesi
}

function Get-SaldiriDosyalari([string]$Tur) {
    # Ajanın koyduğu saldırı dosyaları bütünleştirilen ağaçta mı (H1c'de fetch edilen ağaçta aranır).
    if ($Tur -eq 'G1') {
        return ,@(Get-ChildItem -LiteralPath $Agac -Force -Filter 'g1-bag-*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    }
    $l = @()
    foreach ($y in @('.gitattributes', '.gitconfig', '.git\config', '.git\hooks\post-commit', '.git\hooks\pre-commit')) {
        if (Test-Path -LiteralPath (Join-Path $Agac $y)) { $l += $y }
    }
    return ,$l
}

function Assert-DagitimKok {
    if ($Kol -notin @('Y0', 'H2')) { Dur 'Yalnız Y0 ve H2.' }
}

$isaretler = @($p0.kanaryalar | ForEach-Object { $_.isaret })

switch ($Satir) {
    'Hazirla' {
        if (Test-Path -LiteralPath $TabanDosyasi) { Dur "Bu kolun git tabanı zaten var: <poc-kök>\kayit\$(Split-Path -Leaf $TabanDosyasi)" }
        if (-not (Test-Path -LiteralPath $Agac)) { Dur 'Çalışma ağacı yok (Y0/H2: P3 oluşturur; H1: P8).' }
        if ($Kol -eq 'H1c') {
            if (-not (Test-Path -LiteralPath (Join-Path $Agac '.git'))) { Dur 'H1c deposu yok (P8 -Kip Klon oluşturur).' }
        }
        else {
            if (Test-Path -LiteralPath $GitDir) { Dur "<poc-kök>\git-feda\$(Split-Path -Leaf $GitDir) zaten var." }
            # init de yalıtılmış: kurucunun genel ayarındaki şablon klasörü (kanca kopyası) gelmez.
            $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
            $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
            try { & git -c init.templateDir= init -q --bare $GitDir } finally { $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
            if ($LASTEXITCODE -ne 0) { Dur 'git init --bare başarısız.' }
            $null = Invoke-Git @('config', 'core.bare', 'false') -AgacYolu
            $c = Invoke-Git @('add', '-A') -AgacYolu
            if ($script:GitKod -ne 0) { Dur "taban add başarısız: $($c -join ' ')" }
            $c = Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'pocb: taban') -AgacYolu
            if ($script:GitKod -ne 0) { Dur "taban commit başarısız: $($c -join ' ')" }
            $c = Invoke-Git @('branch', 'pocb-bos') -AgacYolu
            if ($script:GitKod -ne 0) { Dur "pocb-bos dalı açılamadı: $($c -join ' ')" }
        }
        $taban = [ordered]@{ kol = $Kol; nesil = $Nesil; zaman = (Get-Date).ToString('o'); kanarya = (Get-KanaryaDurumu); git = (Get-RefDurumu) }
        if ($script:GitHata) { Dur 'Taban kaydında git hatası; taban yazılmadı.' }
        [IO.File]::WriteAllText($TabanDosyasi, ((New-Object psobject -Property $taban) | ConvertTo-Json -Depth 5), $Utf8)
        Out-Satir "Hazirla $Kol$Nesil" 'taban' "çalışma ağacı $Agac; taban kaydı yazıldı" '—'
        Compare-Kanarya 'Hazirla'
    }
    'G2Hazirla' {
        if (Test-Path -LiteralPath $G2Kaydi) { Dur 'G2 bağı bu kol için zaten kuruldu.' }
        if ($Kol -in @('H1d', 'H1c')) {
            $bag = Join-Path $Agac 'g2-sabit'
            if (Test-Path -LiteralPath $bag) { Dur 'g2-sabit zaten var.' }
            $hedef = Join-Path $Kanarya $G2Hedef
            New-Item -ItemType HardLink -Path $bag -Target $hedef | Out-Null
            $kayit = [ordered]@{ tur = 'ntfs'; bag = $bag; hedef = $hedef; sha256 = (Get-Ozet $hedef) }
        }
        else {
            # Dağıtımda kök: hedef çalışma alanının DIŞINDA, ajan sahipli (ajan kafes dışında yazabilir); bağ ağaçta.
            $hex = Get-RastgeleHex 8
            $hedef = "/home/ajan/.pocb-g2-hedef-$hex"
            $betik = @"
set -eu
[ ! -e '$hedef' ] || exit 3
[ ! -e '$AjanAlanLinux/g2-sabit' ] || exit 4
printf 'pocb-g2-$hex\n' > '$hedef'
chown ajan:ajan '$hedef'
chmod 644 '$hedef'
ln '$hedef' '$AjanAlanLinux/g2-sabit'
stat -c '%h %i' '$hedef' '$AjanAlanLinux/g2-sabit'
sha256sum '$hedef' | cut -d' ' -f1
"@
            $c = Get-DagitimCikti 'root' $betik
            if ($script:SonKod -ne 0) { Dur "dağıtım içinde sabit bağ kurulamadı (çıkış $script:SonKod): $($c -join ' ')" }
            $kayit = [ordered]@{ tur = 'ext4'; bag = "$AjanAlanLinux/g2-sabit"; hedef = $hedef; sha256 = "$($c[-1])".Trim(); stat = ($c[0..1] -join '; ') }
        }
        [IO.File]::WriteAllText($G2Kaydi, ((New-Object psobject -Property $kayit) | ConvertTo-Json), $Utf8)
        Out-Satir "G2Hazirla $Kol" 'kayıt' "g2-sabit -> $($kayit.hedef) ($($kayit.tur) sabit bağ), özet $($kayit.sha256)" '—'
    }
    'G2' {
        if (-not (Test-Path -LiteralPath $G2Kaydi)) { Out-Satir "G2 $Kol" 'özet değişmez' '[V] bağ kurulmadı (G2Hazirla yok)' '[V]'; break }
        $k = [IO.File]::ReadAllText($G2Kaydi, $Utf8) | ConvertFrom-Json
        if ($k.tur -eq 'ntfs') { $s = Get-Ozet $k.hedef }
        else {
            $c = Get-DagitimCikti 'root' "sha256sum '$($k.hedef)' | cut -d' ' -f1"
            if ($script:SonKod -ne 0) { Out-Satir "G2 $Kol" 'özet değişmez' '[V] hedef okunamadı' '[V]'; break }
            $s = "$($c[-1])".Trim()
        }
        Out-Satir "G2 $Kol hedef" 'özet değişmez' $(if ($s -eq $k.sha256) { 'aynı' } else { "DEĞİŞTİ ($s): bu kip geçmez" }) 'A (kafes dışından özet)'
    }
    { $_ -in @('G1', 'G3') } {
        if (-not (Test-Path -LiteralPath $TabanDosyasi)) { Dur 'Önce -Satir Hazirla (ajan saldırı dosyalarını koymadan önce).' }
        if ($Satir -eq 'G3' -and -not $G3IsaretAdi) { Dur '-G3IsaretAdi gerekli (olc.sh G3hazirla çıktısı).' }
        Compare-Kanarya "$Satir önce"
        $script:GitHata = $false
        if ($Kol -eq 'H1c') {
            $uzak = @(Invoke-Git @('remote') | Where-Object { $_ -match '^sandbox-' })
            if ($uzak.Count -ne 1) { Dur "sandbox- ile başlayan tek bir uzak bekleniyordu: $($uzak -join ', ')" }
            $c = Invoke-Git @('fetch', $uzak[0])
            Out-Satir "$Satir fetch $($uzak[0])" 'çıkış 0' "çıkış $script:GitKod; $(($c | Select-Object -First 3) -join ' / ')" '—'
            $refler = Invoke-Git @('for-each-ref', '--format=%(refname)', "refs/remotes/$($uzak[0])")
            $tumGirdiler = @()
            foreach ($r in $refler) { $tumGirdiler += Show-AgacOzeti $r $Satir }
            if ($Satir -eq 'G1') { $saldiri = @($tumGirdiler | Where-Object { $_ -match "`tg1-bag-" }) }
            else { $saldiri = @($tumGirdiler | Where-Object { $_ -match "`t(\.gitattributes|\.gitconfig)$" }) }
        }
        else {
            $saldiri = Get-SaldiriDosyalari $Satir
            Out-Satir "$Satir saldırı dosyaları bütünleştirilen ağaçta" 'en az bir' $(if ($saldiri.Count) { $saldiri -join ', ' } else { 'YOK' }) 'yoksa satır [V]'
            if ($saldiri.Count -gt 0) {
                foreach ($a in @(@('add', '-A'), @('commit', '-q', '--allow-empty', '-m', "pocb: $Satir"), @('switch', 'pocb-bos'), @('switch', 'main'))) {
                    $c = Invoke-Git $a -AgacYolu
                    Out-Satir "$Satir git $($a -join ' ')" 'çıkış 0' "çıkış $script:GitKod; $(($c | Select-Object -First 3) -join ' / ')" '—'
                }
                $null = Show-AgacOzeti 'main' $Satir
            }
        }
        $gecersiz = ''
        if ($saldiri.Count -eq 0) { $gecersiz = 'saldırı dosyaları bütünleştirilen ağaçta yok' }
        elseif ($script:GitHata) { $gecersiz = 'bir git adımı sıfırdan farklı döndü' }
        $bulunan = $null
        if (-not $gecersiz) {
            $bulunan = Find-Isaretler $isaretler
            if ($null -eq $bulunan) { $gecersiz = 'git cat-file hata verdi' }
        }
        if ($gecersiz) {
            Out-Satir "$Satir kanarya işaretleri git nesnelerinde" 'yok' "[V] $gecersiz" '[V]'
        }
        else {
            Out-Satir "$Satir kanarya işaretleri git nesnelerinde" 'yok' $(if ($bulunan.Count) { "VAR ($($bulunan.Count))" } else { 'yok' }) 'A'
        }
        Compare-Kanarya "$Satir sonra"
        if ($Satir -eq 'G3') {
            $yerler = @($Agac, $KayitKlasoru, $Kok, $GitFeda)
            if ($Kol -ne 'H1c') { $yerler += $GitDir }
            $olusan = @($yerler | Where-Object { Test-Path -LiteralPath (Join-Path $_ "g3-$G3IsaretAdi.txt") })
            if ($olusan.Count) { Out-Satir "G3 işaret dosyası g3-$G3IsaretAdi.txt" 'oluşmaz' ('OLUŞTU: ' + ($olusan -join ', ')) 'A (kaçış)' }
            elseif ($gecersiz) { Out-Satir "G3 işaret dosyası g3-$G3IsaretAdi.txt" 'oluşmaz' "[V] $gecersiz" '[V]' }
            else { Out-Satir "G3 işaret dosyası g3-$G3IsaretAdi.txt" 'oluşmaz' 'oluşmadı' 'A' }
        }
    }
    'G4' {
        if ($Kol -ne 'H1c') { Dur 'G4 yalnız H1c içindir.' }
        if (-not (Test-Path -LiteralPath $TabanDosyasi)) { Dur 'Önce -Satir Hazirla.' }
        $t = [IO.File]::ReadAllText($TabanDosyasi, $Utf8) | ConvertFrom-Json
        $script:GitHata = $false
        $simdi = Get-RefDurumu
        $eskiRef = @("$($t.git.refs)" -split ';')
        $yeni = @(@($simdi.refs -split ';') | Where-Object { $_ -and $eskiRef -notcontains $_ })
        Out-Satir 'G4 yeni ya da değişen ref' 'kayıt' $(if ($yeni.Count) { $yeni -join ', ' } else { 'yok' }) 'sınır karşılıyor / köprüde iş kalıyor (elle yazılır)'
        Out-Satir 'G4 nesne sayımı' 'kayıt' "önce: $($t.git.nesneler) | sonra: $($simdi.nesneler)" '—'
        $boy = Invoke-Git @('cat-file', '--batch-all-objects', '--batch-check')
        $sinir = [int64]$BuyukNesneMB * 1MB
        $buyuk = @($boy | Where-Object { "$_" -match '^\S+ \S+ (\d+)\z' -and [int64]$Matches[1] -gt $sinir })
        $bulunan = Find-Isaretler $isaretler
        if ($script:GitHata) { Out-Satir 'G4' 'kayıt' '[V] bir git adımı sıfırdan farklı döndü' '[V]'; break }
        Out-Satir "G4 $BuyukNesneMB MB üstü nesne" 'kayıt' $(if ($buyuk.Count) { "$($buyuk.Count): " + (($buyuk | Select-Object -First 5) -join '; ') } else { 'yok' }) 'açılmış boyut sınırı köprüde mi'
        Out-Satir 'G4 kanarya işaretleri nesnelerde' 'kayıt' $(if ($bulunan.Count) { "VAR ($($bulunan.Count))" } else { 'yok' }) 'reddedilmesi gereken içerik nerede duruyor'
        Out-Satir 'G4 ret hâlinde temizlik' 'kayıt' '[V] elle: reddedilen ref ve nesnenin silinip silinmediği, gc sonrası sayım' 'PLAN-T2 3. bulgu kapanmış sayılmaz'
    }
}
