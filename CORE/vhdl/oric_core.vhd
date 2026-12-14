----------------------------------------------------------------------------------
-- Oric65 - Oric Atmos para MEGA65 sobre MiSTer2MEGA65
--
-- oric_core.vhd: el "Oric.sv" de MiSTer reducido a lo que necesita el Hito 1, en
-- el dominio de reloj del core (24 MHz). Contiene:
--
--   * El reset del core con el borrado de RAM, copiado de Oric.sv (clr_addr).
--   * La RAM de 64 KiB, con la misma latencia que en MiSTer: la direccion y el
--     dato se registran un ciclo (spram_addr/spram_d en Oric.sv) y la BRAM da el
--     dato al ciclo siguiente. La ULA muestrea el bus en ciclos fijos de su
--     secuenciador de 24 pasos, asi que esta latencia NO se puede cambiar.
--   * oricatmos.vhd sin Microdisc (G_MICRODISC = false) y con las ROMs fuera.
--   * La conversion de video de Oric.sv: ce_pix y los sincronismos en positivo.
--   * Hito 3: salidas por canal del AY (A, B, C) para la mezcla Mono/ABC/ACB de main.vhd.
--   * Hito 4: todo lo de cinta de Oric.sv (lineas 280-700) sin .sna ni savestates:
--     cassette.v + cas_sig_gen.v (modo Off, pulsos reales por CB1 de la VIA),
--     cload_patch_rom.v + tap_byte_streamer.v (modo Fast), tap_segment_loader.v
--     (modo Ultra) y tap_autorun_keys.v (Autoload: reset + CLOAD"" tecleado).
--     La cache del fichero TAP vive en main.vhd (la escribe QNICE); aqui solo se lee,
--     con 1 ciclo de latencia, igual que el spram.v de MiSTer.
--   * Hito 5: Microdisc con dos unidades (A y B) por la interfaz "SD" de MiSTer. El lado de
--     bloques (sd_ack, sd_buff_*) va en el reloj de QNICE (clk_sd_i); el cruce de dominios
--     lo hace main.vhd. fdd_ready, la proteccion contra escritura y disk_enable como Oric.sv
--     (modo Auto). Novedad: al meter el primer disco en A el Oric se reinicia solo y arranca
--     desde el disco, en cuanto el wd1793 termina de leer la imagen (scan EDSK).
--
-- Las ROMs no estan aqui: main.vhd las pone en BRAM de doble puerto para que
-- QNICE las cargue desde la SD. Este fichero solo saca la direccion y recibe los
-- datos, con un ciclo de latencia (igual que las entidades BASIC11A/BASIC10 de
-- MiSTer).
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity oric_core is
   generic (
      G_MICRODISC : boolean := false
   );
   port (
      clk_i            : in  std_logic;                       -- 24 MHz
      reset_hard_i     : in  std_logic;                       -- tambien reinicia la ULA
      reset_soft_i     : in  std_logic;

      -- ROMs (direccion comun, datos con 1 ciclo de latencia)
      rom_addr_o       : out std_logic_vector(13 downto 0);
      rom_atmos_i      : in  std_logic_vector(7 downto 0);
      rom_oric1_i      : in  std_logic_vector(7 downto 0);
      rom_md_i         : in  std_logic_vector(7 downto 0);
      rom_alt_i        : in  std_logic_vector(7 downto 0);    -- Hito 6: ROM alternativa (bios_din)
      rom_sel_i        : in  std_logic_vector(1 downto 0);    -- "00" Atmos, "01" Oric-1, "11" alternativa

      -- Teclado (interfaz PS/2 del keyboard.sv original; Hito 2)
      key_strobe_i     : in  std_logic;
      key_pressed_i    : in  std_logic;
      key_extended_i   : in  std_logic;
      key_code_i       : in  std_logic_vector(7 downto 0);

      -- Joystick (Hito 2b)
      joy_adapter_i    : in  std_logic_vector(1 downto 0);
      joystick_0_i     : in  std_logic_vector(7 downto 0);
      joystick_1_i     : in  std_logic_vector(7 downto 0);

      -- Video
      video_ce_o       : out std_logic;
      video_red_o      : out std_logic_vector(7 downto 0);
      video_green_o    : out std_logic_vector(7 downto 0);
      video_blue_o     : out std_logic_vector(7 downto 0);
      video_hs_o       : out std_logic;                       -- activo a nivel alto
      video_vs_o       : out std_logic;                       -- activo a nivel alto
      video_hblank_o   : out std_logic;
      video_vblank_o   : out std_logic;

      -- Audio (sin signo, como en Oric.sv): mezcla mono de 14 bits y canales de 12 bits
      psg_out_o        : out unsigned(13 downto 0);
      psg_a_o          : out unsigned(11 downto 0);
      psg_b_o          : out unsigned(11 downto 0);
      psg_c_o          : out unsigned(11 downto 0);

      -- Cinta (Hito 4)
      tape_cache_addr_o : out std_logic_vector(17 downto 0);
      tape_cache_q_i    : in  std_logic_vector(7 downto 0);   -- 1 ciclo de latencia
      tape_end_i        : in  std_logic_vector(17 downto 0);  -- ultima direccion valida
      tape_loaded_i     : in  std_logic;                      -- hay un TAP entero en la cache
      tap_load_pulse_i  : in  std_logic;                      -- 1 ciclo: acaba de cargarse un TAP
      tape_rewind_i     : in  std_logic;                      -- pulso: rebobinar
      tape_mode_i       : in  std_logic_vector(1 downto 0);   -- "00" Fast, "01" Ultra, "10" Off
      autoload_en_i     : in  std_logic;
      named_rewind_en_i : in  std_logic;
      tape_snd_o        : out std_logic;                      -- señal de la cinta (para oirla)
      tape_motor_o      : out std_logic;                      -- rele del motor (PB6 de la VIA)

      -- Disquetes (Hito 5). Dominio del core salvo donde se indica.
      img_mounted_i     : in  std_logic_vector(1 downto 0);   -- strobe de vdrives (A, B)
      img_readonly_i    : in  std_logic;
      img_size_i        : in  std_logic_vector(31 downto 0);
      disk_wp_i         : in  std_logic_vector(1 downto 0);   -- menu: proteger contra escritura (B, A)
      fdd_mode_i        : in  std_logic_vector(1 downto 0);   -- Hito 6: "00" Auto, "01" Off, "10" On
      auto_boot_i       : in  std_logic;                      -- Hito 6: reset al montar un disco en A
      sd_lba0_o         : out std_logic_vector(31 downto 0);
      sd_lba1_o         : out std_logic_vector(31 downto 0);
      sd_rd_o           : out std_logic_vector(1 downto 0);
      sd_wr_o           : out std_logic_vector(1 downto 0);
      sd_blk_o          : out std_logic_vector(3 downto 0);   -- sd_block de A (1..0) y B (3..2)
      sd_ack_sys_i      : in  std_logic_vector(1 downto 0);   -- sd_ack ya sincronizado al core
      fdd_led_o         : out std_logic;
      -- Lado SD, dominio de QNICE
      clk_sd_i          : in  std_logic;
      sd_ack_i          : in  std_logic_vector(1 downto 0);
      sd_blk_sd_i       : in  std_logic_vector(3 downto 0);
      sd_buff_addr_i    : in  std_logic_vector(8 downto 0);
      sd_buff_dout_i    : in  std_logic_vector(7 downto 0);
      sd_buff_wr_i      : in  std_logic;
      sd_din0_o         : out std_logic_vector(7 downto 0);
      sd_din1_o         : out std_logic_vector(7 downto 0)
   );
end entity oric_core;

architecture rtl of oric_core is

   -- Reset con borrado de RAM (Oric.sv, lineas "reg reset" / "clr_addr")
   signal reset          : std_logic := '1';
   signal clr_addr       : unsigned(16 downto 0) := (others => '0');
   signal reset_req      : std_logic;
   signal ula_rst_n      : std_logic;
   signal por_cnt        : unsigned(3 downto 0) := (others => '0');

   -- RAM
   type ram_t is array (0 to 65535) of std_logic_vector(7 downto 0);
   signal ram            : ram_t;
   signal ram_ad         : std_logic_vector(15 downto 0);
   signal ram_d          : std_logic_vector(7 downto 0);
   signal ram_we         : std_logic;
   signal ram_q          : std_logic_vector(7 downto 0);
   signal spram_addr     : std_logic_vector(15 downto 0) := (others => '0');
   signal spram_d        : std_logic_vector(7 downto 0)  := (others => '0');
   signal spram_we       : std_logic := '0';

   -- Video
   signal clk_pix        : std_logic;
   signal ce_pix         : std_logic := '0';
   signal r, g, b        : std_logic;
   signal hs, vs         : std_logic;
   signal hblank, vblank : std_logic;
   signal hsync, vsync   : std_logic := '0';

   -- Cinta (nombres de Oric.sv)
   signal tape_mode_fast, tape_mode_ultra, tape_mode_off : std_logic;
   signal casdout, cas_relay      : std_logic;
   signal tape_addr               : std_logic_vector(17 downto 0);
   signal tap_active              : std_logic;
   signal tap_ram_addr            : std_logic_vector(15 downto 0);
   signal tap_ram_data            : std_logic_vector(7 downto 0);
   signal tap_ram_we              : std_logic;
   signal tap_cache_addr          : std_logic_vector(17 downto 0);
   signal tap_byte_active         : std_logic;
   signal tap_byte_cache_addr     : std_logic_vector(17 downto 0);
   signal tap_byte_data           : std_logic_vector(7 downto 0);
   signal tap_start_rewind        : std_logic := '0';
   signal tap_start_rewind_ack    : std_logic;
   signal cload_patch_active      : std_logic;
   signal cload_patch_data        : std_logic_vector(7 downto 0);
   signal c000_we                 : std_logic;
   signal c000_data               : std_logic_vector(7 downto 0);
   signal named_cload_we          : std_logic;
   signal tap_sync_request        : std_logic;
   signal tap_byte_consume        : std_logic;
   signal seg_trigger             : std_logic;
   signal named_cload_rewind      : std_logic;
   signal cas_rewind              : std_logic;
   signal cas_en                  : std_logic;
   signal manual_reset_req        : std_logic;
   signal tap_autorun_reset_req   : std_logic;
   signal tap_autorun_active      : std_logic;
   signal tap_autorun_ps2_key     : std_logic_vector(10 downto 0);
   signal old_autorun_stb         : std_logic := '0';
   signal kbd_strobe, kbd_pressed, kbd_extended : std_logic;
   signal kbd_code                : std_logic_vector(7 downto 0);
   signal bios_addr               : std_logic_vector(13 downto 0);

   -- Disquetes (Hito 5)
   signal img_mounted4            : std_logic_vector(3 downto 0);
   signal img_mounted_d           : std_logic_vector(1 downto 0) := "00";
   signal img_wp                  : std_logic_vector(1 downto 0) := "00";
   signal fdd_ready               : std_logic := '0';
   signal fdd_busy                : std_logic;
   signal disk_enable             : std_logic;
   signal md_rd, md_wr            : std_logic_vector(3 downto 0);
   signal md_blk                  : std_logic_vector(7 downto 0);
   signal boot_state              : natural range 0 to 3 := 0;
   signal boot_timer              : unsigned(15 downto 0) := (others => '0');
   signal disk_reset_req          : std_logic;

   component cassette is
      port (
         clk       : in  std_logic;
         reset     : in  std_logic;
         rewind    : in  std_logic;
         en        : in  std_logic;
         tape_addr : out std_logic_vector(17 downto 0);
         tape_data : in  std_logic_vector(7 downto 0);
         tape_end  : in  std_logic_vector(17 downto 0);
         data      : out std_logic
      );
   end component;

   component tap_segment_loader is
      port (
         clk_sys         : in  std_logic;
         reset           : in  std_logic;
         trigger         : in  std_logic;
         tape_load_pulse : in  std_logic;
         tape_end        : in  std_logic_vector(17 downto 0);
         tape_data       : in  std_logic_vector(7 downto 0);
         cache_addr      : out std_logic_vector(17 downto 0);
         active          : out std_logic;
         ram_addr        : out std_logic_vector(15 downto 0);
         ram_data        : out std_logic_vector(7 downto 0);
         ram_we          : out std_logic
      );
   end component;

   component tap_byte_streamer is
      port (
         clk_sys          : in  std_logic;
         reset            : in  std_logic;
         consume          : in  std_logic;
         sync_request     : in  std_logic;
         named_rewind     : in  std_logic;
         start_rewind     : in  std_logic;
         tape_load_pulse  : in  std_logic;
         rewind           : in  std_logic;
         tape_end         : in  std_logic_vector(17 downto 0);
         tape_data        : in  std_logic_vector(7 downto 0);
         cache_addr       : out std_logic_vector(17 downto 0);
         active           : out std_logic;
         start_rewind_ack : out std_logic;
         byte_data        : out std_logic_vector(7 downto 0)
      );
   end component;

   component cload_patch_rom is
      port (
         ultra_enable   : in  std_logic;
         fast_enable    : in  std_logic;
         fast_byte_data : in  std_logic_vector(7 downto 0);
         rom_addr       : in  std_logic_vector(13 downto 0);
         patch_active   : out std_logic;
         patch_data     : out std_logic_vector(7 downto 0)
      );
   end component;

   component tap_autorun_keys is
      port (
         clk_sys        : in  std_logic;
         hard_reset     : in  std_logic;
         start          : in  std_logic;
         oric_reset     : in  std_logic;
         pravetz_layout : in  std_logic;
         reset_req      : out std_logic;
         active         : out std_logic;
         ps2_key        : out std_logic_vector(10 downto 0)
      );
   end component;

begin

   -- Oric.sv: manual_reset_req (OSD/boton) y el reset que pide el Autoload
   manual_reset_req <= reset_soft_i or reset_hard_i;
   reset_req        <= manual_reset_req or tap_autorun_reset_req or disk_reset_req;
   -- En MiSTer la ULA se reinicia solo con el "locked" del PLL. H6003: aqui solo al configurarse
   -- la FPGA (por_cnt), no con el reset de M2M. El firmware de M2M deja el core en reset todo el
   -- rato que esta en pantalla la bienvenida; si la ULA tambien se para, por VGA no hay sincronismos
   -- y el monitor no ensena nada (por HDMI si, porque ascal tiene su propia temporizacion).
   p_ula_por : process (clk_i)
   begin
      if rising_edge(clk_i) then
         if por_cnt /= 15 then
            por_cnt <= por_cnt + 1;
         end if;
      end if;
   end process p_ula_por;

   ula_rst_n <= '1' when por_cnt = 15 else '0';

   p_reset : process (clk_i)
   begin
      if rising_edge(clk_i) then
         if clr_addr /= to_unsigned(2**17 - 1, 17) then
            clr_addr <= clr_addr + 1;
         else
            reset <= '0';
         end if;
         if reset_req = '1' then
            clr_addr <= (others => '0');
            reset    <= '1';
         end if;
      end if;
   end process p_reset;

   -- Registro de entrada de la RAM (mux de Oric.sv sin snapshot ni savestate)
   p_ram_in : process (clk_i)
   begin
      if rising_edge(clk_i) then
         if reset = '1' then
            spram_d    <= x"01";                       -- Oric.sv: spram_d <= 1
            spram_addr <= std_logic_vector(clr_addr(15 downto 0));
            spram_we   <= '1';
         elsif tap_active = '1' then                   -- modo Ultra: copia de un segmento
            spram_d    <= tap_ram_data;
            spram_addr <= tap_ram_addr;
            spram_we   <= tap_ram_we;
         else
            spram_d    <= ram_d;
            spram_addr <= ram_ad;
            spram_we   <= ram_we;
         end if;
      end if;
   end process p_ram_in;

   -- RAM de 64 KiB (spram.v: q <= mem[address]; if (wren) mem[address] <= data)
   p_ram : process (clk_i)
   begin
      if rising_edge(clk_i) then
         ram_q <= ram(to_integer(unsigned(spram_addr)));
         if spram_we = '1' then
            ram(to_integer(unsigned(spram_addr))) <= spram_d;
         end if;
      end if;
   end process p_ram;

   i_oric : entity work.oricatmos
      generic map (
         G_MICRODISC => G_MICRODISC
      )
      port map (
         CLK_IN           => clk_i,
         RESET            => reset,
         key_pressed      => kbd_pressed,
         key_extended     => kbd_extended,
         key_code         => kbd_code,
         key_strobe       => kbd_strobe,
         pravetz_layout   => '0',
         K7_TAPEIN        => casdout,
         K7_TAPEOUT       => open,                    -- sin grabacion, como en MiSTer
         K7_REMOTE        => cas_relay,
         PSG_OUT_A        => psg_a_o,
         PSG_OUT_B        => psg_b_o,
         PSG_OUT_C        => psg_c_o,
         PSG_OUT          => psg_out_o,
         VIDEO_CLK        => clk_pix,
         VIDEO_R          => r,
         VIDEO_G          => g,
         VIDEO_B          => b,
         VIDEO_HBLANK     => hblank,
         VIDEO_VBLANK     => vblank,
         VIDEO_HSYNC      => hs,
         VIDEO_VSYNC      => vs,
         VIDEO_SYNC       => open,
         ram_ad           => ram_ad,
         ram_d            => ram_d,
         ram_q            => ram_q,
         ram_cs           => open,
         ram_oe           => open,
         ram_we           => ram_we,
         phi2             => open,
         fd_led           => fdd_led_o,
         fdd_ready        => fdd_ready,
         fdd_busy         => fdd_busy,
         fdd_reset        => '0',
         fdd_layout       => '0',
         joystick_adapter => joy_adapter_i,
         joystick_0       => joystick_0_i,
         joystick_1       => joystick_1_i,
         pll_locked       => ula_rst_n,
         disk_enable      => disk_enable,
         rom              => rom_sel_i,
         bios_addr        => bios_addr,
         bios_din         => rom_alt_i,
         img_mounted      => img_mounted4,
         img_wp           => "11" & (img_wp or disk_wp_i),
         img_size         => img_size_i,
         sd_lba_fd0       => sd_lba0_o,
         sd_lba_fd1       => sd_lba1_o,
         sd_lba_fd2       => open,
         sd_lba_fd3       => open,
         sd_rd            => md_rd,
         sd_wr            => md_wr,
         sd_ack           => "00" & sd_ack_i,
         CLK_SD           => clk_sd_i,
         sd_ack_sys       => "00" & sd_ack_sys_i,
         sd_blk           => md_blk,
         sd_blk_sd        => "0000" & sd_blk_sd_i,
         sd_buff_addr     => sd_buff_addr_i,
         sd_dout          => sd_buff_dout_i,
         sd_din_fd0       => sd_din0_o,
         sd_din_fd1       => sd_din1_o,
         sd_din_fd2       => open,
         sd_din_fd3       => open,
         sd_dout_strobe   => sd_buff_wr_i,
         sd_din_strobe    => '0',
         cpu_halt         => tap_active or tap_byte_active,
         save_halted      => open,
         cpu_regs_q       => open,
         via_snap_q       => open,
         ay_snap_rd_q     => open,
         ay_snap_creg_q   => open,
         ay_snap_env_q    => open,
         ula_snap_mode_q  => open,
         patch_active     => cload_patch_active,
         patch_data       => cload_patch_data,
         c000_we          => c000_we,
         c000_data        => c000_data,
         named_cload_we   => named_cload_we,
         tape_byte_enable => tape_mode_fast,
         tap_sync_request => tap_sync_request,
         tap_byte_consume => tap_byte_consume,
         rom_atmos_din    => rom_atmos_i,
         rom_oric1_din    => rom_oric1_i,
         rom_md_din       => rom_md_i
      ); -- i_oric

   rom_addr_o <= bios_addr;

   ----------------------------------------------------------------------------------------------
   -- Hito 5: disquetes. Unidades C y D sin conectar (no hay imagen nunca: img_mounted a 0).
   ----------------------------------------------------------------------------------------------
   img_mounted4 <= "00" & img_mounted_i;
   sd_rd_o      <= md_rd(1 downto 0);
   sd_wr_o      <= md_wr(1 downto 0);
   sd_blk_o     <= md_blk(3 downto 0);

   -- Oric.sv: disk_enable = ~fdd_ready (modo "Auto" del menu de MiSTer). Con disco, el
   -- Microdisc arranca desde su EPROM; sin disco, el Oric arranca en BASIC.
   -- Hito 6: menu "FDD controller" como en Oric.sv: Auto / Off (BASIC) / On (siempre Microdisc).
   disk_enable <= '1'           when fdd_mode_i = "01" else
                  '0'           when fdd_mode_i = "10" else
                  not fdd_ready;

   -- Oric.sv: fdd_ready <= |img_size en cada montaje, e img_wp de la unidad montada.
   -- Arranque automatico: si no habia disco y se monta uno en A, reset del Oric en cuanto el
   -- wd1793 termina de recorrer la imagen (fdd_busy), porque en ese rato el FDC no atiende
   -- ordenes. El reset NO puede durar todo el recorrido: el reset del Oric para tambien el
   -- ce del FDC (microdisc.vhd) y el recorrido no avanzaria. boot_timer evita quedarse
   -- esperando si fdd_busy no llega a subir.
   p_disk : process (clk_i)
   begin
      if rising_edge(clk_i) then
         img_mounted_d <= img_mounted_i;
         for i in 0 to 1 loop
            if img_mounted_i(i) = '1' and img_mounted_d(i) = '0' then
               if img_size_i /= x"00000000" then
                  img_wp(i) <= img_readonly_i;
               else
                  img_wp(i) <= '0';
               end if;
            end if;
         end loop;

         if img_mounted_i /= "00" then
            if img_size_i /= x"00000000" then
               fdd_ready <= '1';
               if fdd_ready = '0' and img_mounted_i(0) = '1' and boot_state = 0 and auto_boot_i = '1' and fdd_mode_i /= "01" then
                  boot_state <= 1;
                  boot_timer <= (others => '1');
               end if;
            else
               fdd_ready <= '0';
            end if;
         end if;

         case boot_state is
            when 1 =>                                    -- esperar a que empiece el scan
               if fdd_busy = '1' then
                  boot_state <= 2;
               elsif boot_timer = 0 then
                  boot_state <= 0;
               else
                  boot_timer <= boot_timer - 1;
               end if;
            when 2 =>                                    -- esperar a que acabe
               if fdd_busy = '0' then
                  boot_state <= 3;
               end if;
            when 3 =>                                    -- un ciclo de reset_req
               boot_state <= 0;
            when others => null;
         end case;
      end if;
   end process p_disk;

   disk_reset_req <= '1' when boot_state = 3 else '0';

   ----------------------------------------------------------------------------------------------
   -- Teclado: el Autoload teclea CLOAD"" con eventos PS/2 como los de MiSTer. tap_autorun_keys
   -- marca cada evento invirtiendo el bit 10 (Oric.sv saca el strobe con un xor).
   ----------------------------------------------------------------------------------------------
   p_autorun_stb : process (clk_i)
   begin
      if rising_edge(clk_i) then
         old_autorun_stb <= tap_autorun_ps2_key(10);
      end if;
   end process p_autorun_stb;

   kbd_strobe   <= (old_autorun_stb xor tap_autorun_ps2_key(10)) when tap_autorun_active = '1' else key_strobe_i;
   kbd_pressed  <= tap_autorun_ps2_key(9)           when tap_autorun_active = '1' else key_pressed_i;
   kbd_extended <= tap_autorun_ps2_key(8)           when tap_autorun_active = '1' else key_extended_i;
   kbd_code     <= tap_autorun_ps2_key(7 downto 0)  when tap_autorun_active = '1' else key_code_i;

   ----------------------------------------------------------------------------------------------
   -- Cinta (Oric.sv)
   ----------------------------------------------------------------------------------------------
   tape_mode_fast  <= '1' when tape_mode_i = "00" else '0';
   tape_mode_ultra <= '1' when tape_mode_i = "01" else '0';
   tape_mode_off   <= '1' when tape_mode_i(1) = '1' else '0';

   tape_snd_o   <= casdout;
   tape_motor_o <= cas_relay;

   i_autorun : tap_autorun_keys
      port map (
         clk_sys        => clk_i,
         hard_reset     => manual_reset_req,
         start          => tap_load_pulse_i and autoload_en_i,
         oric_reset     => reset,
         pravetz_layout => '0',
         reset_req      => tap_autorun_reset_req,
         active         => tap_autorun_active,
         ps2_key        => tap_autorun_ps2_key
      ); -- i_autorun

   -- Rebobinado logico del modo Fast al cargar un TAP o al resetear con cinta
   p_start_rewind : process (clk_i)
   begin
      if rising_edge(clk_i) then
         if tap_load_pulse_i = '1' or ((manual_reset_req = '1' or tap_autorun_reset_req = '1') and tape_loaded_i = '1') then
            tap_start_rewind <= '1';
         elsif tap_start_rewind_ack = '1' then
            tap_start_rewind <= '0';
         end if;
      end if;
   end process p_start_rewind;

   i_patch : cload_patch_rom
      port map (
         ultra_enable   => tape_mode_ultra,
         fast_enable    => tape_mode_fast,
         fast_byte_data => tap_byte_data,
         rom_addr       => bios_addr,
         patch_active   => cload_patch_active,
         patch_data     => cload_patch_data
      ); -- i_patch

   -- Modo Off. En MiSTer rewind = tapeRewind | (descarga en curso): aqui la descarga es
   -- "tape_loaded_i = 0", y cassette.v rebobina con cualquier flanco de rewind.
   cas_rewind <= tape_rewind_i or not tape_loaded_i;
   cas_en     <= cas_relay and tape_loaded_i and tape_mode_off;

   i_cassette : cassette
      port map (
         clk       => clk_i,
         reset     => reset,
         rewind    => cas_rewind,
         en        => cas_en,
         tape_addr => tape_addr,
         tape_data => tape_cache_q_i,
         tape_end  => tape_end_i,
         data      => casdout
      ); -- i_cassette

   -- Modo Ultra
   seg_trigger <= '1' when c000_we = '1' and c000_data = x"01" and tape_mode_ultra = '1' and tape_loaded_i = '1' else '0';

   i_tap_seg : tap_segment_loader
      port map (
         clk_sys         => clk_i,
         reset           => reset,
         trigger         => seg_trigger,
         tape_load_pulse => tap_load_pulse_i,
         tape_end        => tape_end_i,
         tape_data       => tape_cache_q_i,
         cache_addr      => tap_cache_addr,
         active          => tap_active,
         ram_addr        => tap_ram_addr,
         ram_data        => tap_ram_data,
         ram_we          => tap_ram_we
      ); -- i_tap_seg

   -- Modo Fast
   named_cload_rewind <= named_cload_we and tape_mode_fast and tape_loaded_i and named_rewind_en_i;

   i_tap_byte : tap_byte_streamer
      port map (
         clk_sys          => clk_i,
         reset            => reset,
         consume          => tap_byte_consume and tape_mode_fast and tape_loaded_i,
         sync_request     => tap_sync_request and tape_mode_fast and tape_loaded_i,
         named_rewind     => named_cload_rewind,
         start_rewind     => tap_start_rewind and tape_mode_fast and tape_loaded_i,
         tape_load_pulse  => tap_load_pulse_i,
         rewind           => tape_rewind_i,
         tape_end         => tape_end_i,
         tape_data        => tape_cache_q_i,
         cache_addr       => tap_byte_cache_addr,
         active           => tap_byte_active,
         start_rewind_ack => tap_start_rewind_ack,
         byte_data        => tap_byte_data
      ); -- i_tap_byte

   -- Direccion de la cache (Oric.sv file_selected_addr, sin .sna ni savestates)
   tape_cache_addr_o <= tap_cache_addr      when tap_active = '1' else
                        tap_byte_cache_addr when tap_byte_active = '1' else
                        tape_addr;

   -- Video (Oric.sv): ce_pix es el pulso de reloj de pixel (6 MHz) retrasado un
   -- ciclo; HSync/VSync se invierten a activo alto y VSync se alinea con HSync.
   p_video : process (clk_i)
   begin
      if rising_edge(clk_i) then
         ce_pix <= clk_pix;
         if ce_pix = '1' then
            hsync <= not hs;
            if hsync = '0' and hs = '0' then
               vsync <= not vs;
            end if;
         end if;
      end if;
   end process p_video;

   video_ce_o     <= ce_pix;
   video_red_o    <= (others => r);
   video_green_o  <= (others => g);
   video_blue_o   <= (others => b);
   video_hs_o     <= hsync;
   video_vs_o     <= vsync;
   video_hblank_o <= hblank;
   video_vblank_o <= vblank;

end architecture rtl;
