Oric-1 and Oric Atmos for MEGA65 (Oric65)
=========================================

A port of the **Oric-1** and **Oric Atmos** to the **MEGA65**, built on top of
the [MiSTer2MEGA65](https://github.com/sy2002/MiSTer2MEGA65) (M2M) framework and
based on the
[MiSTer-devel/Oric_MiSTer](https://github.com/MiSTer-devel/Oric_MiSTer)
core (`T65` 6502 CPU, the Oric `ULA`, `m6522` VIA, `AY-3-8912` PSG, and the
Microdisc interface with its `WD1793` floppy controller).

**Current status: version 1.0, for MEGA65 R3 and R6.**

The Oric Atmos and the Oric-1 boot on real MEGA65 hardware with working
keyboard, video over HDMI and VGA, sound, joystick, `.TAP` tapes and two
Microdisc drives with `.DSK` images. Tapes load in three ways: at real tape
speed, fast, or instantly, and with `Autoload` the Oric types `CLOAD""` for
you. Disk images are read as they are: both the EDSK format the MiSTer core
uses and the older Oricutron `MFM_DISK` format that most Oric disks on the
internet are still distributed in, with no conversion step.

Version 1.0 has been tested on real R3 and R6 boards, over HDMI and VGA.
See "Known issues" below before you write to a disk.

See `doc/m2m/exceptions.md` for every
change made to the framework and to the MiSTer core, each with the reasoning
behind it.

Screenshots
-----------

Murders in Venice, booted from a disk image on real MEGA65
hardware:

![Murders in Venice on Oric65](screenshots/oric65-3.png)

| | |
|---|---|
| ![Oric Atmos BASIC on the MEGA65](screenshots/oric65-1.png) | ![The Oric65 on-screen menu](screenshots/oric65-2.png) |

On the left, the Atmos ready for `CLOAD""`: Oric Extended BASIC 1.1, `37631
BYTES FREE`. On the right, the menu that `HELP` opens.

Quick start
-----------

Five minutes from an empty SD card to `CLOAD""`. You need the core, the SD
card zip from the release (it has the ROMs) and some games.

### 1. Put the core on your MEGA65

Download the `.cor` for your board from the
[releases page](https://github.com/dfernande132/Oric65/releases):
`Oric65-V1.0_r6.cor` for an R6, `Oric65-V1.0_r3.cor` for an R3 or R3A.
Copy it to the root of your SD card, switch the MEGA65 on while holding
`NO SCROLL`, pick a free core slot and flash the `.cor` into it.

### 2. Prepare the SD card

Download `Oric65-V1.0-sdcard.zip` from the same releases page. It holds an
`ORIC65` folder with the settings file and the three ROMs already in place.
Copy the folder, whole, to the **root** of the SD card (FAT32, the same card
the MEGA65 already uses), and then add your games:

```
ORIC65/
  oric65.cfg          <- leave it there: without it the settings are not saved
  ROM/
    atmos.rom         <- Oric Atmos BASIC 1.1, 16384 bytes   (required)
    microdis.rom      <- Microdisc EPROM, 8192 bytes          (required)
    oric1.rom         <- Oric-1 BASIC 1.0, 16384 bytes        (optional)
  GAMES/
    TAP/              <- your tapes:  .TAP files
    DSK/              <- your disks:  .DSK files
```

- **ROMs** are in `ORIC65/ROM/` with exactly those names; leave them there.
  They are the same ROM images that the MiSTer Oric core uses. Without
  `atmos.rom` and `microdis.rom` the core cannot start the Oric. `oric1.rom`
  is only needed for the Oric-1.
- **Tapes** (`.TAP`) go in `ORIC65/GAMES/TAP/`.
- **Disks** (`.DSK`) go in `ORIC65/GAMES/DSK/`. Both EDSK and Oricutron
  `MFM_DISK` images work as they are, up to 2 MB. You can make subfolders in
  `TAP/` and `DSK/` to keep big collections tidy.

The file browser opens in `ORIC65/GAMES/`, so everything you put there is one
or two key presses away.

### 3. Load something

Start the core: after the welcome screen you get Oric Atmos BASIC. Press
`HELP` to open the menu, then:

- **A tape**: choose `TAP:`, pick a `.TAP` file and close the menu. With
  `Tape > Autoload CLOAD` on (the default) the Oric resets and types
  `CLOAD""` for you, and the game starts by itself. If it is off, type
  `CLOAD""` and press `RETURN`.
- **A disk**: choose `Drive A:` and pick a `.DSK` file. The Oric reboots from
  the disk straight away (`Disks > Auto boot on insert`). If a disk does not
  start by itself, type `DIR` to see its files and `!NAME` to run one.

If a game stops with `WRITE PROTECTED ERROR`, it wants to write to its own
disk: turn off `Disks > Write protect A` and boot it again.

### 4. Find your keys

The keys are where they are on an Oric keyboard. The ones that are not:
`ALT` is `FUNCT`, `RESTORE` is the Oric reset button and `HELP` opens the
menu. The full table is in "The keyboard" below, and in the menu's own help
pages. For the joystick, set `Joystick` to `Keyboard` in the menu: the stick then
presses the cursor keys and fire presses Space, which most games understand.
It is remembered from then on.

Feature overview
----------------

- **Machines**: Oric Atmos (default) and Oric-1, 64 KB RAM. The model is chosen
  in the menu and remembered; changing it resets the Oric.
- **ROMs**: the core loads the Oric BASIC and Microdisc ROMs from
  `/ORIC65/ROM/` on the SD card. They come in the SD card zip of the release,
  and are the same images the MiSTer Oric core has built in. If the
  Oric-1 ROM is missing, the core falls back to the Atmos.
- **Custom ROM**: any 16 KB `.ROM` can be loaded from the menu. It replaces the
  model's ROM until the MEGA65 is switched off.
- **Tapes**: `.TAP` files, with `Fast`, `Ultra (instant)` and `Off (real tape)`
  loading, `Autoload CLOAD`, `Named CLOAD rewind`, `Rewind tape` and tape
  sound (mute, low, high).
- **Disks**: a Microdisc with two drives, `Drive A:` and `Drive B:`, each able
  to mount a `.DSK` image of up to 2 MB in EDSK or MFM_DISK format. Inserting
  the first disk in drive A boots the Oric from it (`Auto boot on insert`).
  Write protection per drive, on by default. `FDD controller` can be `Auto`,
  `Off` or `On`, as in the MiSTer core.
- **Joystick**: a `Keyboard` mode, where the stick presses the cursor keys and
  fire presses Space, which works with most games; and the `PASE` and `IJK`
  interfaces for the games that support them. Ports 1 and 2 can be swapped.
- **Audio**: mono, stereo ABC and stereo ACB, plus the framework's audio
  improvement filter.
- **Video**: HDMI in 720p 50 Hz, 576p 50 Hz or 640x480 60 Hz, always as a 4:3
  picture with a small border that keeps it clear of the monitor's overscan,
  plus CRT emulation and a zoom that fills the full height; VGA in standard,
  retro 15 kHz and 15 kHz CSync.
- **Settings**: remembered across power cycles in `/ORIC65/oric65.cfg`.

The keyboard
------------

Keys follow their **physical position** on the Oric keyboard, except where the
symbol printed on the MEGA65 key matches the Oric one:

| MEGA65 | Oric |
|---|---|
| `ALT` | `FUNCT` |
| `CTRL` | `CTRL` |
| `INST/DEL` | `DEL` |
| `ESC` | `ESC` |
| `+` | `=` (SHIFT: `+`) |
| `:` | `;` (SHIFT: `:`) |
| `;` | `'` (SHIFT: `"`) |
| `@`, `*` | `[`, `]` |
| `£` | `\` |
| cursor keys | cursor keys |
| `RESTORE` | the Oric reset button |
| `HELP` | opens the menu |

Tapes and disks
---------------

### Tapes

Select a `.TAP` file under `TAP:` in the menu. In `Fast` mode the ROM's own
tape routine stays in charge while the bytes are fed to it directly, so
loaders that do something unusual still work; `Ultra` copies the program into
memory in one go; `Off` plays the tape at its real speed through the VIA, as
on the real machine. With `Autoload CLOAD` on, the Oric is reset and
`CLOAD""` is typed for you as soon as you pick a file.

`Fast` and `Ultra` patch the Atmos ROM's tape routine, so they only exist with
the Atmos ROM. With the Oric-1 or a custom ROM the tape is forced to `Off`.

### Disks

Mount a `.DSK` image under `Drive A:` or `Drive B:`. Both image formats are
read directly:

| Format | Header | Where you find it |
|---|---|---|
| EDSK | `EXTENDED CPC DSK File` | what the MiSTer core uses; HxC Floppy Emulator exports it |
| MFM_DISK | `MFM_DISK` | the Oricutron format, which most Oric disk collections use |

Write protection is **on** by default for both drives. Some programs write to
their own disk when they start - Speedball is one - and stop with
`WRITE PROTECTED ERROR`; turn write protection off for that drive in the
`Disks` menu.

When write protection is off, the drive LED turns red while data is still
being written back to the SD card. Do not switch the MEGA65 off until it goes
out.

Known issues
------------

- **Keep a copy of your disk images.** Writing to a disk changes the `.DSK`
  file on the SD card. Keep a copy of any image you care about before you turn
  write protection off.
- Only the Atmos ROM supports the `Fast` and `Ultra` tape modes (see above).
- **Not implemented**: snapshots (`.sna`), savestates and the Pravetz 8D. The
  MiSTer core has all three, so they may come in a later version.
- Only drives A and B are available. The Microdisc supports four, and the
  MiSTer core has them, so C and D may come in a later version.
- **Comments in the source refer to `DECISIONES.md`, which is not here.** It is
  a day-by-day development log kept outside this repository and deliberately
  not published. Where a decision matters to someone reading the code, the
  reasoning is in the comment itself or in `doc/m2m/exceptions.md`. Many
  source comments are in Spanish.

Intentional design choices
--------------------------

### The ROMs come from the SD card

In the MiSTer core the Oric ROMs are compiled into the bitstream as VHDL
constants. Here they are loaded from the SD card at start-up, the same way the
Amstrad CPC core for the MEGA65 does it, so the `.cor` files contain no Oric
firmware and can be distributed freely. They still occupy block RAM inside the
FPGA; only the source of their bytes changes.

### Disk images are read as they are

The MiSTer core only reads EDSK images, and asks you to convert everything
else with HxC Floppy Emulator. Oric65 also parses `MFM_DISK` images when they
are mounted, sector by sector, into the same table the EDSK parser fills, so
the rest of the WD1793 does not know the difference. The image size limit was
raised from 1 MB to 2 MB on the way, because several double-sided disks are
larger than 1 MB.

Doing this uncovered a bug in the original: with images of 512 KB or more, the
mount scan read every other block from the wrong half of its buffer and
silently skipped half of the sector table. Smaller disks were unaffected,
which is why it went unnoticed. It is fixed here and described in
`doc/m2m/exceptions.md`.

### The HDMI picture has a border

Many monitors and TVs overscan the standard HDMI modes and cut the edges of
the picture, even though the core asks them not to. The Oric draws text right
up to the top and bottom of its screen, so without a margin half a character
line is lost on some screens. Every HDMI mode shows the Oric's 4:3 picture
at 15/16 of the screen height, with a small black border; `HDMI: Zoom-in`
shows it at full height for monitors that do not overscan. For the same
reason the Video menu only offers the three modes that were tested: 720p
50 Hz, 576p 50 Hz and 640x480 60 Hz.

### Only two drives and no Pravetz, for now

The Microdisc logic for four drives is still in the source; Oric65 mounts two
to keep the menu and the memory use small for the first release. The Pravetz
8D (a Bulgarian clone with an Apple II style disk controller) was left out
from the start. Both decisions are about scope, not technical limits.

Building
--------

The project targets Vivado 2022.2. There is one build script, and the board is
an argument:

```bash
vivado -mode batch -source CORE/build_core.tcl
```

```bash
vivado -mode batch -source CORE/build_core.tcl -tclargs r3
```

The first builds for R6, the second for R3. The script finds everything
relative to its own location, so the repository can live in any folder. Clone
it with its submodules (`git clone --recursive`): the MiSTer core lives in
`CORE/Oric_MiSTer`, a fork of `MiSTer-devel/Oric_MiSTer` on the `oric65`
branch, and QNICE in `M2M/QNICE`.

On Windows, the QNICE firmware is assembled through WSL: the build expects an
Ubuntu distribution with the QNICE toolchain built in `M2M/QNICE/assembler`
(see `M2M/QNICE/tools/make-toolchain.sh`).

The build script checks timing after implementation and **fails the build on
negative slack**. Vivado will happily write a bitstream that does not meet
timing, but the resulting core fails erratically on real hardware. It also
writes a utilization report per board (`CORE/utilization_<board>.txt`).

The QNICE Shell firmware is reassembled automatically at the start of
synthesis (`CORE/m2m-rom/synth_pre.tcl`), and **the build stops if that
reassembly did not actually happen** - it checks that the firmware image is
newer than its sources, rather than trusting the exit code of the script that
builds it. A stale firmware passes timing cleanly, because the contents of an
initialised block RAM never touch the critical path.

The `.bit` file is turned into a `.cor` with `bit2core` from the
[MEGA65 tools](https://github.com/MEGA65/mega65-tools).

`sim/` holds the GHDL and Verilator testbenches used during the port: the
whole Oric booting to BASIC, tape loading, and the disk controller mounting
and booting real images.

Credits
-------

See `AUTHORS`. In short: the Oric hardware is Tangerine's and Oric Products
International's, the MiSTer core is rampa's, Sorgelig's and the MiSTer
Development Team's, built on the MiST/SiDi Oric project, the framework is
MiSTer2MEGA65's, and the MEGA65 port is mine. The Oric ROMs in the release's SD card zip
are the ones the MiSTer Oric core already ships.

Particular thanks to **sy2002** and **MJoergen** for MiSTer2MEGA65. The
framework is what makes a port like this the work of days rather than months -
the QNICE Shell, the on-screen menu, the HDMI pipeline, the virtual drives and
the SD card handling are all theirs, and none of it had to be invented here.
