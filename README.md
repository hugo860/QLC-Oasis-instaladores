# QLC+ Oasis: instaladores

Consola de luces QLC+ Oasis (QLC+ 5 con el motor, la API y la app del teléfono de Oasis).
Aquí solo están los instaladores; se publican en [Releases](../../releases/latest).

## Instalar con una línea

**Windows 10/11 (64 bits)**: abra **PowerShell** (menú Inicio → escriba *PowerShell*), pegue esta línea y pulse Intro:

```powershell
irm https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/instalar.ps1 | iex
```

**¿La IA no cambia las luces o dice SILENCIO? (Windows)** Baje [`arreglar-ia.cmd`](https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/arreglar-ia.cmd) (clic derecho › Guardar enlace como) y ábralo con doble clic, o en PowerShell:

```powershell
irm https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/arreglar-ia.ps1 | iex
```

**Linux** (Ubuntu 24.04, Linux Mint 22, Xubuntu 24.04 o Debian 13, de 64 bits): abra la **Terminal**, pegue esta línea y pulse Intro:

```bash
curl -fsSL https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/instalar.sh | bash
```

Las dos bajan la última versión, comprueban su huella SHA-256 e instalan **todo**:

- **Windows**: el programa, los accesos del escritorio y del menú Inicio (normal y *modo compatible*), la apertura de
  los proyectos `.qxw`, las reglas del Firewall para el teléfono (solo redes privadas), Zadig para el controlador del
  uDMX y la **IA**, que trae su propio Python y **arranca sola** con Windows. Pide permiso de administrador una vez.
- **Linux**: `qlcplus-oasis`, `oasis-ia` y `oasis-pasarela`; la **IA queda encendida** (se conecta sola al abrir
  QLC+ Oasis) y la pasarela apagada; y los permisos USB de Enttec y uDMX. Pide la contraseña (sudo) una vez.

Sirven también para **actualizar**: vuelva a pegarlas cuando salga una versión nueva.

## Conectar el teléfono

En la Live, arriba, **Conectar teléfono** → elija el perfil → **Crear QR** → en la app **Oasis Remoto** (Android),
*Escanear QR de la consola*; o con la cámara (iPhone, tablet). El teléfono tiene que estar en la misma red que el PC.
Si sale un aviso naranja de **red PÚBLICA**, Windows bloquea al teléfono: ponga esa red como **privada** (Configuración
› Red e Internet › su red › Tipo de perfil de red), solo si es la red del local.

## Interfaces DMX por USB

- **uDMX**
  - Linux: funciona al enchufarlo.
  - Windows: hay que instalar su controlador una vez. Enchufe el uDMX y abra Inicio → QLC+ Oasis →
    **Instalar controlador uDMX**. Elija **uDMX** (USB ID `16C0 05DC`) y pulse **Install Driver**.
    Si en la lista sale otro aparato, no pulse Install.
- **Enttec DMX USB Pro / Open DMX**
  - Linux: funciona al enchufarla.
  - Windows: Windows pone solo el controlador de FTDI al enchufarla, si hay internet.

## Archivos de cada versión

| Archivo | Para qué |
|---|---|
| `QLC-Oasis-Windows-x64.exe` | Instalador de Windows (el que usa la línea de PowerShell) |
| `QLC-Oasis-Windows-x64.msi` | El mismo programa en `.msi`. No crea la regla del Firewall: la primera vez, acepte el aviso de red marcando *Redes privadas* |
| `qlcplus-oasis_ubuntu-24.04_amd64.deb`, `oasis-ia_…`, `oasis-pasarela_…` | Paquetes para Ubuntu 24.04 / Mint 22 |
| `qlcplus-oasis_debian-13_amd64.deb`, `oasis-ia_…`, `oasis-pasarela_…` | Paquetes para Debian 13 |
| `Oasis-Remoto-Android.apk` | App Android de control remoto (Android 7 o más nuevo) |
| `SHA256SUMS.txt` | Huellas para comprobar que todo bajó completo |

## Licencias

QLC+ es Apache 2.0, y lo añadido por Oasis también. El instalador de Windows lleva las DLL de Qt 6 sin modificar
(LGPL v3; la lista está en `oasis\componentes-msys2.tsv`) y Zadig 2.9 sin modificar (GPL v3; las fuentes están en
https://github.com/pbatard/libwdi/tree/v1.5.1).
