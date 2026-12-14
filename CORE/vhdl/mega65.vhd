----------------------------------------------------------------------------------
-- MiSTer2MEGA65 Framework
--
-- MEGA65 main file that contains the whole machine
--
-- MiSTer2MEGA65 done by sy2002 and MJoergen in 2022 and licensed under GPL v3
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.globals.all;
use work.types_pkg.all;
use work.video_modes_pkg.all;
use work.vdrives_pkg.all;

library xpm;
use xpm.vcomponents.all;

entity MEGA65_Core is
generic (
   G_BOARD : string                                         -- Which platform are we running on.
);
port (
   --------------------------------------------------------------------------------------------------------
   -- QNICE Clock Domain
   --------------------------------------------------------------------------------------------------------

   -- Get QNICE clock from the framework: for the vdrives as well as for RAMs and ROMs
   qnice_clk_i             : in  std_logic;
   qnice_rst_i             : in  std_logic;

   -- Video and audio mode control
   qnice_dvi_o             : out std_logic;              -- 0=HDMI (with sound), 1=DVI (no sound)
   qnice_video_mode_o      : out video_mode_type;        -- Defined in video_modes_pkg.vhd
   qnice_osm_cfg_scaling_o : out std_logic_vector(8 downto 0);
   qnice_scandoubler_o     : out std_logic;              -- 0 = no scandoubler, 1 = scandoubler
   qnice_audio_mute_o      : out std_logic;
   qnice_audio_filter_o    : out std_logic;
   qnice_zoom_crop_o       : out std_logic;
   qnice_hdmi_view_size_o  : out std_logic_vector(1 downto 0) := (others => '0');
   qnice_ascal_mode_o      : out std_logic_vector(1 downto 0);
   qnice_ascal_polyphase_o : out std_logic;
   qnice_ascal_triplebuf_o : out std_logic;
   qnice_retro15kHz_o      : out std_logic;              -- 0 = normal frequency, 1 = retro 15 kHz frequency
   qnice_csync_o           : out std_logic;              -- 0 = normal HS/VS, 1 = Composite Sync  

   -- Flip joystick ports
   qnice_flip_joyports_o   : out std_logic;

   -- On-Screen-Menu selections
   qnice_osm_control_i     : in  std_logic_vector(255 downto 0);

   -- QNICE general purpose register
   qnice_gp_reg_i          : in  std_logic_vector(255 downto 0);

   -- Core-specific devices
   qnice_dev_id_i          : in  std_logic_vector(15 downto 0);
   qnice_dev_addr_i        : in  std_logic_vector(27 downto 0);
   qnice_dev_data_i        : in  std_logic_vector(15 downto 0);
   qnice_dev_data_o        : out std_logic_vector(15 downto 0);
   qnice_dev_ce_i          : in  std_logic;
   qnice_dev_we_i          : in  std_logic;
   qnice_dev_wait_o        : out std_logic;

   --------------------------------------------------------------------------------------------------------
   -- HyperRAM Clock Domain
   --------------------------------------------------------------------------------------------------------

   hr_clk_i                : in  std_logic;
   hr_rst_i                : in  std_logic;
   hr_core_write_o         : out std_logic;
   hr_core_read_o          : out std_logic;
   hr_core_address_o       : out std_logic_vector(31 downto 0);
   hr_core_writedata_o     : out std_logic_vector(15 downto 0);
   hr_core_byteenable_o    : out std_logic_vector( 1 downto 0);
   hr_core_burstcount_o    : out std_logic_vector( 7 downto 0);
   hr_core_readdata_i      : in  std_logic_vector(15 downto 0);
   hr_core_readdatavalid_i : in  std_logic;
   hr_core_waitrequest_i   : in  std_logic;
   hr_high_i               : in  std_logic;  -- Core is too fast
   hr_low_i                : in  std_logic;  -- Core is too slow

   --------------------------------------------------------------------------------------------------------
   -- Video Clock Domain
   --------------------------------------------------------------------------------------------------------

   video_clk_o             : out std_logic;
   video_rst_o             : out std_logic;
   video_ce_o              : out std_logic;
   video_ce_ovl_o          : out std_logic;
   video_red_o             : out std_logic_vector(7 downto 0);
   video_green_o           : out std_logic_vector(7 downto 0);
   video_blue_o            : out std_logic_vector(7 downto 0);
   video_vs_o              : out std_logic;
   video_hs_o              : out std_logic;
   video_hblank_o          : out std_logic;
   video_vblank_o          : out std_logic;

   --------------------------------------------------------------------------------------------------------
   -- Core Clock Domain
   --------------------------------------------------------------------------------------------------------

   clk_i                   : in  std_logic;              -- 100 MHz clock

   -- Share clock and reset with the framework
   main_clk_o              : out std_logic;              -- CORE's 54 MHz clock
   main_rst_o              : out std_logic;              -- CORE's reset, synchronized

   -- M2M's reset manager provides 2 signals:
   --    m2m:   Reset the whole machine: Core and Framework
   --    core:  Only reset the core
   main_reset_m2m_i        : in  std_logic;
   main_reset_core_i       : in  std_logic;

   main_pause_core_i       : in  std_logic;

   -- On-Screen-Menu selections
   main_osm_control_i      : in  std_logic_vector(255 downto 0);

   -- QNICE general purpose register converted to main clock domain
   main_qnice_gp_reg_i     : in  std_logic_vector(255 downto 0);

   -- Audio output (Signed PCM)
   main_audio_left_o       : out signed(15 downto 0);
   main_audio_right_o      : out signed(15 downto 0);

   -- M2M Keyboard interface (incl. power led and drive led)
   main_kb_key_num_i       : in  integer range 0 to 79;  -- cycles through all MEGA65 keys
   main_kb_key_pressed_n_i : in  std_logic;              -- low active: debounced feedback: is kb_key_num_i pressed right now?
   main_power_led_o        : out std_logic;
   main_power_led_col_o    : out std_logic_vector(23 downto 0);
   main_drive_led_o        : out std_logic;
   main_drive_led_col_o    : out std_logic_vector(23 downto 0);

   -- Joysticks and paddles input
   main_joy_1_up_n_i       : in  std_logic;
   main_joy_1_down_n_i     : in  std_logic;
   main_joy_1_left_n_i     : in  std_logic;
   main_joy_1_right_n_i    : in  std_logic;
   main_joy_1_fire_n_i     : in  std_logic;
   main_joy_1_up_n_o       : out std_logic;
   main_joy_1_down_n_o     : out std_logic;
   main_joy_1_left_n_o     : out std_logic;
   main_joy_1_right_n_o    : out std_logic;
   main_joy_1_fire_n_o     : out std_logic;
   main_joy_2_up_n_i       : in  std_logic;
   main_joy_2_down_n_i     : in  std_logic;
   main_joy_2_left_n_i     : in  std_logic;
   main_joy_2_right_n_i    : in  std_logic;
   main_joy_2_fire_n_i     : in  std_logic;
   main_joy_2_up_n_o       : out std_logic;
   main_joy_2_down_n_o     : out std_logic;
   main_joy_2_left_n_o     : out std_logic;
   main_joy_2_right_n_o    : out std_logic;
   main_joy_2_fire_n_o     : out std_logic;

   main_pot1_x_i           : in  std_logic_vector(7 downto 0);
   main_pot1_y_i           : in  std_logic_vector(7 downto 0);
   main_pot2_x_i           : in  std_logic_vector(7 downto 0);
   main_pot2_y_i           : in  std_logic_vector(7 downto 0);
   main_rtc_i              : in  std_logic_vector(64 downto 0);

   -- CBM-488/IEC serial port
   iec_reset_n_o           : out std_logic;
   iec_atn_n_o             : out std_logic;
   iec_clk_en_o            : out std_logic;
   iec_clk_n_i             : in  std_logic;
   iec_clk_n_o             : out std_logic;
   iec_data_en_o           : out std_logic;
   iec_data_n_i            : in  std_logic;
   iec_data_n_o            : out std_logic;
   iec_srq_en_o            : out std_logic;
   iec_srq_n_i             : in  std_logic;
   iec_srq_n_o             : out std_logic;

   -- C64 Expansion Port (aka Cartridge Port)
   cart_en_o               : out std_logic;  -- Enable port, active high
   cart_phi2_o             : out std_logic;
   cart_dotclock_o         : out std_logic;
   cart_dma_i              : in  std_logic;
   cart_reset_oe_o         : out std_logic;
   cart_reset_i            : in  std_logic;
   cart_reset_o            : out std_logic;
   cart_game_oe_o          : out std_logic;
   cart_game_i             : in  std_logic;
   cart_game_o             : out std_logic;
   cart_exrom_oe_o         : out std_logic;
   cart_exrom_i            : in  std_logic;
   cart_exrom_o            : out std_logic;
   cart_nmi_oe_o           : out std_logic;
   cart_nmi_i              : in  std_logic;
   cart_nmi_o              : out std_logic;
   cart_irq_oe_o           : out std_logic;
   cart_irq_i              : in  std_logic;
   cart_irq_o              : out std_logic;
   cart_roml_oe_o          : out std_logic;
   cart_roml_i             : in  std_logic;
   cart_roml_o             : out std_logic;
   cart_romh_oe_o          : out std_logic;
   cart_romh_i             : in  std_logic;
   cart_romh_o             : out std_logic;
   cart_ctrl_oe_o          : out std_logic; -- 0 : tristate (i.e. input), 1 : output
   cart_ba_i               : in  std_logic;
   cart_rw_i               : in  std_logic;
   cart_io1_i              : in  std_logic;
   cart_io2_i              : in  std_logic;
   cart_ba_o               : out std_logic;
   cart_rw_o               : out std_logic;
   cart_io1_o              : out std_logic;
   cart_io2_o              : out std_logic;
   cart_addr_oe_o          : out std_logic; -- 0 : tristate (i.e. input), 1 : output
   cart_a_i                : in  unsigned(15 downto 0);
   cart_a_o                : out unsigned(15 downto 0);
   cart_data_oe_o          : out std_logic; -- 0 : tristate (i.e. input), 1 : output
   cart_d_i                : in  unsigned( 7 downto 0);
   cart_d_o                : out unsigned( 7 downto 0)
);
end entity MEGA65_Core;

architecture synthesis of MEGA65_Core is

---------------------------------------------------------------------------------------------
-- Clocks and active high reset signals for each clock domain
---------------------------------------------------------------------------------------------

signal main_clk               : std_logic;               -- Core main clock
signal main_rst               : std_logic;

---------------------------------------------------------------------------------------------
-- main_clk (MiSTer core's clock)
---------------------------------------------------------------------------------------------

---------------------------------------------------------------------------------------------
-- qnice_clk
---------------------------------------------------------------------------------------------

---------------------------------------------------------------------------------------------
-- Democore & example stuff: Delete before starting to port your own core
---------------------------------------------------------------------------------------------

-- Oric65: lineas del menu (config.vhd, OPTM_ITEMS). OJO: son numeros de linea; si se
-- anade o quita una linea en config.vhd hay que revisarlas TODAS.
-- Hito 6: menu reordenado (generado con sim/menu_h6.py)
constant C_MENU_MODEL_ATMOS     : natural := 9;
constant C_MENU_MODEL_ORIC1     : natural := 10;
constant C_MENU_FDD_AUTO        : natural := 14;
constant C_MENU_FDD_OFF         : natural := 15;
constant C_MENU_FDD_ON          : natural := 16;
constant C_MENU_TAPE_FAST       : natural := 22;
constant C_MENU_TAPE_ULTRA      : natural := 23;
constant C_MENU_TAPE_OFF        : natural := 24;
constant C_MENU_TAPE_AUTOLOAD   : natural := 26;
constant C_MENU_TAPE_NAMED_RW   : natural := 27;
constant C_MENU_TAPE_REWIND     : natural := 28;
constant C_MENU_TAPE_SND_MUTE   : natural := 30;
constant C_MENU_TAPE_SND_LOW    : natural := 31;
constant C_MENU_TAPE_SND_HIGH   : natural := 32;
constant C_MENU_DISK_AUTOBOOT   : natural := 38;
constant C_MENU_DISK_WP_A       : natural := 39;
constant C_MENU_DISK_WP_B       : natural := 40;
constant C_MENU_JOY_NONE        : natural := 46;
constant C_MENU_JOY_PASE        : natural := 47;
constant C_MENU_JOY_IJK         : natural := 48;
constant C_MENU_JOY_KEYS        : natural := 49;   -- H6002
constant C_MENU_JOY_SWAP        : natural := 50;
constant C_MENU_AUDIO_MONO      : natural := 56;
constant C_MENU_AUDIO_ABC       : natural := 57;
constant C_MENU_AUDIO_ACB       : natural := 58;
constant C_MENU_IMPROVE_AUDIO   : natural := 60;
constant C_MENU_HDMI_720P_50    : natural := 66;
constant C_MENU_HDMI_576P_50    : natural := 67;
constant C_MENU_HDMI_640_60     : natural := 68;
constant C_MENU_CRT_EMULATION   : natural := 70;
constant C_MENU_HDMI_ZOOM       : natural := 71;
constant C_MENU_VGA_STD         : natural := 73;
constant C_MENU_VGA_15KHZ       : natural := 74;
constant C_MENU_VGA_15KHZ_CS    : natural := 75;

-- Main clock domain: opciones del menu para el Oric
signal main_audio_mode        : std_logic_vector(1 downto 0);
signal main_tape_mode         : std_logic_vector(1 downto 0);
signal main_tape_vol          : std_logic_vector(1 downto 0);
signal main_tape_motor        : std_logic;
-- Hito 5: disquetes
signal main_img_mounted       : std_logic_vector(1 downto 0);
signal main_img_readonly      : std_logic;
signal main_img_size          : std_logic_vector(31 downto 0);
signal main_cache_dirty       : std_logic_vector(1 downto 0);
signal main_fdd_led           : std_logic;
-- Hito 6
signal main_fdd_mode          : std_logic_vector(1 downto 0);
signal main_joy_adapter       : std_logic_vector(1 downto 0);

-- QNICE clock domain
-- Oric65: ROMs cargadas por QNICE desde la SD
signal qnice_rom_atmos_we     : std_logic;
signal qnice_rom_atmos_data   : std_logic_vector(7 downto 0);
-- Oric65 Hito 4: cinta
signal qnice_tap_ce           : std_logic;
signal qnice_tap_we           : std_logic;
signal qnice_tap_data         : std_logic_vector(15 downto 0);
signal qnice_tap_wait         : std_logic;
signal qnice_tap_cache_we     : std_logic;
signal qnice_tap_cache_addr   : std_logic_vector(17 downto 0);
signal qnice_tap_cache_wdata  : std_logic_vector(7 downto 0);
signal qnice_tap_cache_rdata  : std_logic_vector(7 downto 0);
signal qnice_tape_ready       : std_logic;
signal qnice_tape_end         : std_logic_vector(17 downto 0);
-- Oric65 Hito 5: ROM del Microdisc, vdrives y buffers de imagen en HyperRAM
signal qnice_rom_md_we        : std_logic;
signal qnice_rom_md_data      : std_logic_vector(7 downto 0);
-- Oric65 Hito 6: ROM del Oric-1 y ROM alternativa
signal qnice_rom_oric1_we     : std_logic;
signal qnice_rom_oric1_data   : std_logic_vector(7 downto 0);
signal qnice_alt_ce           : std_logic;
signal qnice_alt_we           : std_logic;
signal qnice_alt_data         : std_logic_vector(15 downto 0);
signal qnice_alt_wait         : std_logic;
signal qnice_alt_rom_we       : std_logic;
signal qnice_alt_rom_addr     : std_logic_vector(13 downto 0);
signal qnice_alt_rom_wdata    : std_logic_vector(7 downto 0);
signal qnice_alt_rom_rdata    : std_logic_vector(7 downto 0);
signal qnice_alt_ready        : std_logic;
signal qnice_vd_ce            : std_logic;
signal qnice_vd_we            : std_logic;
signal qnice_vd_data          : std_logic_vector(15 downto 0);
signal qnice_mnt_ce           : std_logic;
signal qnice_mnt_we           : std_logic;
signal qnice_mnt_drive        : std_logic;
signal qnice_mnt_data         : std_logic_vector(15 downto 0);
signal qnice_mnt_wait         : std_logic;
signal qnice_sd_lba0          : std_logic_vector(31 downto 0);
signal qnice_sd_lba1          : std_logic_vector(31 downto 0);
signal qnice_sd_rd            : std_logic_vector(1 downto 0);
signal qnice_sd_wr            : std_logic_vector(1 downto 0);
signal qnice_sd_ack           : vd_std_array(1 downto 0);
signal qnice_sd_buff_addr     : std_logic_vector(13 downto 0);
signal qnice_sd_buff_dout     : std_logic_vector(7 downto 0);
signal qnice_sd_buff_wr       : std_logic;
signal qnice_sd_din0          : std_logic_vector(7 downto 0);
signal qnice_sd_din1          : std_logic_vector(7 downto 0);

begin

   -- Oric65 Hito 5: la HyperRAM del core la usa solo oric_mount_buf (buffers de disco)

   -- Tristate all expansion port drivers that we can directly control
   -- @TODO: As soon as we support modules that can act as busmaster, we need to become more flexible here
   cart_ctrl_oe_o       <= '0';
   cart_addr_oe_o       <= '0';
   cart_data_oe_o       <= '0';

   -- Due to a bug in the R5/R6 boards, the cartridge port needs to be enabled for joystick port 2 to work 
   cart_en_o            <= '1';

   cart_reset_oe_o      <= '0';
   cart_game_oe_o       <= '0';
   cart_exrom_oe_o      <= '0';
   cart_nmi_oe_o        <= '0';
   cart_irq_oe_o        <= '0';
   cart_roml_oe_o       <= '0';
   cart_romh_oe_o       <= '0';

   -- Default values for all signals
   cart_phi2_o          <= '0';
   cart_reset_o         <= '1';
   cart_dotclock_o      <= '0';
   cart_game_o          <= '1';
   cart_exrom_o         <= '1';
   cart_nmi_o           <= '1';
   cart_irq_o           <= '1';
   cart_roml_o          <= '0';
   cart_romh_o          <= '0';
   cart_ba_o            <= '0';
   cart_rw_o            <= '0';
   cart_io1_o           <= '0';
   cart_io2_o           <= '0';
   cart_a_o             <= (others => '0');
   cart_d_o             <= (others => '0');

   main_joy_1_up_n_o    <= '1';
   main_joy_1_down_n_o  <= '1';
   main_joy_1_left_n_o  <= '1';
   main_joy_1_right_n_o <= '1';
   main_joy_1_fire_n_o  <= '1';
   main_joy_2_up_n_o    <= '1';
   main_joy_2_down_n_o  <= '1';
   main_joy_2_left_n_o  <= '1';
   main_joy_2_right_n_o <= '1';
   main_joy_2_fire_n_o  <= '1';


   -- MMCME2_ADV clock generators:
   --   Oric65:               24 MHz
   clk_gen : entity work.clk
      port map (
         sys_clk_i         => clk_i,           -- expects 100 MHz
         main_clk_o        => main_clk,        -- CORE's 24 MHz clock
         main_rst_o        => main_rst         -- CORE's reset, synchronized
      ); -- clk_gen

   main_clk_o  <= main_clk;
   main_rst_o  <= main_rst;
   video_clk_o <= main_clk;
   video_rst_o <= main_rst;

   ---------------------------------------------------------------------------------------------
   -- main_clk (MiSTer core's clock)
   ---------------------------------------------------------------------------------------------

   -- MEGA65's power led: By default, it is on and glows green when the MEGA65 is powered on.
   -- We switch it to blue when a long reset is detected and as long as the user keeps pressing the preset button
   main_power_led_o     <= '1';
   main_power_led_col_o <= x"0000FF" when main_reset_m2m_i else x"00FF00";

   -- main.vhd contains the actual MiSTer core
   i_main : entity work.main
      generic map (
         G_VDNUM              => C_VDNUM
      )
      port map (
         clk_main_i           => main_clk,
         reset_soft_i         => main_reset_core_i,
         reset_hard_i         => main_reset_m2m_i,
         pause_i              => main_pause_core_i,

         clk_main_speed_i     => CORE_CLK_SPEED,

         -- Oric65: carga de ROMs desde la SD (puerto QNICE de las BRAM de ROM)
         qnice_clk_i          => qnice_clk_i,
         qnice_rom_atmos_we_i   => qnice_rom_atmos_we,
         qnice_rom_atmos_addr_i => qnice_dev_addr_i(13 downto 0),
         qnice_rom_atmos_data_i => qnice_dev_data_i(7 downto 0),
         qnice_rom_atmos_data_o => qnice_rom_atmos_data,

         -- Oric65 Hito 4: cache TAP y su estado
         qnice_tap_we_i       => qnice_tap_cache_we,
         qnice_tap_addr_i     => qnice_tap_cache_addr,
         qnice_tap_data_i     => qnice_tap_cache_wdata,
         qnice_tap_data_o     => qnice_tap_cache_rdata,
         qnice_tape_ready_i   => qnice_tape_ready,
         qnice_tape_end_i     => qnice_tape_end,

         -- Oric65 Hito 6: ROM del Oric-1 y ROM alternativa
         qnice_rom_oric1_we_i   => qnice_rom_oric1_we,
         qnice_rom_oric1_addr_i => qnice_dev_addr_i(13 downto 0),
         qnice_rom_oric1_data_i => qnice_dev_data_i(7 downto 0),
         qnice_rom_oric1_data_o => qnice_rom_oric1_data,
         qnice_rom_alt_we_i     => qnice_alt_rom_we,
         qnice_rom_alt_addr_i   => qnice_alt_rom_addr,
         qnice_rom_alt_data_i   => qnice_alt_rom_wdata,
         qnice_rom_alt_data_o   => qnice_alt_rom_rdata,
         qnice_rom_alt_ready_i  => qnice_alt_ready,

         -- Oric65 Hito 5: ROM del Microdisc y unidades A/B
         qnice_rom_md_we_i    => qnice_rom_md_we,
         qnice_rom_md_addr_i  => qnice_dev_addr_i(12 downto 0),
         qnice_rom_md_data_i  => qnice_dev_data_i(7 downto 0),
         qnice_rom_md_data_o  => qnice_rom_md_data,
         img_mounted_i        => main_img_mounted,
         img_readonly_i       => main_img_readonly,
         img_size_i           => main_img_size,
         disk_wp_i            => main_osm_control_i(C_MENU_DISK_WP_B) & main_osm_control_i(C_MENU_DISK_WP_A),
         fdd_mode_i           => main_fdd_mode,
         auto_boot_i          => main_osm_control_i(C_MENU_DISK_AUTOBOOT),
         fdd_led_o            => main_fdd_led,
         qnice_sd_lba0_o      => qnice_sd_lba0,
         qnice_sd_lba1_o      => qnice_sd_lba1,
         qnice_sd_rd_o        => qnice_sd_rd,
         qnice_sd_wr_o        => qnice_sd_wr,
         qnice_sd_ack_i       => qnice_sd_ack(1) & qnice_sd_ack(0),
         qnice_sd_buff_addr_i => qnice_sd_buff_addr(8 downto 0),
         qnice_sd_buff_dout_i => qnice_sd_buff_dout,
         qnice_sd_buff_wr_i   => qnice_sd_buff_wr,
         qnice_sd_din0_o      => qnice_sd_din0,
         qnice_sd_din1_o      => qnice_sd_din1,

         -- Oric65: opciones del menu (main_osm_control_i ya esta en el dominio del core)
         audio_mode_i         => main_audio_mode,
         tape_mode_i          => main_tape_mode,
         tape_vol_i           => main_tape_vol,
         autoload_en_i        => main_osm_control_i(C_MENU_TAPE_AUTOLOAD),
         named_rewind_en_i    => main_osm_control_i(C_MENU_TAPE_NAMED_RW),
         tape_rewind_i        => main_osm_control_i(C_MENU_TAPE_REWIND),
         tape_motor_o         => main_tape_motor,
         model_oric1_i        => main_osm_control_i(C_MENU_MODEL_ORIC1),
         joy_adapter_i        => main_joy_adapter,

         -- Video output
         -- This is PAL 720x576 @ 50 Hz (pixel clock 27 MHz), but synchronized to main_clk (54 MHz).
         video_ce_o           => video_ce_o,
         video_ce_ovl_o       => video_ce_ovl_o,
         video_red_o          => video_red_o,
         video_green_o        => video_green_o,
         video_blue_o         => video_blue_o,
         video_vs_o           => video_vs_o,
         video_hs_o           => video_hs_o,
         video_hblank_o       => video_hblank_o,
         video_vblank_o       => video_vblank_o,

         -- audio output (pcm format, signed values)
         audio_left_o         => main_audio_left_o,
         audio_right_o        => main_audio_right_o,

         -- M2M Keyboard interface
         kb_key_num_i         => main_kb_key_num_i,
         kb_key_pressed_n_i   => main_kb_key_pressed_n_i,

         -- MEGA65 joysticks and paddles/mouse/potentiometers
         joy_1_up_n_i         => main_joy_1_up_n_i ,
         joy_1_down_n_i       => main_joy_1_down_n_i,
         joy_1_left_n_i       => main_joy_1_left_n_i,
         joy_1_right_n_i      => main_joy_1_right_n_i,
         joy_1_fire_n_i       => main_joy_1_fire_n_i,

         joy_2_up_n_i         => main_joy_2_up_n_i,
         joy_2_down_n_i       => main_joy_2_down_n_i,
         joy_2_left_n_i       => main_joy_2_left_n_i,
         joy_2_right_n_i      => main_joy_2_right_n_i,
         joy_2_fire_n_i       => main_joy_2_fire_n_i,

         pot1_x_i             => main_pot1_x_i,
         pot1_y_i             => main_pot1_y_i,
         pot2_x_i             => main_pot2_x_i,
         pot2_y_i             => main_pot2_y_i
      ); -- i_main

   -- Oric65: grupos de opciones del menu -> codigos de 2 bits
   main_audio_mode <= "01" when main_osm_control_i(C_MENU_AUDIO_ABC)    = '1' else
                      "10" when main_osm_control_i(C_MENU_AUDIO_ACB)    = '1' else
                      "00";                                                       -- Mono
   main_tape_mode  <= "01" when main_osm_control_i(C_MENU_TAPE_ULTRA)   = '1' else
                      "10" when main_osm_control_i(C_MENU_TAPE_OFF)     = '1' else
                      "00";                                                       -- Fast
   main_tape_vol   <= "01" when main_osm_control_i(C_MENU_TAPE_SND_LOW)  = '1' else
                      "10" when main_osm_control_i(C_MENU_TAPE_SND_HIGH) = '1' else
                      "00";                                                       -- Mute
   main_fdd_mode   <= "01" when main_osm_control_i(C_MENU_FDD_OFF)       = '1' else
                      "10" when main_osm_control_i(C_MENU_FDD_ON)        = '1' else
                      "00";                                                       -- Auto
   main_joy_adapter <= "01" when main_osm_control_i(C_MENU_JOY_PASE)     = '1' else
                       "10" when main_osm_control_i(C_MENU_JOY_IJK)      = '1' else
                       "11" when main_osm_control_i(C_MENU_JOY_KEYS)     = '1' else
                       "00";                                                      -- None

   ---------------------------------------------------------------------------------------------
   -- Audio and video settings (QNICE clock domain)
   ---------------------------------------------------------------------------------------------

   -- Due to a discussion on the MEGA65 discord (https://discord.com/channels/719326990221574164/794775503818588200/1039457688020586507)
   -- we decided to choose a naming convention for the PAL modes that might be more intuitive for the end users than it is
   -- for the programmers: "4:3" means "meant to be run on a 4:3 monitor", "5:4 on a 5:4 monitor".
   -- The technical reality is though, that in our "5:4" mode we are actually doing a 4/3 aspect ratio adjustment
   -- while in the 4:3 mode we are outputting a 5:4 image. This is kind of odd, but it seemed that our 4/3 aspect ratio
   -- adjusted image looks best on a 5:4 monitor and the other way round.
   -- Not sure if this will stay forever or if we will come up with a better naming convention.
   -- Oric65 V0.9.3: solo tres modos HDMI (PAL + 640x480 de respaldo para monitores sin 50 Hz).
   -- C_VIDEO_HDMI_4_3_50 es 720x576 a altura completa; la forma 4:3 la pone HDMI_VIEW (globals.vhd).
   qnice_video_mode_o <= C_VIDEO_HDMI_640_60   when qnice_osm_control_i(C_MENU_HDMI_640_60)    = '1' else
                         C_VIDEO_HDMI_4_3_50   when qnice_osm_control_i(C_MENU_HDMI_576P_50)   = '1' else
                         C_VIDEO_HDMI_16_9_50;

   -- Use On-Screen-Menu selections to configure several audio and video settings
   -- Video and audio mode control
   qnice_dvi_o                <= '0';                                         -- 0=HDMI (with sound), 1=DVI (no sound)
   qnice_scandoubler_o        <= '1';                                         -- Oric65: 15 kHz nativos, VGA necesita el scandoubler (igual que el CPC)
   qnice_audio_mute_o         <= '0';                                         -- audio is not muted
   qnice_audio_filter_o       <= qnice_osm_control_i(C_MENU_IMPROVE_AUDIO);   -- 0 = raw audio, 1 = use filters from globals.vhd
   -- Oric65 V0.9.3: siempre la vista "cropped" de HDMI_VIEW (4:3). Tamano 0 = 15/16 con margen
   -- anti-overscan (los monitores/TV recortan los modos CEA); tamano 1 (Zoom-in) = 4:3 a altura completa.
   qnice_zoom_crop_o          <= '1';
   qnice_hdmi_view_size_o     <= "0" & qnice_osm_control_i(C_MENU_HDMI_ZOOM);
   
   -- These two signals are often used as a pair (i.e. both '1'), particularly when
   -- you want to run old analog cathode ray tube monitors or TVs (via SCART)
   -- If you want to provide your users a choice, then a good choice is:
   --    "Standard VGA":                     qnice_retro15kHz_o=0 and qnice_csync_o=0
   --    "Retro 15 kHz with HSync and VSync" qnice_retro15kHz_o=1 and qnice_csync_o=0
   --    "Retro 15 kHz with CSync"           qnice_retro15kHz_o=1 and qnice_csync_o=1
   -- Oric65 Hito 6: menu "VGA mode"
   qnice_retro15kHz_o         <= qnice_osm_control_i(C_MENU_VGA_15KHZ) or qnice_osm_control_i(C_MENU_VGA_15KHZ_CS);
   qnice_csync_o              <= qnice_osm_control_i(C_MENU_VGA_15KHZ_CS);
   qnice_osm_cfg_scaling_o    <= (others => '1');

   -- ascal filters that are applied while processing the input
   -- 00 : Nearest Neighbour
   -- 01 : Bilinear
   -- 10 : Sharp Bilinear
   -- 11 : Bicubic
   qnice_ascal_mode_o         <= "00";

   -- If polyphase is '1' then the ascal filter mode is ignored and polyphase filters are used instead
   -- @TODO: Right now, the filters are hardcoded in the M2M framework, we need to make them changeable inside m2m-rom.asm
   qnice_ascal_polyphase_o    <= qnice_osm_control_i(C_MENU_CRT_EMULATION);

   -- ascal triple-buffering
   -- @TODO: Right now, the M2M framework only supports OFF, so do not touch until the framework is upgraded
   qnice_ascal_triplebuf_o    <= '0';

   -- Flip joystick ports (i.e. the joystick in port 2 is used as joystick 1 and vice versa)
   qnice_flip_joyports_o      <= qnice_osm_control_i(C_MENU_JOY_SWAP);       -- Oric65 Hito 6

   ---------------------------------------------------------------------------------------------
   -- Core specific device handling (QNICE clock domain)
   ---------------------------------------------------------------------------------------------

   core_specific_devices : process(all)
   begin
      -- make sure that this is x"EEEE" by default and avoid a register here by having this default value
      qnice_dev_data_o     <= x"EEEE";
      qnice_dev_wait_o     <= '0';

      qnice_rom_atmos_we   <= '0';
      qnice_tap_ce         <= '0';
      qnice_tap_we         <= '0';
      qnice_rom_md_we      <= '0';
      qnice_vd_ce          <= '0';
      qnice_vd_we          <= '0';
      qnice_mnt_ce         <= '0';
      qnice_mnt_we         <= '0';
      qnice_mnt_drive      <= '0';
      qnice_rom_oric1_we   <= '0';
      qnice_alt_ce         <= '0';
      qnice_alt_we         <= '0';

      case qnice_dev_id_i is

         -- Oric65: ROM del Atmos (BASIC 1.1), cargada desde /ORIC65/ROM/atmos.rom
         when C_DEV_ORIC_ROM_ATMOS =>
            qnice_rom_atmos_we   <= qnice_dev_we_i;
            qnice_dev_data_o     <= x"00" & qnice_rom_atmos_data;

         -- Oric65 Hito 4: fichero .TAP (carga manual desde el menu, con protocolo CSR)
         when C_DEV_ORIC_TAP =>
            qnice_tap_ce         <= qnice_dev_ce_i;
            qnice_tap_we         <= qnice_dev_we_i;
            qnice_dev_data_o     <= qnice_tap_data;
            qnice_dev_wait_o     <= qnice_tap_wait;

         -- Oric65 Hito 5: ROM del Microdisc, cargada desde /ORIC65/ROM/microdis.rom
         when C_DEV_ORIC_ROM_MD =>
            qnice_rom_md_we      <= qnice_dev_we_i;
            qnice_dev_data_o     <= x"00" & qnice_rom_md_data;

         -- Oric65 Hito 5: vdrives.vhd (unidades A y B)
         when C_DEV_ORIC_VDRIVES =>
            qnice_vd_ce          <= qnice_dev_ce_i;
            qnice_vd_we          <= qnice_dev_we_i;
            qnice_dev_data_o     <= qnice_vd_data;

         -- Oric65 Hito 5: buffers de imagen (HyperRAM)
         when C_DEV_ORIC_MOUNT_A =>
            qnice_mnt_ce         <= qnice_dev_ce_i;
            qnice_mnt_we         <= qnice_dev_we_i;
            qnice_dev_data_o     <= qnice_mnt_data;
            qnice_dev_wait_o     <= qnice_mnt_wait;

         when C_DEV_ORIC_MOUNT_B =>
            qnice_mnt_ce         <= qnice_dev_ce_i;
            qnice_mnt_we         <= qnice_dev_we_i;
            qnice_mnt_drive      <= '1';
            qnice_dev_data_o     <= qnice_mnt_data;
            qnice_dev_wait_o     <= qnice_mnt_wait;

         -- Oric65 Hito 6: ROM del Oric-1, cargada (si existe) desde /ORIC65/ROM/oric1.rom
         when C_DEV_ORIC_ROM_ORIC1 =>
            qnice_rom_oric1_we   <= qnice_dev_we_i;
            qnice_dev_data_o     <= x"00" & qnice_rom_oric1_data;

         -- Oric65 Hito 6: ROM alternativa (carga manual desde el menu, con protocolo CSR)
         when C_DEV_ORIC_ROM_ALT =>
            qnice_alt_ce         <= qnice_dev_ce_i;
            qnice_alt_we         <= qnice_dev_we_i;
            qnice_dev_data_o     <= qnice_alt_data;
            qnice_dev_wait_o     <= qnice_alt_wait;

         when others => null;
      end case;
   end process core_specific_devices;

   ---------------------------------------------------------------------------------------------
   -- Dual Clocks
   ---------------------------------------------------------------------------------------------

   -- Put your dual-clock devices such as RAMs and ROMs here
   --
   -- Use the M2M framework's official RAM/ROM: dualport_2clk_ram
   -- and make sure that the you configure the port that works with QNICE as a falling edge
   -- by setting G_FALLING_A or G_FALLING_B (depending on which port you use) to true.

   ---------------------------------------------------------------------------------------
   -- Virtual drive handler
   --
   -- Only added for demo-purposes at this place, so that we can demonstrate the
   -- firmware's ability to browse files and folders. It is very likely, that the
   -- virtual drive handler needs to be placed somewhere else, for example inside
   -- main.vhd. We advise to delete this before starting to port a core and re-adding
   -- it later (and at the right place), if and when needed.
   ---------------------------------------------------------------------------------------

   -- @TODO:
   -- a) In case that this is handled in main.vhd, you need to add the appropriate ports to i_main
   -- b) You might want to change the drive led's color (just like the C64 core does) as long as
   --    the cache is dirty (i.e. as long as the write process is not finished, yet)
   -- Oric65: el LED de unidad se enciende con el motor de la cinta (rele de la VIA)
   -- Hito 5: tambien con el Microdisc; en rojo mientras hay escrituras pendientes de volcar a la SD
   main_drive_led_o     <= main_tape_motor or main_fdd_led or main_cache_dirty(0) or main_cache_dirty(1);
   main_drive_led_col_o <= x"FF0000" when main_cache_dirty /= "00" else x"00FF00";

   -- Oric65 Hito 4: cargador de .TAP (dominio QNICE)
   i_tap_loader : entity work.tap_loader
      port map (
         qnice_clk_i     => qnice_clk_i,
         qnice_rst_i     => qnice_rst_i,
         qnice_addr_i    => qnice_dev_addr_i,
         qnice_data_i    => qnice_dev_data_i,
         qnice_ce_i      => qnice_tap_ce,
         qnice_we_i      => qnice_tap_we,
         qnice_data_o    => qnice_tap_data,
         qnice_wait_o    => qnice_tap_wait,
         cache_we_o      => qnice_tap_cache_we,
         cache_addr_o    => qnice_tap_cache_addr,
         cache_data_o    => qnice_tap_cache_wdata,
         cache_data_i    => qnice_tap_cache_rdata,
         tape_ready_o    => qnice_tape_ready,
         tape_end_o      => qnice_tape_end
      ); -- i_tap_loader

   -- Oric65 Hito 6: cargador de la ROM alternativa (dominio QNICE)
   i_rom_loader : entity work.rom_loader
      port map (
         qnice_clk_i     => qnice_clk_i,
         qnice_rst_i     => qnice_rst_i,
         qnice_addr_i    => qnice_dev_addr_i,
         qnice_data_i    => qnice_dev_data_i,
         qnice_ce_i      => qnice_alt_ce,
         qnice_we_i      => qnice_alt_we,
         qnice_data_o    => qnice_alt_data,
         qnice_wait_o    => qnice_alt_wait,
         rom_we_o        => qnice_alt_rom_we,
         rom_addr_o      => qnice_alt_rom_addr,
         rom_data_o      => qnice_alt_rom_wdata,
         rom_data_i      => qnice_alt_rom_rdata,
         rom_ready_o     => qnice_alt_ready
      ); -- i_rom_loader

   ---------------------------------------------------------------------------------------------
   -- Oric65 Hito 5: disqueteras virtuales A y B (vdrives.vhd) e imagenes en HyperRAM
   ---------------------------------------------------------------------------------------------
   i_vdrives : entity work.vdrives
      generic map (
         VDNUM       => C_VDNUM,
         BLKSZ       => 2                   -- bloques de 512 bytes (wd1793 de MiSTer)
      )
      port map (
         clk_qnice_i       => qnice_clk_i,
         clk_core_i        => main_clk,
         reset_core_i      => main_reset_core_i,

         img_mounted_o     => main_img_mounted,
         img_readonly_o    => main_img_readonly,
         img_size_o        => main_img_size,
         img_type_o        => open,
         drive_mounted_o   => open,
         cache_dirty_o     => main_cache_dirty,
         cache_flushing_o  => open,

         sd_lba_i(0)       => qnice_sd_lba0,
         sd_lba_i(1)       => qnice_sd_lba1,
         sd_blk_cnt_i      => (others => (others => '0')),
         sd_rd_i(0)        => qnice_sd_rd(0),
         sd_rd_i(1)        => qnice_sd_rd(1),
         sd_wr_i(0)        => qnice_sd_wr(0),
         sd_wr_i(1)        => qnice_sd_wr(1),
         sd_ack_o          => qnice_sd_ack,

         sd_buff_addr_o    => qnice_sd_buff_addr,
         sd_buff_dout_o    => qnice_sd_buff_dout,
         sd_buff_din_i(0)  => qnice_sd_din0,
         sd_buff_din_i(1)  => qnice_sd_din1,
         sd_buff_wr_o      => qnice_sd_buff_wr,

         qnice_addr_i      => qnice_dev_addr_i,
         qnice_data_i      => qnice_dev_data_i,
         qnice_data_o      => qnice_vd_data,
         qnice_ce_i        => qnice_vd_ce,
         qnice_we_i        => qnice_vd_we
      ); -- i_vdrives

   i_mount_buf : entity work.oric_mount_buf
      generic map (
         G_BASE_ADDRESS => C_HMAP_DISK_A(9 downto 0) & X"000"
      )
      port map (
         qnice_clk_i        => qnice_clk_i,
         qnice_rst_i        => qnice_rst_i,
         qnice_drive_i      => qnice_mnt_drive,
         qnice_addr_i       => qnice_dev_addr_i,
         qnice_data_i       => qnice_dev_data_i,
         qnice_ce_i         => qnice_mnt_ce,
         qnice_we_i         => qnice_mnt_we,
         qnice_data_o       => qnice_mnt_data,
         qnice_wait_o       => qnice_mnt_wait,
         hr_clk_i           => hr_clk_i,
         hr_rst_i           => hr_rst_i,
         hr_write_o         => hr_core_write_o,
         hr_read_o          => hr_core_read_o,
         hr_address_o       => hr_core_address_o,
         hr_writedata_o     => hr_core_writedata_o,
         hr_byteenable_o    => hr_core_byteenable_o,
         hr_burstcount_o    => hr_core_burstcount_o,
         hr_readdata_i      => hr_core_readdata_i,
         hr_readdatavalid_i => hr_core_readdatavalid_i,
         hr_waitrequest_i   => hr_core_waitrequest_i
      ); -- i_mount_buf

end architecture synthesis;
