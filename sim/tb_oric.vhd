-- Testbench de arranque del Oric65 (Hito 1).
-- Arranca el Atmos con la ROM extraida (atmos.rom) y vuelca fotogramas
-- visibles (240x224) como PPM, mas un volcado de todos los pixeles para
-- comparar dos variantes del RTL byte a byte.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
use std.textio.all;
entity tb_oric is
  generic (ROM_FILE : string := "atmos.rom"; FRAMES : natural := 100;
           OUT_PREFIX : string := "out"; SNAP_EVERY : natural := 25;
           TYPE_AT : natural := 0);  -- Hito 2: fotograma en que se empieza a teclear (0 = no teclear)
end;
architecture t of tb_oric is
  signal clk : std_logic := '0';
  signal rst_hard : std_logic := '1';
  type rom_t is array(0 to 16383) of std_logic_vector(7 downto 0);
  impure function load_rom(f : string) return rom_t is
    type cf is file of character; file fh : cf open read_mode is f;
    variable r : rom_t; variable c : character;
  begin
    for i in r'range loop read(fh, c); r(i) := std_logic_vector(to_unsigned(character'pos(c), 8)); end loop;
    return r;
  end;
  constant ROM : rom_t := load_rom(ROM_FILE);
  signal rom_addr : std_logic_vector(13 downto 0);
  signal rom_q : std_logic_vector(7 downto 0) := x"00";
  signal ce, hs, vs, hb, vb : std_logic;
  signal r, g, b : std_logic_vector(7 downto 0);
  signal done : boolean := false;
  -- Hito 2: teclado del MEGA65 simulado (barrido como el de M2M, pero mas rapido)
  signal frame_no : natural := 0;
  signal kb_num : integer range 0 to 79 := 0;
  signal kb_pressed_n : std_logic := '1';
  signal held : std_logic_vector(79 downto 0) := (others => '0');
  signal k_strobe, k_pressed, k_ext : std_logic;
  signal k_code : std_logic_vector(7 downto 0);
begin
  clk <= not clk after 20833 ps when not done;   -- 24 MHz
  rst_hard <= '0' after 2 us;
  process(clk) begin if rising_edge(clk) then rom_q <= ROM(to_integer(unsigned(rom_addr))); end if; end process;

  -- Barrido: 32 ciclos por tecla (M2M usa ~300); el Oric lee el teclado 100 veces por segundo.
  process(clk)
    variable cnt : natural range 0 to 31 := 0;
  begin
    if rising_edge(clk) then
      if cnt = 31 then cnt := 0; kb_num <= (kb_num + 1) mod 80; else cnt := cnt + 1; end if;
      kb_pressed_n <= not held(kb_num);
    end if;
  end process;

  -- Teclea PRINT 2+2 y RETURN con numeros de tecla del MEGA65. Cada pulsacion dura 4 fotogramas
  -- y cada pausa otros 4. El "+" es SHIFT (15) + la tecla "+" (40), que da "=" sin SHIFT.
  process
    type seq_t is array(natural range <>) of integer;
    constant SEQ : seq_t := (41, 17, 33, 39, 22, 60, 59, -40, 59, 1);
    procedure wait_frames(n : natural) is
      variable t : natural;
    begin
      t := frame_no + n;
      while frame_no < t loop wait until frame_no'event; end loop;
    end procedure;
  begin
    if TYPE_AT = 0 then wait; end if;
    wait_frames(TYPE_AT);
    for i in SEQ'range loop
      if SEQ(i) < 0 then held(15) <= '1'; wait_frames(2); held(-SEQ(i)) <= '1';
      else held(SEQ(i)) <= '1'; end if;
      report "tecla MEGA65 " & integer'image(abs(SEQ(i))) & " pulsada" severity note;
      wait_frames(4);
      held <= (others => '0');
      wait_frames(4);
    end loop;
    wait;
  end process;

  keyb : entity work.oric_keyb port map (
    clk_i => clk, key_num_i => kb_num, key_pressed_n_i => kb_pressed_n,
    key_strobe_o => k_strobe, key_pressed_o => k_pressed, key_extended_o => k_ext, key_code_o => k_code);

  dut : entity work.oric_core port map (
    clk_i => clk, reset_hard_i => rst_hard, reset_soft_i => rst_hard,
    rom_addr_o => rom_addr, rom_atmos_i => rom_q, rom_oric1_i => x"FF", rom_md_i => x"FF",
    rom_sel_i => "00", key_strobe_i => k_strobe, key_pressed_i => k_pressed, key_extended_i => k_ext,
    key_code_i => k_code, joy_adapter_i => "00", joystick_0_i => x"00", joystick_1_i => x"00",
    video_ce_o => ce, video_red_o => r, video_green_o => g, video_blue_o => b,
    video_hs_o => hs, video_vs_o => vs, video_hblank_o => hb, video_vblank_o => vb,
    psg_out_o => open, psg_a_o => open, psg_b_o => open, psg_c_o => open,
    -- Hito 4: sin cinta en esta simulacion GHDL (la cinta se simula con verilator/run.sh)
    tape_cache_addr_o => open, tape_cache_q_i => x"00", tape_end_i => (others => '0'),
    tape_loaded_i => '0', tap_load_pulse_i => '0', tape_rewind_i => '0', tape_mode_i => "00",
    autoload_en_i => '0', named_rewind_en_i => '0', tape_snd_o => open, tape_motor_o => open);

  process(clk)
    type fb_t is array(0 to 239, 0 to 223) of std_logic_vector(2 downto 0);
    variable fb : fb_t;
    variable x, y, frame : natural := 0;
    variable vs_d, hb_d : std_logic := '0';
    variable line_has : boolean := false;
    file dump : text open write_mode is OUT_PREFIX & "_pixels.txt";
    variable dl : line;
    procedure write_ppm(n : natural) is
      file f : text open write_mode is OUT_PREFIX & "_f" & integer'image(n) & ".ppm";
      variable l : line;
    begin
      write(l, string'("P3 240 224 1")); writeline(f, l);
      for yy in 0 to 223 loop
        for xx in 0 to 239 loop
          write(l, character'val(48 + to_integer(unsigned'('0' & fb(xx,yy)(2)))));
          write(l, ' ');
          write(l, character'val(48 + to_integer(unsigned'('0' & fb(xx,yy)(1)))));
          write(l, ' ');
          write(l, character'val(48 + to_integer(unsigned'('0' & fb(xx,yy)(0)))));
          write(l, ' ');
        end loop;
        writeline(f, l);
      end loop;
    end procedure;
  begin
    if rising_edge(clk) and ce = '1' then
      if vs = '1' and vs_d = '0' then
        if frame mod SNAP_EVERY = 0 or frame = FRAMES then write_ppm(frame); end if;
        report "frame " & integer'image(frame) severity note;
        frame := frame + 1; frame_no <= frame; y := 0;
        if frame > FRAMES then done <= true; end if;
      end if;
      if hb = '1' and hb_d = '0' and line_has then y := y + 1; line_has := false; end if;
      if hb = '0' and vb = '0' then
        if hb_d = '1' then x := 0; end if;
        if x < 240 and y < 224 then fb(x, y) := r(0) & g(0) & b(0); end if;
        write(dl, std_logic_vector'(r(0) & g(0) & b(0))); 
        x := x + 1; line_has := true;
        if x = 240 then writeline(dump, dl); end if;
      end if;
      vs_d := vs; hb_d := hb;
    end if;
  end process;
end;
