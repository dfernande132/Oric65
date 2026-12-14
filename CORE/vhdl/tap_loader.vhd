----------------------------------------------------------------------------------------------------
-- Oric65: dispositivo QNICE para cargar ficheros .TAP en la cache de cinta (Hito 4)
--
-- Es el equivalente M2M del "ioctl" de MiSTer (indice 1, "Load TAP file"): el firmware lee el
-- fichero de la SD y lo escribe byte a byte en este dispositivo (ventanas de 4 KiB, direccion =
-- desplazamiento en el fichero). La ventana 0xFFFF es la del protocolo CSR de M2M (qnice_csr):
--    STATUS = LDNG  -> empieza una carga: la cinta queda "fuera" (tape_ready_o = 0)
--    STATUS = OK    -> fichero entero escrito, con su tamano en FS_LO/FS_HI
--    PARSEST        -> respondemos READY (TAP valido) o ERROR. SIEMPRE respondemos: el firmware
--                      espera PARSEST sin timeout (leccion M1045 del QL).
--
-- Dominio QNICE (flanco de bajada, como todo lo que habla con QNICE). La cache esta en main.vhd;
-- aqui solo se generan su escritura y la lectura de vuelta para QNICE.
----------------------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.qnice_csr_pkg.all;

entity tap_loader is
   generic (
      G_MAX_SIZE : natural := 163840                       -- 160 KiB, limite de TAP de Oric.sv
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

      -- Puerto QNICE de la cache (main.vhd)
      cache_we_o      : out std_logic;
      cache_addr_o    : out std_logic_vector(17 downto 0);
      cache_data_o    : out std_logic_vector(7 downto 0);
      cache_data_i    : in  std_logic_vector(7 downto 0);

      -- Estado de la cinta (a cruzar al dominio del core en main.vhd)
      tape_ready_o    : out std_logic;
      tape_end_o      : out std_logic_vector(17 downto 0)
   );
end entity tap_loader;

architecture rtl of tap_loader is

   constant C_ERR_OK       : std_logic_vector(3 downto 0) := x"0";
   constant C_ERR_SIZE     : std_logic_vector(3 downto 0) := x"1";
   constant C_ERR_NOT_TAP  : std_logic_vector(3 downto 0) := x"2";

   -- 19 caracteres + "\n" (el firmware convierte el \n)
   constant C_ERROR_STRINGS : string_vector(0 to 15) := (
      0      => "OK                 \n",
      1      => "TAP de mas de 160KB\n",
      2      => "No es un TAP valido\n",
      others => "Error desconocido  \n"
   );

   signal req_status  : std_logic_vector(3 downto 0);
   signal req_length  : std_logic_vector(22 downto 0);
   signal resp_status : std_logic_vector(3 downto 0) := C_CSR_RESP_IDLE;
   signal resp_error  : std_logic_vector(3 downto 0) := C_ERR_OK;
   signal csr_data    : std_logic_vector(15 downto 0);
   signal csr_wait    : std_logic;
   signal csr         : std_logic;

   signal first_byte  : std_logic_vector(7 downto 0) := x"00";
   signal ready       : std_logic := '0';
   signal tape_end    : unsigned(17 downto 0) := (others => '0');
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

   -- Escritura en la cache: fuera de la ventana CSR y solo dentro de los 160 KiB
   in_range     <= '1' when unsigned(qnice_addr_i) < G_MAX_SIZE else '0';
   cache_we_o   <= qnice_ce_i and qnice_we_i and not csr and in_range;
   cache_addr_o <= qnice_addr_i(17 downto 0);
   cache_data_o <= qnice_data_i(7 downto 0);

   qnice_data_o <= csr_data when csr = '1' else x"00" & cache_data_i;
   qnice_wait_o <= csr_wait when csr = '1' else '0';

   p_state : process (qnice_clk_i)
      variable len : unsigned(22 downto 0);
   begin
      if falling_edge(qnice_clk_i) then
         -- primer byte del fichero: un TAP empieza por bytes de sincronismo $16
         if qnice_ce_i = '1' and qnice_we_i = '1' and csr = '0' and unsigned(qnice_addr_i) = 0 then
            first_byte <= qnice_data_i(7 downto 0);
         end if;

         len := unsigned(req_length);
         case req_status is
            when C_CSR_REQ_LDNG =>
               ready       <= '0';
               resp_status <= C_CSR_RESP_IDLE;
               resp_error  <= C_ERR_OK;

            when C_CSR_REQ_OK =>
               if resp_status = C_CSR_RESP_IDLE then
                  if len = 0 or len > G_MAX_SIZE then
                     resp_status <= C_CSR_RESP_ERROR;
                     resp_error  <= C_ERR_SIZE;
                  elsif first_byte /= x"16" then
                     resp_status <= C_CSR_RESP_ERROR;
                     resp_error  <= C_ERR_NOT_TAP;
                  else
                     tape_end    <= resize(len - 1, 18);
                     ready       <= '1';
                     resp_status <= C_CSR_RESP_READY;
                  end if;
               end if;

            when C_CSR_REQ_ERR =>
               ready       <= '0';
               resp_status <= C_CSR_RESP_IDLE;

            when others =>             -- IDLE: arranque del core, sin cinta
               null;
         end case;

         if qnice_rst_i = '1' then
            ready       <= '0';
            resp_status <= C_CSR_RESP_IDLE;
            resp_error  <= C_ERR_OK;
         end if;
      end if;
   end process p_state;

   tape_ready_o <= ready;
   tape_end_o   <= std_logic_vector(tape_end);

end architecture rtl;
