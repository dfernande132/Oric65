#!/bin/bash
# Hito 5: como run.sh pero con el Microdisc (G_MICRODISC = true), wd1793.sv y tb_disk.cpp.
# uso: ./run_disk.sh <dir_trabajo>
#   luego: <dir>/obj_dir/vtbd atmos.rom microdis.rom IMAGEN.dsk <frame_montaje> <fotogramas> [cada] [prefijo]
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
O=$HERE/../../CORE/Oric_MiSTer/rtl
V=$HERE/../../CORE/vhdl
D=$1; mkdir -p $D; cd $D
F="--std=08 -frelaxed -fsynopsys --workdir=. -Wno-hide -Wno-shared -Wno-binding"
for f in $O/T65/T65_Pack.vhd $O/T65/T65_ALU.vhd $O/T65/T65_MCode.vhd $O/T65/T65.vhd $O/m6522.vhd $O/ula.vhd $O/microdisc.vhd $O/oricatmos.vhd $V/oric_core.vhd; do
  ghdl -a $F $f
done
ghdl synth $F -gG_MICRODISC=true --out=verilog oric_core > oric_core_syn.v 2> synth.log
python3 $HERE/fix_ghdl_verilog.py oric_core_syn.v
sed 's/data_\(end\|start\)_addr\[\([0-9:]*\)\] = r_tape_data/data_\1_addr[\2] <= r_tape_data/' $O/cassette.v > cassette.v
verilator --cc --exe --build -O3 -j 8 +1364-2005ext+v -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-COMBDLY \
  --top-module oric_core oric_core_syn.v $O/psg.v $O/keyboard.sv $O/joystick.sv cassette.v $O/cas_sig_gen.v \
  $O/cload_patch_rom.v $O/tap_byte_streamer.v $O/tap_segment_loader.v $O/tap_autorun_keys.v $O/wd1793.sv \
  $HERE/tb_disk.cpp -o vtbd
echo "OK: $D/obj_dir/vtbd"
