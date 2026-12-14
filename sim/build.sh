#!/bin/bash
# Simulacion GHDL: arranque del Atmos con la ROM de la SD (Hito 1) y tecleo (Hito 2, -gTYPE_AT=190).
# uso: ./build.sh <dir_de_trabajo> <ruta a ula.vhd>
#   luego: cd <dir>; cp ../../../sdcard/ORIC65/ROM/atmos.rom .; ./tb_oric -gFRAMES=200 -gSNAP_EVERY=25
# Con ghdl-llvm (GHDL=ghdl-llvm ./build.sh ...) va unas 15 veces mas rapido que con mcode.
# El Atmos tarda unos 175 fotogramas (3 s simulados) en mostrar "Ready": antes hace el test de RAM.
GHDL=${GHDL:-ghdl}
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
O=$HERE/../CORE/Oric_MiSTer/rtl
V=$HERE/../CORE/vhdl
D=$1; ULA=${2:-$O/ula.vhd}; mkdir -p $D; cd $D
F="--std=08 -O2 -frelaxed -fsynopsys --workdir=. -Wno-hide -Wno-shared -Wno-binding"
for f in $O/T65/T65_Pack.vhd $O/T65/T65_ALU.vhd $O/T65/T65_MCode.vhd $O/T65/T65.vhd $O/m6522.vhd $ULA $O/microdisc.vhd $HERE/models.vhd $O/oricatmos.vhd $V/oric_core.vhd $V/oric_keyb.vhd $HERE/tb_oric.vhd; do
  $GHDL -a $F $f
done
$GHDL -e $F tb_oric
