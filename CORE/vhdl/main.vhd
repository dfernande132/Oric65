----------------------------------------------------------------------------------
-- Oric65 - Oric Atmos para MEGA65 sobre MiSTer2MEGA65
--
-- main.vhd: el core en el dominio de reloj del Oric (24 MHz).
--
-- Hito 1 (arranque con ROM y video):
--   * oric_core.vhd: CPU 6502, ULA, VIA, AY, RAM de 64 KiB. Sin Microdisc.
--   * ROM del Atmos en BRAM de doble puerto. El puerto B es de QNICE, que la
--     carga desde /ORIC65/ROM/atmos.rom al arrancar (C_CRTROMS_AUTO en
--     globals.vhd). Mismo patron que las ROMs del CPC.
--   * Teclado y joystick: llegan en el Hito 2. Aqui van atados a reposo.
--   * Audio: el AY ya esta conectado (mezcla mono). Sin probar hasta el Hito 3.
--
-- Hito 2: teclado del MEGA65 (oric_keyb.vhd) -> eventos PS/2 para keyboard.sv.
-- Hito 3: mezcla de audio de Oric.sv (Mono / ABC / ACB + sonido de la cinta).
-- Hito 4: cache del fichero TAP (160 KiB de BRAM de doble puerto: QNICE escribe, el Oric
--   lee) y el cruce de su estado (tape_ready, tape_end) al dominio del core.
-- Hito 5: Microdisc. ROM microdis.rom (8 KiB, la carga QNICE), y el cruce de dominios de la
--   interfaz "SD" de MiSTer: sd_rd/sd_wr/sd_lba/sd_block van del core a QNICE y sd_ack de
--   QNICE al core, siempre con cdc_stable (restricciones en M2M/common.xdc).
-- Hito 6: modelo (Atmos por defecto, Oric-1 si su ROM esta en la SD), ROM alternativa cargada
--   desde el menu, reset automatico al cambiar de ROM, joystick (joystick.sv: None/PASE/IJK) y
--   opciones del Microdisc (Auto/Off/On, autoarranque, proteccion A/B).
--
-- Basado en la plantilla de MiSTer2MEGA65 (sy2002 y MJoergen), GPL v3.
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.video_modes_pkg.all;

entity main is
   generic (
      G_VDNUM                 : natural                     -- amount of virtual drives
   );
   port (
      clk_main_i              : in  std_logic;
      reset_soft_i            : in  std_logic;
      reset_hard_i            : in  std_logic;
      pause_i                 : in  std_logic;

      -- MiSTer core main clock speed:
      -- Make sure you pass very exact numbers here, because they are used for avoiding clock drift at derived clocks
      clk_main_speed_i        : in  natural;

      -- Oric65: carga de la ROM del Atmos desde la SD (dominio QNICE, flanco de bajada)
      qnice_clk_i             : in  std_logic;
      qnice_rom_atmos_we_i    : in  std_logic;
      qnice_rom_atmos_addr_i  : in  std_logic_vector(13 downto 0);
      qnice_rom_atmos_data_i  : in  std_logic_vector(7 downto 0);
      qnice_rom_atmos_data_o  : out std_logic_vector(7 downto 0);

      -- Oric65 Hito 4: cache TAP (dominio QNICE) y su estado, que viene de tap_loader.vhd
      qnice_tap_we_i          : in  std_logic;
      qnice_tap_addr_i        : in  std_logic_vector(17 downto 0);
      qnice_tap_data_i        : in  std_logic_vector(7 downto 0);
      qnice_tap_data_o        : out std_logic_vector(7 downto 0);
      qnice_tape_ready_i      : in  std_logic;
      qnice_tape_end_i        : in  std_logic_vector(17 downto 0);

      -- Oric65 Hito 5: ROM del Microdisc (dominio QNICE, flanco de bajada)
      qnice_rom_md_we_i       : in  std_logic;
      qnice_rom_md_addr_i     : in  std_logic_vector(12 downto 0);
      qnice_rom_md_data_i     : in  std_logic_vector(7 downto 0);
      qnice_rom_md_data_o     : out std_logic_vector(7 downto 0);

      -- Oric65 Hito 6: ROM del Oric-1 (auto, opcional) y ROM alternativa (menu, rom_loader.vhd)
      qnice_rom_oric1_we_i    : in  std_logic;
      qnice_rom_oric1_addr_i  : in  std_logic_vector(13 downto 0);
      qnice_rom_oric1_data_i  : in  std_logic_vector(7 downto 0);
      qnice_rom_oric1_data_o  : out std_logic_vector(7 downto 0);
      qnice_rom_alt_we_i      : in  std_logic;
      qnice_rom_alt_addr_i    : in  std_logic_vector(13 downto 0);
      qnice_rom_alt_data_i    : in  std_logic_vector(7 downto 0);
      qnice_rom_alt_data_o    : out std_logic_vector(7 downto 0);
      qnice_rom_alt_ready_i   : in  std_logic;

      -- Oric65 Hito 5: unidades A y B. "SD config" de vdrives (dominio del core) ...
      img_mounted_i           : in  std_logic_vector(1 downto 0);
      img_readonly_i          : in  std_logic;
      img_size_i              : in  std_logic_vector(31 downto 0);
      disk_wp_i               : in  std_logic_vector(1 downto 0);   -- (B, A)
      fdd_mode_i              : in  std_logic_vector(1 downto 0);   -- "00" Auto, "01" Off, "10" On
      auto_boot_i             : in  std_logic;
      fdd_led_o               : out std_logic;
      -- ... y "SD block/byte" (dominio QNICE)
      qnice_sd_lba0_o         : out std_logic_vector(31 downto 0);
      qnice_sd_lba1_o         : out std_logic_vector(31 downto 0);
      qnice_sd_rd_o           : out std_logic_vector(1 downto 0);
      qnice_sd_wr_o           : out std_logic_vector(1 downto 0);
      qnice_sd_ack_i          : in  std_logic_vector(1 downto 0);
      qnice_sd_buff_addr_i    : in  std_logic_vector(8 downto 0);
      qnice_sd_buff_dout_i    : in  std_logic_vector(7 downto 0);
      qnice_sd_buff_wr_i      : in  std_logic;
      qnice_sd_din0_o         : out std_logic_vector(7 downto 0);
      qnice_sd_din1_o         : out std_logic_vector(7 downto 0);

      -- Oric65: opciones del menu ya en el dominio del core (las decodifica mega65.vhd)
      audio_mode_i            : in  std_logic_vector(1 downto 0);   -- "00" Mono, "01" ABC, "10" ACB
      tape_mode_i             : in  std_logic_vector(1 downto 0);   -- "00" Fast, "01" Ultra, "10" Off
      tape_vol_i              : in  std_logic_vector(1 downto 0);   -- "00" Mute, "01" Low, "10" High
      autoload_en_i           : in  std_logic;
      named_rewind_en_i       : in  std_logic;
      tape_rewind_i           : in  std_logic;                      -- cambia de valor = rebobinar
      tape_motor_o            : out std_logic;
      model_oric1_i           : in  std_logic;                      -- Hito 6: menu "Model"
      joy_adapter_i           : in  std_logic_vector(1 downto 0);   -- "00" None, "01" PASE, "10" IJK

      -- Video output
      video_ce_o              : out std_logic;
      video_ce_ovl_o          : out std_logic;
      video_red_o             : out std_logic_vector(7 downto 0);
      video_green_o           : out std_logic_vector(7 downto 0);
      video_blue_o            : out std_logic_vector(7 downto 0);
      video_vs_o              : out std_logic;
      video_hs_o              : out std_logic;
      video_hblank_o          : out std_logic;
      video_vblank_o          : out std_logic;

      -- Audio output (Signed PCM)
      audio_left_o            : out signed(15 downto 0);
      audio_right_o           : out signed(15 downto 0);

      -- M2M Keyboard interface
      kb_key_num_i            : in  integer range 0 to 79;    -- cycles through all MEGA65 keys
      kb_key_pressed_n_i      : in  std_logic;                -- low active: debounced feedback: is kb_key_num_i pressed right now?

      -- MEGA65 joysticks and paddles/mouse/potentiometers
      joy_1_up_n_i            : in  std_logic;
      joy_1_down_n_i          : in  std_logic;
      joy_1_left_n_i          : in  std_logic;
      joy_1_right_n_i         : in  std_logic;
      joy_1_fire_n_i          : in  std_logic;

      joy_2_up_n_i            : in  std_logic;
      joy_2_down_n_i          : in  std_logic;
      joy_2_left_n_i          : in  std_logic;
      joy_2_right_n_i         : in  std_logic;
      joy_2_fire_n_i          : in  std_logic;

      pot1_x_i                : in  std_logic_vector(7 downto 0);
      pot1_y_i                : in  std_logic_vector(7 downto 0);
      pot2_x_i                : in  std_logic_vector(7 downto 0);
      pot2_y_i                : in  std_logic_vector(7 downto 0)
   );
end entity main;

architecture synthesis of main is

signal rom_addr        : std_logic_vector(13 downto 0);
signal rom_atmos_q     : std_logic_vector(7 downto 0);
signal psg_out         : unsigned(13 downto 0);
signal key_strobe      : std_logic;
signal key_pressed     : std_logic;
signal key_extended    : std_logic;
signal key_code        : std_logic_vector(7 downto 0);
signal psg_a, psg_b, psg_c : unsigned(11 downto 0);

-- Hito 3: mezcla
signal tape_snd        : std_logic;
signal tape_lvl        : unsigned(13 downto 0);
signal mix_m, mix_ab, mix_ac, mix_bc : unsigned(13 downto 0);

-- Hito 4: cinta
type tap_cache_t is array (0 to 163839) of std_logic_vector(7 downto 0);
signal tap_cache        : tap_cache_t;
signal tape_cache_addr  : std_logic_vector(17 downto 0);
signal tape_cache_q     : std_logic_vector(7 downto 0);
signal tape_state_src   : std_logic_vector(18 downto 0);
signal tape_state_dst   : std_logic_vector(18 downto 0);
signal tape_loaded      : std_logic := '0';
signal tape_end         : std_logic_vector(17 downto 0) := (others => '0');
signal tap_load_pulse   : std_logic := '0';
signal ready_d, ready_dd : std_logic := '0';
signal rewind_d         : std_logic := '0';
signal rewind_pulse     : std_logic := '0';

-- Hito 5: disquetes
signal rom_md_q         : std_logic_vector(7 downto 0);
signal sd_lba0, sd_lba1 : std_logic_vector(31 downto 0);
signal sd_rd, sd_wr     : std_logic_vector(1 downto 0);
signal sd_blk           : std_logic_vector(3 downto 0);
signal sd_ack_sys       : std_logic_vector(1 downto 0);
signal sd_c2q_src       : std_logic_vector(31 downto 0);
signal sd_c2q_dst       : std_logic_vector(31 downto 0);

-- Hito 6: modelo, ROMs y joystick
signal rom_oric1_q      : std_logic_vector(7 downto 0);
signal rom_alt_q        : std_logic_vector(7 downto 0);
signal qnice_oric1_present : std_logic := '0';
signal rom_q2c_src      : std_logic_vector(1 downto 0);
signal rom_q2c_dst      : std_logic_vector(1 downto 0);
signal rom_sel_want     : std_logic_vector(1 downto 0);
signal rom_sel          : std_logic_vector(1 downto 0) := "00";
signal model_reset      : std_logic := '0';
signal oric_reset_soft  : std_logic;
signal tape_mode        : std_logic_vector(1 downto 0);
signal joystick_0       : std_logic_vector(7 downto 0);
signal joystick_1       : std_logic_vector(7 downto 0);
signal kb_pressed_n     : std_logic;

begin

   ----------------------------------------------------------------------------------------------
   -- ROM del Atmos: 16 KiB. Puerto A = CPU (24 MHz, flanco de subida, 1 ciclo de latencia,
   -- igual que la entidad BASIC11A de MiSTer). Puerto B = QNICE (flanco de bajada, contrato
   -- de la Porting Guide de M2M, igual que las ROMs del CPC).
   ----------------------------------------------------------------------------------------------
   i_rom_atmos : entity work.dualport_2clk_ram
      generic map (
         ADDR_WIDTH => 14,
         DATA_WIDTH => 8,
         FALLING_A  => false,
         FALLING_B  => true
      )
      port map (
         clock_a   => clk_main_i,
         address_a => rom_addr,
         data_a    => (others => '0'),
         wren_a    => '0',
         q_a       => rom_atmos_q,

         clock_b   => qnice_clk_i,
         address_b => qnice_rom_atmos_addr_i,
         data_b    => qnice_rom_atmos_data_i,
         wren_b    => qnice_rom_atmos_we_i,
         q_b       => qnice_rom_atmos_data_o
      ); -- i_rom_atmos

   ----------------------------------------------------------------------------------------------
   -- Teclado del MEGA65 -> eventos PS/2 para keyboard.sv
   ----------------------------------------------------------------------------------------------
   i_keyb : entity work.oric_keyb
      port map (
         clk_i           => clk_main_i,
         key_num_i       => kb_key_num_i,
         key_pressed_n_i => kb_pressed_n,
         key_strobe_o    => key_strobe,
         key_pressed_o   => key_pressed,
         key_extended_o  => key_extended,
         key_code_o      => key_code
      ); -- i_keyb

   ----------------------------------------------------------------------------------------------
   -- El Oric
   ----------------------------------------------------------------------------------------------
   i_oric : entity work.oric_core
      generic map (
         G_MICRODISC     => true
      )
      port map (
         clk_i           => clk_main_i,
         reset_hard_i    => reset_hard_i,
         reset_soft_i    => oric_reset_soft,

         rom_addr_o      => rom_addr,
         rom_atmos_i     => rom_atmos_q,
         rom_oric1_i     => rom_oric1_q, -- Hito 6: selector de modelo
         rom_md_i        => rom_md_q,    -- Hito 5: Microdisc
         rom_alt_i       => rom_alt_q,   -- Hito 6: ROM alternativa
         rom_sel_i       => rom_sel,

         -- Hito 2: teclado del MEGA65 traducido a eventos PS/2
         key_strobe_i    => key_strobe,
         key_pressed_i   => key_pressed,
         key_extended_i  => key_extended,
         key_code_i      => key_code,

         -- Hito 2b: joystick
         joy_adapter_i   => joy_adapter_i,
         joystick_0_i    => joystick_0,
         joystick_1_i    => joystick_1,

         video_ce_o      => video_ce_o,
         video_red_o     => video_red_o,
         video_green_o   => video_green_o,
         video_blue_o    => video_blue_o,
         video_hs_o      => video_hs_o,
         video_vs_o      => video_vs_o,
         video_hblank_o  => video_hblank_o,
         video_vblank_o  => video_vblank_o,

         psg_out_o       => psg_out,
         psg_a_o         => psg_a,
         psg_b_o         => psg_b,
         psg_c_o         => psg_c,

         tape_cache_addr_o => tape_cache_addr,
         tape_cache_q_i    => tape_cache_q,
         tape_end_i        => tape_end,
         tape_loaded_i     => tape_loaded,
         tap_load_pulse_i  => tap_load_pulse,
         tape_rewind_i     => rewind_pulse,
         tape_mode_i       => tape_mode,
         autoload_en_i     => autoload_en_i,
         named_rewind_en_i => named_rewind_en_i,
         tape_snd_o        => tape_snd,
         tape_motor_o      => tape_motor_o,

         img_mounted_i     => img_mounted_i,
         img_readonly_i    => img_readonly_i,
         img_size_i        => img_size_i,
         disk_wp_i         => disk_wp_i,
         fdd_mode_i        => fdd_mode_i,
         auto_boot_i       => auto_boot_i,
         sd_lba0_o         => sd_lba0,
         sd_lba1_o         => sd_lba1,
         sd_rd_o           => sd_rd,
         sd_wr_o           => sd_wr,
         sd_blk_o          => sd_blk,
         sd_ack_sys_i      => sd_ack_sys,
         fdd_led_o         => fdd_led_o,
         clk_sd_i          => qnice_clk_i,
         sd_ack_i          => qnice_sd_ack_i,
         sd_blk_sd_i       => sd_c2q_dst(31 downto 28),
         sd_buff_addr_i    => qnice_sd_buff_addr_i,
         sd_buff_dout_i    => qnice_sd_buff_dout_i,
         sd_buff_wr_i      => qnice_sd_buff_wr_i,
         sd_din0_o         => qnice_sd_din0_o,
         sd_din1_o         => qnice_sd_din1_o
      ); -- i_oric

   ----------------------------------------------------------------------------------------------
   -- Hito 5: ROM del Microdisc (8 KiB). Mismo esquema que la del Atmos; direccion = A12..A0
   -- (en MiSTer, ORICDOS06 con addr => cpu_ad(12 downto 0)).
   ----------------------------------------------------------------------------------------------
   i_rom_md : entity work.dualport_2clk_ram
      generic map (
         ADDR_WIDTH => 13,
         DATA_WIDTH => 8,
         FALLING_A  => false,
         FALLING_B  => true
      )
      port map (
         clock_a   => clk_main_i,
         address_a => rom_addr(12 downto 0),
         data_a    => (others => '0'),
         wren_a    => '0',
         q_a       => rom_md_q,

         clock_b   => qnice_clk_i,
         address_b => qnice_rom_md_addr_i,
         data_b    => qnice_rom_md_data_i,
         wren_b    => qnice_rom_md_we_i,
         q_b       => qnice_rom_md_data_o
      ); -- i_rom_md

   ----------------------------------------------------------------------------------------------
   -- Hito 5: cruce de dominios de la interfaz "SD".
   -- Core -> QNICE: sd_block (2 bits por unidad), sd_rd, sd_wr y los 12 bits utiles de sd_lba
   -- (imagenes de 2 MB como mucho: 4096 bloques de 512). sd_lba y sd_block ya estan quietos
   -- varios ciclos de ce (4 MHz) antes de que suba sd_rd/sd_wr, y no cambian hasta que el
   -- firmware devuelve sd_ack, asi que un cdc_stable del conjunto basta.
   -- QNICE -> core: sd_ack. El wd1793 lo pasa ademas por su registro "ack" de 6 etapas.
   ----------------------------------------------------------------------------------------------
   -- MFM_DISK: imagenes de hasta 2 MB = 4096 bloques -> 12 bits de sd_lba por unidad
   sd_c2q_src <= sd_blk & sd_wr & sd_rd & sd_lba1(11 downto 0) & sd_lba0(11 downto 0);

   i_cdc_sd_c2q : entity work.cdc_stable
      generic map (
         G_DATA_SIZE    => 32,
         G_REGISTER_SRC => true
      )
      port map (
         src_clk_i  => clk_main_i,
         src_data_i => sd_c2q_src,
         dst_clk_i  => qnice_clk_i,
         dst_data_o => sd_c2q_dst
      ); -- i_cdc_sd_c2q

   qnice_sd_lba0_o <= x"00000" & sd_c2q_dst(11 downto 0);
   qnice_sd_lba1_o <= x"00000" & sd_c2q_dst(23 downto 12);
   qnice_sd_rd_o   <= sd_c2q_dst(25 downto 24);
   qnice_sd_wr_o   <= sd_c2q_dst(27 downto 26);

   i_cdc_sd_q2c : entity work.cdc_stable
      generic map (
         G_DATA_SIZE    => 2,
         G_REGISTER_SRC => false
      )
      port map (
         src_clk_i  => qnice_clk_i,
         src_data_i => qnice_sd_ack_i,
         dst_clk_i  => clk_main_i,
         dst_data_o => sd_ack_sys
      ); -- i_cdc_sd_q2c

   ----------------------------------------------------------------------------------------------
   -- Hito 6: ROM del Oric-1 (BASIC 1.0) y ROM alternativa, 16 KiB cada una, mismo esquema que
   -- la del Atmos.
   ----------------------------------------------------------------------------------------------
   i_rom_oric1 : entity work.dualport_2clk_ram
      generic map (
         ADDR_WIDTH => 14,
         DATA_WIDTH => 8,
         FALLING_A  => false,
         FALLING_B  => true
      )
      port map (
         clock_a   => clk_main_i,
         address_a => rom_addr,
         data_a    => (others => '0'),
         wren_a    => '0',
         q_a       => rom_oric1_q,

         clock_b   => qnice_clk_i,
         address_b => qnice_rom_oric1_addr_i,
         data_b    => qnice_rom_oric1_data_i,
         wren_b    => qnice_rom_oric1_we_i,
         q_b       => qnice_rom_oric1_data_o
      ); -- i_rom_oric1

   i_rom_alt : entity work.dualport_2clk_ram
      generic map (
         ADDR_WIDTH => 14,
         DATA_WIDTH => 8,
         FALLING_A  => false,
         FALLING_B  => true
      )
      port map (
         clock_a   => clk_main_i,
         address_a => rom_addr,
         data_a    => (others => '0'),
         wren_a    => '0',
         q_a       => rom_alt_q,

         clock_b   => qnice_clk_i,
         address_b => qnice_rom_alt_addr_i,
         data_b    => qnice_rom_alt_data_i,
         wren_b    => qnice_rom_alt_we_i,
         q_b       => qnice_rom_alt_data_o
      ); -- i_rom_alt

   -- oric1.rom es opcional: esta "presente" si QNICE escribio algo en su dispositivo al arrancar.
   p_oric1_present : process (qnice_clk_i)
   begin
      if falling_edge(qnice_clk_i) then
         if qnice_rom_oric1_we_i = '1' then
            qnice_oric1_present <= '1';
         end if;
      end if;
   end process p_oric1_present;

   rom_q2c_src <= qnice_rom_alt_ready_i & qnice_oric1_present;

   i_cdc_rom : entity work.cdc_stable
      generic map (
         G_DATA_SIZE    => 2,
         G_REGISTER_SRC => false
      )
      port map (
         src_clk_i  => qnice_clk_i,
         src_data_i => rom_q2c_src,
         dst_clk_i  => clk_main_i,
         dst_data_o => rom_q2c_dst
      ); -- i_cdc_rom

   -- ROM efectiva (oricatmos: "00" Atmos, "01" Oric-1, "11" bios_din). La alternativa manda si
   -- esta cargada; si se elige Oric-1 sin oric1.rom en la SD, sigue el Atmos. Como en Oric.sv
   -- la ROM solo cambia con un reset: aqui el propio cambio lo provoca (un ciclo de reset_req;
   -- oric_core lo alarga con el borrado de la RAM).
   rom_sel_want <= "11" when rom_q2c_dst(1) = '1' else
                   "01" when model_oric1_i = '1' and rom_q2c_dst(0) = '1' else
                   "00";

   p_model : process (clk_main_i)
   begin
      if rising_edge(clk_main_i) then
         model_reset <= '0';
         if rom_sel_want /= rom_sel then
            rom_sel     <= rom_sel_want;
            model_reset <= '1';
         end if;
      end if;
   end process p_model;

   oric_reset_soft <= reset_soft_i or model_reset;

   -- Los parches de cinta Fast/Ultra (y el Autoload) solo valen con el BASIC 1.1 del Atmos
   tape_mode <= tape_mode_i when rom_sel = "00" else "10";

   -- Joystick: orden de bits de MiSTer (0 derecha, 1 izquierda, 2 abajo, 3 arriba, 4 fuego),
   -- activo a nivel alto. Los del MEGA65 son activos a nivel bajo. M2M ya aplica el
   -- intercambio de puertos del menu (qnice_flip_joyports_o).
   joystick_0 <= "000" & not joy_1_fire_n_i & not joy_1_up_n_i & not joy_1_down_n_i &
                 not joy_1_left_n_i & not joy_1_right_n_i;
   joystick_1 <= "000" & not joy_2_fire_n_i & not joy_2_up_n_i & not joy_2_down_n_i &
                 not joy_2_left_n_i & not joy_2_right_n_i;

   -- H6002: adaptador "Keyboard" ("11"). La mayoria de juegos del Oric no leen PASE ni IJK, solo
   -- el teclado: los dos joysticks pulsan los cursores y el espacio. Se mezcla en la respuesta del
   -- barrido de M2M (numeros de tecla del MEGA65: 73 arriba, 7 abajo, 74 izquierda, 2 derecha,
   -- 60 espacio), asi oric_keyb genera los eventos como si fueran teclas fisicas.
   kb_pressed_n <= '0' when joy_adapter_i = "11" and
                            ((kb_key_num_i = 73 and (joystick_0(3) = '1' or joystick_1(3) = '1')) or
                             (kb_key_num_i =  7 and (joystick_0(2) = '1' or joystick_1(2) = '1')) or
                             (kb_key_num_i = 74 and (joystick_0(1) = '1' or joystick_1(1) = '1')) or
                             (kb_key_num_i =  2 and (joystick_0(0) = '1' or joystick_1(0) = '1')) or
                             (kb_key_num_i = 60 and (joystick_0(4) = '1' or joystick_1(4) = '1')))
                   else kb_key_pressed_n_i;

   -- Igual que el CPC: el mezclador del OSD muestrea en cada ciclo del reloj del core.
   -- 24 MHz dan 1536 muestras por linea de 64 us, de sobra para los 720 de VGA_DX.
   video_ce_ovl_o <= '1';

   ----------------------------------------------------------------------------------------------
   -- Hito 3: audio, como Oric.sv (sin signo; cada canal llega a 2899, la mezcla mono a 8697).
   --   tapeAudio = Mute 0 / Low 512 / High 1024 cuando la señal de la cinta esta alta
   --   Mono: psg_out a los dos lados (MiSTer lo llama "Stereo")
   --   ABC:  izquierda A+B, derecha B+C     ACB: izquierda A+C, derecha B+C
   -- x2 como en Oric.sv. A diferencia de MiSTer, el silencio es 0 y no -32768: sin el filtro
   -- de audio (que quita la continua) un silencio desplazado da un "plop" en cada reset.
   ----------------------------------------------------------------------------------------------
   tape_lvl <= (others => '0')       when tape_snd = '0' or tape_vol_i = "00" else
               to_unsigned( 512, 14) when tape_vol_i = "01" else
               to_unsigned(1024, 14);

   mix_m  <= psg_out + tape_lvl;
   mix_ab <= resize(psg_a, 14) + psg_b + tape_lvl;
   mix_ac <= resize(psg_a, 14) + psg_c + tape_lvl;
   mix_bc <= resize(psg_b, 14) + psg_c + tape_lvl;

   p_audio : process (clk_main_i)
   begin
      if rising_edge(clk_main_i) then
         case audio_mode_i is
            when "01"   => audio_left_o <= signed('0' & mix_ab & '0'); audio_right_o <= signed('0' & mix_bc & '0');
            when "10"   => audio_left_o <= signed('0' & mix_ac & '0'); audio_right_o <= signed('0' & mix_bc & '0');
            when others => audio_left_o <= signed('0' & mix_m  & '0'); audio_right_o <= signed('0' & mix_m  & '0');
         end case;
      end if;
   end process p_audio;

   ----------------------------------------------------------------------------------------------
   -- Hito 4: cache TAP. Puerto A (Oric, 24 MHz, lectura con 1 ciclo de latencia como spram.v);
   -- puerto B (QNICE, flanco de bajada). 160 KiB = 40 RAMB36.
   ----------------------------------------------------------------------------------------------
   p_tap_cache_a : process (clk_main_i)
      variable a : natural range 0 to 2**18 - 1;
   begin
      if rising_edge(clk_main_i) then
         a := to_integer(unsigned(tape_cache_addr));
         if a < 163840 then
            tape_cache_q <= tap_cache(a);
         else
            tape_cache_q <= x"00";
         end if;
      end if;
   end process p_tap_cache_a;

   p_tap_cache_b : process (qnice_clk_i)
      variable a : natural range 0 to 2**18 - 1;
   begin
      if falling_edge(qnice_clk_i) then
         a := to_integer(unsigned(qnice_tap_addr_i));
         if a < 163840 then
            if qnice_tap_we_i = '1' then
               tap_cache(a) <= qnice_tap_data_i;
            end if;
            qnice_tap_data_o <= tap_cache(a);
         end if;
      end if;
   end process p_tap_cache_b;

   -- Estado de la cinta: QNICE -> core. tape_end es estable mucho antes de que suba
   -- tape_ready, asi que basta un cdc_stable del conjunto.
   tape_state_src <= qnice_tape_ready_i & qnice_tape_end_i;

   i_cdc_tape : entity work.cdc_stable
      generic map (
         G_DATA_SIZE    => 19,
         G_REGISTER_SRC => false
      )
      port map (
         src_clk_i  => qnice_clk_i,
         src_data_i => tape_state_src,
         dst_clk_i  => clk_main_i,
         dst_data_o => tape_state_dst
      ); -- i_cdc_tape

   -- tape_end y tape_ready cambian a la vez en QNICE: tape_end se copia mientras la cinta
   -- esta lista y tape_loaded sube 2 ciclos despues, con tape_end ya estable.
   p_tape_state : process (clk_main_i)
   begin
      if rising_edge(clk_main_i) then
         if tape_state_dst(18) = '1' then
            tape_end <= tape_state_dst(17 downto 0);
         end if;
         ready_d     <= tape_state_dst(18);
         ready_dd    <= ready_d and tape_state_dst(18);
         tape_loaded <= ready_dd and tape_state_dst(18);
         tap_load_pulse <= ready_dd and tape_state_dst(18) and not tape_loaded;  -- Oric.sv: fin de la descarga

         -- "Rewind tape" en el menu es una casilla: cada cambio es un rebobinado
         rewind_d     <= tape_rewind_i;
         rewind_pulse <= rewind_d xor tape_rewind_i;
      end if;
   end process p_tape_state;

end architecture synthesis;
