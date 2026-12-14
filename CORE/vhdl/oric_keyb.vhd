----------------------------------------------------------------------------------------------------
-- Oric65: teclado del MEGA65 -> interfaz PS/2 del keyboard.sv de Oric_MiSTer
--
-- El framework M2M recorre las 80 teclas del MEGA65 (key_num_i, 1000 barridos por segundo) y dice
-- en key_pressed_n_i, ya sin rebotes y activo a nivel bajo, si la tecla esta pulsada. Este modulo
-- guarda el estado de cada tecla y, cuando cambia, genera un evento como los de MiSTer:
-- strobe de un ciclo + make/break + extended + scancode PS/2 (set 2). Asi keyboard.sv, que ya trae
-- la matriz 8x8 del Oric, no se toca.
--
-- Corre en el dominio del core (clk_main). Con el OSD abierto M2M da todas las teclas por sueltas,
-- asi que al abrirlo el Oric recibe la liberacion de lo que estuviera pulsado.
--
-- Distribucion (posicional, salvo donde el simbolo del MEGA65 coincide con el del Oric):
--    letras, numeros, espacio, RETURN, coma, punto, barra: igual
--    INST/DEL -> DEL        ESC -> ESC          CTRL -> CTRL       ALT -> FUNCT
--    -  -> -                +  -> =  (Shift da +, como en el Oric)  =  -> =
--    :  -> ;  (Shift da :)  ;  -> '  (Shift da ")                   @  -> [      *  -> ]
--    libra -> \             cursores -> cursores (las cuatro teclas del MEGA65)
--    RESTORE -> boton de reset del Oric (NMI, reinicio en caliente)
-- Sin uso: HELP (abre el OSD), MEGA, TAB, NO SCROLL, CAPS LOCK, flecha arriba, F1-F14, RUN/STOP.
----------------------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity oric_keyb is
   port (
      clk_i           : in  std_logic;

      -- Del framework M2M
      key_num_i       : in  integer range 0 to 79;
      key_pressed_n_i : in  std_logic;

      -- Hacia keyboard.sv (a traves de oric_core/oricatmos)
      key_strobe_o    : out std_logic;
      key_pressed_o   : out std_logic;
      key_extended_o  : out std_logic;
      key_code_o      : out std_logic_vector(7 downto 0)
   );
end entity oric_keyb;

architecture rtl of oric_keyb is

   -- bit 9: tecla con uso, bit 8: extended, bits 7..0: scancode PS/2
   type map_t is array(0 to 79) of std_logic_vector(9 downto 0);

   constant C_NONE : std_logic_vector(9 downto 0) := "0000000000";
   function k(code : std_logic_vector(7 downto 0)) return std_logic_vector is
   begin
      return "10" & code;
   end function;
   function kx(code : std_logic_vector(7 downto 0)) return std_logic_vector is
   begin
      return "11" & code;
   end function;

   -- Numeros de tecla del MEGA65: M2M/vhdl/m2m_keyb.vhd y la plantilla CORE/vhdl/keyboard.vhd
   constant C_MAP : map_t := (
       0 => k(x"66"),   -- INST/DEL      -> DEL
       1 => k(x"5A"),   -- RETURN
       2 => kx(x"74"),  -- CRSR derecha
       7 => kx(x"72"),  -- CRSR abajo
       8 => k(x"26"),   -- 3
       9 => k(x"1D"),   -- W
      10 => k(x"1C"),   -- A
      11 => k(x"25"),   -- 4
      12 => k(x"1A"),   -- Z
      13 => k(x"1B"),   -- S
      14 => k(x"24"),   -- E
      15 => k(x"12"),   -- SHIFT izquierdo
      16 => k(x"2E"),   -- 5
      17 => k(x"2D"),   -- R
      18 => k(x"23"),   -- D
      19 => k(x"36"),   -- 6
      20 => k(x"21"),   -- C
      21 => k(x"2B"),   -- F
      22 => k(x"2C"),   -- T
      23 => k(x"22"),   -- X
      24 => k(x"3D"),   -- 7
      25 => k(x"35"),   -- Y
      26 => k(x"34"),   -- G
      27 => k(x"3E"),   -- 8
      28 => k(x"32"),   -- B
      29 => k(x"33"),   -- H
      30 => k(x"3C"),   -- U
      31 => k(x"2A"),   -- V
      32 => k(x"46"),   -- 9
      33 => k(x"43"),   -- I
      34 => k(x"3B"),   -- J
      35 => k(x"45"),   -- 0
      36 => k(x"3A"),   -- M
      37 => k(x"42"),   -- K
      38 => k(x"44"),   -- O
      39 => k(x"31"),   -- N
      40 => k(x"55"),   -- +             -> =
      41 => k(x"4D"),   -- P
      42 => k(x"4B"),   -- L
      43 => k(x"4E"),   -- -
      44 => k(x"49"),   -- .
      45 => k(x"4C"),   -- :             -> ;
      46 => k(x"54"),   -- @             -> [
      47 => k(x"41"),   -- ,
      48 => k(x"5D"),   -- libra         -> \
      49 => k(x"5B"),   -- *             -> ]
      50 => k(x"52"),   -- ;             -> '
      52 => k(x"59"),   -- SHIFT derecho
      53 => k(x"55"),   -- =
      55 => k(x"4A"),   -- /
      56 => k(x"16"),   -- 1
      58 => k(x"14"),   -- CTRL
      59 => k(x"1E"),   -- 2
      60 => k(x"29"),   -- ESPACIO
      62 => k(x"15"),   -- Q
      66 => k(x"11"),   -- ALT           -> FUNCT
      71 => k(x"76"),   -- ESC
      73 => kx(x"75"),  -- CRSR arriba
      74 => kx(x"6B"),  -- CRSR izquierda
      75 => k(x"09"),   -- RESTORE       -> NMI (boton de reset del Oric, F10 en MiSTer)
      others => C_NONE
   );

   signal state : std_logic_vector(79 downto 0) := (others => '0');  -- '1' = pulsada

begin

   p_events : process(clk_i)
      variable pressed : std_logic;
      variable entry   : std_logic_vector(9 downto 0);
   begin
      if rising_edge(clk_i) then
         key_strobe_o <= '0';
         pressed := not key_pressed_n_i;
         entry   := C_MAP(key_num_i);

         -- Sin reset a proposito: keyboard.sv tampoco borra sus teclas en el reset, asi los dos
         -- lados siguen de acuerdo con el teclado fisico.
         if state(key_num_i) /= pressed then
            state(key_num_i) <= pressed;
            if entry(9) = '1' then
               key_strobe_o   <= '1';
               key_pressed_o  <= pressed;
               key_extended_o <= entry(8);
               key_code_o     <= entry(7 downto 0);
            end if;
         end if;
      end if;
   end process p_events;

end architecture rtl;
