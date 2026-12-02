# Köprü (bridge/) için CI komutlarının tek kaynağı (GP-02, issue #244).
# Linux ve Windows koşucusunda aynı betik pwsh ile koşar.
# Sıra: kilitli geri yükleme, biçim, derleme, test (TRX).
# Geri yükleme bayrakları bridge/tests/restore-preflight.sh ile aynıdır.
[CmdletBinding()]
param(
    # TRX dosyasının yazılacağı, koşudan önce boş olması gereken klasör.
    [Parameter(Mandatory = $true)]
    [string] $SonucKlasoru,

    # TRX dosya adı (ör. kopru-linux.trx).
    [Parameter(Mandatory = $true)]
    [string] $TrxAdi
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE = '1'

function Invoke-Adim {
    param([string] $Ad, [scriptblock] $Komut)
    Write-Host "::group::$Ad"
    & $Komut
    $kod = $LASTEXITCODE
    Write-Host '::endgroup::'
    if ($kod -ne 0) {
        Write-Host "::error::$Ad başarısız (çıkış kodu $kod)."
        exit $kod
    }
}

$depoKoku = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
$kopru = Join-Path $depoKoku 'bridge'
$cozum = 'FounderOs.Bridge.sln'

# SDK sürümünün tek kaynağı bridge/global.json; kurulumu setup-dotnet yapar.
# global.json rollForward=latestPatch: aynı ana/ara sürüm ve özellik bandı, yama >= beklenen.
$globalJson = Get-Content -Raw -LiteralPath (Join-Path $kopru 'global.json') | ConvertFrom-Json
$beklenenSdk = [string] $globalJson.sdk.version
Push-Location -LiteralPath $kopru
try { $kurulanSdk = ([string] (& dotnet --version)).Trim() } finally { Pop-Location }
Write-Host "SDK: global.json=$beklenenSdk, seçilen=$kurulanSdk"
$b = $beklenenSdk.Split('.')
$k = ($kurulanSdk -split '[.-]')
$uygun = ($k.Count -ge 3) -and ($k[0] -eq $b[0]) -and ($k[1] -eq $b[1]) -and
    ([int][math]::Floor([int]$k[2] / 100) -eq [int][math]::Floor([int]$b[2] / 100)) -and
    ([int]$k[2] -ge [int]$b[2])
if (-not $uygun) {
    Write-Host "::error::Seçilen SDK ($kurulanSdk) global.json ($beklenenSdk, latestPatch) ile uyumsuz."
    exit 1
}

# Sonuç klasörü koşudan önce yoktur ya da boştur; yalnız bu koşunun TRX'i sayılır.
if (Test-Path -LiteralPath $SonucKlasoru) {
    if (@(Get-ChildItem -LiteralPath $SonucKlasoru -Force).Count -ne 0) {
        Write-Host "::error::Sonuç klasörü boş değil: $SonucKlasoru"
        exit 1
    }
} else {
    New-Item -ItemType Directory -Path $SonucKlasoru | Out-Null
}
$SonucKlasoru = (Resolve-Path -LiteralPath $SonucKlasoru).Path

Set-Location -LiteralPath $kopru

# Kilitli geri yükleme: her koşuda boş, geçici NuGet HTTP önbelleği.
$onbellek = Join-Path ([IO.Path]::GetTempPath()) ('founder-os-nuget-http-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $onbellek | Out-Null
$oncekiOnbellek = $env:NUGET_HTTP_CACHE_PATH
try {
    $env:NUGET_HTTP_CACHE_PATH = $onbellek
    Invoke-Adim 'Kilitli geri yükleme' {
        dotnet restore $cozum --locked-mode --force-evaluate -warnaserror
    }
} finally {
    $env:NUGET_HTTP_CACHE_PATH = $oncekiOnbellek
    Remove-Item -LiteralPath $onbellek -Recurse -Force -ErrorAction SilentlyContinue
}

Invoke-Adim 'Biçim' {
    dotnet format $cozum --verify-no-changes --no-restore
}

Invoke-Adim 'Derleme' {
    dotnet build $cozum --no-restore -warnaserror
}

# TreatNoTestsAsError: hiç test eşleşmezse koşu kırmızıdır (N-a).
Invoke-Adim 'Test' {
    dotnet test $cozum --no-build --no-restore `
        --logger "trx;LogFileName=$TrxAdi" `
        --filter 'FullyQualifiedName!~FounderOs.Bridge.Tests.Api' `
        --results-directory $SonucKlasoru `
        -- RunConfiguration.TreatNoTestsAsError=true
}

$trx = @(Get-ChildItem -LiteralPath $SonucKlasoru -Recurse -File -Filter '*.trx')
if ($trx.Count -ne 1) {
    Write-Host "::error::Beklenen tek TRX dosyası, bulunan: $($trx.Count)"
    exit 1
}
Write-Host "TRX: $($trx[0].FullName)"
