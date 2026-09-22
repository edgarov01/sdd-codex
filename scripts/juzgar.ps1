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
try {
    # Windows PowerShell 5.1 usa una pagina de codigos heredada al redirigir
    # stdout. El sobre JSON debe conservar rutas y requisitos UTF-8.
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
} catch {
    # Algunos hosts no permiten cambiar la codificacion; el pipeline sigue
    # funcionando y el consumidor podra decidir como decodificarlo.
}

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
    [string]$RubricaRuta,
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
        rubrica_ruta       = $RubricaRuta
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

function Convertir-DecimalExacto($Valor, [string]$Campo) {
    if ($null -eq $Valor -or $Valor -is [bool] -or ($Valor -is [string] -and [string]::IsNullOrWhiteSpace($Valor))) {
        throw "$Campo no es numerico"
    }
    try {
        return [Convert]::ToDecimal($Valor, [Globalization.CultureInfo]::InvariantCulture)
    } catch {
        throw "$Campo no es numerico"
    }
}

function Es-RutaAbsolutaCompleta([string]$Ruta) {
    if ([string]::IsNullOrWhiteSpace($Ruta)) { return $false }
    # En Windows, IsPathRooted acepta C:relativa y \relativa. Ninguna es
    # independiente del directorio o de la unidad actual.
    return ($Ruta -match '^[A-Za-z]:[\\/]') -or ($Ruta -match '^[\\/]{2}[^\\/]+[\\/][^\\/]+')
}

function Resolver-Rubrica([string]$RutaExplicita) {
    $candidatas = New-Object System.Collections.ArrayList

    if (-not [string]::IsNullOrWhiteSpace($RutaExplicita)) {
        if (-not (Es-RutaAbsolutaCompleta $RutaExplicita)) {
            throw "La ruta explicita de -Rubrica debe ser absoluta: $RutaExplicita"
        }
        [void]$candidatas.Add([IO.Path]::GetFullPath($RutaExplicita))
    } else {
        $sddHome = [Environment]::GetEnvironmentVariable('SDD_HOME', 'Process')
        if (-not [string]::IsNullOrWhiteSpace($sddHome)) {
            if (-not (Es-RutaAbsolutaCompleta $sddHome)) {
                throw "SDD_HOME debe ser una ruta absoluta: $sddHome"
            }
            $sddHomeAbsoluto = [IO.Path]::GetFullPath($sddHome)
            [void]$candidatas.Add((Join-Path (Join-Path $sddHomeAbsoluto 'rubrica') 'verificabilidad-rf.json'))
        }

        $homeAbsoluto = [IO.Path]::GetFullPath($HOME)
        [void]$candidatas.Add((Join-Path (Join-Path (Join-Path $homeAbsoluto '.sdd') 'rubrica') 'verificabilidad-rf.json'))

        $directorioSkill = Split-Path $PSScriptRoot -Parent
        [void]$candidatas.Add((Join-Path (Join-Path $directorioSkill 'references') 'juicios-typesafe.md'))
    }

    $vistas = @{}
    $unicas = New-Object System.Collections.ArrayList
    foreach ($candidata in $candidatas) {
        $absoluta = [IO.Path]::GetFullPath([string]$candidata)
        $claveRuta = $absoluta.ToLowerInvariant()
        if (-not $vistas.ContainsKey($claveRuta)) {
            $vistas[$claveRuta] = $true
            [void]$unicas.Add($absoluta)
        }
    }

    foreach ($candidata in $unicas) {
        if (Test-Path -LiteralPath $candidata -PathType Leaf) {
            return [pscustomobject]@{ Ruta = $candidata; Buscadas = @($unicas) }
        }
    }

    $lista = (@($unicas) | ForEach-Object { "  - $_" }) -join [Environment]::NewLine
    throw "No se encontro la rubrica de verificabilidad RF. Rutas comprobadas:$([Environment]::NewLine)$lista"
}

$cobertura = Nueva-Cobertura
$avisos = New-Object System.Collections.ArrayList

try {
    $resolucionRubrica = Resolver-Rubrica $Rubrica
    $Rubrica = $resolucionRubrica.Ruta
} catch {
    Salir-SinJuicio $_.Exception.Message $cobertura $avisos $null $null $null 'error' 2
}

try {
    $textoRubrica = Get-Content -LiteralPath $Rubrica -Raw -Encoding UTF8
    if ($textoRubrica.TrimStart().StartsWith('{')) {
        $cfg = $textoRubrica | ConvertFrom-Json
    } else {
        $bloquesJson = [regex]::Matches($textoRubrica, '(?s)```json\s*(\{.*?\})\s*```')
        if ($bloquesJson.Count -lt 1) { throw 'no contiene JSON puro ni un bloque JSON' }
        $cfg = $bloquesJson[$bloquesJson.Count - 1].Groups[1].Value | ConvertFrom-Json
    }
} catch {
    Salir-SinJuicio "La rubrica $Rubrica no se puede interpretar: $($_.Exception.Message)" $cobertura $avisos $null $null $Rubrica 'error' 2
}

foreach ($campo in @('rubrica_id', 'modelo', 'umbrales', 'pregunta')) {
    if ($null -eq $cfg.$campo) {
        Salir-SinJuicio "La rubrica no define '$campo'" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
    }
}

$nivelesEsperados = @($cfg.pregunta.niveles)
if ($nivelesEsperados.Count -lt 2 -or $nivelesEsperados.Count -gt 10) {
    Salir-SinJuicio "La rubrica debe contener entre 2 y 10 niveles" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}

$tienePlazo = $cfg.PSObject.Properties.Name -contains 'plazo_segundos'
$tieneTimeout = $cfg.PSObject.Properties.Name -contains 'timeout_por_peticion_segundos'
try {
    $valorPlazo = if ($tienePlazo) { Convertir-DecimalExacto $cfg.plazo_segundos 'plazo_segundos' } else { $null }
    $valorTimeout = if ($tieneTimeout) { Convertir-DecimalExacto $cfg.timeout_por_peticion_segundos 'timeout_por_peticion_segundos' } else { $null }
} catch {
    Salir-SinJuicio "La rubrica contiene un plazo invalido: $($_.Exception.Message)" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if ($tienePlazo -and $tieneTimeout -and $valorPlazo -ne $valorTimeout) {
    Salir-SinJuicio "La rubrica define aliases en conflicto: plazo_segundos y timeout_por_peticion_segundos" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
$timeoutDecimal = if ($tienePlazo) { $valorPlazo } elseif ($tieneTimeout) { $valorTimeout } else { [decimal]60 }
if ([decimal]::Truncate($timeoutDecimal) -ne $timeoutDecimal) {
    Salir-SinJuicio "El plazo por peticion debe ser un numero entero" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if ($timeoutDecimal -lt 1 -or $timeoutDecimal -gt 600) {
    Salir-SinJuicio "El plazo por peticion debe estar entre 1 y 600 segundos" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
$timeoutConfigurado = [int]$timeoutDecimal

$tieneConfianza = $cfg.umbrales.PSObject.Properties.Name -contains 'confianza'
$tieneConfianzaAviso = $cfg.umbrales.PSObject.Properties.Name -contains 'confianza_aviso'
try {
    $valorConfianza = if ($tieneConfianza) { Convertir-DecimalExacto $cfg.umbrales.confianza 'umbrales.confianza' } else { $null }
    $valorConfianzaAviso = if ($tieneConfianzaAviso) { Convertir-DecimalExacto $cfg.umbrales.confianza_aviso 'umbrales.confianza_aviso' } else { $null }
} catch {
    Salir-SinJuicio "La rubrica contiene un umbral de confianza invalido: $($_.Exception.Message)" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if ($tieneConfianza -and $tieneConfianzaAviso -and $valorConfianza -ne $valorConfianzaAviso) {
    Salir-SinJuicio "La rubrica define aliases en conflicto: umbrales.confianza y umbrales.confianza_aviso" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if (-not $tieneConfianza -and -not $tieneConfianzaAviso) {
    Salir-SinJuicio "La rubrica no define umbrales.confianza ni umbrales.confianza_aviso" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}

$timeout = if ($TimeoutPorPeticionSegundos -gt 0) {
    $TimeoutPorPeticionSegundos
} else {
    $timeoutConfigurado
}

try {
    $umbralNoVerificable = [double](Convertir-DecimalExacto $cfg.umbrales.no_verificable 'umbrales.no_verificable')
    $umbralConfianzaDecimal = if ($tieneConfianza) { $valorConfianza } else { $valorConfianzaAviso }
    $umbralConfianza = [double]$umbralConfianzaDecimal
} catch {
    Salir-SinJuicio "La rubrica contiene un umbral invalido: $($_.Exception.Message)" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if (-not (Es-Finito $umbralNoVerificable) -or $umbralNoVerificable -lt 0 -or $umbralNoVerificable -gt 1) {
    Salir-SinJuicio "El umbral no_verificable es invalido" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if (-not (Es-Finito $umbralConfianza) -or $umbralConfianza -lt 0 -or $umbralConfianza -gt 1) {
    Salir-SinJuicio "El umbral de confianza es invalido" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}

$noVigente = @($cfg.no_vigente | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
$patronNoVigente = if ($noVigente.Count -gt 0) {
    '(?i)' + (($noVigente | ForEach-Object { [regex]::Escape($_) }) -join '|')
} else {
    $null
}

$configuracionNormalizada = [ordered]@{
    modelo = [string]$cfg.modelo
    timeout_por_peticion_segundos = $timeoutConfigurado
    umbrales = [ordered]@{
        no_verificable = $umbralNoVerificable
        confianza_aviso = $umbralConfianza
    }
    no_vigente = @($noVigente)
    pregunta = [ordered]@{
        instrucciones = [string]$cfg.pregunta.instrucciones
        niveles = @($nivelesEsperados)
    }
}

if (-not (Test-Path -LiteralPath $Spec -PathType Leaf)) {
    Salir-SinJuicio "No se encuentra la spec en $Spec" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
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
    Salir-SinJuicio "No se detectaron requisitos RF-NNN en tablas o listas canonicas" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
}
if ($requisitos.Count -eq 0) {
    Salir-SinJuicio "No hay requisitos funcionales vigentes y validos para enviar" $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica 'error' 2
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
        rubrica_ruta       = $Rubrica
        modelo_solicitado  = $cfg.modelo
        modelos_respuesta  = @()
        umbrales           = [ordered]@{ no_verificable = $umbralNoVerificable; confianza_aviso = $umbralConfianza }
        configuracion_normalizada = $configuracionNormalizada
        cobertura          = $cobertura
        requisitos         = @($requisitos | ForEach-Object { [ordered]@{ id = $_.id; texto = $_.texto } })
        avisos             = @($avisos)
    })
    Resumen "Extraccion: $($requisitos.Count) RF validos; no se hicieron peticiones."
    exit 0
}

if (-not $Online) {
    Salir-SinJuicio 'Falta -Online; no se autorizo operativamente el envio a TypeSafe' $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica
}

$clave = [Environment]::GetEnvironmentVariable('TYPESAFE_API_KEY', 'Process')
if ([string]::IsNullOrWhiteSpace($clave) -and $PermitirClaveUsuario) {
    try { $clave = [Environment]::GetEnvironmentVariable('TYPESAFE_API_KEY', 'User') } catch { $clave = $null }
}
if ([string]::IsNullOrWhiteSpace($clave)) {
    Salir-SinJuicio 'No hay TYPESAFE_API_KEY disponible en el proceso; no se hizo ninguna peticion' $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica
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
    Salir-SinJuicio 'No se obtuvo ningun juicio valido' $cobertura $avisos $cfg.rubrica_id $cfg.modelo $Rubrica
}

$completo = ($cobertura.juzgados.Count -eq $requisitos.Count) -and ($cobertura.fallidos.Count -eq 0)
Escribir-Json ([ordered]@{
    spec               = $Spec
    estado             = if ($completo) { 'ok' } else { 'parcial' }
    disponible         = $true
    completo           = $completo
    motivo             = if ($completo) { $null } else { 'Cribado parcial; revisar cobertura y avisos' }
    rubrica_id         = $cfg.rubrica_id
    rubrica_ruta       = $Rubrica
    modelo_solicitado  = $cfg.modelo
    modelos_respuesta  = @($modelos)
    umbrales           = [ordered]@{
        no_verificable = $umbralNoVerificable
        confianza_aviso = $umbralConfianza
    }
    configuracion_normalizada = $configuracionNormalizada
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
