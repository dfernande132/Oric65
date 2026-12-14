#!/bin/bash
# Simulacion del sistema entero del Oric65 (Hito 4 en adelante): VHDL + Verilog de MiSTer.
# GHDL no lee Verilog y Verilator no lee VHDL, asi que:
#   1) ghdl synth --out=verilog convierte oric_core (y todo el VHDL que cuelga) a Verilog,
#      dejando psg, keyboard, joystick y los modulos de cinta como cajas negras;
#   2) fix_ghdl_verilog.py corrige dos cosas de GHDL 4.1 (alu_q duplicado en t65 y los
#      nombres de puertos del psg en mayusculas);
#   3) Verilator compila eso con los .v/.sv originales y tb_oric.cpp.
# uso: ./run.sh <dir_trabajo>
#   luego: <dir>/obj_dir/vtb atmos.rom JUEGO.tap <modo 0=Fast 1=Ultra 2=Off> <fotograma_carga> <fotogramas> [cada] [prefijo]
#   ej.:   vtb atmos.rom HERO.tap 0 180 520 40 fast   (Autoload: CLOAD"" solo; el juego sale ~fotograma 500)
# Requiere ghdl >= 4 y verilator >= 5. cassette.v se copia cambiando "=" por "<=" en
# data_start/end_addr (Verilator no admite mezclar asignaciones; el resultado es el mismo).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
O=$HERE/../../CORE/Oric_MiSTer/rtl
V=$HERE/../../CORE/vhdl
D=$1; mkdir -p $D; cd $D
F="--std=08 -frelaxed -fsynopsys --workdir=. -Wno-hide -Wno-shared -Wno-binding"
for f in $O/T65/T65_Pack.vhd $O/T65/T65_ALU.vhd $O/T65/T65_MCode.vhd $O/T65/T65.vhd $O/m6522.vhd $O/ula.vhd $O/microdisc.vhd $O/oricatmos.vhd $V/oric_core.vhd; do
  ghdl -a $F $f
done
ghdl synth $F --out=verilog oric_core > oric_core_syn.v 2> synth.log
python3 $HERE/fix_ghdl_verilog.py oric_core_syn.v
sed 's/data_\(end\|start\)_addr\[\([0-9:]*\)\] = r_tape_data/data_\1_addr[\2] <= r_tape_data/' $O/cassette.v > cassette.v
verilator --cc --exe --build -O3 -j 8 +1364-2005ext+v -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-COMBDLY \
  --top-module oric_core oric_core_syn.v $O/psg.v $O/keyboard.sv $O/joystick.sv cassette.v $O/cas_sig_gen.v \
  $O/cload_patch_rom.v $O/tap_byte_streamer.v $O/tap_segment_loader.v $O/tap_autorun_keys.v $HERE/tb_oric.cpp -o vtb
echo "OK: $D/obj_dir/vtb"
