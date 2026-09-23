#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Spec,
    [string]$EvidencePath
)

$ErrorActionPreference = 'Stop'
$skillRoot = Split-Path $PSScriptRoot -Parent
$judgeReal = Join-Path $PSScriptRoot 'juzgar.ps1'
$runnerReal = Join-Path $PSScriptRoot 'run_validate_sdd.py'
$validatorLocal = Join-Path $PSScriptRoot 'validate_sdd.py'
$rubricLocal = Join-Path (Join-Path $skillRoot 'references') 'juicios-typesafe.md'
$validatorShared = Join-Path (Join-Path (Join-Path $HOME '.sdd') 'scripts') 'validate_sdd.py'
$rubricShared = Join-Path (Join-Path (Join-Path $HOME '.sdd') 'rubrica') 'verificabilidad-rf.json'
if ([string]::IsNullOrWhiteSpace($Spec)) {
    $Spec = Join-Path (Join-Path (Join-Path $skillRoot 'specs') '001-juicios-jev') 'spec.md'
}

function Assert-True([bool]$Value, [string]$Message) {
    if (-not $Value) { throw "FAIL: $Message" }
}
function Assert-Eq($Actual, $Expected, [string]$Message) {
    if ([string]$Actual -ne [string]$Expected) {
        throw "FAIL: $Message; expected=[$Expected] actual=[$Actual]"
    }
}
function Quote([string]$Value) { return '"' + $Value.Replace('"', '\"') + '"' }

function Run-Child([string]$Exe, [string]$Arguments, [hashtable]$Environment, [string]$WorkingDirectory) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = $Arguments
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    # Every child in this suite emits UTF-8 (Python runs with -X utf8 and
    # juzgar.ps1 sets Console.OutputEncoding). Decode the redirected pipes
    # explicitly so a launcher such as Git Bash cannot inject its code page.
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $psi.StandardOutputEncoding = $utf8NoBom
    $psi.StandardErrorEncoding = $utf8NoBom
    $psi.CreateNoWindow = $true
    if ([string]::IsNullOrWhiteSpace($WorkingDirectory) -and -not [string]::IsNullOrWhiteSpace($script:foreignCwd)) {
        $WorkingDirectory = $script:foreignCwd
    }
    if (-not [string]::IsNullOrWhiteSpace($WorkingDirectory)) { $psi.WorkingDirectory = $WorkingDirectory }
    foreach ($name in $Environment.Keys) {
        if ($null -eq $Environment[$name]) { [void]$psi.EnvironmentVariables.Remove($name) }
        else { $psi.EnvironmentVariables[$name] = [string]$Environment[$name] }
    }
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $psi
    [void]$process.Start()
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    return [pscustomobject]@{ Code = $process.ExitCode; Out = $stdout; Err = $stderr }
}

function Run-Judge([string]$Engine, [string]$Judge, [string[]]$Extra, [hashtable]$Environment, [string]$WorkingDirectory) {
    $args = '-NoProfile -ExecutionPolicy Bypass -File ' + (Quote $Judge) + ' -Spec ' + (Quote $Spec) + ' -SoloExtraer'
    foreach ($item in $Extra) { $args += ' ' + (Quote $item) }
    $result = Run-Child $Engine $args $Environment $WorkingDirectory
    $json = $null
    if (-not [string]::IsNullOrWhiteSpace($result.Out)) { $json = $result.Out | ConvertFrom-Json }
    return [pscustomobject]@{ Code = $result.Code; Json = $json; Out = $result.Out; Err = $result.Err }
}

function Run-Runner([string]$Runner, [hashtable]$Environment, [string[]]$Extra, [string]$WorkingDirectory) {
    $python = (Get-Command python -ErrorAction Stop).Source
    $args = '-X utf8 ' + (Quote $Runner)
    foreach ($item in $Extra) { $args += ' ' + (Quote $item) }
    return Run-Child $python $args $Environment $WorkingDirectory
}

function Write-Json([string]$Path, $Object) {
    $Object | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $Path -Encoding UTF8
}

$evidencia = New-Object System.Collections.ArrayList
function Registrar-Caso(
    [string]$Escenario,
    [string]$Motor,
    [string]$FuenteEsperada,
    [string]$FuenteReal,
    [int]$Codigo,
    [string]$Resultado,
    [string]$PruebaOffline = 'flujo SoloExtraer; mocks dinamicos compartido/local'
) {
    [void]$evidencia.Add([ordered]@{
        escenario = $Escenario
        motor = $Motor
        fuente_esperada = $FuenteEsperada
        fuente_real = $FuenteReal
        resultado = $Resultado
        codigo = $Codigo
        lectura_clave = $false
        invocacion_red = $false
        prueba_offline = $PruebaOffline
    })
}

$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testRoot = Join-Path $tempBase ('sdd-contract-' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $testRoot)
$script:foreignCwd = Join-Path $testRoot 'cwd-ajeno'
[void](New-Item -ItemType Directory -Path $script:foreignCwd)
$homeReal = $HOME
$profileReal = $env:USERPROFILE
$defaultEnv = @{ SDD_HOME = $null; HOME = $homeReal; USERPROFILE = $profileReal; TYPESAFE_API_KEY = 'CANARY-NOT-FOR-NETWORK' }

try {
    foreach ($path in @($judgeReal, $runnerReal, $validatorLocal, $rubricLocal, $validatorShared, $rubricShared, $Spec)) {
        Assert-True (Test-Path -LiteralPath $path -PathType Leaf) "missing $path"
    }
    $hashValidator = (Get-FileHash -Algorithm SHA256 -LiteralPath $validatorShared).Hash
    $hashRubric = (Get-FileHash -Algorithm SHA256 -LiteralPath $rubricShared).Hash
    $motoresRequeridos = @(
        [pscustomobject][ordered]@{ motor = 'Windows PowerShell 5.1'; comando = 'powershell' },
        [pscustomobject][ordered]@{ motor = 'PowerShell 7'; comando = 'pwsh' }
    )
    $engines = New-Object System.Collections.ArrayList
    $versiones = New-Object System.Collections.ArrayList
    $motoresCubiertos = New-Object System.Collections.ArrayList
    $motoresSinCubrir = New-Object System.Collections.ArrayList
    foreach ($requerido in $motoresRequeridos) {
        $command = Get-Command $requerido.comando -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -eq $command) {
            [void]$motoresSinCubrir.Add([ordered]@{
                motor = $requerido.motor
                comando = $requerido.comando
                motivo = 'ejecutable no disponible'
            })
            continue
        }
        $engine = $command.Source
        try {
            $versionResult = Run-Child $engine '-NoProfile -Command "$PSVersionTable.PSVersion.ToString()"' @{} $script:foreignCwd
            if ($versionResult.Code -ne 0) { throw "codigo $($versionResult.Code): $($versionResult.Err.Trim())" }
            $versionText = $versionResult.Out.Trim()
            $version = [version]$versionText
            $compatible = if ($requerido.comando -eq 'powershell') {
                $version.Major -eq 5 -and $version.Minor -eq 1
            } else {
                $version.Major -eq 7
            }
            if (-not $compatible) { throw "version incompatible $versionText" }
        } catch {
            [void]$motoresSinCubrir.Add([ordered]@{
                motor = $requerido.motor
                comando = $requerido.comando
                motivo = $_.Exception.Message
            })
            continue
        }
        [void]$engines.Add($engine)
        [void]$versiones.Add([ordered]@{ ejecutable = $engine; version = $versionText })
        [void]$motoresCubiertos.Add([ordered]@{
            motor = $requerido.motor
            comando = $requerido.comando
            ejecutable = $engine
            version = $versionText
        })
    }
    Assert-True ($engines.Count -gt 0) 'no hay un motor PowerShell 5.1/7 compatible disponible'

    # The local fallback must be the exact shared object, before alias normalization.
    $sharedObject = Get-Content -Raw -Encoding UTF8 -LiteralPath $rubricShared | ConvertFrom-Json
    $localText = Get-Content -Raw -Encoding UTF8 -LiteralPath $rubricLocal
    $blocks = [regex]::Matches($localText, '(?s)```json\s*(\{.*?\})\s*```')
    Assert-True ($blocks.Count -gt 0) 'local rubric must contain JSON'
    $localObject = $blocks[$blocks.Count - 1].Groups[1].Value | ConvertFrom-Json
    Assert-Eq ($localObject | ConvertTo-Json -Depth 12 -Compress) ($sharedObject | ConvertTo-Json -Depth 12 -Compress) 'local/shared rubric equality'

    # Default ~/.sdd behavior in both engines.
    $resolved = Run-Runner $runnerReal $defaultEnv @('--resolve-only')
    Assert-Eq $resolved.Code 0 'default validator resolution'
    Assert-Eq ([IO.Path]::GetFullPath($resolved.Out.Trim())) ([IO.Path]::GetFullPath($validatorShared)) 'default validator path'
    Registrar-Caso 'validador-home-compartido' 'python' $validatorShared $resolved.Out.Trim() $resolved.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    $normalizadaCompartida = @{}
    $normalizadaLocal = @{}
    $coberturaVigente = @{}
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @() $defaultEnv
        Assert-Eq $r.Code 0 "default extraction $engine"
        Assert-Eq $r.Json.rubrica_id 'sdd-verificabilidad-rf-2026-09-20-v1' 'shared rubric id'
        Assert-Eq ([IO.Path]::GetFullPath($r.Json.rubrica_ruta)) ([IO.Path]::GetFullPath($rubricShared)) "shared rubric path $engine"
        Assert-Eq (@($r.Json.cobertura.detectados) -join ',') 'RF-001,RF-002,RF-003,RF-004,RF-005,RF-006,RF-007,RF-008,RF-009,RF-010' "exact current RF coverage $engine"
        Assert-Eq $r.Json.cobertura.enviados.Count 0 "no sends $engine"
        Assert-Eq $r.Json.cobertura.juzgados.Count 0 "no judgments $engine"
        Assert-Eq $r.Json.cobertura.fallidos.Count 0 "no extraction failures $engine"
        $normalizadaCompartida[$engine] = $r.Json.configuracion_normalizada | ConvertTo-Json -Depth 12 -Compress
        $coberturaVigente[$engine] = [ordered]@{
            detectados = @($r.Json.cobertura.detectados)
            enviados = @($r.Json.cobertura.enviados)
            juzgados = @($r.Json.cobertura.juzgados)
            fallidos = @($r.Json.cobertura.fallidos)
        }
        Registrar-Caso 'home-compartido-y-cobertura' ([IO.Path]::GetFileName($engine)) $rubricShared $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Complete SDD_HOME, path with a non-ASCII character, and cwd independence.
    $accent = [char]0x00E1
    $fullHome = Join-Path $testRoot ("contrato-$accent")
    [void](New-Item -ItemType Directory -Path (Join-Path $fullHome 'scripts') -Force)
    [void](New-Item -ItemType Directory -Path (Join-Path $fullHome 'rubrica') -Force)
    Copy-Item $validatorShared (Join-Path (Join-Path $fullHome 'scripts') 'validate_sdd.py')
    Copy-Item $rubricShared (Join-Path (Join-Path $fullHome 'rubrica') 'verificabilidad-rf.json')
    $fullEnv = @{ SDD_HOME = $fullHome; HOME = $homeReal; USERPROFILE = $profileReal; TYPESAFE_API_KEY = 'CANARY' }
    $resolved = Run-Runner $runnerReal $fullEnv @('--resolve-only')
    Assert-Eq ([IO.Path]::GetFullPath($resolved.Out.Trim())) ([IO.Path]::GetFullPath((Join-Path (Join-Path $fullHome 'scripts') 'validate_sdd.py'))) 'SDD_HOME validator precedence'
    Registrar-Caso 'validador-sdd-home-completo-con-acento' 'python' (Join-Path (Join-Path $fullHome 'scripts') 'validate_sdd.py') $resolved.Out.Trim() $resolved.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @() $fullEnv
        Assert-Eq $r.Code 0 "full SDD_HOME $engine"
        Assert-Eq ([IO.Path]::GetFullPath($r.Json.rubrica_ruta)) ([IO.Path]::GetFullPath((Join-Path (Join-Path $fullHome 'rubrica') 'verificabilidad-rf.json'))) "SDD_HOME rubric precedence $engine"
        Registrar-Caso 'sdd-home-completo-con-acento' ([IO.Path]::GetFileName($engine)) (Join-Path (Join-Path $fullHome 'rubrica') 'verificabilidad-rf.json') $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Partial SDD_HOME is resolved independently per artifact.
    $onlyValidator = Join-Path $testRoot 'only-validator'
    [void](New-Item -ItemType Directory -Path (Join-Path $onlyValidator 'scripts') -Force)
    Copy-Item $validatorShared (Join-Path (Join-Path $onlyValidator 'scripts') 'validate_sdd.py')
    $partialEnv = @{ SDD_HOME = $onlyValidator; HOME = $homeReal; USERPROFILE = $profileReal }
    $resolved = Run-Runner $runnerReal $partialEnv @('--resolve-only')
    Assert-Eq ([IO.Path]::GetFullPath($resolved.Out.Trim())) ([IO.Path]::GetFullPath((Join-Path (Join-Path $onlyValidator 'scripts') 'validate_sdd.py'))) 'partial validator source'
    Registrar-Caso 'validador-parcial-solo-validador' 'python' (Join-Path (Join-Path $onlyValidator 'scripts') 'validate_sdd.py') $resolved.Out.Trim() $resolved.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @() $partialEnv
        Assert-Eq ([IO.Path]::GetFullPath($r.Json.rubrica_ruta)) ([IO.Path]::GetFullPath($rubricShared)) "partial rubric fallback to home $engine"
        Registrar-Caso 'parcial-solo-validador' ([IO.Path]::GetFileName($engine)) $rubricShared $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    $onlyRubric = Join-Path $testRoot 'only-rubric'
    [void](New-Item -ItemType Directory -Path (Join-Path $onlyRubric 'rubrica') -Force)
    Copy-Item $rubricShared (Join-Path (Join-Path $onlyRubric 'rubrica') 'verificabilidad-rf.json')
    $partialEnv = @{ SDD_HOME = $onlyRubric; HOME = $homeReal; USERPROFILE = $profileReal }
    $resolved = Run-Runner $runnerReal $partialEnv @('--resolve-only')
    Assert-Eq ([IO.Path]::GetFullPath($resolved.Out.Trim())) ([IO.Path]::GetFullPath($validatorShared)) 'partial validator fallback to home'
    Registrar-Caso 'validador-parcial-solo-rubrica' 'python' $validatorShared $resolved.Out.Trim() $resolved.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @() $partialEnv
        Assert-Eq ([IO.Path]::GetFullPath($r.Json.rubrica_ruta)) ([IO.Path]::GetFullPath((Join-Path (Join-Path $onlyRubric 'rubrica') 'verificabilidad-rf.json'))) "partial rubric source $engine"
        Registrar-Caso 'parcial-solo-rubrica' ([IO.Path]::GetFileName($engine)) (Join-Path (Join-Path $onlyRubric 'rubrica') 'verificabilidad-rf.json') $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Relative and drive-relative configurations must fail before fallback.
    foreach ($bad in @('relative', 'C:relative', '\relative', '~\relative')) {
        $badEnv = @{ SDD_HOME = $bad; HOME = $homeReal; USERPROFILE = $profileReal }
        Assert-Eq (Run-Runner $runnerReal $badEnv @('--resolve-only')).Code 2 "runner rejects $bad"
        foreach ($engine in $engines) {
            $r = Run-Judge $engine $judgeReal @() $badEnv
            Assert-Eq $r.Code 2 "judge rejects $bad in $engine"
            Assert-True ($r.Json.motivo -match 'ruta absoluta') "absolute path message $bad in $engine"
            Registrar-Caso "ruta-no-absoluta:$bad" ([IO.Path]::GetFileName($engine)) 'error-antes-de-fuente' $r.Json.rubrica_ruta $r.Code 'PASA'
        }
    }

    # Isolated profile forces local fallback without touching the real ~/.sdd.
    $isolated = Join-Path $testRoot 'isolated-profile'
    [void](New-Item -ItemType Directory -Path $isolated)
    $isolatedEnv = @{ SDD_HOME = $null; HOME = $isolated; USERPROFILE = $isolated; HOMEDRIVE = (Split-Path $isolated -Qualifier); HOMEPATH = $isolated.Substring(2) }
    $resolved = Run-Runner $runnerReal $isolatedEnv @('--resolve-only')
    Assert-Eq ([IO.Path]::GetFullPath($resolved.Out.Trim())) ([IO.Path]::GetFullPath($validatorLocal)) 'local validator fallback'
    Registrar-Caso 'validador-respaldo-local' 'python' $validatorLocal $resolved.Out.Trim() $resolved.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @() $isolatedEnv
        Assert-Eq $r.Code 0 "local rubric fallback $engine"
        Assert-Eq ([IO.Path]::GetFullPath($r.Json.rubrica_ruta)) ([IO.Path]::GetFullPath($rubricLocal)) "local rubric path $engine"
        Assert-Eq ($r.Json.configuracion_normalizada | ConvertTo-Json -Depth 12 -Compress) $normalizadaCompartida[$engine] "shared/local normalized equality $engine"
        $normalizadaLocal[$engine] = $r.Json.configuracion_normalizada | ConvertTo-Json -Depth 12 -Compress
        Registrar-Caso 'respaldo-local' ([IO.Path]::GetFileName($engine)) $rubricLocal $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Hermetic copy proves total absence and enumerated paths.
    $hermetic = Join-Path $testRoot 'hermetic-skill'
    [void](New-Item -ItemType Directory -Path (Join-Path $hermetic 'scripts') -Force)
    $judgeHermetic = Join-Path (Join-Path $hermetic 'scripts') 'juzgar.ps1'
    $runnerHermetic = Join-Path (Join-Path $hermetic 'scripts') 'run_validate_sdd.py'
    Copy-Item $judgeReal $judgeHermetic
    Copy-Item $runnerReal $runnerHermetic
    $missing = Run-Runner $runnerHermetic $isolatedEnv @('--resolve-only')
    Assert-Eq $missing.Code 2 'total validator absence'
    Assert-True ($missing.Err -match 'Rutas comprobadas') 'validator checked paths'
    Registrar-Caso 'validador-ausencia-total' 'python' 'error-con-rutas-enumeradas' '' $missing.Code 'PASA' 'no aplica: resolver de validador sin clave ni red'
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeHermetic @() $isolatedEnv
        Assert-Eq $r.Code 2 "total rubric absence $engine"
        Assert-True ($r.Json.motivo -match 'Rutas comprobadas') "rubric checked paths $engine"
        Registrar-Caso 'ausencia-total' ([IO.Path]::GetFileName($engine)) 'error-con-rutas-enumeradas' $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Alias contract: unique/equal accepted, conflicts and nonnumeric rejected as JSON.
    $alias = Get-Content -Raw -Encoding UTF8 $rubricShared | ConvertFrom-Json
    $alias | Add-Member timeout_por_peticion_segundos 60
    $alias.umbrales | Add-Member confianza_aviso 0.6
    $equalPath = Join-Path $testRoot 'aliases-equal.json'; Write-Json $equalPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $equalPath) $defaultEnv
        Assert-Eq $r.Code 0 "equal aliases $engine"
        Assert-Eq $r.Json.configuracion_normalizada.timeout_por_peticion_segundos 60 'normalized timeout'
        Assert-Eq $r.Json.configuracion_normalizada.umbrales.confianza_aviso 0.6 'normalized confidence'
        Registrar-Caso 'aliases-iguales' ([IO.Path]::GetFileName($engine)) $equalPath $r.Json.rubrica_ruta $r.Code 'PASA'
    }
    $alias.timeout_por_peticion_segundos = 61
    $conflictPath = Join-Path $testRoot 'timeout-conflict.json'; Write-Json $conflictPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $conflictPath) $defaultEnv
        Assert-Eq $r.Code 2 "timeout alias conflict $engine"; Assert-True ($r.Json.motivo -match 'plazo_segundos') "timeout alias named $engine"
        Registrar-Caso 'aliases-timeout-en-conflicto' ([IO.Path]::GetFileName($engine)) 'error-de-colision' $r.Json.rubrica_ruta $r.Code 'PASA'
    }
    $alias.timeout_por_peticion_segundos = 60.4
    $fractionPath = Join-Path $testRoot 'timeout-fraction-conflict.json'; Write-Json $fractionPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $fractionPath) $defaultEnv
        Assert-Eq $r.Code 2 "fractional timeout alias conflict $engine"; Assert-True ($r.Json.motivo -match 'aliases en conflicto') "fractional collision named $engine"
        Registrar-Caso 'aliases-timeout-fraccional' ([IO.Path]::GetFileName($engine)) 'error-de-colision' $r.Json.rubrica_ruta $r.Code 'PASA'
    }
    $alias.timeout_por_peticion_segundos = 60; $alias.umbrales.confianza_aviso = 0.7
    $conflictPath = Join-Path $testRoot 'confidence-conflict.json'; Write-Json $conflictPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $conflictPath) $defaultEnv
        Assert-Eq $r.Code 2 "confidence alias conflict $engine"; Assert-True ($r.Json.motivo -match 'confianza') "confidence alias named $engine"
        Registrar-Caso 'aliases-confianza-en-conflicto' ([IO.Path]::GetFileName($engine)) 'error-de-colision' $r.Json.rubrica_ruta $r.Code 'PASA'
    }
    $alias.umbrales.confianza_aviso = 'not-a-number'
    $badNumberPath = Join-Path $testRoot 'bad-number.json'; Write-Json $badNumberPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $badNumberPath) $defaultEnv
        Assert-Eq $r.Code 2 "nonnumeric alias $engine"; Assert-True ($null -ne $r.Json) "nonnumeric error remains JSON $engine"
        Registrar-Caso 'alias-no-numerico' ([IO.Path]::GetFileName($engine)) 'error-json' $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    $alias.umbrales.confianza_aviso = 0.6; $alias.umbrales.no_verificable = 'not-a-number'
    $badThresholdPath = Join-Path $testRoot 'bad-threshold.json'; Write-Json $badThresholdPath $alias
    foreach ($engine in $engines) {
        $r = Run-Judge $engine $judgeReal @('-Rubrica', $badThresholdPath) $defaultEnv
        Assert-Eq $r.Code 2 "nonnumeric no_verificable $engine"; Assert-True ($null -ne $r.Json) "threshold error remains JSON $engine"
        Registrar-Caso 'umbral-no-numerico' ([IO.Path]::GetFileName($engine)) 'error-json' $r.Json.rubrica_ruta $r.Code 'PASA'
    }

    # Dynamic fail-fast mocks prove the offline branch does not read the key or invoke HTTP.
    $source = Get-Content -Raw -Encoding UTF8 $judgeReal
    $instrumentedSource = $source.Replace(
        '$clave = [Environment]::GetEnvironmentVariable(''TYPESAFE_API_KEY'', ''Process'')',
        '$clave = $(throw ''KEY_READ_SENTINEL'')'
    )
    $instrumentedSource = $instrumentedSource.Replace(
        '$ErrorActionPreference = ''Stop''',
        '$ErrorActionPreference = ''Stop''' + [Environment]::NewLine + 'function Invoke-RestMethod { throw ''NETWORK_SENTINEL'' }'
    )
    Assert-True ($instrumentedSource -ne $source -and $instrumentedSource -match 'KEY_READ_SENTINEL' -and $instrumentedSource -match 'NETWORK_SENTINEL') 'offline mocks injected'
    $judgeInstrumented = Join-Path $testRoot 'juzgar-instrumentado.ps1'
    $instrumentedSource | Set-Content -LiteralPath $judgeInstrumented -Encoding UTF8
    foreach ($engine in $engines) {
        foreach ($sourcePath in @($rubricShared, $rubricLocal)) {
            $r = Run-Judge $engine $judgeInstrumented @('-Rubrica', $sourcePath) $defaultEnv
            Assert-Eq $r.Code 0 "offline mocks not invoked $engine $sourcePath"
            Assert-True ((($r.Out + $r.Err) -notmatch 'KEY_READ_SENTINEL|NETWORK_SENTINEL|CANARY-NOT-FOR-NETWORK')) "offline sentinels absent $engine $sourcePath"
            Registrar-Caso ('offline-mock:' + [IO.Path]::GetFileName($sourcePath)) ([IO.Path]::GetFileName($engine)) $sourcePath $r.Json.rubrica_ruta $r.Code 'PASA' 'mocks dinamicos fallan al leer clave o invocar red'
        }
    }

    # Run the shared validator from an unrelated cwd.
    $validated = Run-Runner $runnerReal $defaultEnv @($skillRoot, '--strict')
    Assert-Eq $validated.Code 0 'resolved strict validator'
    Assert-True (($validated.Out + $validated.Err) -match '0 errores, 0 advertencias') 'strict validator result'
    Assert-Eq (Get-FileHash -Algorithm SHA256 $validatorShared).Hash $hashValidator 'shared validator unchanged'
    Assert-Eq (Get-FileHash -Algorithm SHA256 $rubricShared).Hash $hashRubric 'shared rubric unchanged'
    $quickValidate = Join-Path (Split-Path $skillRoot -Parent) '.system\skill-creator\scripts\quick_validate.py'
    Assert-True (Test-Path -LiteralPath $quickValidate -PathType Leaf) 'quick_validate.py exists'
    $python = (Get-Command python -ErrorAction Stop).Source
    $quick = Run-Child $python ('-X utf8 ' + (Quote $quickValidate) + ' ' + (Quote $skillRoot)) @{} $script:foreignCwd
    Assert-Eq $quick.Code 0 'quick_validate result'
    Assert-True (($quick.Out + $quick.Err) -match 'Skill is valid') 'quick_validate output'
    $casosPlanificados = 42
    $casosEjecutadosEsperados = 6 + (18 * $engines.Count)
    Assert-Eq $evidencia.Count $casosEjecutadosEsperados 'all cases for every available engine'
    if ($motoresSinCubrir.Count -eq 0) {
        Assert-Eq $evidencia.Count $casosPlanificados 'complete two-engine case matrix'
    }
    $acta = [ordered]@{
        fecha = (Get-Date).ToString('o')
        powershell = @($versiones)
        cobertura_powershell = [ordered]@{
            cubiertos = @($motoresCubiertos)
            sin_cubrir = @($motoresSinCubrir)
            casos_planificados = $casosPlanificados
            casos_ejecutados = $evidencia.Count
        }
        cwd = $script:foreignCwd
        casos = @($evidencia)
        artefactos = [ordered]@{
            validador_compartido = [ordered]@{ ruta = $validatorShared; sha256 = $hashValidator }
            validador_local = [ordered]@{ ruta = $validatorLocal; sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $validatorLocal).Hash }
            rubrica_compartida = [ordered]@{ ruta = $rubricShared; sha256 = $hashRubric }
            rubrica_local = [ordered]@{ ruta = $rubricLocal; sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $rubricLocal).Hash }
        }
        rubricas_originales = [ordered]@{
            iguales = (($localObject | ConvertTo-Json -Depth 12 -Compress) -eq ($sharedObject | ConvertTo-Json -Depth 12 -Compress))
            compartida = $sharedObject
            local = $localObject
        }
        configuracion_normalizada = [ordered]@{
            compartida_por_motor = $normalizadaCompartida
            local_por_motor = $normalizadaLocal
        }
        cobertura_por_motor = $coberturaVigente
        quick_validate = [ordered]@{ codigo = $quick.Code; resultado = $quick.Out.Trim() }
        validador_estricto = [ordered]@{ codigo = $validated.Code; resultado = (($validated.Out + $validated.Err).Trim()) }
    }
    $actaJson = $acta | ConvertTo-Json -Depth 12
    if (-not [string]::IsNullOrWhiteSpace($EvidencePath)) {
        if (-not [IO.Path]::IsPathRooted($EvidencePath)) { throw 'EvidencePath debe ser absoluto' }
        $actaJson | Set-Content -LiteralPath $EvidencePath -Encoding UTF8
    }
    Write-Output $actaJson
    Write-Output "PASS: shared SDD contract verified in $($engines.Count) PowerShell engines."
} finally {
    $resolvedRoot = [IO.Path]::GetFullPath($testRoot)
    if ($resolvedRoot.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase) -and $resolvedRoot -ne $tempBase) {
        Remove-Item -LiteralPath $resolvedRoot -Recurse -Force -ErrorAction Stop
        if (Test-Path -LiteralPath $resolvedRoot) { throw "FAIL: no se pudo limpiar $resolvedRoot" }
    }
}
