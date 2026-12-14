# Oric65: hook de pre-sintesis. Regenera el firmware Shell de QNICE (m2m-rom.rom).
#
# Copiado de CPC4MEGA65. Vivado corre nativo en Windows, pero qasm/qasm2rom son binarios
# Linux: el reensamblado pasa por WSL (Ubuntu). El "2>&1" evita que exec trate como fallo
# los avisos que el preprocesador escribe en stderr; un codigo de salida distinto de cero
# sigue haciendo fallar el exec.
set cur_dir [pwd]

# Rutas relativas a este script (como CPC4MEGA65 v1.2): Vivado hace "source" de este hook,
# asi que [info script] es su ruta. Si no lo fuera, la comprobacion de fechas de abajo lo
# detecta y no deja pasar un firmware rancio.
set m2m_rom_dir [file normalize [file dirname [info script]]]
set core_vhdl   [file normalize [file join $m2m_rom_dir .. vhdl]]

# Ruta de WSL: "E:/x/y" -> "/mnt/e/x/y".
if {![regexp {^([A-Za-z]):(.*)$} $m2m_rom_dir -> unidad resto]} {
   error "Oric65: no se reconoce la ruta $m2m_rom_dir como ruta de Windows."
}
set m2m_rom_wsl "/mnt/[string tolower $unidad]$resto"

if {[catch {exec wsl.exe -d Ubuntu -- bash -c "cd \"$m2m_rom_wsl\" && ./make_rom.sh 2>&1"} salida]} {
   puts $salida
   error "Oric65: make_rom.sh ha fallado. El firmware QNICE no se ha regenerado."
}
puts $salida

# Se comprueba el RESULTADO, no el proceso (leccion del CPC): un firmware rancio no se ve
# en el timing.
set rom $m2m_rom_dir/m2m-rom.rom
if {![file exists $rom] || [file size $rom] == 0} {
   error "Oric65: $rom no existe o esta vacio. El firmware QNICE no se ha generado."
}
foreach fuente [list $m2m_rom_dir/m2m-rom.asm $core_vhdl/globals.vhd] {
   if {[file mtime $rom] < [file mtime $fuente]} {
      error "Oric65: $rom es anterior a $fuente. El firmware QNICE esta rancio."
   }
}
puts "Oric65: firmware QNICE regenerado y al dia."

cd $cur_dir
