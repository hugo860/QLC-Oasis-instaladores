#!/usr/bin/env bash
# Copyright (c) 2026 Hugo Miguel Marte Lora
# Licensed under the Apache License, Version 2.0 (http://www.apache.org/licenses/LICENSE-2.0.txt)
#
# Instala QLC+ Oasis en Linux con una sola línea (Terminal):
#
#   curl -fsSL https://raw.githubusercontent.com/hugo860/QLC-Oasis-instaladores/main/instalar.sh | bash
#
# Sirve en Ubuntu 24.04 (y Linux Mint 22, Xubuntu 24.04...) y Debian 13, de 64 bits (amd64).
# Baja de la última versión publicada en github.com/hugo860/QLC-Oasis-instaladores los tres paquetes
# (qlcplus-oasis, oasis-ia y oasis-pasarela), comprueba su SHA-256 y los instala con apt.
# La IA queda encendida (se conecta sola al abrir QLC+ Oasis); la pasarela, apagada.
# Pide la contraseña (sudo) una vez.
set -euo pipefail

BASE="https://github.com/hugo860/QLC-Oasis-instaladores/releases/latest/download"

paso() { printf '\033[36m==> %s\033[0m\n' "$*"; }
error() { printf '\033[31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(uname -m)" = x86_64 ] || error "QLC+ Oasis necesita un Linux de 64 bits (x86_64)."
[ -r /etc/os-release ] || error "No se sabe qué Linux es (falta /etc/os-release)."
. /etc/os-release
CODIGO="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
case "$CODIGO" in
    noble)  DISTRO="ubuntu-24.04" ;;
    trixie) DISTRO="debian-13" ;;
    *) error "Este Linux ($PRETTY_NAME) no está soportado. Use Ubuntu 24.04, Linux Mint 22 o Debian 13." ;;
esac

SUDO=""
if [ "$(id -u)" != 0 ]; then
    command -v sudo >/dev/null || error "Hace falta sudo (o ejecutar como root)."
    SUDO="sudo"
fi
command -v curl >/dev/null || { $SUDO apt-get update -qq && $SUDO apt-get install -y -qq curl; }

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
cd "$DIR"
PAQUETES="qlcplus-oasis_${DISTRO}_amd64.deb oasis-ia_${DISTRO}_all.deb oasis-pasarela_${DISTRO}_amd64.deb"

paso "Bajando QLC+ Oasis para $PRETTY_NAME (unos 12 MB)"
for p in $PAQUETES SHA256SUMS.txt; do
    curl -fsSL --retry 3 -o "$p" "$BASE/$p" || error "No se pudo bajar $p"
done

paso "Comprobando que los archivos bajaron completos (SHA-256)"
for p in $PAQUETES; do
    grep -E "[[:space:]]\*?$p\$" SHA256SUMS.txt | sed 's/ \*/  /' | sha256sum -c --quiet - ||
        error "$p no coincide con su SHA-256 (bajado mal o cambiado). No se instala."
done

paso "Instalando (puede pedir su contraseña)"
$SUDO apt-get update -qq
# shellcheck disable=SC2086
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y $(printf './%s ' $PAQUETES)

# permisos USB (Enttec, uDMX...) para el usuario que instala; vale al volver a entrar en la sesión
if [ -n "$SUDO" ] && getent group plugdev >/dev/null; then
    $SUDO usermod -aG plugdev "$(id -un)" || true
fi

# IA encendida: su permiso (token "oasis-ia") en el archivo de tokens del usuario que abre QLC+ Oasis
# (sudo deja SUDO_USER: oasis-token lo usa) y el servicio en marcha, también tras reiniciar.
# Espera al motor: se conecta sola cuando se abre QLC+ Oasis. La entrada de audio: INSTALAR.md, apartado 7.
IA="apagada"
if [ -n "$SUDO" ] && [ -d /run/systemd/system ]; then
    paso "Encendiendo la IA"
    if $SUDO oasis-token crear --nombre oasis-ia --perfil ia --guardar /etc/oasis/ia.token >/dev/null &&
       $SUDO systemctl enable --now oasis-ia >/dev/null 2>&1; then
        IA="encendida"
    fi
fi

echo
printf '\033[32mQLC+ Oasis está instalado.\033[0m\n'
echo "  - En el menú: \"QLC+ Oasis\" y \"QLC+ Oasis (sin tarjeta gráfica)\"."
echo "  - uDMX y Enttec USB funcionan al enchufarlos (desenchufe y vuelva a enchufar si ya estaban puestos)."
if [ "$IA" = encendida ]; then
    echo "  - IA encendida: se conecta sola al abrir QLC+ Oasis. Para la línea de la mesa, INSTALAR.md apartado 7."
else
    echo "  - IA apagada (sin sudo o sin systemd): se enciende con INSTALAR.md, apartado 7."
fi
echo "  - Teléfono: en la Live, botón \"Conectar teléfono\" (arriba), elija el perfil y escanee el QR."
echo "  - La pasarela (MQTT, HPOS) está apagada; se enciende desde INSTALAR.md, apartado 10."
