#requires -Version 5.1
<#
.SYNOPSIS
Cribado cuantitativo opcional de requisitos funcionales SDD con TypeSafe Jev.

.DESCRIPTION
Lee RF-NNN vigentes de la tabla canonica de una spec, envia cada texto en una
peticion aislada y devuelve JSON estructurado. No modifica archivos, no aprueba
la spec y no sustituye el protocolo JEV semantico.

Sin clave, sin red o sin respuestas validas devuelve disponible=false y codigo
de salida 0. El consumidor debe continuar con JEV semantico.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Spec,
    [string]$Rubrica,
    [ValidateRange(1, 600)][int]$TimeoutPorPeticionSegundos = 0,
    [switch]$Online,
    [switch]$SoloExtraer,
    [switch]$PermitirClaveUsuario
)

$ErrorActionPreference = 'Stop'
$ApiUri = 'https://api.typesafe.ai/v1/systemone'

function Escribir-Json($Objeto) {
    Write-Output ($Objeto | ConvertTo-Json -Depth 10)
}

function Resumen([string]$Texto) {
    [Console]::Error.WriteLine($Texto)
}

function Nueva-Cobertura {
    [ordered]@{
        detectados = @()
        enviados   = @()
        juzgados   = @()
        omitidos   = @()
        fallidos   = @()
    }
}

function Salir-SinJuicio(
    [string]$Motivo,
    $Cobertura,
    $Avisos,
    $RubricaId,
    $ModeloSolicitado,
    [string]$Estado = 'omitido',
    [int]$Codigo = 0
) {
    Escribir-Json ([ordered]@{
        spec               = $Spec
        estado             = $Estado
        disponible         = $false
        completo           = $false
        motivo             = $Motivo
        rubrica_id         = $RubricaId
        modelo_solicitado  = $ModeloSolicitado
        modelos_respuesta  = @()
        umbrales           = $null
        cobertura          = $Cobertura
        requisitos         = @()
        avisos             = @($Avisos)
    })
    Resumen "Sin cribado TypeSafe: $Motivo"
    Resumen 'JEV semantico sigue siendo obligatorio.'
    exit $Codigo
}

function Es-Finito([double]$Valor) {
    return -not ([double]::IsNaN($Valor) -or [double]::IsInfinity($Valor))
}

if ([string]::IsNullOrWhiteSpace($Rubrica)) {
    $directorioReferencias = Join-Path (Split-Path $PSScriptRoot -Parent) 'references'
    $Rubrica = Join-Path $directorioReferencias 'juicios-typesafe.md'
}

$cobertura = Nueva-Cobertura
$avisos = New-Object System.Collections.ArrayList

if (-not (Test-Path -LiteralPath $Rubrica -PathType Leaf)) {
    Salir-SinJuicio "No se encuentra la rubrica en $Rubrica" $cobertura $avisos $null $null 'error' 2
}

$textoRubrica = Get-Content -LiteralPath $Rubrica -Raw -Encoding UTF8
$bloquesJson = [regex]::Matches($textoRubrica, '(?s)```json\s*(\{.*?\})\s*```')
if ($bloquesJson.Count -lt 1) {
    Salir-SinJuicio "La rubrica no contiene un bloque JSON" $cobertura $avisos $null $null 'error' 2
}

try {
    $cfg = $bloquesJson[$bloquesJson.Count - 1].Groups[1].Value | ConvertFrom-Json
} catch {
    Salir-SinJuicio "El bloque JSON de la rubrica no se puede interpretar" $cobertura $avisos $null $null 'error' 2
}

foreach ($campo in @('rubrica_id', 'modelo', 'umbrales', 'pregunta')) {
    if ($null -eq $cfg.$campo) {
        Salir-SinJuicio "La rubrica no define '$campo'" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
    }
}

$nivelesEsperados = @($cfg.pregunta.niveles)
if ($nivelesEsperados.Count -lt 2 -or $nivelesEsperados.Count -gt 10) {
    Salir-SinJuicio "La rubrica debe contener entre 2 y 10 niveles" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}

$timeout = if ($TimeoutPorPeticionSegundos -gt 0) {
    $TimeoutPorPeticionSegundos
} elseif ($cfg.timeout_por_peticion_segundos) {
    [int]$cfg.timeout_por_peticion_segundos
} else {
    60
}

$umbralNoVerificable = [double]$cfg.umbrales.no_verificable
$umbralConfianza = [double]$cfg.umbrales.confianza_aviso
if (-not (Es-Finito $umbralNoVerificable) -or $umbralNoVerificable -lt 0 -or $umbralNoVerificable -gt 1) {
    Salir-SinJuicio "El umbral no_verificable es invalido" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}
if (-not (Es-Finito $umbralConfianza) -or $umbralConfianza -lt 0 -or $umbralConfianza -gt 1) {
    Salir-SinJuicio "El umbral confianza_aviso es invalido" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}

$noVigente = @($cfg.no_vigente | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
$patronNoVigente = if ($noVigente.Count -gt 0) {
    '(?i)' + (($noVigente | ForEach-Object { [regex]::Escape($_) }) -join '|')
} else {
    $null
}

if (-not (Test-Path -LiteralPath $Spec -PathType Leaf)) {
    Salir-SinJuicio "No se encuentra la spec en $Spec" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}

$lineas = Get-Content -LiteralPath $Spec -Encoding UTF8
$requisitos = New-Object System.Collections.ArrayList
$vistos = @{}

for ($i = 0; $i -lt $lineas.Count; $i++) {
    $linea = $lineas[$i]

    # Enmiendas antiguas pueden declarar RF como una lista en vez de una tabla.
    if ($linea -match '^\s*-\s+\**`*RF-\d{3}') {
        # Usar escape Unicode: Windows PowerShell 5.1 puede leer scripts UTF-8
        # sin BOM con la pagina ANSI y corromper un guion largo literal.
        $mLista = [regex]::Match($linea, '^\s*-\s+\**`*(RF-\d{3})`*\**\s*(?:\u2014|-|:)\s*(.+?)\s*$')
        $idLista = [regex]::Match($linea, 'RF-\d{3}').Value
        $cobertura.detectados += $idLista
        if (-not $mLista.Success) {
            $cobertura.fallidos += $idLista
            [void]$avisos.Add("Linea $($i + 1): $idLista parece un requisito en lista, pero no se pudo extraer.")
            continue
        }
        $textoLista = $mLista.Groups[2].Value.Trim()
        if ($vistos.ContainsKey($idLista)) {
            $cobertura.fallidos += $idLista
            [void]$avisos.Add("Linea $($i + 1): $idLista esta repetido; solo se usa la primera aparicion.")
            continue
        }
        $vistos[$idLista] = $true
        if ($textoLista.Length -lt 15) {
            $cobertura.fallidos += $idLista
            [void]$avisos.Add("Linea $($i + 1): $idLista es demasiado corto para juzgarlo; no se envia.")
            continue
        }
        [void]$requisitos.Add([pscustomobject]@{ id = $idLista; texto = $textoLista })
        continue
    }

    if ($linea -notmatch '^\s*\|') { continue }

    $celdas = $linea.Trim().Trim('|').Split('|')
    $primera = $celdas[0].Trim().Trim('*').Trim('`').Trim()
    if ($primera -notmatch '^RF-\d{3}$') { continue }

    $cobertura.detectados += $primera
    $m = [regex]::Match($linea, '^\s*\|\s*\**`*(RF-\d{3})`*\**\s*\|\s*(.+?)\s*\|\s*([^|]*?)\s*\|\s*$')
    if (-not $m.Success) {
        $cobertura.fallidos += $primera
        [void]$avisos.Add("Linea $($i + 1): $primera no encaja con la tabla canonica de tres columnas; no se envia.")
        continue
    }

    $id = $m.Groups[1].Value
    $texto = $m.Groups[2].Value.Trim()
    $estado = $m.Groups[3].Value.Trim()

    if ($vistos.ContainsKey($id)) {
        $cobertura.fallidos += $id
        [void]$avisos.Add("Linea $($i + 1): $id esta repetido; solo se usa la primera aparicion.")
        continue
    }
    $vistos[$id] = $true

    if ($patronNoVigente -and $estado -match $patronNoVigente) {
        $cobertura.omitidos += $id
        [void]$avisos.Add("$id esta declarado no vigente ($estado); no se envia.")
        continue
    }
    if ($texto.Length -lt 15) {
        $cobertura.fallidos += $id
        [void]$avisos.Add("Linea $($i + 1): $id es demasiado corto para juzgarlo; no se envia.")
        continue
    }

    [void]$requisitos.Add([pscustomobject]@{ id = $id; texto = $texto })
}

if ($cobertura.detectados.Count -eq 0) {
    Salir-SinJuicio "No se detectaron requisitos RF-NNN en tablas o listas canonicas" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}
if ($requisitos.Count -eq 0) {
    Salir-SinJuicio "No hay requisitos funcionales vigentes y validos para enviar" $cobertura $avisos $cfg.rubrica_id $cfg.modelo 'error' 2
}

if ($SoloExtraer) {
    $extraccionCompleta = $cobertura.fallidos.Count -eq 0
    Escribir-Json ([ordered]@{
        spec               = $Spec
        estado             = 'extraccion'
        disponible         = $false
        completo           = $extraccionCompleta
        motivo             = 'Solo se ejecuto la extraccion; no se hicieron peticiones'
        rubrica_id         = $cfg.rubrica_id
        modelo_solicitado  = $cfg.modelo
        modelos_respuesta  = @()
        umbrales           = [ordered]@{ no_verificable = $umbralNoVerificable; confianza_aviso = $umbralConfianza }
        cobertura          = $cobertura
        requisitos         = @($requisitos | ForEach-Object { [ordered]@{ id = $_.id; texto = $_.texto } })
        avisos             = @($avisos)
    })
    Resumen "Extraccion: $($requisitos.Count) RF validos; no se hicieron peticiones."
    exit 0
}

if (-not $Online) {
    Salir-SinJuicio 'Falta -Online; no se autorizo operativamente el envio a TypeSafe' $cobertura $avisos $cfg.rubrica_id $cfg.modelo
}

$clave = [Environment]::GetEnvironmentVariable('TYPESAFE_API_KEY', 'Process')
if ([string]::IsNullOrWhiteSpace($clave) -and $PermitirClaveUsuario) {
    try { $clave = [Environment]::GetEnvironmentVariable('TYPESAFE_API_KEY', 'User') } catch { $clave = $null }
}
if ([string]::IsNullOrWhiteSpace($clave)) {
    Salir-SinJuicio 'No hay TYPESAFE_API_KEY disponible en el proceso; no se hizo ninguna peticion' $cobertura $avisos $cfg.rubrica_id $cfg.modelo
}

function Ocultar-Clave([string]$Texto) {
    if ([string]::IsNullOrEmpty($Texto)) { return $Texto }
    return $Texto.Replace($clave, '<clave oculta>')
}

$resultados = New-Object System.Collections.ArrayList
$modelos = New-Object System.Collections.ArrayList

foreach ($requisito in $requisitos) {
    $cobertura.enviados += $requisito.id
    $cuerpo = @{
        state = @{ requisito = $requisito.texto }
        model = $cfg.modelo
        questions = @{
            q = @{
                type = 'score'
                instructions = $cfg.pregunta.instrucciones.Replace('CAMPO', 'requisito')
                criteria = $nivelesEsperados
            }
        }
    } | ConvertTo-Json -Depth 10 -Compress

    try {
        $respuesta = Invoke-RestMethod -Uri $ApiUri -Method Post `
            -Headers @{ Authorization = "Bearer $clave" } `
            -ContentType 'application/json; charset=utf-8' `
            -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo)) `
            -TimeoutSec $timeout
    } catch {
        $cobertura.fallidos += $requisito.id
        [void]$avisos.Add("$($requisito.id): la peticion fallo ($(Ocultar-Clave $_.Exception.Message)).")
        continue
    }

    $modeloRespuesta = if ([string]::IsNullOrWhiteSpace([string]$respuesta.model)) { $cfg.modelo } else { [string]$respuesta.model }
    if (-not $modelos.Contains($modeloRespuesta)) { [void]$modelos.Add($modeloRespuesta) }
    $respuestaJuicio = $respuesta.answers.q

    try {
        if ($null -eq $respuestaJuicio) { throw 'falta answers.q' }
        if ($null -eq $respuestaJuicio.score) { throw 'falta score' }
        if ($null -eq $respuestaJuicio.confidence) { throw 'falta confidence' }
        if ($null -eq $respuestaJuicio.probabilities) { throw 'falta probabilities' }

        $score = [double]$respuestaJuicio.score
        $confianza = [double]$respuestaJuicio.confidence
        if (-not (Es-Finito $score) -or $score -lt 0 -or $score -gt ($nivelesEsperados.Count - 1)) { throw 'score fuera de rango' }
        if (-not (Es-Finito $confianza) -or $confianza -lt 0 -or $confianza -gt 1) { throw 'confidence fuera de rango' }

        $propiedades = @($respuestaJuicio.probabilities.PSObject.Properties | Sort-Object { [int]$_.Name })
        if ($propiedades.Count -ne $nivelesEsperados.Count) { throw 'cantidad de probabilidades distinta de la rubrica' }

        $suma = 0.0
        $probNoVerificable = 0.0
        for ($k = 0; $k -lt $propiedades.Count; $k++) {
            if ($propiedades[$k].Name -ne [string]$k) { throw 'indices de probabilidades inesperados' }
            $valor = [double]$propiedades[$k].Value
            if (-not (Es-Finito $valor) -or $valor -lt 0 -or $valor -gt 1) { throw 'probabilidad fuera de rango' }
            $suma += $valor
            if ($k -lt $propiedades.Count - 1) { $probNoVerificable += $valor }
        }
        if ([math]::Abs($suma - 1.0) -gt 0.01) { throw "las probabilidades suman $suma" }
    } catch {
        $cobertura.fallidos += $requisito.id
        [void]$avisos.Add("$($requisito.id): respuesta invalida ($($_.Exception.Message)); no se usa.")
        continue
    }

    $marcado = $probNoVerificable -gt $umbralNoVerificable
    if ($confianza -lt $umbralConfianza) {
        [void]$avisos.Add("$($requisito.id): confianza $([math]::Round($confianza, 3)) inferior a $umbralConfianza; revisar si mezcla dimensiones o falta contexto.")
    }

    $cobertura.juzgados += $requisito.id
    [void]$resultados.Add([ordered]@{
        id                 = $requisito.id
        modelo_respuesta   = $modeloRespuesta
        no_verificable     = [math]::Round($probNoVerificable, 4)
        puntuacion         = [math]::Round($score, 4)
        confianza          = [math]::Round($confianza, 4)
        probabilidades     = $respuestaJuicio.probabilities
        marcado            = $marcado
        motivo_marca       = if ($marcado) { "probabilidad de no ser verificable superior a $umbralNoVerificable" } else { $null }
    })
}

Remove-Variable clave -ErrorAction SilentlyContinue

if ($resultados.Count -eq 0) {
    Salir-SinJuicio 'No se obtuvo ningun juicio valido' $cobertura $avisos $cfg.rubrica_id $cfg.modelo
}

$completo = ($cobertura.juzgados.Count -eq $requisitos.Count) -and ($cobertura.fallidos.Count -eq 0)
Escribir-Json ([ordered]@{
    spec               = $Spec
    estado             = if ($completo) { 'ok' } else { 'parcial' }
    disponible         = $true
    completo           = $completo
    motivo             = if ($completo) { $null } else { 'Cribado parcial; revisar cobertura y avisos' }
    rubrica_id         = $cfg.rubrica_id
    modelo_solicitado  = $cfg.modelo
    modelos_respuesta  = @($modelos)
    umbrales           = [ordered]@{
        no_verificable = $umbralNoVerificable
        confianza_aviso = $umbralConfianza
    }
    cobertura          = $cobertura
    requisitos         = @($resultados)
    avisos             = @($avisos)
})

$marcados = @($resultados | Where-Object { $_.marcado })
Resumen ''
Resumen "Cribado TypeSafe: $($resultados.Count) RF validos de $($requisitos.Count) enviados."
Resumen "Marca si P(no verificable) > $umbralNoVerificable; confianza baja solo avisa."
if ($marcados.Count -eq 0) {
    Resumen 'Ningun RF juzgado queda marcado; esto no satisface JEV semantico.'
} else {
    Resumen "Marcados para revision: $($marcados.Count)"
    foreach ($item in $marcados) { Resumen "  $($item.id)  $($item.motivo_marca)" }
}
foreach ($aviso in $avisos) { Resumen "Aviso: $aviso" }
exit 0
