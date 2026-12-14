-- Stubs de simulacion para los modulos Verilog que GHDL no puede compilar.
-- Solo para la prueba de arranque: sin teclas, sin joystick, AY mudo.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity keyboard is port (
  clk_sys, reset, key_pressed, key_extended, key_strobe : in std_logic;
  key_code : in std_logic_vector(7 downto 0); pravetz_layout : in std_logic;
  col : in std_logic_vector(2 downto 0); row_mask : in std_logic_vector(7 downto 0);
  kbd_int, swnmi, swrst : out std_logic);
end; architecture s of keyboard is begin kbd_int <= '0'; swnmi <= '0'; swrst <= '0'; end;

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
end; architecture s of psg is begin
  q <= (others=>'1'); ioaq <= (others=>'1'); iobq <= (others=>'1');
  MIX <= (others=>'0'); A <= (others=>'0'); B <= (others=>'0'); C <= (others=>'0');
  snap_rd_q <= (others=>'0'); snap_creg_q <= (others=>'0'); snap_env_q <= (others=>'0');
end;
