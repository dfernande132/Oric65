----------------------------------------------------------------------------------
-- Oric65 - Oric Atmos para MEGA65 sobre MiSTer2MEGA65
--
-- oric_mount_buf.vhd: buffer de las imagenes de disco (unidades A y B) en HyperRAM.
--
-- Una imagen EDSK puede llegar a 1 MB (el wd1793 de MiSTer acepta como mucho 1 MB) y el
-- master de Sedoric ya ocupa 737 KB: dos unidades no caben en BRAM. Como en C64MEGA65
-- (CORE/vhdl/mount_buf_wrapper.vhd, de MJoergen y sy2002, GPL v3, del que esto es una
-- copia casi literal), el buffer es solo para QNICE: el firmware carga ahi el fichero y
-- luego bombea sectores al wd1793 por los registros de vdrives. El core nunca lo lee.
--
-- QNICE ve un dispositivo con ventanas de 4k y un byte por direccion (C_DEV_ORIC_MOUNT_A/B).
-- qnice2hyperram empaqueta dos bytes por palabra y avm_fifo cruza al reloj de la HyperRAM.
-- Mapa (palabras de 16 bits): A = G_BASE_ADDRESS, B = G_BASE_ADDRESS + 0x100000 (1 Mpal = 2 MB,
-- desde que se aceptan imagenes MFM_DISK de hasta 2 MB).
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity oric_mount_buf is
   generic (
      G_BASE_ADDRESS : std_logic_vector(21 downto 0)     -- direccion de palabra de la unidad A
   );
   port (
      -- Dominio QNICE
      qnice_clk_i        : in  std_logic;
      qnice_rst_i        : in  std_logic;
      qnice_drive_i      : in  std_logic;                -- 0 = unidad A, 1 = unidad B
      qnice_addr_i       : in  std_logic_vector(27 downto 0);
      qnice_data_i       : in  std_logic_vector(15 downto 0);
      qnice_ce_i         : in  std_logic;
      qnice_we_i         : in  std_logic;
      qnice_data_o       : out std_logic_vector(15 downto 0);
      qnice_wait_o       : out std_logic;

      -- Dominio de la HyperRAM: maestro Avalon hacia hr_core_* de mega65.vhd
      hr_clk_i           : in  std_logic;
      hr_rst_i           : in  std_logic;
      hr_write_o         : out std_logic;
      hr_read_o          : out std_logic;
      hr_address_o       : out std_logic_vector(31 downto 0);
      hr_writedata_o     : out std_logic_vector(15 downto 0);
      hr_byteenable_o    : out std_logic_vector( 1 downto 0);
      hr_burstcount_o    : out std_logic_vector( 7 downto 0);
      hr_readdata_i      : in  std_logic_vector(15 downto 0);
      hr_readdatavalid_i : in  std_logic;
      hr_waitrequest_i   : in  std_logic
   );
end entity oric_mount_buf;

architecture synthesis of oric_mount_buf is

   signal qnice_hr_base       : unsigned(31 downto 0);
   signal qnice_hr_addr       : std_logic_vector(31 downto 0);
   signal qnice_hr_wait       : std_logic;
   signal qnice_hr_data       : std_logic_vector(15 downto 0);
   signal qnice_hr_byteenable : std_logic_vector( 1 downto 0);

   signal qnice_avm_write         : std_logic;
   signal qnice_avm_read          : std_logic;
   signal qnice_avm_address       : std_logic_vector(31 downto 0);
   signal qnice_avm_writedata     : std_logic_vector(15 downto 0);
   signal qnice_avm_byteenable    : std_logic_vector( 1 downto 0);
   signal qnice_avm_burstcount    : std_logic_vector( 7 downto 0);
   signal qnice_avm_readdata      : std_logic_vector(15 downto 0);
   signal qnice_avm_readdatavalid : std_logic;
   signal qnice_avm_waitrequest   : std_logic;

begin

   qnice_hr_base <= ("0000000000" & unsigned(G_BASE_ADDRESS)) + x"00100000" when qnice_drive_i = '1' else
                    ("0000000000" & unsigned(G_BASE_ADDRESS));

   -- Direccion de byte qnice_addr_i(27..1) sobre la base de palabra; el bit 0 elige el byte.
   qnice_hr_addr <= std_logic_vector(("00000" & unsigned(qnice_addr_i(27 downto 1))) + qnice_hr_base);

   qnice_hr_byteenable <= "10" when qnice_addr_i(0) = '1' else
                          "01";

   p_read : process (all)
   begin
      qnice_data_o <= x"0000";
      qnice_wait_o <= '0';
      if qnice_ce_i = '1' then
         qnice_wait_o <= qnice_hr_wait;
         if qnice_addr_i(0) = '1' then
            qnice_data_o <= x"00" & qnice_hr_data(15 downto 8);
         else
            qnice_data_o <= x"00" & qnice_hr_data(7 downto 0);
         end if;
      end if;
   end process p_read;

   i_qnice2hyperram : entity work.qnice2hyperram
      port map (
         clk_i                 => qnice_clk_i,
         rst_i                 => qnice_rst_i,
         s_qnice_wait_o        => qnice_hr_wait,
         s_qnice_address_i     => qnice_hr_addr,
         s_qnice_cs_i          => qnice_ce_i,
         s_qnice_write_i       => qnice_we_i,
         s_qnice_writedata_i   => qnice_data_i(7 downto 0) & qnice_data_i(7 downto 0),
         s_qnice_byteenable_i  => qnice_hr_byteenable,
         s_qnice_readdata_o    => qnice_hr_data,
         m_avm_write_o         => qnice_avm_write,
         m_avm_read_o          => qnice_avm_read,
         m_avm_address_o       => qnice_avm_address,
         m_avm_writedata_o     => qnice_avm_writedata,
         m_avm_byteenable_o    => qnice_avm_byteenable,
         m_avm_burstcount_o    => qnice_avm_burstcount,
         m_avm_readdata_i      => qnice_avm_readdata,
         m_avm_readdatavalid_i => qnice_avm_readdatavalid,
         m_avm_waitrequest_i   => qnice_avm_waitrequest
      ); -- i_qnice2hyperram

   i_avm_fifo : entity work.avm_fifo
      generic map (
         G_WR_DEPTH     => 16,
         G_RD_DEPTH     => 16,
         G_FILL_SIZE    => 1,
         G_ADDRESS_SIZE => 32,
         G_DATA_SIZE    => 16
      )
      port map (
         s_clk_i               => qnice_clk_i,
         s_rst_i               => qnice_rst_i,
         s_avm_waitrequest_o   => qnice_avm_waitrequest,
         s_avm_write_i         => qnice_avm_write,
         s_avm_read_i          => qnice_avm_read,
         s_avm_address_i       => qnice_avm_address,
         s_avm_writedata_i     => qnice_avm_writedata,
         s_avm_byteenable_i    => qnice_avm_byteenable,
         s_avm_burstcount_i    => qnice_avm_burstcount,
         s_avm_readdata_o      => qnice_avm_readdata,
         s_avm_readdatavalid_o => qnice_avm_readdatavalid,
         m_clk_i               => hr_clk_i,
         m_rst_i               => hr_rst_i,
         m_avm_waitrequest_i   => hr_waitrequest_i,
         m_avm_write_o         => hr_write_o,
         m_avm_read_o          => hr_read_o,
         m_avm_address_o       => hr_address_o,
         m_avm_writedata_o     => hr_writedata_o,
         m_avm_byteenable_o    => hr_byteenable_o,
         m_avm_burstcount_o    => hr_burstcount_o,
         m_avm_readdata_i      => hr_readdata_i,
         m_avm_readdatavalid_i => hr_readdatavalid_i
      ); -- i_avm_fifo

end architecture synthesis;
