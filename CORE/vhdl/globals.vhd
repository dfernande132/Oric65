----------------------------------------------------------------------------------
-- MiSTer2MEGA65 Framework
--
-- Global constants
--
-- MiSTer2MEGA65 done by sy2002 and MJoergen in 2022 and licensed under GPL v3
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.qnice_tools.all;
use work.video_modes_pkg.all;

package globals is

----------------------------------------------------------------------------------------------------------
-- QNICE Firmware
----------------------------------------------------------------------------------------------------------

-- QNICE Firmware: Use the regular QNICE "operating system" called "Monitor" while developing and
-- debugging the firmware/ROM itself. If you are using the M2M ROM (the "Shell") as provided by the
-- framework, then always use the release version of the M2M firmware: QNICE_FIRMWARE_M2M
--
-- Hint: You need to run QNICE/tools/make-toolchain.sh to obtain "monitor.rom" and
-- you need to run CORE/m2m-rom/make_rom.sh to obtain the .rom file
constant QNICE_FIRMWARE_MONITOR   : string  := "../../../M2M/QNICE/monitor/monitor.rom";    -- debug/development
constant QNICE_FIRMWARE_M2M       : string  := "../../../CORE/m2m-rom/m2m-rom.rom";         -- release

-- Select firmware here
constant QNICE_FIRMWARE           : string  := QNICE_FIRMWARE_M2M;

----------------------------------------------------------------------------------------------------------
-- Clock Speed(s)
--
-- Important: Make sure that you use very exact numbers - down to the actual Hertz - because some cores
-- rely on these exact numbers. By default M2M supports one core clock speed. In case you need more,
-- then add all the clocks speeds here by adding more constants.
----------------------------------------------------------------------------------------------------------

-- @TODO: Your core's clock speed
constant CORE_CLK_SPEED       : natural := 24_000_000;   -- Oric65: clk_sys del Oric (24 MHz)

-- System clock speed (crystal that is driving the FPGA) and QNICE clock speed
-- !!! Do not touch !!!
constant BOARD_CLK_SPEED      : natural := 100_000_000;
constant QNICE_CLK_SPEED      : natural := 50_000_000;   -- a change here has dependencies in qnice_globals.vhd

----------------------------------------------------------------------------------------------------------
-- Video Mode
----------------------------------------------------------------------------------------------------------

-- Rendering constants (in pixels)
--    VGA_*   size of the core's target output post scandoubler
--    If in doubt, use twice the values found in this link:
--    https://mister-devel.github.io/MkDocs_MiSTer/advanced/nativeres/#arcade-core-default-native-resolutions
-- Oric65: lienzo REAL del camino analogico = 2x el nativo del Oric (240x224 activos:
-- lCTR_H 1..40 = 40 us, lCTR_V < 224), muestreado a 24 MHz con video_ce_ovl = '1'.
-- Debe ser >= VGA_DX x VGA_DY: vga_recover_counters congela x/y en el borrado y, si el
-- lienzo real es menor, el OSM se pinta en los porticos (rayas y tinte amarillo en VGA).
-- Con 480 ademas hdmi_shift = H_PIXELS - VGA_DX nunca es negativo (modo 640x480).
-- OSD resultante: 30 x 28 caracteres.
constant VGA_DX               : natural := 480;
constant VGA_DY               : natural := 448;

-- Optional analog VGA Standard-mode sync reshaping.
-- Keep this OFF unless the core's scandoubled timing needs different sync
-- pulse widths or polarities for reliable PC-VGA monitor classification.
-- Example using the canonical 640x480@60 pulse profile when video_clk equals
-- CORE_CLK_SPEED:
-- constant VGA_STD_SYNC : vga_sync_reshaper_cfg_t :=
--    make_vga_sync_reshaper_cfg(C_VGA_SYNC_DMT_640X480_60, CORE_CLK_SPEED);
constant VGA_STD_SYNC         : vga_sync_reshaper_cfg_t := C_VGA_SYNC_RESHAPER_OFF;

-- Optional digital HDMI output fitting. UNCROPPED is selected while the
-- core's qnice_zoom_crop_o signal is low; CROPPED is selected while it is
-- high. The aspect presets describe the intended physical picture shape, so
-- M2M also handles HDMI modes with non-square encoded pixels correctly.
-- qnice_hdmi_view_size_o optionally selects one of four rational size
-- fractions for the cropped fit; its binary value indexes slots 0 through 3.
-- Every slot defaults to full size. Example:
-- constant HDMI_VIEW : hdmi_view_cfg_t :=
--    make_hdmi_view_cfg(
--       C_HDMI_FIT_LEGACY,
--       C_HDMI_FIT_10_9,
--       (0 => C_HDMI_SCALE_FULL,
--        1 => make_hdmi_scale(4, 5),
--        2 => make_hdmi_scale(9, 14),
--        3 => C_HDMI_SCALE_FULL));
-- Oric65 V0.9.3: imagen 4:3 en todos los modos HDMI. El modo normal deja un margen
-- de 1/32 por lado (escala 15/16) para que el overscan de monitores/TV no se coma
-- medio caracter arriba y abajo (720p, 576p). Zoom-in = 4:3 a altura completa.
-- mega65.vhd fija qnice_zoom_crop_o = '1' y elige el tamano con qnice_hdmi_view_size_o.
constant HDMI_VIEW            : hdmi_view_cfg_t :=
   make_hdmi_view_cfg(
      C_HDMI_FIT_4_3,
      C_HDMI_FIT_4_3,
      (0 => make_hdmi_scale(15, 16),
       1 => C_HDMI_SCALE_FULL,
       2 => make_hdmi_scale(15, 16),
       3 => C_HDMI_SCALE_FULL));

--    FONT_*  size of one OSM character
constant FONT_FILE            : string  := "../font/Anikki-16x16-m2m.rom";
constant FONT_DX              : natural := 16;
constant FONT_DY              : natural := 16;

-- Constants for the OSM screen memory
constant CHARS_DX             : natural := VGA_DX / FONT_DX;
constant CHARS_DY             : natural := VGA_DY / FONT_DY;
constant CHAR_MEM_SIZE        : natural := CHARS_DX * CHARS_DY;
constant VRAM_ADDR_WIDTH      : natural := f_log2(CHAR_MEM_SIZE);

----------------------------------------------------------------------------------------------------------
-- HyperRAM memory map (in units of 4kW)
----------------------------------------------------------------------------------------------------------

constant C_HMAP_M2M           : std_logic_vector(15 downto 0) := x"0000";     -- Reserved for the M2M framework
constant C_HMAP_DEMO          : std_logic_vector(15 downto 0) := x"0200";     -- Start address reserved for core
-- Oric65 Hito 5: imagenes de disco. Desde MFM_DISK, 2 MB cada una = 256 ventanas de 4 kW. B va justo
-- detras de A (oric_mount_buf.vhd suma 0x100000 palabras). Ocupan x"0200" .. x"03FF" (fin de la HyperRAM).
constant C_HMAP_DISK_A        : std_logic_vector(15 downto 0) := x"0200";

----------------------------------------------------------------------------------------------------------
-- Virtual Drive Management System
----------------------------------------------------------------------------------------------------------

-- Oric65: dispositivos QNICE propios del core
constant C_DEV_ORIC_ROM_ATMOS : std_logic_vector(15 downto 0) := x"0100";     -- ROM del Atmos (BASIC 1.1), 16 KiB
constant C_DEV_ORIC_TAP       : std_logic_vector(15 downto 0) := x"0101";     -- Hito 4: fichero .TAP (cache de 160 KiB + CSR)
constant C_DEV_ORIC_VDRIVES   : std_logic_vector(15 downto 0) := x"0102";     -- Hito 5: vdrives.vhd
constant C_DEV_ORIC_MOUNT_A   : std_logic_vector(15 downto 0) := x"0103";     -- Hito 5: imagen de la unidad A (HyperRAM)
constant C_DEV_ORIC_MOUNT_B   : std_logic_vector(15 downto 0) := x"0104";     -- Hito 5: imagen de la unidad B (HyperRAM)
constant C_DEV_ORIC_ROM_MD    : std_logic_vector(15 downto 0) := x"0105";     -- Hito 5: ROM del Microdisc, 8 KiB
constant C_DEV_ORIC_ROM_ORIC1 : std_logic_vector(15 downto 0) := x"0106";     -- Hito 6: ROM del Oric-1 (BASIC 1.0), 16 KiB, opcional
constant C_DEV_ORIC_ROM_ALT   : std_logic_vector(15 downto 0) := x"0107";     -- Hito 6: ROM alternativa (menu, con CSR), 16 KiB

-- Virtual drive management system (handled by vdrives.vhd and the firmware)
-- If you are not using virtual drives, make sure that:
--    C_VDNUM        is 0
--    C_VD_DEVICE    is x"EEEE"
--    C_VD_BUFFER    is (x"EEEE", x"EEEE")
-- Otherwise make sure that you wire C_VD_DEVICE in the qnice_ramrom_devices process and that you
-- have as many appropriately sized RAM buffers for disk images as you have drives
type vd_buf_array is array(natural range <>) of std_logic_vector;
-- Oric65 Hito 5: dos unidades (A y B) del Microdisc
constant C_VDNUM              : natural := 2;
constant C_VD_DEVICE          : std_logic_vector(15 downto 0) := C_DEV_ORIC_VDRIVES;
constant C_VD_BUFFER          : vd_buf_array := (C_DEV_ORIC_MOUNT_A, C_DEV_ORIC_MOUNT_B, x"EEEE");

----------------------------------------------------------------------------------------------------------
-- System for handling simulated cartridges and ROM loaders
----------------------------------------------------------------------------------------------------------

type crtrom_buf_array is array(natural range<>) of std_logic_vector;
constant ENDSTR : character := character'val(0);

-- Cartridges and ROMs can be stored into QNICE devices, HyperRAM and SDRAM
constant C_CRTROMTYPE_DEVICE     : std_logic_vector(15 downto 0) := x"0000";
constant C_CRTROMTYPE_HYPERRAM   : std_logic_vector(15 downto 0) := x"0001";
constant C_CRTROMTYPE_SDRAM      : std_logic_vector(15 downto 0) := x"0002";           -- @TODO/RESERVED for future R4 boards

-- Types of automatically loaded ROMs:
-- If a mandatory file is missing, then the core outputs the missing file and goes fatal
constant C_CRTROMTYPE_MANDATORY  : std_logic_vector(15 downto 0) := x"0003";
constant C_CRTROMTYPE_OPTIONAL   : std_logic_vector(15 downto 0) := x"0004";


-- Manually loadable ROMs and cartridges as defined in config.vhd
-- If you are not using this, then make sure that:
--    C_CRTROM_MAN_NUM    is 0
--    C_CRTROMS_MAN       is (x"EEEE", x"EEEE", x"EEEE")
-- Each entry of the array consists of two constants:
--    1) Type of CRT or ROM: Load to a QNICE device, load into HyperRAM, load into SDRAM
--    2) If (1) = QNICE device, then this is the device ID
--       else it is a 4k window in HyperRAM or in SDRAM
-- In case we are loading to a QNICE device, then the control and status register is located at the 4k window 0xFFFF.
-- @TODO: See @TODO for more details about the control and status register
-- Oric65 Hito 4: el .TAP se carga como "ROM manual" (OPTM_G_LOAD_ROM en config.vhd)
-- Hito 6: segunda entrada = "Custom ROM" del menu. El orden es el de las lineas OPTM_G_LOAD_ROM
-- de config.vhd (primero la del TAP, luego la de la ROM).
constant C_CRTROMS_MAN_NUM       : natural := 2;                                       -- amount of manually loadable ROMs and carts; maximum is 16
constant C_CRTROMS_MAN           : crtrom_buf_array := ( C_CRTROMTYPE_DEVICE, C_DEV_ORIC_TAP,
                                                         C_CRTROMTYPE_DEVICE, C_DEV_ORIC_ROM_ALT,
                                                         x"EEEE");                     -- Always finish the array using x"EEEE"

-- Automatically loaded ROMs: These ROMs are loaded before the core starts
--
-- Works similar to manually loadable ROMs and cartridges and each line item has two additional parameters:
--    1) and 2) see above
--    3) Mandatory or optional ROM
--    4) Start address of ROM file name within C_CRTROM_AUTO_NAMES
-- If you are not using this, then make sure that:
--    C_CRTROMS_AUTO_NUM  is 0
--    C_CRTROMS_AUTO      is (x"EEEE", x"EEEE", x"EEEE", x"EEEE", x"EEEE")
-- How to pass the filenames of the ROMs to the framework:
--    C_CRTROMS_AUTO_NAMES is a concatenation of all filenames (see config.vhd's WHS_DATA for an example of how to concatenate)
--    The start addresses of the filename can be determined similarly to how it is done in config.vhd's HELP_x_START
--    using a concatenated addition and VHDL's string length operator.
--    IMPORTANT: a) The framework is not doing any consistency or error check when it comes to C_CRTROMS_AUTO_NAMES, so you
--                  need to be extra careful that the string itself plus the start position of the namex are correct.
--               b) Don't forget to zero-terminate each of your substrings of C_CRTROMS_AUTO_NAMES by adding "& ENDSTR;"
--               c) Don't forget to finish the C_CRTROMS_AUTO array with x"EEEE"

-- M2M framework constants
-- Oric65: ROMs cargadas desde la SD al arrancar (decision de Dani, 2026-12-09).
-- Carpeta ORIC65/ROM/ de la SD. El nombre no distingue mayusculas (QNICE FAT32).
constant ORIC_ROM_ATMOS          : string := "/oric65/rom/atmos.rom" & ENDSTR;
constant ORIC_ROM_MD             : string := "/oric65/rom/microdis.rom" & ENDSTR;   -- Hito 5
constant ORIC_ROM_ORIC1          : string := "/oric65/rom/oric1.rom" & ENDSTR;      -- Hito 6 (opcional)

constant C_CRTROMS_AUTO_NUM      : natural := 3;
constant C_CRTROMS_AUTO_NAMES    : string  := ORIC_ROM_ATMOS & ORIC_ROM_MD & ORIC_ROM_ORIC1;
constant C_CRTROMS_AUTO          : crtrom_buf_array := (
   C_CRTROMTYPE_DEVICE, C_DEV_ORIC_ROM_ATMOS, C_CRTROMTYPE_MANDATORY, x"0000",
   C_CRTROMTYPE_DEVICE, C_DEV_ORIC_ROM_MD,    C_CRTROMTYPE_MANDATORY,
   std_logic_vector(to_unsigned(ORIC_ROM_ATMOS'length, 16)),
   C_CRTROMTYPE_DEVICE, C_DEV_ORIC_ROM_ORIC1, C_CRTROMTYPE_OPTIONAL,
   std_logic_vector(to_unsigned(ORIC_ROM_ATMOS'length + ORIC_ROM_MD'length, 16)),
   x"EEEE");                                                                           -- Always finish the array using x"EEEE"                     -- Always finish the array using x"EEEE"

----------------------------------------------------------------------------------------------------------
-- Audio filters
--
-- If you use audio filters, then you need to copy the correct values from the MiSTer core
-- that you are porting: sys/sys_top.v
----------------------------------------------------------------------------------------------------------

-- Sample values from the C64: @TODO: Adjust to your needs
constant audio_flt_rate : std_logic_vector(31 downto 0) := std_logic_vector(to_signed(7056000, 32));
constant audio_cx       : std_logic_vector(39 downto 0) := std_logic_vector(to_signed(4258969, 40));
constant audio_cx0      : std_logic_vector( 7 downto 0) := std_logic_vector(to_signed(3, 8));
constant audio_cx1      : std_logic_vector( 7 downto 0) := std_logic_vector(to_signed(3, 8));  -- Oric65: 3 como acx1 de sys_top.v de MiSTer
constant audio_cx2      : std_logic_vector( 7 downto 0) := std_logic_vector(to_signed(1, 8));
constant audio_cy0      : std_logic_vector(23 downto 0) := std_logic_vector(to_signed(-6216759, 24));
constant audio_cy1      : std_logic_vector(23 downto 0) := std_logic_vector(to_signed( 6143386, 24));
constant audio_cy2      : std_logic_vector(23 downto 0) := std_logic_vector(to_signed(-2023767, 24));
constant audio_att      : std_logic_vector( 4 downto 0) := "00000";
constant audio_mix      : std_logic_vector( 1 downto 0) := "00"; -- 0 - no mix, 1 - 25%, 2 - 50%, 3 - 100% (mono)

end package globals;
