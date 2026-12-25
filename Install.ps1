
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = Join-Path $env:LOCALAPPDATA 'SpireAdvisor-OneClick'
$cache = Join-Path $root 'downloads'
$stamp = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8)
$work = Join-Path $root ('staging-' + $stamp)
$backup = Join-Path $root ('backup-' + $stamp)
$log = Join-Path $root ('install-' + $stamp + '.log')
$modName = 'SpireAdvisor-v1.9.0-STS2-v0.115.0.zip'
$modelName = 'STS2-v0.114.0-A10-six-roles-1207ctrl-20261203.zip'
$models = @{
 'IRONCLAD-s49r4-h18-v97070-ema.pt' = 'c79ee4cafc1fa5939378eabb4855670184c4fb885fea640bbd6e367475a60222'
 'SILENT-s59r4-h18-v244774-ema.pt' = 'a9637cc156e593df3516bb838cb0419f587d638efc31b201f68efeeb9175c96c'
 'REGENT-s58r4-h15-v64618-ema.pt' = 'd8a02d6ed8370731739ac248924414367459fa8af1c27417aafcd4839eafd2b7'
 'NECROBINDER-s50r4-h12-v107696-ema.pt' = 'db5b4ef330d0ef63f8ec53ec2eb7ad482ee8f5698b85a9b84c4bf5827fd02b6b'
 'DEFECT-s48d12-h15-v104813-ema.pt' = '7ccd0b179b1835032d69410c169a5781e6501cc06481e1cb747172b28cf1225f'
 'FOOL-s44fr4-h15-v255133-ema.pt' = '579f2cad5bc2076ba39a35d7050fe924ad33d67e2e74370f56037322ac9d52c0'
}
function Verify-Hash([string]$path,[string]$expected) {
    return ((Test-Path -LiteralPath $path -PathType Leaf) -and ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ieq $expected))
}
function Download-Verified([string]$url,[string]$name,[string]$hash) {
    $path = Join-Path $cache $name
    if (Verify-Hash $path $hash) { Write-Host "캐시 검증 완료: $name"; return $path }
    $partial = "$path.part"
    Write-Host "다운로드: $name"
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        & $curl.Source --fail --location --retry 3 --connect-timeout 30 --output $partial $url
        if ($LASTEXITCODE -ne 0) { throw "다운로드 실패: $name (curl $LASTEXITCODE)" }
    } else {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $partial
    }
    if (-not (Verify-Hash $partial $hash)) { throw "SHA-256 불일치. 설치하지 않습니다: $name" }
    Move-Item -LiteralPath $partial -Destination $path -Force
    return $path
}
function Find-SteamLibraries {
    $roots = @()
    foreach ($key in @('HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam')) {
        $r = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        if ($r) { $roots += @($r.SteamPath,$r.InstallPath) | Where-Object { $_ } }
    }
    if (${env:ProgramFiles(x86)}) { $roots += (Join-Path ${env:ProgramFiles(x86)} 'Steam') }
    if ($env:ProgramFiles) { $roots += (Join-Path $env:ProgramFiles 'Steam') }
    $libs = @()
    foreach ($r in ($roots | Sort-Object -Unique)) {
        $r = $r.Replace('/','\')
        $libs += $r
        $vdf = Join-Path $r 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            $raw = Get-Content -LiteralPath $vdf -Raw
            foreach ($m in [regex]::Matches($raw,'(?im)^\s*"path"\s*"([^"]+)"')) {
                $libs += $m.Groups[1].Value.Replace('\\','\').Replace('/','\')
            }
        }
    }
    return @($libs | Sort-Object -Unique)
}
function Is-Game([string]$p) {
    return ((Test-Path -LiteralPath (Join-Path $p 'SlayTheSpire2.exe') -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $p 'SlayTheSpire2.pck') -PathType Leaf))
}
function Find-Game($libs) {
    $paths = @()
    foreach ($lib in $libs) {
        $apps = Join-Path $lib 'steamapps'
        $manifest = Join-Path $apps 'appmanifest_2868840.acf'
        $name = 'Slay the Spire 2'
        if (Test-Path -LiteralPath $manifest) {
            $m = [regex]::Match((Get-Content -LiteralPath $manifest -Raw),'(?im)^\s*"installdir"\s*"([^"]+)"')
            if ($m.Success) { $name = $m.Groups[1].Value }
        }
        $p = Join-Path (Join-Path $apps 'common') $name
        if (Is-Game $p) { $paths += $p }
    }
    $paths = @($paths | Sort-Object -Unique)
    if ($paths.Count -eq 1) { return $paths[0] }
    if ($paths.Count -gt 1) { Write-Host '여러 설치 경로가 발견되었습니다:'; $paths | ForEach-Object { Write-Host $_ } }
    $p = (Read-Host 'Slay the Spire 2 설치 폴더 전체 경로를 입력하세요 (Steam 라이브러리 > 관리 > 로컬 파일 보기)').Trim().Trim('"')
    if (-not $p -or -not (Is-Game $p)) { throw '유효한 게임 폴더가 아닙니다.' }
    return (Resolve-Path -LiteralPath $p).Path
}
try {
    New-Item -ItemType Directory -Force -Path $root,$cache,$work | Out-Null
    Start-Transcript -LiteralPath $log -Force | Out-Null
    Write-Host '=== SpireAdvisor 원클릭 설치 ===' -ForegroundColor Cyan
    Write-Host 'Advisor v1.9.0 / SpireNet v2.2 / Standard 6캐릭터'
    Write-Host '게임 v0.115.0용. 설치 파일 약 500 MiB + 첫 실행 Python/Torch 다운로드.'
    if (Get-Process -Name 'SlayTheSpire2' -ErrorAction SilentlyContinue) { throw '게임을 완전히 종료한 후 다시 실행하세요.' }
    $libs = Find-SteamLibraries
    $game = Find-Game $libs
    Write-Host "게임: $game"
    foreach ($lib in $libs) {
        $existing = Join-Path $lib 'steamapps\workshop\content\2868840\3845124339'
        if (Test-Path -LiteralPath $existing) { throw '창작마당 SpireAdvisor가 이미 있습니다. 중복 설치 방지를 위해 기존 창작마당 SpireAdvisor 구독을 해제하고 Steam 다운로드 완료 후 재실행하세요.' }
    }
    $az = Download-Verified 'https://github.com/YuuLuo/spire-advisor/releases/download/v1.9.0/SpireAdvisor-v1.9.0-STS2-v0.115.0.zip' $modName '535f0d13cb6ba81ae1c970c23f01cdf7ad34c0d748e78d99faf06423a000e9c9'
    $mz = Download-Verified 'https://github.com/YuuLuo/spirenet/releases/download/v2.2/STS2-v0.114.0-A10-six-roles-1207ctrl-20261203.zip' $modelName 'a5f36ab0b73f6b02a9754b745e9c8d50197354b63fb6204ec21d03bf01446158'
    Write-Host '검증 완료. 압축 해제 중...'
    $a = Join-Path $work 'advisor'
    $m = Join-Path $work 'models'
    Expand-Archive -LiteralPath $az -DestinationPath $a
    Expand-Archive -LiteralPath $mz -DestinationPath $m
    $dll = @(Get-ChildItem -LiteralPath $a -Filter 'SpireAdvisor.dll' -Recurse -File | Where-Object { Test-Path -LiteralPath (Join-Path $_.DirectoryName 'SpireAdvisor.json') })
    if ($dll.Count -ne 1) { throw '공식 압축 파일의 모드 폴더를 정확히 식별하지 못했습니다.' }
    $payload = $dll[0].DirectoryName
    foreach ($required in @('server\start_server.ps1','server\advisor_server.py','vocab\vocab.json')) {
        if (-not (Test-Path -LiteralPath (Join-Path $payload $required) -PathType Leaf)) { throw "필수 파일 누락: $required" }
    }
    $manifest = Get-Content -LiteralPath (Join-Path $payload 'SpireAdvisor.json') -Raw | ConvertFrom-Json
    if ($manifest.version -ne '1.9.0') { throw "예상하지 않은 모드 버전: $($manifest.version)" }
    $found = @{}
    foreach ($name in $models.Keys) {
        $file = @(Get-ChildItem -LiteralPath $m -Recurse -File -Filter $name)
        if ($file.Count -ne 1 -or -not (Verify-Hash $file[0].FullName $models[$name])) { throw "모델 검증 실패: $name" }
        $found[$name] = $file[0].FullName
    }
    $targetRoot = Join-Path $game 'mods'
    $target = Join-Path $targetRoot 'SpireAdvisor'
    $modelDir = Join-Path $env:LOCALAPPDATA 'SpireAdvisor\models'
    # Existing configuration/model files are never deleted. Back up only the exact mod folder and replaced weights.
    New-Item -ItemType Directory -Force -Path $targetRoot,$modelDir,$backup | Out-Null
    $prepared = Join-Path $game ('.spireadvisor-stage-' + $stamp)
    $oldTarget = Join-Path $game ('SpireAdvisor-backup-' + $stamp)
    Copy-Item -LiteralPath $payload -Destination $prepared -Recurse
    # Also install into the documented manual-install model directory (local path); shared path below is the HUD default.
    $localModels = Join-Path $prepared 'models'
    New-Item -ItemType Directory -Force -Path $localModels | Out-Null
    foreach ($name in $found.Keys) { Copy-Item -LiteralPath $found[$name] -Destination (Join-Path $localModels $name) }
    if (Get-Process -Name 'SlayTheSpire2' -ErrorAction SilentlyContinue) { throw '설치 중 게임이 실행되었습니다. 종료 후 다시 실행하세요.' }
    try {
        if (Test-Path -LiteralPath $target) { Move-Item -LiteralPath $target -Destination $oldTarget }
        Move-Item -LiteralPath $prepared -Destination $target
    } catch {
        if ((Test-Path -LiteralPath $oldTarget) -and -not (Test-Path -LiteralPath $target)) { Move-Item -LiteralPath $oldTarget -Destination $target }
        throw
    }
    foreach ($name in $found.Keys) {
        $dst = Join-Path $modelDir $name
        if (Verify-Hash $dst $models[$name]) { continue }
        if (Test-Path -LiteralPath $dst) {
            $save = Join-Path $backup 'shared-models'
            New-Item -ItemType Directory -Force -Path $save | Out-Null
            Copy-Item -LiteralPath $dst -Destination (Join-Path $save $name)
        }
        Copy-Item -LiteralPath $found[$name] -Destination $dst -Force
    }
    foreach ($name in $models.Keys) {
        if (-not (Verify-Hash (Join-Path $modelDir $name) $models[$name])) { throw "설치 후 검증 실패: $name" }
    }
    Write-Host '설치 완료! Steam에서 게임을 실행하고 설정 > Mods > SpireAdvisor를 활성화하세요.' -ForegroundColor Green
    Write-Host '첫 실행에서 Python/Torch 자동 설치가 끝날 때까지 기다리세요.'
    Write-Host 'F11 설정 / F8 HUD / F9 단일 행동(설정에서 허용) / F10 자동 플레이 / F6 추천 표시'
    Write-Host "공유 모델 백업: $backup"
    Write-Host "기존 모드 백업(있을 경우): $oldTarget"
    Write-Host "로그: $log"
    Write-Host '기존 공유 모델이 있다면 F11에서 원하는 v2.2 모델을 직접 고르세요.'
    Remove-Item -LiteralPath $work -Recurse -Force
    Stop-Transcript | Out-Null
    exit 0
} catch {
    Write-Host ("설치 중단: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host "로그: $log"
    Write-Host "백업 폴더(생성된 경우): $backup"
    try { Stop-Transcript | Out-Null } catch {}
    exit 1
}
