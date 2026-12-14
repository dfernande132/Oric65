----------------------------------------------------------------------------------
-- MiSTer2MEGA65 Framework
--
-- Configuration data for the Shell
--
-- MiSTer2MEGA65 done by sy2002 and MJoergen in 2023 and licensed under GPL v3
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity config is
port (
   clk_i       : in std_logic;

   -- bits 27 .. 12:    select configuration data block; called "Selector" hereafter
   -- bits 11 downto 0: address the up to 4k the configuration data
   address_i   : in std_logic_vector(27 downto 0);

   -- config data
   data_o      : out std_logic_vector(15 downto 0)
);
end entity config;

architecture beh of config is

--------------------------------------------------------------------------------------------------------------------
-- String and character constants (specific for the Anikki-16x16 font)
--------------------------------------------------------------------------------------------------------------------

-- !!! DO NOT TOUCH !!!
constant CHR_LINE_1  : character := character'val(196);
constant CHR_LINE_5  : string := CHR_LINE_1 & CHR_LINE_1 & CHR_LINE_1 & CHR_LINE_1 & CHR_LINE_1;
constant CHR_LINE_10 : string := CHR_LINE_5 & CHR_LINE_5;
constant CHR_LINE_50 : string := CHR_LINE_10 & CHR_LINE_10 & CHR_LINE_10 & CHR_LINE_10 & CHR_LINE_10;

--------------------------------------------------------------------------------------------------------------------
-- Welcome and Help Screens (Selectors 0x1000 .. 0x1FFF)
--------------------------------------------------------------------------------------------------------------------

-- define the amount of WHS array elements: between 1 and 16
constant WHS_RECORDS   : natural := 2;   -- Oric65: bienvenida + ayuda (Hito 6)

-- define the maximum amount of pages per WHS array element: between 1 and 256
-- (this is necessary because Vivado does not support unconstrained arrays in a record)
constant WHS_MAX_PAGES : natural := 3;

 -- !!! DO NOT TOUCH !!!
constant SEL_WHS           : std_logic_vector(15 downto 0) := x"1000";
type WHS_INDEX_TYPE is array (0 to WHS_MAX_PAGES - 1) of natural;
type WHS_RECORD_TYPE is record
   page_count  : natural;
   page_start  : WHS_INDEX_TYPE;
   page_length : WHS_INDEX_TYPE;
end record;
type WHS_RECORD_ARRAY_TYPE is array (0 to WHS_RECORDS - 1) of WHS_RECORD_TYPE;

-- START YOUR CONFIGURATION BELOW THIS LINE

-- Define all your screens as string constants. They will be synthesized as ROMs.
-- You can name these string constants as you want to, as long as you make them part of the WHS array (see below).
--
-- WHS array position 0 is defined as the "Welcome Screen" as controled by WELCOME_ACTIVE and WELCOME_AT_RESET.
-- If you are not using a Welcome Screen but only Help menu items, then you need to leave WHS array pos. 0 empty.
--
-- WHS array position 1 and onwards is for all the Option Menu items tagged as "Help": The first one in the
-- Options menu is WHS array pos. 1, the second one in the menu is WHS array pos. 2 and so on.
--
-- Maximum 16 WHS array positions: The selector's bits 11 downto 8 select the WHS array position; 0=Welcome Screen
-- That means a maximum of 15 menu items in the Options menu can be tagged as "Help"
-- The selector's bits 7 downto 0 are selecting the page within the WHS array, so maximum 256 pages per Welcome Screen or Help menu item
--
-- Within a selector's address range, address 0 is the beginning of the string itself, while address 0xFFF of the 4k
-- window contains the amount of pages, so each zero-terminated string can be up to 4095 bytes = 4094 characters long.

constant SCR_WELCOME : string :=

   -- Oric65: lines of 28 characters at most (VGA_DX / FONT_DX = 30 columns minus the frame).
   "Oric65 V1.0 for MEGA65\n" &
   "Atmos, Oric-1, tape & disk\n\n" &

   "Port of the MiSTer core\n" &
   "to MEGA65 by @dfsantos\n\n" &

   "Powered by MiSTer2MEGA65\n" &
   "(sy2002 and MJoergen)\n\n" &

   "MiSTer Oric core:\n" &
   "rampa and Sorgelig, based\n" &
   "on the MiST/SiDi Oric\n\n" &

   "RESTORE = Oric reset\n" &
   "Tapes: /ORIC65/GAMES/TAP/\n" &
   "Disks: /ORIC65/GAMES/DSK/\n" &
   "ROMs:  /ORIC65/ROM/\n\n" &

   "Help      Options menu\n" &
   "Space     Continue\n";

-- Hito 6: help (menu line " Help" = WHS(1)), three pages
constant SCR_HELP_1 : string :=
   "Help 1/3: keyboard\n\n" &
   "Keys follow their position,\n" &
   "except where the MEGA65\n" &
   "symbol matches:\n\n" &
   "ALT         FUNCT\n" &
   "CTRL        CTRL\n" &
   "INST/DEL    DEL\n" &
   "ESC         ESC\n" &
   "+           = (Shift: +)\n" &
   ":           ; (Shift: :)\n" &
   ";           ' (Shift: """")\n" &
   "@  *        [  ]\n" &
   "Pound       \ \n" &
   "Cursors     cursors\n" &
   "RESTORE     Oric reset\n" &
   "HELP        this menu\n\n" &
   "Cursor right: next page\n";

constant SCR_HELP_2 : string :=
   "Help 2/3: tapes and disks\n\n" &
   "TAP: loads a .TAP. With\n" &
   "Autoload the Oric types\n" &
   "CLOAD"""" by itself. Fast and\n" &
   "Ultra need the Atmos.\n\n" &
   "Drive A/B: mounts an EDSK\n" &
   ".DSK. The first disk in A\n" &
   "boots the Oric from it\n" &
   "(Disks > Auto boot on\n" &
   "insert).\n\n" &
   "Write protect is on by\n" &
   "default. Turn it off in\n" &
   "Disks to save: the red LED\n" &
   "means data is still being\n" &
   "written to the SD card.\n" &
   "Do not power off then.\n";

constant SCR_HELP_3 : string :=
   "Help 3/3: models and ROMs\n\n" &
   "Machine: Oric Atmos or\n" &
   "Oric-1. Changing it resets\n" &
   "the Oric. Oric-1 needs\n" &
   "/ORIC65/ROM/oric1.rom; if\n" &
   "missing, Atmos is used.\n\n" &
   "Custom ROM: a 16 KB .ROM\n" &
   "that replaces the model's\n" &
   "ROM until power off.\n\n" &
   "Disks: EDSK or MFM_DISK\n" &
   "images up to 2 MB.\n\n" &
   "Joystick > Keyboard: the\n" &
   "stick presses the cursors\n" &
   "and Space (most games).\n" &
   "PASE/IJK: only for games\n" &
   "that support them.\n\n" &
   "Settings are saved if\n" &
   "/ORIC65/oric65.cfg exists.\n";

constant WHS_DATA : string := SCR_WELCOME & SCR_HELP_1 & SCR_HELP_2 & SCR_HELP_3;

constant SCR_WELCOME_START : natural := 0;
constant SCR_HELP_1_START  : natural := SCR_WELCOME'length;
constant SCR_HELP_2_START  : natural := SCR_HELP_1_START + SCR_HELP_1'length;
constant SCR_HELP_3_START  : natural := SCR_HELP_2_START + SCR_HELP_2'length;

constant WHS : WHS_RECORD_ARRAY_TYPE := (
   0 => (page_count    => 1,
         page_start    => (SCR_WELCOME_START,  0, 0),
         page_length   => (SCR_WELCOME'length, 0, 0)),
   1 => (page_count    => 3,
         page_start    => (SCR_HELP_1_START,  SCR_HELP_2_START,  SCR_HELP_3_START),
         page_length   => (SCR_HELP_1'length, SCR_HELP_2'length, SCR_HELP_3'length))
);

--------------------------------------------------------------------------------------------------------------------
-- Set start folder for file browser and specify config file for menu persistence (Selectors 0x0100 and 0x0101)
--------------------------------------------------------------------------------------------------------------------

-- !!! DO NOT TOUCH !!!
constant SEL_DIR_START     : std_logic_vector(15 downto 0) := x"0100";
constant SEL_CFG_FILE      : std_logic_vector(15 downto 0) := x"0101";

-- START YOUR CONFIGURATION BELOW THIS LINE

constant DIR_START         : string := "/oric65/games";
constant CFG_FILE          : string := "/oric65/oric65.cfg";

--------------------------------------------------------------------------------------------------------------------
-- General configuration settings: Reset, Pause, OSD behavior, Ascal, etc. (Selector 0x0110)
--------------------------------------------------------------------------------------------------------------------

constant SEL_GENERAL       : std_logic_vector(15 downto 0) := x"0110";  -- !!! DO NOT TOUCH !!!

-- START YOUR CONFIGURATION BELOW THIS LINE

-- at a minimum, keep the reset line active for this amount of "QNICE loops" (see gencfg.asm).
-- "0" means: deactivate this feature
constant RESET_COUNTER     : natural := 100;

-- put the core in PAUSE state if any OSD opens
constant OPTM_PAUSE        : boolean := false;

-- show the welcome screen in general
constant WELCOME_ACTIVE    : boolean := true;

-- shall the welcome screen also be shown after the core is reset?
-- (only relevant if WELCOME_ACTIVE is true)
constant WELCOME_AT_RESET  : boolean := true;

-- keyboard and joystick connection during reset and OSD
constant KEYBOARD_AT_RESET : boolean := false;
constant JOY_1_AT_RESET    : boolean := false;
constant JOY_2_AT_RESET    : boolean := false;

constant KEYBOARD_AT_OSD   : boolean := false;
constant JOY_1_AT_OSD      : boolean := false;
constant JOY_2_AT_OSD      : boolean := false;

-- Avalon Scaler settings (see ascal.vhd, used for HDMI output only)
-- 0=set ascal mode (via QNICE's ascal_mode_o) to the value of the config.vhd constant ASCAL_MODE
-- 1=do nothing, leave ascal mode alone, custom QNICE assembly code can still change it via M2M$ASCAL_MODE
--               and QNICE's CSR will be set to not automatically sync ascal_mode_i
-- 2=keep ascal mode in sync with the QNICE input register ascal_mode_i:
--   use this if you want to control the ascal mode for example via the Options menu
--   where you would wire the output of certain options menu bits with ascal_mode_i
constant ASCAL_USAGE       : natural := 2;
constant ASCAL_MODE        : natural := 0;   -- see ascal.vhd for the meaning of this value

-- Save on-screen-display settings if the file specified by CFG_FILE exists and if it has
-- the length of OPTM_SIZE bytes. If the first byte of the file has the value 0xFF then it
-- is considered as "default", i.e. the menu items specified by OPTM_G_STDSEL are selected.
-- If the file does not exists, then settings are not saved and OPTM_G_STDSEL always denotes the standard settings.
constant SAVE_SETTINGS     : boolean := true;   -- Oric65 Hito 6: /oric65/oric65.cfg (si existe y mide OPTM_SIZE)

-- Delay in ms between the last write request to a virtual drive from the core and the start of the
-- cache flushing (i.e. writing to the SD card). Since every new write from the core invalidates the cache,
-- and therefore leads to a completely new writing of the cache (flushing), this constant prevents thrashing.
-- The default is 2 seconds (2000 ms). Should be reasonable for many systems, but if you have a very fast
-- or very slow system, you might need to change this constant.
--
-- Constraint (@TODO): Currently we have only one constant for all virtual drives, i.e. the delay is
-- the same for all virtual drives. This might be absolutely OK; future will tell. If we need to have
-- more flexibility: vdrives.vhd already supports one delay per virtual drive. All what would need
-- to be done in such a case is: Enhance config.vhd to have more constants plus enhance the initialization
-- routine VD_INIT in vdrives.asm (tagged by @TODO) to store different values in the appropriate registers.
constant VD_ANTI_THRASHING_DELAY : natural := 2000;

-- Amount of bytes saved in one iteration of the background saving (buffer flushing) process
-- Constraint (@TODO): Similar constraint as in VD_ANTI_THRASHING_DELAY: Only one value for all drives.
-- shell.asm and shell_vars.asm already supports distinct values per drive; config.vhd and VD_INIT would
-- needs to be updated in case we would need this feature in future
constant VD_ITERATION_SIZE       : natural := 100;

--------------------------------------------------------------------------------------------------------------------
-- Name and version of the core  (Selector 0x0200)
--------------------------------------------------------------------------------------------------------------------

-- !!! DO NOT TOUCH !!!
constant SEL_CORENAME      : std_logic_vector(15 downto 0) := x"0200";

-- START YOUR CONFIGURATION BELOW THIS LINE

-- Currently this is only used in the debug console. Use the welcome screen and the
-- help system to display the name and version of your core to the end user
constant CORENAME          : string := "Oric65 V1.0";

--------------------------------------------------------------------------------------------------------------------
-- "Help" menu / Options menu  (Selectors 0x0300 .. 0x0312): DO NOT TOUCH
--------------------------------------------------------------------------------------------------------------------

-- !!! DO NOT TOUCH !!! Selectors for accessing the menu configuration data
constant SEL_OPTM_ITEMS       : std_logic_vector(15 downto 0) := x"0300";
constant SEL_OPTM_GROUPS      : std_logic_vector(15 downto 0) := x"0301";
constant SEL_OPTM_STDSEL      : std_logic_vector(15 downto 0) := x"0302";
constant SEL_OPTM_LINES       : std_logic_vector(15 downto 0) := x"0303";
constant SEL_OPTM_START       : std_logic_vector(15 downto 0) := x"0304";
constant SEL_OPTM_ICOUNT      : std_logic_vector(15 downto 0) := x"0305";
constant SEL_OPTM_MOUNT_DRV   : std_logic_vector(15 downto 0) := x"0306";
constant SEL_OPTM_SINGLESEL   : std_logic_vector(15 downto 0) := x"0307";
constant SEL_OPTM_MOUNT_STR   : std_logic_vector(15 downto 0) := x"0308";
constant SEL_OPTM_DIMENSIONS  : std_logic_vector(15 downto 0) := x"0309";
constant SEL_OPTM_SAVING_STR  : std_logic_vector(15 downto 0) := x"030A";
constant SEL_OPTM_HELP        : std_logic_vector(15 downto 0) := x"0310";
constant SEL_OPTM_CRTROM      : std_logic_vector(15 downto 0) := x"0311";
constant SEL_OPTM_CRTROM_STR  : std_logic_vector(15 downto 0) := x"0312";

-- !!! DO NOT TOUCH !!! Configuration constants for OPTM_GROUPS (shell.asm and menu.asm expect them to be like this)
constant OPTM_G_TEXT       : integer := 16#00000#;         -- text that cannot be selected
constant OPTM_G_CLOSE      : integer := 16#000FF#;        -- menu items that closes menu
constant OPTM_G_STDSEL     : integer := 16#00100#;        -- item within a group that is selected by default
constant OPTM_G_LINE       : integer := 16#00200#;        -- draw a line at this position
constant OPTM_G_START      : integer := 16#00400#;        -- selector / cursor position after startup (only use once!)
                                                          -- 16#00800# is used in OPTM_G_MOUNT_DRV (OPTM_G_SINGLESEL)
constant OPTM_G_HEADLINE   : integer := 16#01000#;        -- like OPTM_G_TEXT but will be shown in a brigher color
                                                          -- 16#02000# is used in OPTM_G_HELP (plus OPTM_G_SINGLESEL)
                                                          -- 16#04000# is used in OPTM_G_SUBMENU
constant OPTM_G_SINGLESEL  : integer := 16#08000#;        -- single select item
constant OPTM_G_MOUNT_DRV  : integer := 16#08800#;        -- line item means: mount drive; first occurance = drive 0, second = drive 1, ...
constant OPTM_G_HELP       : integer := 16#0A000#;        -- line item means: help screen; first occurance = WHS(1), second = WHS(2), ...
constant OPTM_G_SUBMENU    : integer := 16#0C000#;        -- starts/ends a section that is treated as submenu
constant OPTM_G_LOAD_ROM   : integer := 16#18000#;        -- line item means: load ROM; first occurance = rom 0, second = rom 1, ...

constant OPTM_GTC          : natural := 17;                -- Amount of significant bits in OPTM_G_* constants

-- @TODO/REMINDER: If we added in future more configuration constants that are not meant to be saved in the
-- configuration file, such as OPTM_G_MOUNT_DRV and OPTM_G_LOAD_ROM, then we need to make sure that we
-- also extend _ROSMS_4A and _ROSMC_NEXTBIT in options.asm accordingly.
-- Also: Right now OPTM_G_SUBMENU cannot have a "selected" state (and therefore cannot be saved in the config file)
-- and therefore _ROSMS_4A and _ROSMC_NEXTBIT are not yet handling the situation. If we decided to change that in future,
-- we would need to define the right semantics everywhere.

--------------------------------------------------------------------------------------------------------------------
-- "Help" menu / Options menu: START YOUR CONFIGURATION BELOW THIS LINE
--------------------------------------------------------------------------------------------------------------------

-- Strings with which %s will be replaced in case the menu item is of type OPTM_G_MOUNT_DRV
constant OPTM_S_MOUNT      : string := "<Mount Drive>";     -- no disk image mounted, yet
constant OPTM_S_CRTROM     : string := "<Load>";            -- no ROM loaded, yet
constant OPTM_S_SAVING     : string := "<Saving>";          -- the internal write cache is dirty and not yet written back to the SD card

-- Size of menu and menu items
-- CAUTION: 1. End each line (also the last one) with a \n and make sure empty lines / separator lines are only consisting of a "\n"
--             Do use a lower case \n. If you forget one of them or if you use upper case, you will run into undefined behavior.
--          2. Start each line that contains an actual menu item (multi- or single-select) with a Space character,
--             otherwise you will experience visual glitches.
constant OPTM_SIZE         : natural := 83;  -- amount of items including empty lines:
                                             -- needs to be equal to the number of lines in OPTM_ITEMS and amount of items in OPTM_GROUPS
                                             -- IMPORTANT: If SAVE_SETTINGS is true and OPTM_SIZE changes: Make sure to re-generate and
                                             -- and re-distribute the config file. You can make a new one using M2M/tools/make_config.sh

-- Net size of the Options menu on the screen in characters (excluding the frame, which is hardcoded to two characters)
-- Without submenus: Use OPTM_SIZE as height, otherwise count how large the actually visible main menu is.
constant OPTM_DX           : natural := 26;
constant OPTM_DY           : natural := 17;  -- V0.9.3: menu principal = 17 visibles, submenu Video = 14 (regla: >= el mas largo)

-- Oric65 Hito 6: menu generado con core/sim/menu_h6.py (tambien genera las C_MENU_* de
-- mega65.vhd). OJO: los numeros de linea son las C_MENU_*; si se cambia a mano, revisarlas TODAS.
constant OPTM_ITEMS        : string :=

   " Oric65\n" &                 -- 0
   "\n" &                        -- 1
   " TAP: %s\n" &                -- 2
   " Drive A: %s\n" &            -- 3
   " Drive B: %s\n" &            -- 4
   "\n" &                        -- 5
   " Machine: %s\n" &            -- 6
   " Machine\n" &                -- 7
   "\n" &                        -- 8
   " Oric Atmos\n" &             -- 9
   " Oric-1\n" &                 -- 10
   "\n" &                        -- 11
   " Custom ROM: %s\n" &         -- 12
   "\n" &                        -- 13
   " FDD controller: Auto\n" &   -- 14
   " FDD controller: Off\n" &    -- 15
   " FDD controller: On\n" &     -- 16
   "\n" &                        -- 17
   " Back to main menu\n" &      -- 18
   " Tape: %s\n" &               -- 19
   " Tape Settings\n" &          -- 20
   "\n" &                        -- 21
   " Fast loading\n" &           -- 22
   " Ultra (instant)\n" &        -- 23
   " Off (real tape)\n" &        -- 24
   "\n" &                        -- 25
   " Autoload CLOAD\n" &         -- 26
   " Named CLOAD rewind\n" &     -- 27
   " Rewind tape\n" &            -- 28
   "\n" &                        -- 29
   " Tape sound: Mute\n" &       -- 30
   " Tape sound: Low\n" &        -- 31
   " Tape sound: High\n" &       -- 32
   "\n" &                        -- 33
   " Back to main menu\n" &      -- 34
   " Disks\n" &                  -- 35
   " Disk Settings\n" &          -- 36
   "\n" &                        -- 37
   " Auto boot on insert\n" &    -- 38
   " Write protect A\n" &        -- 39
   " Write protect B\n" &        -- 40
   "\n" &                        -- 41
   " Back to main menu\n" &      -- 42
   " Joystick: %s\n" &           -- 43
   " Joystick Adapter\n" &       -- 44
   "\n" &                        -- 45
   " None\n" &                   -- 46
   " PASE\n" &                   -- 47
   " IJK\n" &                    -- 48
   " Keyboard\n" &               -- 49
   " Swap ports 1 and 2\n" &     -- 50
   "\n" &                        -- 51
   " Back to main menu\n" &      -- 52
   " Audio: %s\n" &              -- 53
   " Audio Mode\n" &             -- 54
   "\n" &                        -- 55
   " Mono\n" &                   -- 56
   " Stereo ABC\n" &             -- 57
   " Stereo ACB\n" &             -- 58
   "\n" &                        -- 59
   " Audio improvements\n" &     -- 60
   "\n" &                        -- 61
   " Back to main menu\n" &      -- 62
   " Video: %s\n" &              -- 63
   " Video Settings\n" &         -- 64
   "\n" &                        -- 65
   " HDMI: 720p 50 Hz\n" &       -- 66
   " HDMI: 576p 50 Hz\n" &       -- 67
   " HDMI: 640x480 60 Hz\n" &    -- 68
   "\n" &                        -- 69
   " HDMI: CRT emulation\n" &    -- 70
   " HDMI: Zoom-in\n" &          -- 71
   "\n" &                        -- 72
   " VGA: Standard\n" &          -- 73
   " VGA: Retro 15 kHz\n" &      -- 74
   " VGA: 15 kHz CSync\n" &      -- 75
   "\n" &                        -- 76
   " Back to main menu\n" &      -- 77
   "\n" &                        -- 78
   " Help\n" &                   -- 79
   " Close Menu\n" &             -- 80
   "\n" &                        -- 81
   " Oric65 V1.0\n";             -- 82

constant OPTM_G_HDMI       : integer := 1;
constant OPTM_G_CRT        : integer := 2;
constant OPTM_G_Zoom       : integer := 3;
constant OPTM_G_Audio      : integer := 4;
constant OPTM_G_TAP        : integer := 5;
constant OPTM_G_TapeMode   : integer := 6;
constant OPTM_G_Autoload   : integer := 7;
constant OPTM_G_NamedRW    : integer := 8;
constant OPTM_G_Rewind     : integer := 9;
constant OPTM_G_TapeSnd    : integer := 10;
constant OPTM_G_Stereo     : integer := 11;
constant OPTM_G_DriveA     : integer := 12;
constant OPTM_G_DriveB     : integer := 13;
constant OPTM_G_WPA        : integer := 14;   -- Hito 6: proteccion de A y B por separado
constant OPTM_G_WPB        : integer := 15;
constant OPTM_G_Model      : integer := 16;   -- Hito 6
constant OPTM_G_AltROM     : integer := 17;   -- Hito 6: tambien en m2m-rom.asm (FILTER_FILES)
constant OPTM_G_FDD        : integer := 18;
constant OPTM_G_AutoBoot   : integer := 19;
constant OPTM_G_JoyAd      : integer := 20;
constant OPTM_G_JoySwap    : integer := 21;
constant OPTM_G_VGA        : integer := 22;

type OPTM_GTYPE is array (0 to OPTM_SIZE - 1) of integer range 0 to 2**OPTM_GTC- 1;

constant OPTM_GROUPS       : OPTM_GTYPE := (
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 0 Oric65
   OPTM_G_LINE,                                                      -- 1
   OPTM_G_TAP + OPTM_G_LOAD_ROM + OPTM_G_START,                      -- 2 TAP: %s
   OPTM_G_DriveA + OPTM_G_MOUNT_DRV,                                 -- 3 Drive A: %s
   OPTM_G_DriveB + OPTM_G_MOUNT_DRV,                                 -- 4 Drive B: %s
   OPTM_G_LINE,                                                      -- 5
   OPTM_G_SUBMENU,                                                   -- 6 Machine: %s
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 7 Machine
   OPTM_G_LINE,                                                      -- 8
   OPTM_G_Model + OPTM_G_STDSEL,                                     -- 9 Oric Atmos
   OPTM_G_Model,                                                     -- 10 Oric-1
   OPTM_G_LINE,                                                      -- 11
   OPTM_G_AltROM + OPTM_G_LOAD_ROM,                                  -- 12 Custom ROM: %s
   OPTM_G_LINE,                                                      -- 13
   OPTM_G_FDD + OPTM_G_STDSEL,                                       -- 14 FDD controller: Auto
   OPTM_G_FDD,                                                       -- 15 FDD controller: Off
   OPTM_G_FDD,                                                       -- 16 FDD controller: On
   OPTM_G_LINE,                                                      -- 17
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 18 Back to main menu
   OPTM_G_SUBMENU,                                                   -- 19 Tape: %s
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 20 Tape Settings
   OPTM_G_LINE,                                                      -- 21
   OPTM_G_TapeMode + OPTM_G_STDSEL,                                  -- 22 Fast loading
   OPTM_G_TapeMode,                                                  -- 23 Ultra (instant)
   OPTM_G_TapeMode,                                                  -- 24 Off (real tape)
   OPTM_G_LINE,                                                      -- 25
   OPTM_G_Autoload + OPTM_G_SINGLESEL + OPTM_G_STDSEL,               -- 26 Autoload CLOAD
   OPTM_G_NamedRW + OPTM_G_SINGLESEL + OPTM_G_STDSEL,                -- 27 Named CLOAD rewind
   OPTM_G_Rewind + OPTM_G_SINGLESEL,                                 -- 28 Rewind tape
   OPTM_G_LINE,                                                      -- 29
   OPTM_G_TapeSnd + OPTM_G_STDSEL,                                   -- 30 Tape sound: Mute
   OPTM_G_TapeSnd,                                                   -- 31 Tape sound: Low
   OPTM_G_TapeSnd,                                                   -- 32 Tape sound: High
   OPTM_G_LINE,                                                      -- 33
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 34 Back to main menu
   OPTM_G_SUBMENU,                                                   -- 35 Disks
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 36 Disk Settings
   OPTM_G_LINE,                                                      -- 37
   OPTM_G_AutoBoot + OPTM_G_SINGLESEL + OPTM_G_STDSEL,               -- 38 Auto boot on insert
   OPTM_G_WPA + OPTM_G_SINGLESEL + OPTM_G_STDSEL,                    -- 39 Write protect A
   OPTM_G_WPB + OPTM_G_SINGLESEL + OPTM_G_STDSEL,                    -- 40 Write protect B
   OPTM_G_LINE,                                                      -- 41
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 42 Back to main menu
   OPTM_G_SUBMENU,                                                   -- 43 Joystick: %s
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 44 Joystick Adapter
   OPTM_G_LINE,                                                      -- 45
   OPTM_G_JoyAd + OPTM_G_STDSEL,                                     -- 46 None
   OPTM_G_JoyAd,                                                     -- 47 PASE
   OPTM_G_JoyAd,                                                     -- 48 IJK
   OPTM_G_JoyAd,                                                     -- 49 Keyboard
   OPTM_G_JoySwap + OPTM_G_SINGLESEL,                                -- 50 Swap ports 1 and 2
   OPTM_G_LINE,                                                      -- 51
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 52 Back to main menu
   OPTM_G_SUBMENU,                                                   -- 53 Audio: %s
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 54 Audio Mode
   OPTM_G_LINE,                                                      -- 55
   OPTM_G_Stereo + OPTM_G_STDSEL,                                    -- 56 Mono
   OPTM_G_Stereo,                                                    -- 57 Stereo ABC
   OPTM_G_Stereo,                                                    -- 58 Stereo ACB
   OPTM_G_LINE,                                                      -- 59
   OPTM_G_Audio + OPTM_G_SINGLESEL,                                  -- 60 Audio improvements
   OPTM_G_LINE,                                                      -- 61
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 62 Back to main menu
   OPTM_G_SUBMENU,                                                   -- 63 Video: %s
   OPTM_G_TEXT + OPTM_G_HEADLINE,                                    -- 64 Video Settings
   OPTM_G_LINE,                                                      -- 65
   OPTM_G_HDMI + OPTM_G_STDSEL,                                      -- 66 HDMI: 720p 50 Hz
   OPTM_G_HDMI,                                                      -- 67 HDMI: 576p 50 Hz
   OPTM_G_HDMI,                                                      -- 68 HDMI: 640x480 60 Hz
   OPTM_G_LINE,                                                      -- 69
   OPTM_G_CRT + OPTM_G_SINGLESEL,                                    -- 70 HDMI: CRT emulation
   OPTM_G_Zoom + OPTM_G_SINGLESEL,                                   -- 71 HDMI: Zoom-in
   OPTM_G_LINE,                                                      -- 72
   OPTM_G_VGA + OPTM_G_STDSEL,                                       -- 73 VGA: Standard
   OPTM_G_VGA,                                                       -- 74 VGA: Retro 15 kHz
   OPTM_G_VGA,                                                       -- 75 VGA: 15 kHz CSync
   OPTM_G_LINE,                                                      -- 76
   OPTM_G_CLOSE + OPTM_G_SUBMENU,                                    -- 77 Back to main menu
   OPTM_G_LINE,                                                      -- 78
   OPTM_G_HELP,                                                      -- 79 Help
   OPTM_G_CLOSE,                                                     -- 80 Close Menu
   OPTM_G_LINE,                                                      -- 81
   OPTM_G_TEXT                                                       -- 82 Oric65 V1.0
);

begin

addr_decode : process(clk_i)
   -- return ASCII value of given string at the position defined by index (zero-based)
   pure function str2data(str : string; index : integer) return std_logic_vector is
   variable strpos : integer;
   begin
      strpos := index + 1;
      if strpos <= str'length then
         return std_logic_vector(to_unsigned(character'pos(str(strpos)), 16));
      else
         return X"0000"; -- zero terminated strings
      end if;
   end function str2data;

   -- return the dimensions of the Options menu
   pure function getDXDY(dx, dy, index: natural) return std_logic_vector is
   begin
      case index is
         when 0 => return std_logic_vector(to_unsigned(dx + 2, 16));
         when 1 => return std_logic_vector(to_unsigned(dy + 2, 16));
         when others => return X"0000";
      end case;
   end function getDXDY;

   -- convert bool to std_logic_vector
   pure function bool2slv(b: boolean) return std_logic_vector is
   begin
      if b then
         return x"0001";
      else
         return x"0000";
      end if;
   end function bool2slv;

   -- return the General Configuration settings
   function getGenConf(index: natural) return std_logic_vector is
   begin
      case index is
         when 1      => return std_logic_vector(to_unsigned(RESET_COUNTER, 16));
         when 2      => return bool2slv(OPTM_PAUSE);
         when 3      => return bool2slv(WELCOME_ACTIVE);
         when 4      => return bool2slv(WELCOME_AT_RESET);
         when 5      => return bool2slv(KEYBOARD_AT_RESET);
         when 6      => return bool2slv(JOY_1_AT_RESET);
         when 7      => return bool2slv(JOY_2_AT_RESET);
         when 8      => return bool2slv(KEYBOARD_AT_OSD);
         when 9      => return bool2slv(JOY_1_AT_OSD);
         when 10     => return bool2slv(JOY_2_AT_OSD);
         when 11     => return std_logic_vector(to_unsigned(ASCAL_USAGE, 16));
         when 12     => return std_logic_vector(to_unsigned(ASCAL_MODE, 16));
         when 13     => return std_logic_vector(to_unsigned(VD_ANTI_THRASHING_DELAY, 16));
         when 14     => return std_logic_vector(to_unsigned(VD_ITERATION_SIZE, 16));
         when 15     => return bool2slv(SAVE_SETTINGS);
         when others => return x"0000";
      end case;
   end function getGenConf;

   variable index           : integer;
   variable whs_page_index  : integer;
   variable whs_array_index : integer;

begin

   if falling_edge(clk_i) then

      index := to_integer(unsigned(address_i(11 downto 0)));
      whs_page_index  := to_integer(unsigned(address_i(19 downto 12)));
      whs_array_index := to_integer(unsigned(address_i(23 downto 20)));

      data_o <= x"EEEE";

      -----------------------------------------------------------------------------------
      -- Welcome & Help System: upper 4 bits of address equal SEL_WHS' upper 4 bits
      -----------------------------------------------------------------------------------

      if address_i(27 downto 24) = SEL_WHS(15 downto 12) then

         if  whs_array_index < WHS_RECORDS then
            if index = 4095 then
               data_o <= std_logic_vector(to_unsigned(WHS(whs_array_index).page_count, 16));
            else
               if index < WHS(whs_array_index).page_length(whs_page_index) then
                  data_o <= str2data(WHS_DATA, WHS(whs_array_index).page_start(whs_page_index) + index);
               else
                  data_o <= (others => '0'); -- zero-terminated strings
               end if;
            end if;
         end if;

      -----------------------------------------------------------------------------------
      -- All other selectors, which are 16-bit values
      -----------------------------------------------------------------------------------

      else

         case address_i(27 downto 12) is
            when SEL_GENERAL           => data_o <= getGenConf(index);
            when SEL_DIR_START         => data_o <= str2data(DIR_START, index);
            when SEL_CFG_FILE          => data_o <= str2data(CFG_FILE, index);
            when SEL_CORENAME          => data_o <= str2data(CORENAME, index);
            when SEL_OPTM_ITEMS        => data_o <= str2data(OPTM_ITEMS, index);
            when SEL_OPTM_MOUNT_STR    => data_o <= str2data(OPTM_S_MOUNT, index);
            when SEL_OPTM_CRTROM_STR   => data_o <= str2data(OPTM_S_CRTROM, index);
            when SEL_OPTM_SAVING_STR   => data_o <= str2data(OPTM_S_SAVING, index);
            when SEL_OPTM_GROUPS       => data_o <= std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(15)) &
                                                    std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(14)) & "0" &
                                                    std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(12)) & "0000" &
                                                    std_logic_vector(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(7 downto 0));
            when SEL_OPTM_STDSEL       => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(8));
            when SEL_OPTM_LINES        => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(9));
            when SEL_OPTM_START        => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(10));
            when SEL_OPTM_MOUNT_DRV    => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(11));
            when SEL_OPTM_HELP         => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(13));
            when SEL_OPTM_SINGLESEL    => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(15));
            when SEL_OPTM_CRTROM       => data_o <= x"000" & "000" & std_logic(to_unsigned(OPTM_GROUPS(index), OPTM_GTC)(16));
            when SEL_OPTM_ICOUNT       => data_o <= x"00" & std_logic_vector(to_unsigned(OPTM_SIZE, 8));
            when SEL_OPTM_DIMENSIONS   => data_o <= getDXDY(OPTM_DX, OPTM_DY, index);

            when others                => null;
         end case;
      end if;
   end if;
end process;

end architecture beh;

