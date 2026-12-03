<# : arreglar-ia.cmd (doble clic) - el resto es PowerShell
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText('%~f0'))"
pause
exit /b
: fin del .cmd #>
# Copyright (c) 2026 Hugo Miguel Marte Lora
# Licensed under the Apache License, Version 2.0 (http://www.apache.org/licenses/LICENSE-2.0.txt)
#
# Arregla la IA de QLC+ Oasis en un PC con Windows 10/11 (64 bits). Una línea en PowerShell:
#
#   irm https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/arreglar-ia.ps1 | iex
#
# o doble clic en arreglar-ia.cmd (el mismo script dentro de un .cmd).
#
# 1. Cierra QLC+ Oasis (después de que usted guarde) y la IA.
# 2. Pone la última versión: con el actualizador si ya lo tiene (5.4.0-oasis4 o más), si no el instalador entero
#    (comprobado con SHA-256). La IA nueva arranca aunque ia.toml esté mal editado, elige sola la entrada de
#    sonido que suena y, si no llega sonido, sigue cambiando las luces al ritmo del motor.
# 3. Si usted dice que sí: deja a las aplicaciones de escritorio usar el micrófono / la entrada de línea
#    (Configuración › Privacidad › Micrófono). Sin eso la IA solo oye silencio.
# 4. Mide qué entradas de sonido tienen señal, arranca la IA y QLC+ Oasis, y dice qué falta.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Base   = 'https://github.com/hugo860/QLC-Oasis-instaladores/releases/latest/download'
$Exe    = 'QLC-Oasis-Windows-x64.exe'
$App    = Join-Path ${env:ProgramFiles} 'QLC+ Oasis'
$Prog   = Join-Path $App 'qlcplus5.exe'
$Ia     = Join-Path $App 'ia'
$Datos  = Join-Path $env:LOCALAPPDATA 'QLC+ Oasis\ia'
$Log    = Join-Path $Datos 'oasis-ia.log'

function Paso($t)  { Write-Host ''; Write-Host "==> $t" -ForegroundColor Cyan }
function Bien($t)  { Write-Host "    OK  $t" -ForegroundColor Green }
function Ojo($t)   { Write-Host "    !!  $t" -ForegroundColor Yellow }
function Version {
    $v = Join-Path $App 'oasis\version.json'
    if (Test-Path $v) { try { return (Get-Content $v -Raw | ConvertFrom-Json).version } catch { } }
    foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                   'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*') {
        $r = Get-ItemProperty $k -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'QLC+ Oasis*' } | Select-Object -First 1
        if ($r) { return $r.DisplayVersion }
    }
    return $null
}
function Admin($archivo, $argumentos) {
    $p = Start-Process $archivo -ArgumentList $argumentos -Verb RunAs -Wait -PassThru
    return $p.ExitCode
}

Write-Host ''
Write-Host '  QLC+ Oasis - arreglar la IA (Windows)' -ForegroundColor White
Write-Host '  -------------------------------------'

if (-not [Environment]::Is64BitOperatingSystem) { throw 'QLC+ Oasis necesita Windows de 64 bits.' }

# ---------------------------------------------------------------- 1. cerrar QLC+ Oasis y la IA
Paso 'Cerrar QLC+ Oasis y la IA'
$abiertos = @(Get-Process qlcplus5 -ErrorAction SilentlyContinue)
if ($abiertos.Count) {
    Write-Host '    QLC+ Oasis está abierto. GUARDE SU PROYECTO (Ctrl+S) y pulse Enter aquí para seguir...' -ForegroundColor Yellow
    [void](Read-Host)
    foreach ($p in $abiertos) { [void]$p.CloseMainWindow() }
    Start-Sleep 5
    Get-Process qlcplus5 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
Get-Process python, pythonw -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Ia\*" } |
    Stop-Process -Force -ErrorAction SilentlyContinue
Bien 'cerrados'

# ---------------------------------------------------------------- 2. última versión
$antes = Version
Paso "Poner la última versión (ahora: $(if ($antes) { $antes } else { 'no instalado' }))"
$actualizador = Join-Path $App 'oasis\actualizar.ps1'
$hecho = $false
if (Test-Path $actualizador) {
    Write-Host '    Windows pide permiso de administrador: pulse Sí.'
    try {
        [void](Admin 'powershell.exe' "-NoProfile -ExecutionPolicy Bypass -File `"$actualizador`" -Silencioso")
        $hecho = $true
    } catch { Ojo "el actualizador no pudo: $($_.Exception.Message)" }
}
if (-not $hecho -or -not (Test-Path (Join-Path $Ia 'app\arrancar_ia.py'))) {
    $Dir = Join-Path $env:TEMP ('qlc-oasis-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $Dir | Out-Null
    try {
        Write-Host '    Bajando el instalador (unos 75 MB)...'
        Invoke-WebRequest "$Base/$Exe" -OutFile (Join-Path $Dir $Exe) -UseBasicParsing
        Invoke-WebRequest "$Base/SHA256SUMS.txt" -OutFile (Join-Path $Dir 'SHA256SUMS.txt') -UseBasicParsing
        $linea = Get-Content (Join-Path $Dir 'SHA256SUMS.txt') | Where-Object { $_ -match "\s\*?$([regex]::Escape($Exe))$" }
        if (-not $linea) { throw "SHA256SUMS.txt no trae $Exe" }
        $esperado = ($linea -split '\s+')[0].ToLower()
        $real = (Get-FileHash (Join-Path $Dir $Exe) -Algorithm SHA256).Hash.ToLower()
        if ($real -ne $esperado) { throw 'El instalador no coincide con su SHA-256 (bajado mal). No se instala.' }
        Write-Host '    Instalando (Windows pide permiso: pulse Sí). Su proyecto y sus ajustes se quedan.'
        $codigo = Admin (Join-Path $Dir $Exe) '/S'
        if ($codigo -ne 0) { throw "el instalador terminó con el código $codigo" }
    } finally {
        Remove-Item -Recurse -Force $Dir -ErrorAction SilentlyContinue
    }
}
# el instalador o el actualizador vuelven a abrir la IA; se para para medir el sonido con la entrada libre
Start-Sleep 2
Get-Process python, pythonw -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Ia\*" } |
    Stop-Process -Force -ErrorAction SilentlyContinue
$ahora = Version
if (-not (Test-Path (Join-Path $Ia 'python\pythonw.exe'))) { throw 'No se encuentra la IA en ' + $Ia + ' después de instalar.' }
Bien "QLC+ Oasis $ahora"

# ---------------------------------------------------------------- 3. permiso del micrófono
Paso 'Permiso de Windows para la entrada de sonido (micrófono / línea)'
$cs = 'Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone'
function Permiso($raiz) {
    $a = (Get-ItemProperty "$raiz\$cs" -Name Value -ErrorAction SilentlyContinue).Value
    $b = (Get-ItemProperty "$raiz\$cs\NonPackaged" -Name Value -ErrorAction SilentlyContinue).Value
    return @($a, $b)
}
$u = Permiso 'HKCU:'; $m = Permiso 'HKLM:'
$bloqueado = ($u -contains 'Deny') -or ($m[0] -eq 'Deny')
if ($bloqueado) {
    Ojo 'Windows NO deja a las aplicaciones de escritorio usar el micrófono: la IA oye silencio.'
    $r = Read-Host '    ¿Permitirlo ahora? (S/N)'
    if ($r -match '^[sSyY]') {
        foreach ($k in "HKCU:\$cs", "HKCU:\$cs\NonPackaged") {
            if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
            Set-ItemProperty -Path $k -Name Value -Value 'Allow'
        }
        if ($m[0] -eq 'Deny') {
            $cmd = "Set-ItemProperty -Path 'HKLM:\$cs' -Name Value -Value 'Allow'"
            [void](Admin 'powershell.exe' "-NoProfile -Command `"$cmd`"")
        }
        Bien 'permitido'
    } else { Ojo 'sin permiso: actívelo en Configuración › Privacidad y seguridad › Micrófono' }
} else { Bien 'permitido' }

# ---------------------------------------------------------------- 4. medir las entradas de sonido
Paso 'Midiendo las entradas de sonido (ponga música en la mesa ahora, 2 s por entrada)...'
$py = Join-Path $env:TEMP 'oasis-medir-entradas.py'
@'
import sys
import numpy as np, sounddevice as sd
try:
    pred = sd.default.device[0]
except Exception:
    pred = None
vistos = set()
for d in sd.query_devices():
    if d["max_input_channels"] < 1 or d["name"] in vistos or len(vistos) >= 12:
        continue
    vistos.add(d["name"])
    try:
        sr = int(d["default_samplerate"]) or 44100
        x = sd.rec(int(sr * 2), samplerate=sr, channels=1, device=d["index"], dtype="float32"); sd.wait()
        n = float(np.sqrt(np.mean(np.square(x))))
        txt = "SUENA" if n > 1e-3 else ("muy bajo" if n > 1e-4 else "silencio")
    except Exception as e:
        n, txt = -1, "no se puede abrir"
    marca = " (predeterminada)" if d["index"] == pred else ""
    print(f"{d['index']:>4}  {txt:<17} {max(n,0):.5f}  {d['name']}{marca}")
'@ | Set-Content -Path $py -Encoding ASCII
try {
    $salida = & (Join-Path $Ia 'python\python.exe') $py 2>&1
    $salida | ForEach-Object { Write-Host "    $_" }
    if (-not ($salida -match 'SUENA')) {
        Ojo 'Ninguna entrada suena. Mire: el cable de la mesa/controladora al PC (entrada de LÍNEA, no auriculares),'
        Ojo 'que haya música sonando, y en Sonido › Grabación que esa entrada no esté desactivada ni a volumen 0.'
        Ojo 'Mientras tanto la IA cambia las luces al ritmo del motor (en Auto).'
    }
} catch { Ojo "no se pudo medir: $($_.Exception.Message)" }
Remove-Item $py -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- 5. arrancar la IA y QLC+ Oasis
Paso 'Arrancando la IA y QLC+ Oasis'
$desde = (Get-Date).AddSeconds(-2).ToString('yyyy-MM-dd HH:mm:ss')
Start-Process (Join-Path $Ia 'python\pythonw.exe') -ArgumentList "`"$Ia\app\arrancar_ia.py`"" -WorkingDirectory "$Ia\app"
Start-Process $Prog -ArgumentList '-w' -WorkingDirectory $App
Write-Host '    esperando a que la IA se conecte (hasta 60 s)...'
$conectada = $false
for ($i = 0; $i -lt 30 -and -not $conectada; $i++) {
    Start-Sleep 2
    if (Test-Path $Log) {
        $nuevas = Get-Content $Log -Tail 60 -Encoding UTF8 | Where-Object { $_.Length -ge 19 -and $_.Substring(0, 19) -ge $desde }
        if ($nuevas -match 'conectado a ws://') { $conectada = $true }
    }
}
$viva = @(Get-Process python, pythonw -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Ia\*" }).Count -gt 0
if ($conectada) { Bien 'la IA está en marcha y conectada a QLC+ Oasis' }
elseif ($viva) { Ojo 'la IA está en marcha pero todavía no se conectó (¿QLC+ Oasis abierto?)' }
else { Ojo "la IA no arrancó: mire el registro $Log" }
if (Test-Path $Log) {
    Write-Host '    Últimas líneas del registro de la IA:'
    Get-Content $Log -Tail 8 -Encoding UTF8 | ForEach-Object { Write-Host "      $_" -ForegroundColor DarkGray }
}

Write-Host ''
Write-Host '  LO QUE FALTA EN QLC+ OASIS (en la Live):' -ForegroundColor White
Write-Host '   1. Arriba, el modo en AUTO (en MANUAL la IA no toca las luces; ASISTIDO solo sugiere).'
Write-Host '   2. Si una zona dice "Devolver a la IA", púlselo (la tiene usted a mano).'
Write-Host '   3. Las luces tienen que estar en una zona con looks: Configurar mi sala › Zonas ›'
Write-Host '      su zona › "Crear looks básicos" (crea colores, "Colores al ritmo" y "Fiesta").'
Write-Host '   4. La píldora "IA" arriba debe dejar de decir SILENCIO cuando suena la música.'
Write-Host ''
Write-Host '  Registro de la IA: ' $Log
Write-Host ''
