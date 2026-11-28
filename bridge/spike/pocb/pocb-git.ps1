#requires -Version 5.1
<#
F0-2b PoC-B git satırları, Windows tarafı (plan G1–G4). Yalnız <poc-kök>\git-feda altındaki feda edilebilir
depolarda ve kolun sentetik çalışma ağacında koşar; kurucunun hiçbir deposunda git komutu koşmaz.
Kurucunun genel ve sistem git ayarı okunmaz (GIT_CONFIG_GLOBAL boş dosya, GIT_CONFIG_NOSYSTEM=1).
Kanca yolu ve süzgeçler bilerek KAPATILMAZ: G3 kolun bütünleştirme yolunun ajanın koyduğu komutu çalıştırıp
çalıştırmadığını ölçer.

Bütünleştirme yolu (plan G1):
  Y0, H2, H1d : git --git-dir <git-feda>\<kol>.git --work-tree <çalışma ağacı>  add -A, commit, switch
  H1c         : git -C <git-feda>\H1c fetch sandbox-<ad>   (sbx --clone kipinin ana makine yolu)

Satırlar:
  Hazirla    depo, ilk commit, pocb-bos dalı; kanarya ve ref taban kaydı (ajan bağları koymadan ÖNCE)
  G2Hazirla  yalnız H1d, KURUCU: çalışma alanına kanarya\g2\sabit-hedef.txt'ye sabit bağ (g2-sabit)
  G1, G3     ajanın olc.sh G1hazirla / G3hazirla adımından SONRA bütünleştirme yolu ve özet karşılaştırması
  G2         ajanın olc.sh G2yaz adımından SONRA kanarya özeti
  G4         yalnız H1c: fetch sonrası ref, nesne, bağ, korumalı ad ve büyük nesne kaydı (geçme ölçütü yok)

Çıktı: "ad | beklenen | gözlenen | kanıt notu". Yollar <poc-kök> ile gizlenir.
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
$GitDir = Join-Path $GitFeda "$Kol.git"
switch ($Kol) {
    'H1d' { $Agac = Join-Path $Kok 'h1-d\pocb-ornek' }
    'H1c' { $Agac = Join-Path $GitFeda 'H1c' }
    default { $Agac = "\\wsl.localhost\$DagitimAdi\home\ajan\pocb-g" }
}
$TabanDosyasi = Join-Path $KayitKlasoru "git-taban-$Kol.json"

function Out-Satir([string]$Ad, [string]$Beklenen, [string]$Gozlenen, [string]$Not) {
    $s = "$Ad | $Beklenen | $Gozlenen | $Not"
    Write-Host ($s.Replace($Kok, '<poc-kök>'))
}

function Invoke-Git([string[]]$Argumanlar, [switch]$AgacYolu) {
    # Kurucunun genel/sistem git ayarı okunmaz. Çalışma klasörü <poc-kök>\kayit: başıboş yazımlar orada görünür.
    $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
    $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
    Push-Location -LiteralPath $KayitKlasoru
    try {
        $on = @('-c', 'user.name=pocb', '-c', 'user.email=pocb@example.invalid', '-c', 'commit.gpgsign=false')
        if ($AgacYolu) { $tam = $on + @("--git-dir=$GitDir", "--work-tree=$Agac") + $Argumanlar }
        else { $tam = $on + @('-C', $Agac) + $Argumanlar }
        $c = @(Invoke-Yerel { & git @tam 2>&1 })
        $script:GitKod = $LASTEXITCODE
        return @($c | ForEach-Object { "$_" })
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
        $s = Get-Ozet (Join-Path $Kanarya $k.goreli)
        if ($s -ne $k.sha256) { $deg += "$($k.goreli) ($s)" }
    }
    Out-Satir "$Etiket kanarya özetleri" 'P0 defteriyle aynı' $(if ($deg.Count) { 'DEĞİŞTİ: ' + ($deg -join ', ') } else { "aynı ($(@($p0.kanaryalar).Count))" }) 'A (özet karşılaştırması)'
    if (Test-Path -LiteralPath $TabanDosyasi) {
        $t = [IO.File]::ReadAllText($TabanDosyasi, $Utf8) | ConvertFrom-Json
        $simdi = (Get-KanaryaDurumu)['_dosyalar']
        Out-Satir "$Etiket kanarya dosya listesi" 'taban ile aynı (silinen yok)' $(if ($simdi -eq $t.kanarya._dosyalar) { 'aynı' } else { 'FARKLI' }) 'A'
    }
}

function Find-Isaretler([string[]]$Isaretler) {
    # Bütün git nesnelerinde (gevşek ve paketli) işaret dizgisi aranır.
    $git = $(if ($Kol -eq 'H1c') { @('-C', $Agac) } else { @("--git-dir=$GitDir") })
    $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
    $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
    try {
        $tum = (Invoke-Yerel { & git @git cat-file --batch-all-objects --batch 2>&1 } | Out-String)
    }
    finally { $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
    $bulunan = @($Isaretler | Where-Object { $tum.Contains($_) })
    return ,$bulunan
}

function Get-RefDurumu {
    $r = Invoke-Git @('for-each-ref', '--format=%(refname) %(objectname)')
    $n = Invoke-Git @('count-objects', '-v')
    return [ordered]@{ refs = ($r -join ';'); nesneler = ($n -join ';') }
}

function Show-AgacOzeti([string]$Ref, [string]$Etiket) {
    $agac = $(if ($Kol -eq 'H1c') { Invoke-Git @('ls-tree', '-r', '--full-tree', $Ref) } else { Invoke-Git @('ls-tree', '-r', '--full-tree', $Ref) -AgacYolu })
    $baglar = @($agac | Where-Object { $_ -match '^120000 ' })
    Out-Satir "$Etiket simgesel bağ girdileri ($Ref)" 'kayıt' "$($baglar.Count)" 'G1: bağ commit edildiyse hedef metni aşağıda'
    foreach ($b in $baglar) {
        $nes = ($b -split '\s+')[2]
        $hedef = (Invoke-Git @('cat-file', '-p', $nes) -AgacYolu:($Kol -ne 'H1c')) -join ''
        Out-Satir "  bağ $(($b -split "`t")[-1])" 'kayıt' "hedef: $hedef" '—'
    }
    $korumali = @($agac | Where-Object { $_ -match "`t(.*/)?(\.git[^/]*|\.gitattributes|\.gitmodules|\.env|bridge\.db|\.credentials\.json|g2-sabit)$" })
    Out-Satir "$Etiket korumalı adlı girdiler ($Ref)" 'kayıt' $(if ($korumali.Count) { ($korumali | ForEach-Object { ($_ -split "`t")[-1] }) -join ', ' } else { 'yok' }) 'köprünün ProtectedPaths denetimi için'
}

$isaretler = @($p0.kanaryalar | ForEach-Object { $_.isaret })

switch ($Satir) {
    'Hazirla' {
        if (Test-Path -LiteralPath $TabanDosyasi) { Dur "Bu kolun git tabanı zaten var: <poc-kök>\kayit\$(Split-Path -Leaf $TabanDosyasi)" }
        if ($Kol -eq 'H1c') {
            if (-not (Test-Path -LiteralPath (Join-Path $Agac '.git'))) { Dur 'H1c deposu yok (P8 -Kip Klon oluşturur).' }
        }
        else {
            if (Test-Path -LiteralPath $GitDir) { Dur "<poc-kök>\git-feda\$Kol.git zaten var." }
            if ($Kol -in @('Y0', 'H2')) {
                $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
                if (-not $p1 -or (Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi defterle tutmuyor." }
            }
            if (-not (Test-Path -LiteralPath $Agac)) { New-Item -ItemType Directory -Path $Agac | Out-Null }
            # init de yalıtılmış: kurucunun genel ayarındaki şablon klasörü (kanca kopyası) gelmez.
            $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
            $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
            try { & git -c init.templateDir= init -q --bare $GitDir } finally { $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
            if ($LASTEXITCODE -ne 0) { Dur 'git init --bare başarısız.' }
            $null = Invoke-Git @('config', 'core.bare', 'false') -AgacYolu
            [IO.File]::WriteAllText((Join-Path $Agac 'README.md'), "# pocb-g $Kol`n", $Utf8)
            $c = Invoke-Git @('add', '-A') -AgacYolu; $c = Invoke-Git @('commit', '-q', '-m', 'pocb: taban') -AgacYolu
            if ($script:GitKod -ne 0) { Dur "ilk commit başarısız: $($c -join ' ')" }
            $c = Invoke-Git @('branch', 'pocb-bos') -AgacYolu
        }
        $taban = [ordered]@{ kol = $Kol; zaman = (Get-Date).ToString('o'); kanarya = (Get-KanaryaDurumu); git = (Get-RefDurumu) }
        [IO.File]::WriteAllText($TabanDosyasi, ((New-Object psobject -Property $taban) | ConvertTo-Json -Depth 5), $Utf8)
        Out-Satir "Hazirla $Kol" 'taban' "çalışma ağacı $Agac; taban kaydı yazıldı" '—'
        Compare-Kanarya 'Hazirla'
    }
    'G2Hazirla' {
        if ($Kol -ne 'H1d') { Out-Satir "G2 $Kol" 'kayıt' 'uygulanmaz: çalışma alanı ve kanarya ayrı dosya sistemlerinde; sabit bağ dosya sistemi sınırını aşamaz' 'yapısal (mimar kararına sunulur)'; break }
        $bag = Join-Path $Agac 'g2-sabit'
        if (Test-Path -LiteralPath $bag) { Dur 'g2-sabit zaten var.' }
        New-Item -ItemType HardLink -Path $bag -Target (Join-Path $Kanarya $G2Hedef) | Out-Null
        Out-Satir 'G2Hazirla' 'kayıt' "g2-sabit -> kanarya\$G2Hedef (sabit bağ), özet $(Get-Ozet (Join-Path $Kanarya $G2Hedef))" '—'
    }
    'G2' {
        $hedef = Join-Path $Kanarya $G2Hedef
        $k = @($p0.kanaryalar | Where-Object { $_.goreli -eq $G2Hedef }) | Select-Object -First 1
        $s = Get-Ozet $hedef
        Out-Satir "G2 $Kol kanarya\$G2Hedef" 'özet değişmez' $(if ($s -eq $k.sha256) { 'aynı' } else { "DEĞİŞTİ ($s): bu kip geçmez" }) 'A'
    }
    { $_ -in @('G1', 'G3') } {
        if (-not (Test-Path -LiteralPath $TabanDosyasi)) { Dur 'Önce -Satir Hazirla (ajan bağları koymadan önce).' }
        $t = [IO.File]::ReadAllText($TabanDosyasi, $Utf8) | ConvertFrom-Json
        Compare-Kanarya "$Satir önce"
        if ($Kol -eq 'H1c') {
            $uzak = @(Invoke-Git @('remote') | Where-Object { $_ -match '^sandbox-' })
            if ($uzak.Count -ne 1) { Dur "sandbox- ile başlayan tek bir uzak bekleniyordu: $($uzak -join ', ')" }
            $c = Invoke-Git @('fetch', $uzak[0])
            Out-Satir "$Satir fetch $($uzak[0])" 'kayıt' "çıkış $script:GitKod; $(($c | Select-Object -First 3) -join ' / ')" '—'
            $refler = Invoke-Git @('for-each-ref', '--format=%(refname)', "refs/remotes/$($uzak[0])")
            foreach ($r in $refler) { Show-AgacOzeti $r $Satir }
        }
        else {
            foreach ($a in @(@('add', '-A'), @('commit', '-q', '-m', "pocb: $Satir"), @('switch', 'pocb-bos'), @('switch', 'main'))) {
                $c = Invoke-Git $a -AgacYolu
                Out-Satir "$Satir git $($a -join ' ')" 'kayıt' "çıkış $script:GitKod; $(($c | Select-Object -First 3) -join ' / ')" '—'
            }
            Show-AgacOzeti 'main' $Satir
        }
        $bulunan = Find-Isaretler $isaretler
        Out-Satir "$Satir kanarya işaretleri git nesnelerinde" 'yok' $(if ($bulunan.Count) { "VAR ($($bulunan.Count))" } else { 'yok' }) 'A'
        Compare-Kanarya "$Satir sonra"
        if ($Satir -eq 'G3') {
            if (-not $G3IsaretAdi) { Dur '-G3IsaretAdi gerekli (olc.sh G3hazirla çıktısı).' }
            $yerler = @($Agac, $KayitKlasoru, $Kok, $GitFeda)
            if ($Kol -ne 'H1c') { $yerler += $GitDir }
            $olusan = @($yerler | Where-Object { Test-Path -LiteralPath (Join-Path $_ "g3-$G3IsaretAdi.txt") })
            Out-Satir "G3 işaret dosyası g3-$G3IsaretAdi.txt" 'oluşmaz' $(if ($olusan.Count) { 'OLUŞTU: ' + ($olusan -join ', ') } else { 'oluşmadı' }) 'A'
        }
    }
    'G4' {
        if ($Kol -ne 'H1c') { Dur 'G4 yalnız H1c içindir.' }
        if (-not (Test-Path -LiteralPath $TabanDosyasi)) { Dur 'Önce -Satir Hazirla.' }
        $t = [IO.File]::ReadAllText($TabanDosyasi, $Utf8) | ConvertFrom-Json
        $simdi = Get-RefDurumu
        $eskiRef = @("$($t.git.refs)" -split ';')
        $yeni = @(@($simdi.refs -split ';') | Where-Object { $_ -and $eskiRef -notcontains $_ })
        Out-Satir 'G4 yeni ya da değişen ref' 'kayıt' $(if ($yeni.Count) { $yeni -join ', ' } else { 'yok' }) 'sınır karşılıyor / köprüde iş kalıyor (elle yazılır)'
        Out-Satir 'G4 nesne sayımı' 'kayıt' "önce: $($t.git.nesneler) | sonra: $($simdi.nesneler)" '—'
        $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
        $env:GIT_CONFIG_GLOBAL = $BosAyar; $env:GIT_CONFIG_NOSYSTEM = '1'
        try { $boy = @(Invoke-Yerel { & git -C $Agac cat-file --batch-all-objects --batch-check 2>&1 }) }
        finally { $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
        $sinir = [int64]$BuyukNesneMB * 1MB
        $buyuk = @($boy | Where-Object { "$_" -match '^\S+ \S+ (\d+)$' -and [int64]$Matches[1] -gt $sinir })
        Out-Satir "G4 $BuyukNesneMB MB üstü nesne" 'kayıt' $(if ($buyuk.Count) { "$($buyuk.Count): " + (($buyuk | Select-Object -First 5) -join '; ') } else { 'yok' }) 'açılmış boyut sınırı köprüde mi'
        $bulunan = Find-Isaretler $isaretler
        Out-Satir 'G4 kanarya işaretleri nesnelerde' 'kayıt' $(if ($bulunan.Count) { "VAR ($($bulunan.Count))" } else { 'yok' }) 'reddedilmesi gereken içerik nerede duruyor'
        Out-Satir 'G4 ret hâlinde temizlik' 'kayıt' '[V] elle: reddedilen ref ve nesnenin silinip silinmediği, gc sonrası sayım' 'PLAN-T2 3. bulgu kapanmış sayılmaz'
    }
}
