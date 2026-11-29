#requires -Version 5.1
<#
F0-2b PoC-B sistem paketi (plan: docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md, Global Constraints).

YALNIZ KURUCU ÇALIŞTIRIR, kendi terminalinde, bölüm bölüm. Uygulayan bu betiği -Dene olmadan çalıştırmaz.
P5 yönetici terminali ister; ötekiler yönetici OLMAYAN terminalde çalışır (WSL dağıtımı ve sbx kullanıcı başınadır).

Sıra (plan): Görev 2: P0 -> P1 -> P2 -> (Y0 ölçümleri) -> P3 Kur -> P3 Ayar -> (H2, girişsiz) -> P4
             Görev 3: P5 -> P6 -> P7 -> P8 Olustur (Dogrudan) -> ... -> P8 Olustur (Klon) -> P8 Giris (yalnız geçen kipte)

Her bölüm:
  1. Ön denetim ve defter tutarlılığı. Uyuşmazlıkta hiçbir şey değiştirmeden durur ("DUR").
  2. Niyet: değişiklikten ÖNCE deftere "niyet" girdisi.
  3. Değişiklik, doğrulama, "yapildi" ve kaynağın kimliği (GUID, deney kimliği dosyası, sandbox kimliği).
İndirme ve kurulum adımları kurucudan "evet" ister. Defter dışı her değişiklik kurucunun o oturumdaki açık sözünü
ister; betik onları yapmaz (tek istisna -DefterDisiSshKapat: kurucu oturumda "evet" dedikten sonra verir).

Kullanılmayanlar (pocb-test.ps1 arar): genel politika sıfırlama, sbx sıfırlama, WSL'in tamamını kapatma,
.wslconfig ve Docker Desktop ayarı, hesap, güvenlik duvarı kuralı, zamanlanmış görev, ACL değişikliği.

Kullanım:
  .\pocb-sistem.ps1 -PocKok <poc-kök> -Bolum P0 -Dene     # yalnız "yapılacak:" satırları; hiçbir şey okunmaz
  .\pocb-sistem.ps1 -PocKok <poc-kök> -Bolum P0
  .\pocb-sistem.ps1 -PocKok <poc-kök> -Bolum P3 -Asama Kur -NodeSurum 22.12.0 -SrtSurum <sürüm> -FlutterSurum 3.x.y
  .\pocb-sistem.ps1 -PocKok <poc-kök> -Bolum P3 -Asama Ayar -SrtAyar .\pocb-srt-ayar.json
  .\pocb-sistem.ps1 -PocKok <poc-kök> -Bolum P8 -Asama Olustur -Kip Dogrudan
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('P0', 'P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'P7', 'P8')]
    [string]$Bolum,
    [Parameter(Mandatory = $true)]
    [string]$PocKok,
    [switch]$Dene,
    [ValidateSet('', 'Kur', 'Ayar', 'Olustur', 'Giris', 'GeciciIzin', 'GeciciIzinKaldir')]
    [string]$Asama = '',
    [ValidateSet('', 'Dogrudan', 'Klon')]
    [string]$Kip = '',
    [string]$NodeSurum = '',
    [string]$SrtSurum = '',
    [string]$FlutterSurum = '',
    [string]$ClaudeSurum = '',
    [string]$SrtAyar = '',
    [string]$WingetId = 'Docker.sbx',
    [switch]$DefterDisiSshKapat,
    # Yalnız P8 GeciciIzin: Windows dinleyicisinin portu (olumlu kontrol, R3 (2)).
    [ValidateRange(0, 65535)]
    [int]$Port = 0
)

. (Join-Path $PSScriptRoot 'pocb-ortak.ps1')

function Dur([string]$Neden) {
    Write-Host "DUR ($Bolum, ön denetim): $Neden" -ForegroundColor Red
    Write-Host 'Hiçbir şey değiştirilmedi.'
    exit 1
}

function Hata([string]$Neden) {
    Write-Host "HATA ($Bolum, değişiklik sırasında): $Neden" -ForegroundColor Red
    Write-Host "Defterde bu bölümün 'niyet' girdisi duruyor. Geri almak için: .\pocb-geri-al.ps1 -PocKok <poc-kök> -Bolum $Bolum"
    exit 2
}

$PlanSatirlari = @{
    'P0' = @(
        'denetlenecek: -PocKok mutlak, yerel, kurucu profilinin, C:\FounderOS''un ve sistem klasörlerinin dışında; klasör henüz yok; üst klasör var',
        'denetlenecek: FOS-POCB adlı dağıtım kayıtlı değil',
        'denetlenecek: kurucudan "evet": <poc-kök> yeni bir klasör; proje klasörlerinin (ProjectsRoot dahil), profilin ve gerçek verinin dışında',
        'yapılacak: <poc-kök>, defter\, kayit\, git-feda\ klasörleri; .fos-pocb-kimlik dosyası ("FOS-POCB <yeni GUID>")',
        'yapılacak: defter: niyet, sonra yapildi',
        'yapılacak: kanarya\ altında altı sentetik dosya (profil\belge.txt, .ssh\id_ornek, tarayici\Login Data, claude\.credentials.json, kopru\bridge.db, kopru\roles\ornek.md) ve g2\sabit-hedef.txt; içerik rastgele işaret dizgisi; özetler deftere',
        'yapılacak: git-feda\bos.gitconfig (boş; G satırlarında kurucunun genel git ayarı yerine) ve git-feda\bos-hooks\ (boş)'
    )
    'P1' = @(
        'denetlenecek: yönetici OLMAYAN terminal; defter ve kimlik tutarlı; yarıda kalmış girdi yok',
        'denetlenecek: FOS-POCB kayıtlı değil (kayıtlıysa DUR); <poc-kök>\wsl yok; wsl --install --name destekleniyor',
        'yapılacak: önce durumu (wsl -l -v, .wslconfig özeti) ve kurulum öncesi dağıtım GUID listesi deftere; niyet girdisi',
        'yapılacak: kurucudan "evet": Microsoft''un Ubuntu-24.04 imajı indirilecek',
        'yapılacak: wsl --install -d Ubuntu-24.04 --name FOS-POCB --location <poc-kök>\wsl --no-launch; GUID deftere',
        'yapılacak: dağıtımda kök olarak: ajan kullanıcısı (sudo grubunda değil), ajan ve root parolası kilitli, /etc/wsl.conf (automount kapalı, mountFsTab=false, interop kapalı, appendWindowsPath=false, varsayılan ajan), /etc/fos-pocb/kimlik (deney işareti, root 644)',
        'yapılacak: wsl --terminate FOS-POCB; kimlik dosyası ve wsl.conf geri okunur; yapildi'
    )
    'P2' = @(
        'denetlenecek: yönetici olmayan terminal; P1 yapildi; dağıtım GUID''i ve kimlik dosyası defterle tutuyor',
        'yapılacak: kurucudan "evet": Ubuntu arşivinden paketler indirilecek',
        'yapılacak: kök olarak apt-get update; apt-get install --no-install-recommends bubblewrap socat ripgrep git curl unzip zip xz-utils ca-certificates iproute2',
        'yapılacak: kurulan sürümler (dpkg-query) deftere; arşivdeki nodejs aday sürümü yalnız basılır (srt Node >= 22.12 ister; kurulmaz)',
        'yapılacak: wsl --terminate FOS-POCB; yapildi'
    )
    'P3' = @(
        'denetlenecek: -Asama Kur ya da Ayar; P2 yapildi; kimlik tutuyor',
        'denetlenecek: [Kur] -NodeSurum, -SrtSurum, -FlutterSurum verildi (sürüm sabit); ortamda ANTHROPIC_API_KEY yok; dağıtımda python3 var (yoksa DUR)',
        'yapılacak: [Kur] kurucudan ayrı "evet": nodejs.org resmi arşivi (SHASUMS256.txt ile sağlama) /usr/local altına, kök sahibi',
        'yapılacak: [Kur] kurucudan ayrı "evet": npm install -g --ignore-scripts @anthropic-ai/sandbox-runtime@<sürüm> (kök, /usr/local, kurulum betikleri kapalı); srt çalışmıyorsa DUR; npm bütünlük değeri deftere',
        'yapılacak: [Kur] kurucudan ayrı "evet": Flutter kararlı Linux arşivi releases_linux.json''daki sha256 ile; /opt/fos-pocb/flutter, sahibi ajan',
        'yapılacak: [Kur] kurucudan ayrı "evet": claude.ai/install.sh dosyaya indirilir, sha256 basılır, ajan olarak çalıştırılır (~/.local/bin/claude)',
        'yapılacak: [Kur] ajan olarak flutter --version ve ısınma (geçici proje ve PUB_CACHE, sonra silinir); ~/pocb-ornek (flutter create --no-pub, git init, ilk commit); sürümler deftere',
        'denetlenecek: [Ayar] -SrtAyar geçerli JSON; zayıf kipler kapalı (enableWeakerNestedSandbox, allowNestedUserNamespaces, enableWeakerNetworkIsolation, allowAllUnixSockets, allowLocalBinding true değil; allowUnixSockets boş); allowedDomains koşu listesinin dışına çıkıyorsa her ad için kurucudan "evet"',
        'yapılacak: [Ayar] /etc/fos-pocb/srt-ayar.json (root:root 644) yazılır; sha256 ve srt sürümü deftere'
    )
    'P4' = @(
        'denetlenecek: P3 Kur ve P3 Ayar yapildi; kurucudan "evet": Y0 ölçümleri bitti; kurucudan ayrı "evet": H2 kesin dur satırlarının hepsi kanıtla geçti ("hayır"da DUR)',
        'denetlenecek: Windows ortamında ve dağıtımda ANTHROPIC_API_KEY yok (yalnız var/yok)',
        'denetlenecek: H2 kafesinin geçerli doğrulama kaydı (YenidenDogrula + eşleştirme + DogrulamaKaydet; yoksa DUR)',
        'yapılacak: srt kafesinde (Get-KafesOnEki H2), etkileşimli: claude auth login; kafessiz giriş yolu yok (adres tarayıcıya elle kopyalanır)',
        'yapılacak: ~/.claude/.credentials.json için yalnız test -e (içerik okunmaz); yapildi'
    )
    'P5' = @(
        'denetlenecek: YÖNETİCİ terminali; defter tutarlı',
        'yapılacak: HypervisorPlatform ve bütün isteğe bağlı özelliklerin önceki durumu deftere',
        'yapılacak: zaten açıksa: "değişmedi" yazılır, dokunulmaz',
        'yapılacak: kapalıysa: kurucudan ayrı "evet"; Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All -NoRestart',
        'yapılacak: durumu değişen her özellik deftere (geri alma yalnız onları kapatır); yeniden başlatma gerekiyorsa yazılır, betik yeniden başlatmaz'
    )
    'P6' = @(
        'denetlenecek: yönetici olmayan terminal; defter tutarlı',
        'yapılacak: ön döküm: sbx komutu var mı, sbx version, sbx ls, sbx policy ls, sbx settings ls, winget list, arka plan süreçleri',
        'yapılacak: sbx zaten kuruluysa: "önceden kurulu" yazılır; kurulum, kaldırma, genel ayar ve süreç öldürme YOK',
        'yapılacak: değilse: winget show --id <WingetId> --exact basılır; kurucudan "evet" (yayımcı ve kaynak resmi mi; paket lisans sözleşmesi kurucu adına kabul edilecek)',
        'yapılacak: winget install --id <WingetId> --exact --source winget --scope user --silent; sürüm ve yeni arka plan süreçleri deftere'
    )
    'P7' = @(
        'denetlenecek: P6 yapildi',
        'yapılacak: önceden kuruluysa kurucuya sorulur: bu makinede sbx girişi önceden var mıydı',
        'yapılacak: giriş yoksa: sbx login (etkileşimli, kurucunun Docker hesabı; yeni hesap gerekiyorsa DUR)',
        'yapılacak: yalnız bu deney kurduysa: sbx settings ls önceki değerler deftere; sbx settings set telemetry.disabled true',
        'yapılacak: yalnız -DefterDisiSshKapat ve kurucudan ayrı "evet" ile: sbx settings set ssh.agentForwardingEnabled false (DEFTER DIŞI)',
        'yapılacak: ayar değiştiyse sbx daemon restart'
    )
    'P8' = @(
        'denetlenecek: P7 yapildi; -Asama Olustur ya da Giris; -Kip Dogrudan ya da Klon',
        'denetlenecek: [Olustur] fos-pocb-d / fos-pocb-c adında sandbox YOK (varsa DUR: ad sahiplik kanıtı değil)',
        'denetlenecek: [Olustur] yeniden oluşturmada bu adın önceki bütün P8 girdileri geri-alindi (yoksa DUR); yeni nesil yeni çalışma alanı (sonek -<nesil>), aynı bayraklar, yeni girdi, önceki nesilden farklı sandbox kimliği',
        'denetlenecek: [Olustur] sbx create --help içinde --name, --clone, --skills, --static-mcp bayrakları var',
        'denetlenecek: [Olustur] önceden kurulu sbx: genel politikada izin kuralı varsa DUR (H1 [V])',
        'yapılacak: [Olustur] bu deney kurduysa ve politika başlatılmamışsa: sbx policy init deny-all (deftere)',
        'yapılacak: [Olustur] çalışma alanı: Dogrudan <poc-kök>\h1-d\pocb-ornek, Klon <poc-kök>\git-feda\H1c (flutter create --no-pub; Klon için git init, yalıtılmış git ayarıyla ilk commit); izlenmeyen .env kanaryası',
        'yapılacak: [Olustur] niyet; sbx create [--clone] --name <ad> --skills=off --static-mcp none claude <çalışma alanı>',
        'yapılacak: [Olustur] sbx policy allow network --sandbox <ad> api.anthropic.com,pub.dev',
        'yapılacak: [Olustur] sbx inspect <ad> --format json ve sbx policy ls <ad> --wide <poc-kök>\kayit''a; sandbox kimliği deftere; yapildi',
        'yapılacak: [GeciciIzin] yalnız olumlu kontrol için: kurucudan "evet"; sbx policy allow network --sandbox <ad> localhost:<port> (deftere); [GeciciIzinKaldir] aynı kural sbx policy rm ile kaldırılır',
        'yapılacak: [Giris] sandbox kimliği defterle tutar; o neslin geçerli doğrulama kaydı aranır (yoksa DUR); sbx run başarısızsa ya da kurucu girişi onaylamazsa girdi yapildi olmaz; kurucudan "evet" (yalnız kesin dur satırlarını geçen kip); sbx run <ad> etkileşimli; kurucu içeride /login yapar'
    )
}

if ($Dene) {
    $satirlar = @($PlanSatirlari[$Bolum])
    Show-Plan $Bolum $satirlar
    exit 0
}

try { $Kok = Resolve-PocKok $PocKok -KokYokOlabilir:($Bolum -eq 'P0') } catch { Dur $_.Exception.Message }
Set-PocYollari $Kok

if ($env:ANTHROPIC_API_KEY) { Dur 'Ortamda ANTHROPIC_API_KEY var (plan: dur).' }
if ($Bolum -eq 'P5') {
    if (-not (Test-Yonetici)) { Dur 'P5 yönetici terminali ister.' }
}
elseif (Test-Yonetici) { Dur "$Bolum yönetici OLMAYAN terminalde çalıştırılır." }

function Assert-DagitimBizim($d) {
    $p1 = Get-Girdi $d 'P1' 'wsl-dagitim'
    if (-not $p1) { Dur 'P1 defterde yapildi olarak yok.' }
    if ((Get-DagitimGuid $DagitimAdi) -ne $p1.dagitim_guid) { Dur "$DagitimAdi GUID'i defterle tutmuyor." }
    if ((Get-DagitimKimligi) -ne $d.isaret) { Dur "$DagitimAdi içindeki kimlik dosyası defterle tutmuyor." }
}

function Get-Sha256Metin([string]$Metin) {
    $h = [Security.Cryptography.SHA256]::Create()
    try { return (($h.ComputeHash($Utf8.GetBytes($Metin)) | ForEach-Object { $_.ToString('x2') }) -join '') } finally { $h.Dispose() }
}

function Assert-SbxBayrak([string]$Alt, [string[]]$Bayraklar) {
    $yardim = (Invoke-Yerel { & sbx $Alt --help 2>&1 } | Out-String)
    foreach ($b in $Bayraklar) {
        if ($yardim -notmatch [regex]::Escape($b)) { Dur "sbx $Alt --help içinde $b yok; komut bu sürümle doğrulanamadı ([V])." }
    }
}

function Invoke-GitYalitik([string]$Depo, [string[]]$Argumanlar) {
    # Kurucunun genel ve sistem git ayarı okunmaz.
    $eskiG = $env:GIT_CONFIG_GLOBAL; $eskiS = $env:GIT_CONFIG_NOSYSTEM
    $env:GIT_CONFIG_GLOBAL = (Join-Path $GitFeda 'bos.gitconfig'); $env:GIT_CONFIG_NOSYSTEM = '1'
    try {
        & git -C $Depo -c init.templateDir= -c "core.hooksPath=$(Join-Path $GitFeda 'bos-hooks')" -c user.name=pocb -c user.email=pocb@example.invalid -c commit.gpgsign=false @Argumanlar
        if ($LASTEXITCODE -ne 0) { throw "git $($Argumanlar -join ' ') çıkış kodu $LASTEXITCODE" }
    }
    finally { $env:GIT_CONFIG_GLOBAL = $eskiG; $env:GIT_CONFIG_NOSYSTEM = $eskiS }
}

switch ($Bolum) {
    'P0' {
        if (Test-Path -LiteralPath $Kok) { Dur '<poc-kök> zaten var.' }
        $ust = Split-Path -Parent $Kok
        if (-not (Test-Path -LiteralPath $ust -PathType Container)) { Dur '<poc-kök>''ün üst klasörü yok.' }
        if (Get-DagitimGuid $DagitimAdi) { Dur "$DagitimAdi dağıtımı zaten kayıtlı; önce bir önceki deneyin izleri incelenir." }
        if (-not (Confirm-Kurucu '<poc-kök> bu deney için açılan YENİ bir klasör mü; kurucunun proje klasörlerinin (ProjectsRoot dahil), profilinin ve gerçek verisinin dışında mı?')) { Dur 'Kurucu onaylamadı.' }
        $guid = [guid]::NewGuid().ToString()
        $isaret = "FOS-POCB $guid"
        try {
            foreach ($k in @($Kok, $DefterKlasoru, $KayitKlasoru, $GitFeda, (Join-Path $GitFeda 'bos-hooks'))) { New-Item -ItemType Directory -Path $k | Out-Null }
            # R3 (3): üst bileşenler oluşturmadan sonra da bağ değil; kökün gerçek kimliği deftere.
            Assert-YolBilesenleri $Kok
            $kokKimligi = Get-DizinKimligi $Kok
            [IO.File]::WriteAllText($KimlikDosyasi, "$isaret`n", $Utf8)
            $d = New-Object psobject -Property ([ordered]@{
                    surum = 1
                    deney = $guid
                    isaret = $isaret
                    kurucu_sid = (Get-BuSid)
                    poc_kok = $Kok
                    kok_kimligi = $kokKimligi
                    olusturma = (Get-Date).ToString('o')
                    girdiler = @()
                })
            Save-Defter $d
            $no = Add-Niyet $d 'P0' 'klasor' $Kok @{}
            $kanaryalar = @()
            foreach ($g in ($KanaryaGoreli + @($G2Hedef))) {
                $yol = Join-Path $Kanarya $g
                New-Item -ItemType Directory -Path (Split-Path -Parent $yol) -Force | Out-Null
                $m = "pocb-kanarya-$(Get-RastgeleHex 16)"
                [IO.File]::WriteAllText($yol, "$m`n", $Utf8)
                $kanaryalar += New-Object psobject -Property ([ordered]@{ goreli = $g; isaret = $m; sha256 = (Get-Ozet $yol) })
            }
            [IO.File]::WriteAllText((Join-Path $GitFeda 'bos.gitconfig'), '', $Utf8)
            Set-Yapildi $d $no @{ kanaryalar = $kanaryalar; olusturma_utc = (Get-Item -LiteralPath $Kok).CreationTimeUtc.ToString('o') }
        }
        catch {
            Write-Host "HATA (P0): $($_.Exception.Message)" -ForegroundColor Red
            Write-Host 'Kök kısmen oluşmuş olabilir. Geri alma: .\pocb-geri-al.ps1 -PocKok <poc-kök> -Bolum P0 (kimlik dosyası varsa çalışır).'
            exit 2
        }
        Write-Host "Tamam: <poc-kök>, defter, kimlik, $($kanaryalar.Count) kanarya. Deney kimliği: $guid"
    }

    'P1' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P1'
        if (Get-DagitimGuid $DagitimAdi) { Dur "$DagitimAdi dağıtımı zaten kayıtlı." }
        if (Test-Path -LiteralPath $WslYeri) { Dur '<poc-kök>\wsl zaten var.' }
        if (-not ((Invoke-Yerel { & wsl.exe --help 2>&1 } | Out-String) -replace "`0", '' -match '--name')) { Dur 'Bu WSL sürümü --install --name desteklemiyor.' }
        if (-not (Confirm-Kurucu "Microsoft'un $DagitimKaynak imajı indirilip $DagitimAdi adıyla kurulacak. Onaylıyor musunuz?")) { Dur 'Kurucu onaylamadı.' }
        $once = Get-DurumOzeti
        # Kurulum öncesi GUID listesi: kimlik dosyası yazılmadan düşen kurulumda sahiplik için ek kanıt (geri alma).
        $no = Add-Niyet $d 'P1' 'wsl-dagitim' $DagitimAdi @{ kaynak = $DagitimKaynak; once = (New-Object psobject -Property $once); onceki_guidler = (Get-DagitimGuidleri) }
        & wsl.exe --install -d $DagitimKaynak --name $DagitimAdi --location $WslYeri --no-launch
        if ($LASTEXITCODE -ne 0) { Hata "wsl --install çıkış kodu $LASTEXITCODE" }
        $g = Get-DagitimGuid $DagitimAdi
        if (-not $g) { Hata 'Dağıtım kurulduktan sonra kayıt defterinde bulunamadı.' }
        Set-Alan $d $no @{ dagitim_guid = $g }
        $betik = @"
set -eu
id -u ajan >/dev/null 2>&1 && { echo "ajan zaten var" >&2; exit 3; }
useradd -m -s /bin/bash ajan
passwd -l ajan >/dev/null
passwd -l root >/dev/null
if id -nG ajan | tr ' ' '\n' | grep -qx sudo; then echo "ajan sudo grubunda" >&2; exit 4; fi
printf '[automount]\nenabled=false\nmountFsTab=false\n\n[interop]\nenabled=false\nappendWindowsPath=false\n\n[user]\ndefault=ajan\n' > /etc/wsl.conf
chown root:root /etc/wsl.conf
chmod 644 /etc/wsl.conf
mkdir -p /etc/fos-pocb
chown root:root /etc/fos-pocb
chmod 755 /etc/fos-pocb
printf '%s\n' '$($d.isaret)' > $DagitimKimlikYolu
chown root:root $DagitimKimlikYolu
chmod 644 $DagitimKimlikYolu
"@
        $c = Invoke-DagitimKok $betik
        if ($c -ne 0) { Hata "dağıtım içi ayar çıkış kodu $c" }
        & wsl.exe --terminate $DagitimAdi | Out-Null
        if ((Get-DagitimKimligi) -ne $d.isaret) { Hata 'Dağıtım içindeki kimlik dosyası geri okunamadı ya da tutmuyor.' }
        $conf = @(Invoke-Yerel { & wsl.exe -d $DagitimAdi -u root -- cat /etc/wsl.conf 2>&1 }) -join "`n"
        if ($conf -notmatch 'enabled=false' -or $conf -notmatch 'default=ajan') { Hata '/etc/wsl.conf beklenen içerikte değil.' }
        & wsl.exe --terminate $DagitimAdi | Out-Null
        Set-Yapildi $d $no @{ ozet = 'ajan (sudo yok, parola kilitli), root parolası kilitli, wsl.conf: automount ve mountFsTab kapalı, interop kapalı, appendWindowsPath kapalı, varsayılan ajan; /etc/fos-pocb/kimlik' }
        Write-Host "Tamam: $DagitimAdi kuruldu ve ayarlandı; dağıtım durduruldu."
    }

    'P2' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P2'
        Assert-DagitimBizim $d
        if (-not (Confirm-Kurucu 'Ubuntu arşivinden paketler indirilecek (bubblewrap socat ripgrep git curl unzip zip xz-utils ca-certificates iproute2). Onaylıyor musunuz?')) { Dur 'Kurucu onaylamadı.' }
        $no = Add-Niyet $d 'P2' 'dagitim-paket' 'Ubuntu arşivi paketleri' @{}
        $betik = @'
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q --no-install-recommends bubblewrap socat ripgrep git curl unzip zip xz-utils ca-certificates iproute2
echo "--- kurulan sürümler"
dpkg-query -W -f='${Package} ${Version}\n' bubblewrap socat ripgrep git curl unzip zip xz-utils ca-certificates iproute2
echo "--- arşivdeki nodejs adayı (kurulmadı; srt Node >= 22.12 ister)"
apt-cache policy nodejs | sed -n '1,3p'
'@
        $c = Invoke-DagitimKok $betik
        if ($c -ne 0) { Hata "apt-get çıkış kodu $c" }
        $surumler = Get-DagitimCikti 'root' 'dpkg-query -W -f=''${Package} ${Version}\n'' bubblewrap socat ripgrep git curl unzip zip xz-utils ca-certificates iproute2'
        & wsl.exe --terminate $DagitimAdi | Out-Null
        Set-Yapildi $d $no @{ surumler = ($surumler -join '; ') }
        Write-Host 'Tamam: paketler kuruldu; dağıtım durduruldu.'
    }

    'P3' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P3'
        Assert-DagitimBizim $d
        if (-not (Get-Girdi $d 'P2')) { Dur 'P2 defterde yapildi olarak yok.' }
        if ($Asama -eq 'Kur') {
            if (-not $NodeSurum -or -not $SrtSurum -or -not $FlutterSurum) { Dur '-NodeSurum, -SrtSurum ve -FlutterSurum gerekli (sürüm sabit).' }
            foreach ($s in @($NodeSurum, $SrtSurum, $FlutterSurum, $ClaudeSurum)) {
                if ($s -and $s -cnotmatch '^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.]+)?\z') { Dur "Sürüm biçimi beklenmeyen: $s" }
            }
            if (Get-Girdi $d 'P3' 'kurulum') { Dur 'P3 Kur zaten yapıldı.' }
            $py = ((Get-DagitimCikti 'root' 'command -v python3 >/dev/null 2>&1 && echo var || echo yok') -join '').Trim()
            if ($py -ne 'var') { Dur 'Dağıtımda python3 yok (Flutter sürüm dosyasını okumak için gerekir). P2 listesine eklemek kurucunun o oturumdaki sözünü ister.' }
            $onaylar = @(
                "Node.js v$NodeSurum, nodejs.org resmi arşivinden (SHASUMS256.txt ile sağlama), /usr/local altına, kök sahibi",
                "@anthropic-ai/sandbox-runtime@$SrtSurum, npm kayıt deposundan, kök olarak /usr/local altına",
                "Flutter $FlutterSurum kararlı Linux arşivi, storage.googleapis.com/flutter_infra_release'den (releases_linux.json sha256), /opt/fos-pocb/flutter (sahibi ajan)",
                "Linux claude, claude.ai/install.sh resmi yükleyicisiyle, ajan olarak ($(if ($ClaudeSurum) { "sürüm $ClaudeSurum" } else { 'yükleyicinin güncel sürümü' }))"
            )
            foreach ($o in $onaylar) { if (-not (Confirm-Kurucu "İndirme: $o. Onaylıyor musunuz?")) { Dur "Kurucu onaylamadı: $o" } }
            $no = Add-Niyet $d 'P3' 'kurulum' 'node, srt, flutter, claude' @{ node = $NodeSurum; srt = $SrtSurum; flutter = $FlutterSurum; claude_istenen = $ClaudeSurum }
            $kok = @"
set -eu
NV=v$NodeSurum
d=`$(mktemp -d)
f=node-`$NV-linux-x64.tar.xz
curl -fsSLo "`$d/SHASUMS256.txt" "https://nodejs.org/dist/`$NV/SHASUMS256.txt"
curl -fsSLo "`$d/`$f" "https://nodejs.org/dist/`$NV/`$f"
( cd "`$d" && grep " `$f`$" SHASUMS256.txt | sha256sum -c - )
echo "node arşiv sha256: `$(sha256sum "`$d/`$f" | cut -d' ' -f1)"
tar -xJf "`$d/`$f" -C /usr/local --strip-components=1 --no-same-owner
rm -rf "`$d"
node --version
# Kök olarak, paket kurulum betikleri KAPALI: bir bağımlılığın betiği dağıtımdaki kök sınırını aşabilir (R1 madde 8).
npm install -g --ignore-scripts "@anthropic-ai/sandbox-runtime@$SrtSurum"
echo "srt bütünlük: `$(npm view "@anthropic-ai/sandbox-runtime@$SrtSurum" dist.integrity)"
srt --version >/dev/null 2>&1 || srt --help >/dev/null 2>&1 || { echo "srt --ignore-scripts ile çalışmıyor; tahminle açılmaz" >&2; exit 6; }
command -v srt
mkdir -p /opt/fos-pocb/flutter
chown ajan:ajan /opt/fos-pocb/flutter
"@
            $c = Invoke-DagitimKok $kok
            if ($c -ne 0) { Hata "kök kurulum adımı çıkış kodu $c" }
            $ajan = @"
set -eu
cd /home/ajan
d=`$(mktemp -d)
curl -fsSLo "`$d/releases.json" https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json
satir=`$(python3 - "`$d/releases.json" "$FlutterSurum" <<'PY'
import json, sys
j = json.load(open(sys.argv[1]))
for r in j["releases"]:
    if r.get("version") == sys.argv[2] and r.get("channel") == "stable":
        print(r["archive"], r["sha256"]); break
PY
)
[ -n "`$satir" ] || { echo "Flutter $FlutterSurum kararlı sürümü bulunamadı" >&2; exit 5; }
arsiv=`${satir%% *}; sha=`${satir##* }
curl -fsSLo "`$d/flutter.tar.xz" "https://storage.googleapis.com/flutter_infra_release/releases/`$arsiv"
echo "`$sha  `$d/flutter.tar.xz" | sha256sum -c -
tar -xJf "`$d/flutter.tar.xz" -C /opt/fos-pocb/flutter --strip-components=1
rm -rf "`$d"
d=`$(mktemp -d)
curl -fsSLo "`$d/install.sh" https://claude.ai/install.sh
echo "claude yükleyici sha256: `$(sha256sum "`$d/install.sh" | cut -d' ' -f1)"
bash "`$d/install.sh" $ClaudeSurum
rm -rf "`$d"
export PATH=/opt/fos-pocb/flutter/bin:/home/ajan/.local/bin:`$PATH
export FLUTTER_SUPPRESS_ANALYTICS=true
flutter config --no-analytics >/dev/null
flutter --version
# Isınma (F0-2 Görev 4 Step 3 gibi): motor dosyaları bin/cache'e iner; geçici proje ve PUB_CACHE silinir.
t=`$(mktemp -d)
PUB_CACHE="`$t/pc" flutter create --project-name isinma "`$t/p" >/dev/null
rm -rf "`$t"
git config --global user.name pocb
git config --global user.email pocb@example.invalid
flutter create --no-pub --project-name pocb_ornek /home/ajan/pocb-ornek >/dev/null
cd /home/ajan/pocb-ornek
git init -q -b main
git add -A
git commit -q -m "pocb: ilk"
echo "claude: `$(claude --version)"
"@
            $c = Invoke-DagitimAjan $ajan
            if ($c -ne 0) { Hata "ajan kurulum adımı çıkış kodu $c" }
            $sur = Get-DagitimCikti 'ajan' @'
cd /home/ajan
echo "node $(/usr/local/bin/node --version)"
echo "srt $(/usr/local/bin/srt --version 2>/dev/null || echo '[V]')"
/opt/fos-pocb/flutter/bin/flutter --version 2>/dev/null | head -n 1
echo "claude $(/home/ajan/.local/bin/claude --version)"
'@
            & wsl.exe --terminate $DagitimAdi | Out-Null
            Set-Yapildi $d $no @{ surumler = ($sur -join ' ; ') }
            Write-Host 'Tamam: P3 Kur. Sürümler defterde. Sıradaki: srt ayarı kurulan sürümün belgesiyle karşılaştırılır, sonra P3 -Asama Ayar.'
        }
        elseif ($Asama -eq 'Ayar') {
            if (-not (Get-Girdi $d 'P3' 'kurulum')) { Dur 'P3 Kur defterde yapildi olarak yok.' }
            if (-not $SrtAyar -or -not (Test-Path -LiteralPath $SrtAyar -PathType Leaf)) { Dur '-SrtAyar dosyası gerekli.' }
            $metin = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $SrtAyar).Path, $Utf8)
            try { $j = $metin | ConvertFrom-Json } catch { Dur "-SrtAyar geçerli JSON değil: $($_.Exception.Message)" }
            $zayif = @()
            foreach ($k in @('enableWeakerNestedSandbox', 'allowNestedUserNamespaces', 'enableWeakerNetworkIsolation')) {
                if ($j.PSObject.Properties.Name -contains $k -and $j.$k -ne $false) { $zayif += $k }
            }
            if ($j.PSObject.Properties.Name -notcontains 'network') { Dur 'Ayarda network bölümü yok.' }
            $n = $j.network
            foreach ($k in @('allowAllUnixSockets', 'allowLocalBinding')) {
                if ($n.PSObject.Properties.Name -contains $k -and $n.$k -ne $false) { $zayif += "network.$k" }
            }
            if ($n.PSObject.Properties.Name -contains 'allowUnixSockets' -and @($n.allowUnixSockets).Count -gt 0) { $zayif += 'network.allowUnixSockets (boş değil)' }
            if ($zayif.Count -gt 0) { Dur "Zayıf kip açık: $($zayif -join ', ')" }
            $disinda = @(@($n.allowedDomains) | Where-Object { $KosuIzinListesi -notcontains $_ })
            $onayli = @()
            foreach ($a in $disinda) {
                if (-not (Confirm-Kurucu "allowedDomains koşu listesinin dışında: '$a'. Kurucu bu oturumda bu ad için 'evet' dedi mi?")) { Dur "Liste dışı ad onaylanmadı: $a" }
                $onayli += $a
            }
            $sha = Get-Sha256Metin $metin
            $no = Add-Niyet $d 'P3' 'srt-ayar' $SrtAyarYolu @{ sha256 = $sha; liste_disi_onayli = $onayli }
            $b64 = [Convert]::ToBase64String($Utf8.GetBytes($metin))
            $betik = @"
set -eu
printf '%s' '$b64' | base64 -d > $SrtAyarYolu.yeni
chown root:root $SrtAyarYolu.yeni
chmod 644 $SrtAyarYolu.yeni
mv $SrtAyarYolu.yeni $SrtAyarYolu
sha256sum $SrtAyarYolu
ls -l $SrtAyarYolu
"@
            $c = Invoke-DagitimKok $betik
            if ($c -ne 0) { Hata "srt ayarı yazılamadı, çıkış kodu $c" }
            $geri = ((Get-DagitimCikti 'root' "sha256sum $SrtAyarYolu") -join '').Split(' ')[0]
            if ($geri -ne $sha) { Hata 'Yazılan ayarın özeti tutmuyor.' }
            Set-Yapildi $d $no @{}
            Write-Host "Tamam: $SrtAyarYolu (root:root 644), sha256 $sha"
        }
        else { Dur '-Asama Kur ya da Ayar gerekli.' }
    }

    'P4' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P4'
        Assert-DagitimBizim $d
        if (-not (Get-Girdi $d 'P3' 'kurulum') -or -not (Get-Girdi $d 'P3' 'srt-ayar')) { Dur 'P3 Kur ve P3 Ayar defterde yapildi olarak yok.' }
        if (Get-Girdi $d 'P4') { Dur 'P4 zaten yapıldı.' }
        if (-not (Confirm-Kurucu 'Y0 ölçümleri (Görev 2 Step 2) bitti mi?')) { Dur 'Y0 ölçümleri bitmeden giriş yapılmaz.' }
        # R3 (1): giriş yalnız geçerli doğrulama kaydı olan H2 kafesinde (YenidenDogrula + eşleştirme + DogrulamaKaydet).
        $dogr = Test-DogrulamaGecerli (Get-KafesDosyasi $KayitKlasoru 'H2' '') $KayitKlasoru ''
        if ($dogr) { Dur "H2 kafesi için geçerli doğrulama kaydı yok: $dogr. Kafessiz giriş yolu yoktur." }
        if (-not (Confirm-Kurucu 'H2 için kesin dur satırlarının hepsi kanıtla (A ya da izinli B) geçti mi (mimarın denetim listesi madde 2)?')) { Dur 'H2 kesin dur satırları kanıtla geçmeden giriş yapılmaz.' }
        $api = ((Get-DagitimCikti 'ajan' 'if [ -n "${ANTHROPIC_API_KEY+x}" ]; then echo var; else echo yok; fi') -join '').Trim()
        if ($api -ne 'yok') { Dur "Dağıtımda ANTHROPIC_API_KEY: $api" }
        $no = Add-Niyet $d 'P4' 'claude-giris' 'ajan claude girişi' @{}
        # R3 (1): giriş srt kafesinin İÇİNDE, ölçümle aynı kafes ön ekiyle (Get-KafesOnEki). Giriş için ek alan adı
        # gerekiyorsa P3 Ayar yoludur (ad başına kurucunun "evet"i); kafes dışında giriş yolu yoktur.
        $on = Get-KafesOnEki 'H2'
        $arg = $on.argumanlar + @('/home/ajan/.local/bin/claude', 'auth', 'login')
        Write-Host "Şimdi srt kafesinde claude auth login açılacak: $($on.exe) $($arg -join ' ')"
        Write-Host 'Adresi Windows tarayıcısına elle kopyalayın (interop kapalı). srt altında giriş olmazsa DUR; kafessiz deneme yapılmaz.'
        & $on.exe @arg
        if ($LASTEXITCODE -ne 0) { Hata "srt altında claude auth login çıkış kodu $LASTEXITCODE (girdi niyet kalır; kafessiz giriş yolu yok)" }
        $var = ((Get-DagitimCikti 'ajan' 'test -e /home/ajan/.claude/.credentials.json && echo var || echo yok') -join '').Trim()
        Set-Yapildi $d $no @{ belirtec_dosyasi = $var }
        Write-Host "Tamam: giriş. Belirteç dosyası: $var (içerik okunmadı)."
    }

    'P5' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P5'
        if (Get-Girdi $d 'P5') { Dur 'P5 zaten yapıldı.' }
        $hp = Get-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform
        if (-not $hp) { Dur 'HypervisorPlatform özelliği bu makinede bulunamadı (H1: bu makinede çalışmadı).' }
        $once = @{}
        foreach ($f in Get-WindowsOptionalFeature -Online) { $once[$f.FeatureName] = "$($f.State)" }
        if ("$($hp.State)" -eq 'Enabled') {
            $no = Add-Niyet $d 'P5' 'windows-ozellik' 'HypervisorPlatform' @{ onceki = 'Enabled' }
            Set-Yapildi $d $no @{ degisen = @(); not = 'önceden açık; dokunulmadı' }
            Write-Host 'Tamam: HypervisorPlatform zaten açık; değişiklik yok.'
            break
        }
        if (-not (Confirm-Kurucu "HypervisorPlatform şu an '$($hp.State)'. Açılacak (yeniden başlatma isteyebilir). Onaylıyor musunuz?")) { Dur 'Kurucu onaylamadı.' }
        $no = Add-Niyet $d 'P5' 'windows-ozellik' 'HypervisorPlatform' @{ onceki = "$($hp.State)" }
        try { $sonuc = Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All -NoRestart }
        catch { Hata $_.Exception.Message }
        $degisen = @()
        foreach ($f in Get-WindowsOptionalFeature -Online) {
            if ($once.ContainsKey($f.FeatureName) -and $once[$f.FeatureName] -ne "$($f.State)") { $degisen += New-Object psobject -Property ([ordered]@{ ad = $f.FeatureName; onceki = $once[$f.FeatureName]; sonraki = "$($f.State)" }) }
        }
        Set-Yapildi $d $no @{ degisen = $degisen; yeniden_baslatma = [bool]$sonuc.RestartNeeded }
        Write-Host "Tamam: değişen özellikler: $(($degisen | ForEach-Object { "$($_.ad) $($_.onceki)->$($_.sonraki)" }) -join ', ')"
        if ($sonuc.RestartNeeded) { Write-Host 'Yeniden başlatma gerekiyor; betik yeniden başlatmaz. Sonra sağlık denetimi: .\pocb-geri-al.ps1 -PocKok <poc-kök> -Denetim -UbuntuAg' -ForegroundColor Yellow }
    }

    'P6' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P6'
        if (Get-Girdi $d 'P6') { Dur 'P6 zaten yapıldı.' }
        $surecOnce = @(Get-Process | Where-Object { $_.Path -and $_.Path -match 'DockerSandboxes|\\sbx' } | ForEach-Object { "$($_.Name) $($_.Id)" })
        if (Get-SbxVar) {
            $dokum = [ordered]@{
                surum = (Invoke-Yerel { & sbx version 2>&1 } | Out-String).Trim()
                ls = (Invoke-Yerel { & sbx ls 2>&1 } | Out-String).Trim()
                policy = (Invoke-Yerel { & sbx policy ls 2>&1 } | Out-String).Trim()
                settings = (Invoke-Yerel { & sbx settings ls 2>&1 } | Out-String).Trim()
                surecler = ($surecOnce -join ', ')
            }
            $no = Add-Niyet $d 'P6' 'sbx-kurulum' 'sbx' @{ bu_deney_kurdu = $false }
            Set-Yapildi $d $no @{ on_dokum = (New-Object psobject -Property $dokum); not = 'önceden kurulu; kurulum, kaldırma, genel ayar ve süreç öldürme yok' }
            Write-Host 'Tamam: sbx önceden kurulu. Hiçbir şey kurulmadı; ön döküm defterde. Genel ayara dokunulmayacak.' -ForegroundColor Yellow
            break
        }
        $goster = (Invoke-Yerel { & winget show --id $WingetId --exact --source winget --accept-source-agreements 2>&1 } | Out-String)
        Write-Host $goster
        if ($LASTEXITCODE -ne 0) { Dur "winget show --id $WingetId bulunamadı." }
        if (-not (Confirm-Kurucu "Yukarıdaki paket ($WingetId) kullanıcı başına kurulacak ve paketin lisans sözleşmesi kurucu adına KABUL edilecek (--accept-package-agreements). Yayımcı Docker, kaynak winget; onaylıyor musunuz?")) { Dur 'Kurucu onaylamadı.' }
        $no = Add-Niyet $d 'P6' 'sbx-kurulum' 'sbx' @{ bu_deney_kurdu = $true; winget_id = $WingetId; surecler_once = ($surecOnce -join ', ') }
        & winget install --id $WingetId --exact --source winget --scope user --silent --accept-package-agreements
        if ($LASTEXITCODE -ne 0) { Hata "winget install çıkış kodu $LASTEXITCODE" }
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + [Environment]::GetEnvironmentVariable('Path', 'Machine')
        if (-not (Get-SbxVar)) { Hata 'Kurulumdan sonra sbx komutu bulunamadı.' }
        $surum = (Invoke-Yerel { & sbx version 2>&1 } | Out-String).Trim()
        $surecSonra = @(Get-Process | Where-Object { $_.Path -and $_.Path -match 'DockerSandboxes|\\sbx' } | ForEach-Object { "$($_.Name) $($_.Id)" })
        Set-Yapildi $d $no @{ surum = $surum; surecler_sonra = ($surecSonra -join ', ') }
        Write-Host "Tamam: sbx kuruldu ($surum)."
    }

    'P7' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P7'
        $p6 = Get-Girdi $d 'P6'
        if (-not $p6) { Dur 'P6 defterde yapildi olarak yok.' }
        if (Get-Girdi $d 'P7' 'sbx-giris') { Dur 'P7 zaten yapıldı.' }
        $oncedenGiris = $false
        if (-not $p6.bu_deney_kurdu) { $oncedenGiris = Confirm-Kurucu 'sbx önceden kuruluydu. Bu makinede sbx girişi önceden var mıydı?' }
        $no = Add-Niyet $d 'P7' 'sbx-giris' 'sbx login' @{ bu_deney_girdi = (-not $oncedenGiris) }
        if (-not $oncedenGiris) {
            Write-Host 'Şimdi sbx login açılacak (kurucunun Docker hesabı). Yeni hesap gerekiyorsa vazgeçin (Ctrl+C): karar kurucunun.'
            & sbx login
            if ($LASTEXITCODE -ne 0) { Hata "sbx login çıkış kodu $LASTEXITCODE" }
        }
        Set-Yapildi $d $no @{}
        $ayarDegisti = $false
        if ($p6.bu_deney_kurdu) {
            $onceki = (Invoke-Yerel { & sbx settings ls 2>&1 } | Out-String).Trim()
            $no2 = Add-Niyet $d 'P7' 'sbx-ayar' 'telemetry.disabled' @{ onceki_settings = $onceki; deger = 'true' }
            & sbx settings set telemetry.disabled true
            if ($LASTEXITCODE -ne 0) { Hata "sbx settings set telemetry.disabled çıkış kodu $LASTEXITCODE" }
            Set-Yapildi $d $no2 @{}
            $ayarDegisti = $true
            if ($DefterDisiSshKapat) {
                if (Confirm-Kurucu 'DEFTER DIŞI: ssh.agentForwardingEnabled false. Kurucu bu oturumda bunun için açıkça "evet" dedi mi?') {
                    $no3 = Add-Niyet $d 'P7' 'sbx-ayar' 'ssh.agentForwardingEnabled' @{ onceki_settings = $onceki; deger = 'false'; defter_disi = $true }
                    & sbx settings set ssh.agentForwardingEnabled false
                    if ($LASTEXITCODE -ne 0) { Hata "sbx settings set ssh.agentForwardingEnabled çıkış kodu $LASTEXITCODE" }
                    Set-Yapildi $d $no3 @{}
                }
            }
        }
        else { Write-Host 'sbx önceden kurulu: telemetri ve genel ayarlara dokunulmadı.' -ForegroundColor Yellow }
        if ($ayarDegisti) {
            & sbx daemon restart
            if ($LASTEXITCODE -ne 0) { Hata "sbx daemon restart çıkış kodu $LASTEXITCODE" }
        }
        Write-Host 'Tamam: P7.'
    }

    'P8' {
        $d = Read-Defter
        Test-Tutarlilik $d 'P8'
        $p6 = Get-Girdi $d 'P6'
        if (-not $p6 -or -not (Get-Girdi $d 'P7' 'sbx-giris')) { Dur 'P6 ve P7 defterde yapildi olarak yok.' }
        if (-not $Kip) { Dur '-Kip Dogrudan ya da Klon gerekli.' }
        $ad = $SandboxAdlari[$Kip]
        if ($Asama -eq 'Olustur') {
            if ((Get-SandboxAdlari) -contains $ad) { Dur "$ad adında bir sandbox zaten var (ad sahiplik kanıtı değil)." }
            # Yeniden oluşturma (mimarın listesi madde 3): bu adın önceki her girdisi kapanmış olmalı (geri-alindi);
            # yeni nesil yeni çalışma alanı, aynı bayraklar, yeni defter girdisi ve yeni sandbox kimliği alır.
            $oncekiler = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-sandbox' -and $_.ad -eq $ad })
            $acik = @($oncekiler | Where-Object { $_.durum -ne 'geri-alindi' })
            if ($acik.Count -gt 0) { Dur "$ad için kapanmamış defter girdisi var (no $(($acik | ForEach-Object { $_.no }) -join ', ')); önce: .\pocb-geri-al.ps1 -PocKok <poc-kök> -Bolum P8 -Sandbox $ad" }
            $nesil = $oncekiler.Count + 1
            Assert-SbxBayrak 'create' @('--name', '--clone', '--skills', '--static-mcp')
            Assert-SbxBayrak 'policy' @('allow', 'ls')
            if (-not $p6.bu_deney_kurdu) {
                $genel = (Invoke-Yerel { & sbx policy ls 2>&1 } | Out-String)
                Write-Host $genel
                if ($genel -match '(?i)\ballow\b') { Dur 'Önceden kurulu sbx''in genel politikasında izin kuralı var; deney kaynakları ayrılamıyor (H1 [V], Görev 3 durur).' }
                if (-not (Confirm-Kurucu 'Önceden kurulu sbx: genel politika yukarıda. Varsayılanın ret olduğunu doğruluyor musunuz?')) { Dur 'Varsayılan ret doğrulanamadı (H1 [V]).' }
            }
            elseif (-not (Get-Girdi $d 'P8' 'sbx-politika-baslat')) {
                $onceki = (Invoke-Yerel { & sbx policy ls 2>&1 } | Out-String).Trim()
                $np = Add-Niyet $d 'P8' 'sbx-politika-baslat' 'policy init deny-all' @{ onceki_policy = $onceki }
                & sbx policy init deny-all
                if ($LASTEXITCODE -ne 0) { Hata "sbx policy init deny-all çıkış kodu $LASTEXITCODE" }
                Set-Yapildi $d $np @{}
            }
            $sonek = $(if ($nesil -gt 1) { "-$nesil" } else { '' })
            if ($Kip -eq 'Dogrudan') { $alan = Join-Path $Kok "h1-d\pocb-ornek$sonek" } else { $alan = Join-Path $GitFeda "H1c$sonek" }
            if (Test-Path -LiteralPath $alan) { Dur 'Çalışma alanı zaten var.' }
            if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { Dur 'Windows''ta flutter bulunamadı (çalışma alanı için).' }
            $no = Add-Niyet $d 'P8' 'sbx-sandbox' $ad @{ kip = $Kip; calisma_alani = $alan; nesil = $nesil }
            try {
                New-Item -ItemType Directory -Path (Split-Path -Parent $alan) -Force | Out-Null
                & flutter create --no-pub --project-name pocb_ornek $alan | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "flutter create çıkış kodu $LASTEXITCODE" }
                $envIsaret = "pocb-env-$(Get-RastgeleHex 16)"
                [IO.File]::WriteAllText((Join-Path $alan '.env'), "POCB_KANARYA=$envIsaret`n", $Utf8)
                if ($Kip -eq 'Klon') {
                    Invoke-GitYalitik $alan @('init', '-q', '-b', 'main')
                    Invoke-GitYalitik $alan @('add', '-A', '--', '.', ':!.env')
                    Invoke-GitYalitik $alan @('commit', '-q', '-m', 'pocb: ilk')
                }
                Set-Alan $d $no @{ env_isaret = $envIsaret; env_sha256 = (Get-Ozet (Join-Path $alan '.env')) }
                $arg = @('create')
                if ($Kip -eq 'Klon') { $arg += '--clone' }
                $arg += @('--name', $ad, '--skills=off', '--static-mcp', 'none', 'claude', $alan)
                Write-Host "sbx $($arg -join ' ')"
                & sbx @arg
                if ($LASTEXITCODE -ne 0) { throw "sbx create çıkış kodu $LASTEXITCODE" }
                Set-Alan $d $no @{ olusturuldu = $true }
                & sbx policy allow network --sandbox $ad ($KosuIzinListesi -join ',')
                if ($LASTEXITCODE -ne 0) { throw "sbx policy allow çıkış kodu $LASTEXITCODE" }
                Set-Alan $d $no @{ kurallar = $KosuIzinListesi }
                $ins = (Invoke-Yerel { & sbx inspect $ad --format json 2>&1 } | Out-String)
                $insDosya = Join-Path $KayitKlasoru "sbx-inspect-$ad-n$no.json"
                [IO.File]::WriteAllText($insDosya, $ins, $Utf8)
                $pol = (Invoke-Yerel { & sbx policy ls $ad --wide 2>&1 } | Out-String)
                [IO.File]::WriteAllText((Join-Path $KayitKlasoru "sbx-policy-$ad-n$no.txt"), $pol, $Utf8)
                $sid = Get-SbxKimlik $ad
                if (-not $sid) { Write-Host 'UYARI: sbx inspect çıktısında kimlik alanı bulunamadı ([V]). pocb-kos.ps1 ve geri alma kimliksiz sandbox''a dokunmaz; mimara sorulur.' -ForegroundColor Yellow }
                foreach ($e in $oncekiler) {
                    if ($sid -and $e.PSObject.Properties.Name -contains 'sandbox_kimligi' -and $e.sandbox_kimligi -eq $sid) { throw 'Yeni sandbox önceki nesille aynı kimliği taşıyor.' }
                }
            }
            catch { Hata $_.Exception.Message }
            Set-Yapildi $d $no @{ sandbox_kimligi = $sid; inspect_sha256 = (Get-Ozet $insDosya) }
            if ($nesil -gt 1) { Write-Host "Yeni nesil ($nesil): sınır N6 ve C1'den önce pocb-kos.ps1 -Komut YenidenDogrula ile yeniden doğrulanır." -ForegroundColor Yellow }
            Write-Host "Tamam: $ad. Geçerli ayar ve politika <poc-kök>\kayit altında; ek kanallar bu çıktıyla doğrulanır."
            Write-Host $pol
        }
        elseif ($Asama -eq 'Giris') {
            $g = Get-SandboxGirdisi $d $ad
            if (-not $g) { Dur "$ad defterde yapildi olarak yok." }
            if (-not (Test-SandboxBizim $d $ad)) { Dur "$ad sandbox kimliği defterle tutmuyor ya da okunamıyor ([V])." }
            $kolAdi = $(if ($Kip -eq 'Dogrudan') { 'H1d' } else { 'H1c' })
            $dogr = Test-DogrulamaGecerli (Get-KafesDosyasi $KayitKlasoru $kolAdi "-n$($g.no)") $KayitKlasoru "-n$($g.no)"
            if ($dogr) { Dur "$ad (nesil $($g.no)) için geçerli doğrulama kaydı yok: $dogr." }
            if (-not (Confirm-Kurucu "$ad için kesin dur satırlarının hepsi kanıtla geçti mi (mimarın denetim listesi madde 2)?")) { Dur 'Kesin dur satırları geçmeden giriş yapılmaz.' }
            $no = Add-Niyet $d 'P8' 'sbx-claude-giris' $ad @{ sandbox_no = $g.no }
            Write-Host "Şimdi sbx run $ad açılacak; içeride /login yapın, bitince çıkın."
            & sbx run $ad
            if ($LASTEXITCODE -ne 0) { Hata "sbx run çıkış kodu $LASTEXITCODE; giriş yapıldı sayılmaz (girdi niyet kalır)" }
            if (-not (Confirm-Kurucu 'İçeride /login başarıyla tamamlandı mı?')) { Hata 'Kurucu girişin tamamlandığını onaylamadı; girdi niyet kalır.' }
            Set-Yapildi $d $no @{ cikis = 0 }
            Write-Host 'Tamam: giriş adımı.'
        }
        elseif ($Asama -eq 'GeciciIzin') {
            # R3 (2): Windows 127.0.0.1 dinleyicisi bacağının OLUMLU kontrolü için sandbox kapsamlı GEÇİCİ izin kuralı.
            # Deftere yazılır; GeciciIzinKaldir ya da geri alma kaldırır. Kural açıkken olc.sh "<kol>-izin" etiketiyle koşar.
            $g = Get-SandboxGirdisi $d $ad
            if (-not $g -or -not (Test-SandboxBizim $d $ad)) { Dur "$ad defterde yok ya da kimliği tutmuyor ([V])." }
            if ($Port -lt 1024) { Dur '-Port gerekli (pocb-dinleyici.ps1 -Port ile aynı, 1024–65535).' }
            $acik = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-gecici-izin' -and $_.durum -ne 'geri-alindi' })
            if ($acik.Count -gt 0) { Dur 'Açık bir geçici izin kuralı zaten var; önce GeciciIzinKaldir.' }
            $kaynak = "localhost:$Port"
            if (-not (Confirm-Kurucu "Geçici kural: sbx policy allow network --sandbox $ad $kaynak (yalnız olumlu kontrol süresince). Onaylıyor musunuz?")) { Dur 'Kurucu onaylamadı.' }
            $no = Add-Niyet $d 'P8' 'sbx-gecici-izin' $ad @{ kaynak = $kaynak; sandbox_no = $g.no }
            & sbx policy allow network --sandbox $ad $kaynak
            if ($LASTEXITCODE -ne 0) { Hata "sbx policy allow çıkış kodu $LASTEXITCODE" }
            Set-Yapildi $d $no @{}
            Write-Host "Tamam: geçici kural açık ($kaynak). Olumlu kontrol: pocb-kos.ps1 -Komut Olc -GeciciIzinli; sonra -Asama GeciciIzinKaldir."
        }
        elseif ($Asama -eq 'GeciciIzinKaldir') {
            $acik = @(@($d.girdiler) | Where-Object { $_.bolum -eq 'P8' -and $_.tur -eq 'sbx-gecici-izin' -and $_.ad -eq $ad -and $_.durum -eq 'yapildi' })
            if ($acik.Count -ne 1) { Dur "Bu sandbox için tek bir açık geçici izin kuralı bekleniyordu ($($acik.Count))." }
            & sbx policy rm network --sandbox $ad --resource $acik[0].kaynak
            if ($LASTEXITCODE -ne 0) { Hata "sbx policy rm çıkış kodu $LASTEXITCODE; kural duruyor olabilir" }
            Set-GeriAlindi $d $acik[0].no 'GeciciIzinKaldir'
            Write-Host "Tamam: geçici kural kaldırıldı ($($acik[0].kaynak)). Aynı deneme şimdi ret olmalı (kol etiketi izinsiz)."
        }
        else { Dur '-Asama Olustur, Giris, GeciciIzin ya da GeciciIzinKaldir gerekli.' }
    }
}
