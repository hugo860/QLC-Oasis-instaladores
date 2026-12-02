# Copyright (c) 2026 Hugo Miguel Marte Lora
# Licensed under the Apache License, Version 2.0 (http://www.apache.org/licenses/LICENSE-2.0.txt)
#
# Instala QLC+ Oasis en Windows 10/11 de 64 bits con una sola línea (PowerShell):
#
#   irm https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/instalar.ps1 | iex
#
# Baja el instalador de la última versión publicada en github.com/hugo860/QLC-Oasis-instaladores,
# comprueba su SHA-256 y lo instala entero (programa, accesos, .qxw, Firewall para el teléfono y
# Zadig para el uDMX). Windows pide permiso de administrador una vez.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest va mucho más rápido sin la barra
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Base = 'https://github.com/hugo860/QLC-Oasis-instaladores/releases/latest/download'
$Exe  = 'QLC-Oasis-Windows-x64.exe'

function Paso($t) { Write-Host "==> $t" -ForegroundColor Cyan }

if (-not [Environment]::Is64BitOperatingSystem) { throw 'QLC+ Oasis necesita Windows de 64 bits.' }
if ([Environment]::OSVersion.Version.Major -lt 10) { throw 'QLC+ Oasis necesita Windows 10 u 11.' }

$Dir = Join-Path $env:TEMP ("qlc-oasis-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $Dir | Out-Null
try {
    Paso 'Bajando QLC+ Oasis (unos 75 MB)'
    Invoke-WebRequest "$Base/$Exe" -OutFile (Join-Path $Dir $Exe) -UseBasicParsing
    Invoke-WebRequest "$Base/SHA256SUMS.txt" -OutFile (Join-Path $Dir 'SHA256SUMS.txt') -UseBasicParsing

    Paso 'Comprobando que el archivo bajó completo (SHA-256)'
    $linea = Get-Content (Join-Path $Dir 'SHA256SUMS.txt') | Where-Object { $_ -match "\s\*?$([regex]::Escape($Exe))$" }
    if (-not $linea) { throw "SHA256SUMS.txt no trae $Exe" }
    $esperado = ($linea -split '\s+')[0].ToLower()
    $real = (Get-FileHash (Join-Path $Dir $Exe) -Algorithm SHA256).Hash.ToLower()
    if ($real -ne $esperado) { throw "El instalador no coincide con su SHA-256 (bajado mal o cambiado). No se instala." }

    # si QLC+ Oasis está abierto, el instalador no puede cambiar sus archivos
    Get-Process qlcplus5 -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -like "*\QLC+ Oasis\*" } | Stop-Process -Force -ErrorAction SilentlyContinue

    Paso 'Instalando (Windows pide permiso: pulse Sí)'
    $p = Start-Process (Join-Path $Dir $Exe) -ArgumentList '/S' -Verb RunAs -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw "El instalador terminó con el código $($p.ExitCode)" }

    $Prog = Join-Path ${env:ProgramFiles} 'QLC+ Oasis\qlcplus5.exe'
    if (-not (Test-Path $Prog)) { throw 'No se encuentra QLC+ Oasis después de instalar.' }

    # la IA arranca sola al entrar en Windows; ahora se arranca a mano (como este usuario, no como administrador)
    $Ia = Join-Path ${env:ProgramFiles} 'QLC+ Oasis\ia'
    if (Test-Path "$Ia\python\pythonw.exe") {
        Start-Process "$Ia\python\pythonw.exe" -ArgumentList "`"$Ia\app\arrancar_ia.py`"" -WorkingDirectory "$Ia\app"
    }

    Write-Host ''
    Write-Host 'QLC+ Oasis está instalado.' -ForegroundColor Green
    Write-Host '  - Escritorio: "QLC+ Oasis" y "QLC+ Oasis (modo compatible)" (para PCs sin buena tarjeta gráfica).'
    Write-Host '  - IA: arranca sola con Windows y escucha la entrada de audio predeterminada (la línea de la mesa).'
    Write-Host '  - Teléfono: en la Live, botón "Conectar teléfono" (arriba), elija el perfil y escanee el QR.'
    Write-Host '  - uDMX: enchúfelo y abra Inicio -> QLC+ Oasis -> "Instalar controlador uDMX" (una sola vez).'
    Write-Host '  - Enttec USB: Windows pone solo el controlador de FTDI al enchufarla (con internet).'
    Write-Host ''
    Start-Process $Prog -ArgumentList '-w' -WorkingDirectory (Split-Path $Prog)
}
finally {
    Remove-Item -Recurse -Force $Dir -ErrorAction SilentlyContinue
}
