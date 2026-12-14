----------------------------------------------------------------------------------------------------
-- Oric65: dispositivo QNICE para cargar una ROM alternativa de 16 KiB desde el menu (Hito 6)
--
-- Equivalente M2M de "Load Alternative Bios" de MiSTer (FC2,ROM). El firmware escribe el fichero
-- byte a byte (ventanas de 4 KiB, direccion = desplazamiento en el fichero) y usa el protocolo CSR
-- de M2M en la ventana 0xFFFF, igual que tap_loader.vhd:
--    STATUS = LDNG  -> empieza una carga: la ROM queda "fuera" (rom_ready_o = 0)
--    STATUS = OK    -> fichero entero escrito, con su tamano en FS_LO/FS_HI
--    PARSEST        -> respondemos READY (16384 bytes exactos) o ERROR. SIEMPRE respondemos:
--                      el firmware espera PARSEST sin timeout (leccion M1045 del QL).
--
-- Dominio QNICE (flanco de bajada). La BRAM de la ROM esta en main.vhd.
----------------------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.qnice_csr_pkg.all;

entity rom_loader is
   generic (
      G_ROM_SIZE : natural := 16384
   );
   port (
      qnice_clk_i     : in  std_logic;
      qnice_rst_i     : in  std_logic;
      qnice_addr_i    : in  std_logic_vector(27 downto 0);
      qnice_data_i    : in  std_logic_vector(15 downto 0);
      qnice_ce_i      : in  std_logic;
      qnice_we_i      : in  std_logic;
      qnice_data_o    : out std_logic_vector(15 downto 0);
      qnice_wait_o    : out std_logic;

      -- Puerto QNICE de la BRAM (main.vhd)
      rom_we_o        : out std_logic;
      rom_addr_o      : out std_logic_vector(13 downto 0);
      rom_data_o      : out std_logic_vector(7 downto 0);
      rom_data_i      : in  std_logic_vector(7 downto 0);

      rom_ready_o     : out std_logic                       -- a cruzar al dominio del core
   );
end entity rom_loader;

architecture rtl of rom_loader is

   constant C_ERR_OK       : std_logic_vector(3 downto 0) := x"0";
   constant C_ERR_SIZE     : std_logic_vector(3 downto 0) := x"1";

   -- 19 caracteres + "\n" (el firmware convierte el \n)
   constant C_ERROR_STRINGS : string_vector(0 to 15) := (
      0      => "OK                 \n",
      1      => "ROM: deben ser 16KB\n",
      others => "Error desconocido  \n"
   );

   signal req_status  : std_logic_vector(3 downto 0);
   signal req_length  : std_logic_vector(22 downto 0);
   signal resp_status : std_logic_vector(3 downto 0) := C_CSR_RESP_IDLE;
   signal resp_error  : std_logic_vector(3 downto 0) := C_ERR_OK;
   signal csr_data    : std_logic_vector(15 downto 0);
   signal csr_wait    : std_logic;
   signal csr         : std_logic;

   signal ready       : std_logic := '0';
   signal in_range    : std_logic;

begin

   i_csr : entity work.qnice_csr
      generic map (
         G_ERROR_STRINGS => C_ERROR_STRINGS
      )
      port map (
         qnice_clk_i          => qnice_clk_i,
         qnice_rst_i          => qnice_rst_i,
         qnice_addr_i         => qnice_addr_i,
         qnice_data_i         => qnice_data_i,
         qnice_ce_i           => qnice_ce_i,
         qnice_we_i           => qnice_we_i,
         qnice_data_o         => csr_data,
         qnice_wait_o         => csr_wait,
         qnice_csr_o          => csr,
         qnice_req_status_o   => req_status,
         qnice_req_length_o   => req_length,
         qnice_resp_status_i  => resp_status,
         qnice_resp_error_i   => resp_error,
         qnice_resp_address_i => (others => '0')
      ); -- i_csr

   -- Escritura en la BRAM: fuera de la ventana CSR y solo dentro de los 16 KiB
   in_range   <= '1' when unsigned(qnice_addr_i) < G_ROM_SIZE else '0';
   rom_we_o   <= qnice_ce_i and qnice_we_i and not csr and in_range;
   rom_addr_o <= qnice_addr_i(13 downto 0);
   rom_data_o <= qnice_data_i(7 downto 0);

   qnice_data_o <= csr_data when csr = '1' else x"00" & rom_data_i;
   qnice_wait_o <= csr_wait when csr = '1' else '0';

   p_state : process (qnice_clk_i)
   begin
      if falling_edge(qnice_clk_i) then
         case req_status is
            when C_CSR_REQ_LDNG =>
               ready       <= '0';
               resp_status <= C_CSR_RESP_IDLE;
               resp_error  <= C_ERR_OK;

            when C_CSR_REQ_OK =>
               if resp_status = C_CSR_RESP_IDLE then
                  if unsigned(req_length) /= G_ROM_SIZE then
                     resp_status <= C_CSR_RESP_ERROR;
                     resp_error  <= C_ERR_SIZE;
                  else
                     ready       <= '1';
                     resp_status <= C_CSR_RESP_READY;
                  end if;
               end if;

            when C_CSR_REQ_ERR =>
               ready       <= '0';
               resp_status <= C_CSR_RESP_IDLE;

            when others =>             -- IDLE: arranque del core, sin ROM alternativa
               null;
         end case;

         if qnice_rst_i = '1' then
            ready       <= '0';
            resp_status <= C_CSR_RESP_IDLE;
            resp_error  <= C_ERR_OK;
         end if;
      end if;
   end process p_state;

   rom_ready_o <= ready;

end architecture rtl;
