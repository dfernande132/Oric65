-- Modelos VHDL para simular el Hito 2 con GHDL (que no lee Verilog):
--  * keyboard: traduccion literal de Oric_MiSTer/rtl/keyboard.sv (sin la capa Pravetz).
--  * psg: solo el banco de registros y el puerto A de psg.v (el Oric pone ahi la mascara de filas
--    del teclado). Sin sonido.
--  * joystick: stub, como en el Hito 1.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity keyboard is port (
  clk_sys, reset, key_pressed, key_extended, key_strobe : in std_logic;
  key_code : in std_logic_vector(7 downto 0); pravetz_layout : in std_logic;
  col : in std_logic_vector(2 downto 0); row_mask : in std_logic_vector(7 downto 0);
  kbd_int, swnmi, swrst : out std_logic);
end;
architecture m of keyboard is
  -- sw(c)(r): tecla en columna c, fila r de la matriz del Oric
  type mat_t is array(0 to 7) of std_logic_vector(7 downto 0);
  signal sw : mat_t := (others => (others => '0'));
  signal rst_i, nmi_i : std_logic := '0';
  procedure set(signal m : inout mat_t; c, r : natural; v : std_logic) is begin m(c)(r) <= v; end;
begin
  swrst <= rst_i; swnmi <= nmi_i;
  process(clk_sys) begin
    if rising_edge(clk_sys) then
      if reset = '1' then rst_i <= '0'; nmi_i <= '0';
      elsif key_strobe = '1' then
        case key_code is
          when x"45" => set(sw,7,2,key_pressed); when x"16" => set(sw,0,5,key_pressed);
          when x"1e" => set(sw,2,6,key_pressed); when x"26" => set(sw,0,7,key_pressed);
          when x"25" => set(sw,2,3,key_pressed); when x"2e" => set(sw,0,2,key_pressed);
          when x"36" => set(sw,2,1,key_pressed); when x"3d" => set(sw,0,0,key_pressed);
          when x"3e" => set(sw,7,0,key_pressed); when x"46" => set(sw,3,1,key_pressed);
          when x"1c" => set(sw,6,5,key_pressed); when x"32" => set(sw,2,2,key_pressed);
          when x"21" => set(sw,2,7,key_pressed); when x"23" => set(sw,1,7,key_pressed);
          when x"24" => set(sw,6,3,key_pressed); when x"2b" => set(sw,1,3,key_pressed);
          when x"34" => set(sw,6,2,key_pressed); when x"33" => set(sw,6,1,key_pressed);
          when x"43" => set(sw,5,1,key_pressed); when x"3b" => set(sw,1,0,key_pressed);
          when x"42" => set(sw,3,0,key_pressed); when x"4b" => set(sw,7,1,key_pressed);
          when x"3a" => set(sw,2,0,key_pressed); when x"31" => set(sw,0,1,key_pressed);
          when x"44" => set(sw,5,2,key_pressed); when x"4d" => set(sw,5,3,key_pressed);
          when x"15" => set(sw,1,6,key_pressed); when x"2d" => set(sw,1,2,key_pressed);
          when x"1b" => set(sw,6,6,key_pressed); when x"2c" => set(sw,1,1,key_pressed);
          when x"3c" => set(sw,5,0,key_pressed); when x"2a" => set(sw,0,3,key_pressed);
          when x"1d" => set(sw,6,7,key_pressed); when x"22" => set(sw,0,6,key_pressed);
          when x"35" => set(sw,6,0,key_pressed); when x"1a" => set(sw,2,5,key_pressed);
          when x"75" => set(sw,4,3,key_pressed); when x"72" => set(sw,4,6,key_pressed);
          when x"6b" => set(sw,4,5,key_pressed); when x"74" => set(sw,4,7,key_pressed);
          when x"59" => set(sw,7,4,key_pressed); when x"12" => set(sw,4,4,key_pressed);
          when x"29" => set(sw,4,0,key_pressed); when x"41" => set(sw,4,1,key_pressed);
          when x"49" => set(sw,4,2,key_pressed); when x"5a" => set(sw,7,5,key_pressed);
          when x"4a" => set(sw,7,3,key_pressed); when x"55" => set(sw,7,7,key_pressed);
          when x"11" => set(sw,5,4,key_pressed); when x"66" | x"71" => set(sw,5,5,key_pressed);
          when x"5b" => set(sw,5,6,key_pressed); when x"54" => set(sw,5,7,key_pressed);
          when x"5d" => set(sw,3,6,key_pressed); when x"4e" => set(sw,3,3,key_pressed);
          when x"52" => set(sw,3,7,key_pressed); when x"4c" => set(sw,3,2,key_pressed);
          when x"76" => set(sw,1,5,key_pressed); when x"14" => set(sw,2,4,key_pressed);
          when x"78" => rst_i <= key_pressed; when x"09" => nmi_i <= key_pressed;
          when others => null;
        end case;
      end if;
    end if;
  end process;
  process(clk_sys)
    variable c : natural;
  begin
    if rising_edge(clk_sys) then
      c := to_integer(unsigned(col));
      if (sw(c) and not row_mask) /= x"00" then kbd_int <= '1'; else kbd_int <= '0'; end if;
    end if;
  end process;
end;

library ieee; use ieee.std_logic_1164.all;
entity joystick is port (
  clk_sys : in std_logic; joystick_0, joystick_1 : in std_logic_vector(7 downto 0);
  adapter : in std_logic_vector(1 downto 0); via_strobe : in std_logic;
  via_pa_in : in std_logic_vector(7 downto 0);
  joy_value, joy_mask : out std_logic_vector(7 downto 0));
end; architecture s of joystick is begin joy_value <= (others=>'0'); joy_mask <= (others=>'0'); end;

library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity psg is port (
  clock, ce, reset, bdir, bc1, sel : in std_logic;
  d : in std_logic_vector(7 downto 0); q : out std_logic_vector(7 downto 0);
  ioad : in std_logic_vector(7 downto 0); ioaq : out std_logic_vector(7 downto 0);
  iobd : in std_logic_vector(7 downto 0); iobq : out std_logic_vector(7 downto 0);
  MIX : out unsigned(13 downto 0); A, B, C : out unsigned(11 downto 0);
  snap_we : in std_logic; snap_addr : in std_logic_vector(3 downto 0);
  snap_data : in std_logic_vector(7 downto 0); snap_creg_we : in std_logic;
  snap_creg : in std_logic_vector(3 downto 0); snap_rd_addr : in std_logic_vector(3 downto 0);
  snap_rd_q : out std_logic_vector(7 downto 0); snap_creg_q, snap_env_q : out std_logic_vector(3 downto 0));
end;
architecture m of psg is
  type regs_t is array(0 to 15) of std_logic_vector(7 downto 0);
  signal regs : regs_t := (others => (others => '0'));
  signal addr : natural range 0 to 15 := 0;
begin
  process(clock, reset) begin
    if reset = '0' then addr <= 0; regs <= (others => (others => '0'));
    elsif rising_edge(clock) then
      if ce = '1' then
        if bdir = '1' and bc1 = '1' and d(7 downto 4) = "0000" then addr <= to_integer(unsigned(d(3 downto 0))); end if;
        if bdir = '1' and bc1 = '0' then regs(addr) <= d; end if;
      end if;
    end if;
  end process;
  q <= (others => 'Z') when bdir = '0' and bc1 = '0' else
       regs(14) when addr = 14 and regs(7)(6) = '1' else
       ioad when addr = 14 else
       regs(15) when addr = 15 and regs(7)(7) = '1' else
       iobd when addr = 15 else
       regs(addr);
  ioaq <= regs(14); iobq <= regs(15);
  MIX <= (others=>'0'); A <= (others=>'0'); B <= (others=>'0'); C <= (others=>'0');
  snap_rd_q <= (others=>'0'); snap_creg_q <= std_logic_vector(to_unsigned(addr,4)); snap_env_q <= (others=>'0');
end;

-- Hito 4: modulos de cinta de MiSTer (Verilog) como stubs en reposo para GHDL.
library ieee; use ieee.std_logic_1164.all;
entity cassette is port (clk, reset, rewind, en : in std_logic; tape_addr : out std_logic_vector(17 downto 0);
  tape_data : in std_logic_vector(7 downto 0); tape_end : in std_logic_vector(17 downto 0); data : out std_logic);
end; architecture s of cassette is begin tape_addr <= (others => '0'); data <= '0'; end;
library ieee; use ieee.std_logic_1164.all;
entity tap_segment_loader is port (clk_sys, reset, trigger, tape_load_pulse : in std_logic;
  tape_end : in std_logic_vector(17 downto 0); tape_data : in std_logic_vector(7 downto 0);
  cache_addr : out std_logic_vector(17 downto 0); active : out std_logic; ram_addr : out std_logic_vector(15 downto 0);
  ram_data : out std_logic_vector(7 downto 0); ram_we : out std_logic);
end; architecture s of tap_segment_loader is begin cache_addr <= (others => '0'); active <= '0';
  ram_addr <= (others => '0'); ram_data <= (others => '0'); ram_we <= '0'; end;
library ieee; use ieee.std_logic_1164.all;
entity tap_byte_streamer is port (clk_sys, reset, consume, sync_request, named_rewind, start_rewind,
  tape_load_pulse, rewind : in std_logic; tape_end : in std_logic_vector(17 downto 0);
  tape_data : in std_logic_vector(7 downto 0); cache_addr : out std_logic_vector(17 downto 0);
  active, start_rewind_ack : out std_logic; byte_data : out std_logic_vector(7 downto 0));
end; architecture s of tap_byte_streamer is begin cache_addr <= (others => '0'); active <= '0';
  start_rewind_ack <= '0'; byte_data <= x"16"; end;
library ieee; use ieee.std_logic_1164.all;
entity cload_patch_rom is port (ultra_enable, fast_enable : in std_logic; fast_byte_data : in std_logic_vector(7 downto 0);
  rom_addr : in std_logic_vector(13 downto 0); patch_active : out std_logic; patch_data : out std_logic_vector(7 downto 0));
end; architecture s of cload_patch_rom is begin patch_active <= '0'; patch_data <= x"00"; end;
library ieee; use ieee.std_logic_1164.all;
entity tap_autorun_keys is port (clk_sys, hard_reset, start, oric_reset, pravetz_layout : in std_logic;
  reset_req, active : out std_logic; ps2_key : out std_logic_vector(10 downto 0));
end; architecture s of tap_autorun_keys is begin reset_req <= '0'; active <= '0'; ps2_key <= (others => '0'); end;
