# Oric65: build en modo batch para MEGA65 R6 (por defecto) o R3.
#   vivado -mode batch -source CORE/build_core.tcl [-tclargs r3]
# Mismo esquema que build_core.tcl de CPC4MEGA65: anade los ficheros del Oric al
# proyecto de la plantilla, sintetiza, implementa y comprueba timing (WNS/WHS).

set_param general.maxThreads 8

# Rutas relativas a este script (como CPC4MEGA65 v1.2): el repositorio puede estar en
# cualquier carpeta. CORE/ es la carpeta de este fichero y la raiz del repo esta encima.
set repo_dir [file normalize [file join [file dirname [info script]] ..]]

set board r6
if {[info exists argv] && [llength $argv] > 0} { set board [string tolower [lindex $argv 0]] }
if {$board ne "r3" && $board ne "r6"} { puts "RESULT=BAD_BOARD $board"; exit 1 }
set BOARD [string toupper $board]
puts "BOARD=$BOARD"
open_project "$repo_dir/CORE/CORE-$BOARD.xpr"

set_property STEPS.SYNTH_DESIGN.TCL.PRE "$repo_dir/CORE/m2m-rom/synth_pre.tcl" [get_runs synth_1]

set oric_dir "$repo_dir/CORE/Oric_MiSTer/rtl"
set core_dir "$repo_dir/CORE/vhdl"

# Fuera del proyecto: el keyboard.vhd de la plantilla (su entidad "keyboard" choca con el
# modulo "keyboard" de keyboard.sv del Oric; el teclado MEGA65 llega en el Hito 2 con otro
# nombre) y el democore, que ya no se instancia.
foreach f [list "$core_dir/keyboard.vhd" \
                "$repo_dir/M2M/vhdl/democore/democore.vhd" \
                "$repo_dir/M2M/vhdl/democore/democore_audio.vhd" \
                "$repo_dir/M2M/vhdl/democore/democore_game.vhd" \
                "$repo_dir/M2M/vhdl/democore/democore_video.vhd" \
                "$repo_dir/M2M/vhdl/democore/vga_controller.vhd"] {
   set ff [get_files -quiet $f]
   if {[llength $ff] > 0} { remove_files $ff }
}

# Oric: lista tomada de files.qip del core original, solo lo que usa el Hito 1.
# Fuera: video.vhd (codigo muerto, nadie lo instancia), rtl/rom/* (las ROMs vienen de la SD),
# pravetz8d_fdc.vhd y rtl/apple2_disk/* (Pravetz fuera), cassette/tap/snap/savestate
# (Hito 4 o descartado), ddram.sv (DDR3 de MiSTer).
# microdisc.vhd entra ya porque oricatmos.vhd nombra la entidad Microdisc (aunque con
# G_MICRODISC = false no se elabora).
# Hito 5: entra wd1793.sv, ya con las declaraciones adelantadas (spt_addr, buff_wr...) y el
# buffer de sector de doble reloj (ver doc/m2m/exceptions.md), y oric_mount_buf.vhd.
add_files -norecurse -fileset sources_1 [list \
    "$oric_dir/T65/T65_Pack.vhd" \
    "$oric_dir/T65/T65_ALU.vhd" \
    "$oric_dir/T65/T65_MCode.vhd" \
    "$oric_dir/T65/T65.vhd" \
    "$oric_dir/m6522.vhd" \
    "$oric_dir/ula.vhd" \
    "$oric_dir/microdisc.vhd" \
    "$oric_dir/wd1793.sv" \
    "$oric_dir/psg.v" \
    "$oric_dir/keyboard.sv" \
    "$oric_dir/joystick.sv" \
    "$oric_dir/cassette.v" \
    "$oric_dir/cas_sig_gen.v" \
    "$oric_dir/cload_patch_rom.v" \
    "$oric_dir/tap_byte_streamer.v" \
    "$oric_dir/tap_segment_loader.v" \
    "$oric_dir/tap_autorun_keys.v" \
    "$oric_dir/oricatmos.vhd" \
    "$core_dir/oric_core.vhd" \
    "$core_dir/oric_keyb.vhd" \
    "$core_dir/tap_loader.vhd" \
    "$core_dir/rom_loader.vhd" \
    "$core_dir/oric_mount_buf.vhd" \
    "$repo_dir/M2M/vhdl/qnice_csr.vhd" \
]
set_property file_type SystemVerilog [get_files "$oric_dir/keyboard.sv"]
set_property file_type SystemVerilog [get_files "$oric_dir/joystick.sv"]
set_property file_type SystemVerilog [get_files "$oric_dir/wd1793.sv"]
set_property file_type {VHDL 2008}   [get_files "$core_dir/oric_mount_buf.vhd"]
set_property file_type Verilog       [get_files "$oric_dir/psg.v"]
set_property file_type {VHDL 2008}   [get_files "$core_dir/oric_core.vhd"]
set_property file_type {VHDL 2008}   [get_files "$core_dir/oric_keyb.vhd"]
set_property file_type {VHDL 2008}   [get_files "$core_dir/tap_loader.vhd"]
set_property file_type {VHDL 2008}   [get_files "$core_dir/rom_loader.vhd"]
set_property file_type {VHDL 2008}   [get_files "$repo_dir/M2M/vhdl/qnice_csr.vhd"]
foreach v {cassette cas_sig_gen cload_patch_rom tap_byte_streamer tap_segment_loader tap_autorun_keys} {
    set_property file_type Verilog [get_files "$oric_dir/$v.v"]
}

update_compile_order -fileset sources_1

reset_run synth_1
launch_runs synth_1 -jobs 8
wait_on_run synth_1

set synth_status [get_property STATUS [get_runs synth_1]]
puts "SYNTH_STATUS=$synth_status"
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    puts "RESULT=SYNTH_FAILED"
    close_project
    exit 1
}

launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
puts "IMPL_STATUS=$impl_status"
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    puts "RESULT=IMPL_FAILED"
    close_project
    exit 1
}

# Comprobacion de timing (leccion M1004 del QL y M2 del CPC): Vivado escribe el bitstream
# aunque haya slack negativo.
open_run impl_1 -name impl_1
set wns [get_property SLACK [get_timing_paths -delay_type max -max_paths 1 -nworst 1]]
set whs [get_property SLACK [get_timing_paths -delay_type min -max_paths 1 -nworst 1]]
puts "TIMING: WNS=$wns ns  WHS=$whs ns"
report_utilization -file "$repo_dir/CORE/utilization_$board.txt"
report_utilization -hierarchical -hierarchical_depth 6 -file "$repo_dir/CORE/utilization_${board}_hier.txt"
if {$wns < 0 || $whs < 0} {
    puts "RESULT=TIMING_FAILED"
    close_project
    exit 1
}

puts "RESULT=BUILD_OK"
close_project
exit 0
