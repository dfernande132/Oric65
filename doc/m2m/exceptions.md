How to update Oric65
====================

The following changes have been made to the original MiSTer-devel/Oric_MiSTer
core and to the shared MiSTer2MEGA65 framework (`M2M/`). As soon as you update
`CORE/Oric_MiSTer/` or the framework, make sure you re-apply the changes
described here.

The MiSTer core is a submodule pointing to the fork
https://github.com/dfernande132/Oric_MiSTer, branch `oric65`, which starts
from upstream commit `c4cf449` (2026-06-11). All the changes to it are in
commits on that branch. The framework is MiSTer2MEGA65 branch `develop` at
`86de3aa` (2026-11-22).

MiSTer core Oric_MiSTer
-----------------------

### `rtl/video.vhd` is not used

Not a change, a finding. `video.vhd` is listed in `files.qip`, but no entity
instantiates it: the 2013 rewrite of `ula.vhd` moved the attribute decoder into
the ULA itself, already synchronous to 24 MHz. The porting plan had flagged
`video.vhd` as the main risk of the port (it clocks registers with derived
signals); that risk does not exist, because the file is dead code. It is not
part of the Vivado project.

### `rtl/ula.vhd`: `lRELOAD_SEL` becomes a synchronous clear (milestone 1)

`u_ld_reg` used `lRELOAD_SEL` (a combinational output, `lCTR_H >= 49`) as the
asynchronous clear of `lREG_INK`, `lREG_STYLE` and `lREG_PAPER`. In Vivado that
is a clear driven by combinational logic, which can glitch. It is now a
synchronous condition on the `CLK_24` edge, with the same priority (above the
attribute writes, and also holding `lREG_MODE` while it lasts). The difference
is one 24 MHz cycle when entering the zone, which falls in horizontal
blanking.

Validated with GHDL (`sim/`): identical pixel dump with the original and the
modified ULA while the Atmos boots.

### `rtl/oricatmos.vhd`: ROMs out, Pravetz out, Microdisc optional (milestone 1)

- **ROMs**: the `BASIC11A`, `BASIC10`, `PRAVETZ8D`, `PRAVETZ8D_FDC` and
  `ORICDOS06` instances are removed. Their data enters through three new
  ports (`rom_atmos_din`, `rom_oric1_din`, `rom_md_din`) and the address leaves
  through the existing `bios_addr` (`cpu_ad(13 downto 0)`). The ROMs live in
  `CORE/vhdl/main.vhd` as `dualport_2clk_ram` and QNICE loads them from the SD
  card. The latency is the same: one `CLK_IN` edge.
- **Pravetz 8D**: `pravetz_mode` tied to `'0'`, and the `PRAVETZ8D_FDC_CTRL`
  controller replaced by idle signals. Left out of the port by decision.
- **Microdisc**: new generic `G_MICRODISC` (default `TRUE`, like the
  original). With `FALSE` the block is not elaborated and its signals stay
  idle; `md_RESETn` follows `RESETn AND pll_locked`, which is what `nHOSTRST`
  does inside the Microdisc. The instance changes from
  `inst_microdisc : work.Microdisc` to `ENTITY work.Microdisc`, which is the
  correct VHDL form (Quartus accepted the other one).
- **Milestone 5**: pass-through ports for the dual-clock disk interface (see
  `wd1793.sv` below): `CLK_SD`, `sd_ack_sys` (4 bits), `sd_blk` (output, 2
  bits per drive) and `sd_blk_sd` (input, 2 bits per drive). The new ports
  have default values; with `G_MICRODISC = FALSE`, `sd_blk` stays at 0.

### `rtl/joystick.sv`: `reg` outputs and the IJK presence bit (milestone 1)

Vivado rejects `joy_mask` / `joy_value` declared as `output [7:0]` (wires) and
assigned inside an `always` block ([Synth 8-2577]); Quartus accepted it. They
become `output reg [7:0]`.

Also, line 44 wrote `joy_mask[5] = 1'b1` (the "IJK interface present" mark),
which the final `joy_mask <= mask` overwrote in the same cycle, so the mark
never came out. It now writes `mask[5]`, like the rest of the block. This is a
bug of the original and only affects the IJK adapter.

### `rtl/cas_sig_gen.v`: synchronous tape pulse generator (milestone 4)

- **Original**: `always @(posedge clk or posedge start)` and
  `always @(posedge clk or posedge start or posedge reset)`. `start`
  (`sq_start` from `cassette.v`) acted as an asynchronous set/reset and also
  loaded a variable value (`data <= {5'b11111, din, 1'b0}`), which Xilinx
  flip-flops cannot do.
- **Oric65**: both `always` blocks are synchronous (`@(posedge clk)`), with
  `start` and `reset` as priority conditions. So that `cassette.v` still sees
  `done = 0` in the same cycle in which `start` is high (what the asynchronous
  clear used to do), the output is `done = done_r & ~start`.
- **Validation**: Verilator running `cassette.v` with the original and the
  synchronous `cas_sig_gen.v` in parallel over a whole commercial `.TAP`:
  225,770 identical `dout` edges, with zero cycles of skew.

### `rtl/wd1793.sv`: the Microdisc disk controller (milestone 5, 0.9.1)

Milestone 5 - connecting it to the M2M virtual drives:

- **Dual-clock sector buffer.** In MiSTer, `hps_io` writes the sector buffer
  `sbuf` (`wd1793_dpram`) in `clk_sys`. In M2M, the block interface of
  `vdrives.vhd` runs in the QNICE clock. So `wd1793_dpram` now has `clock_a`
  (SD side) and `clock_b` (`clk_sys`), and `wd1793` has a new port `clk_sd`.
- **New `sd_ack_sys`.** The same `sd_ack`, already synchronised to `clk_sys`;
  it is the one the state machine uses (`ack <= {ack[4:0], sd_ack_sys}`). The
  original `sd_ack`, in the SD domain, only enables port A writes.
- **`sd_block` crosses domains.** It leaves through `sd_block_o` and comes back
  synchronised through `sd_block_sd`, which is the upper part of the port A
  address.
- **Forward declarations.** `spt_addr` and `buff_wr` were declared inside
  `generate` blocks and used outside them; Quartus accepts that, Vivado does
  not. They are now declared at the top of the module, together with every
  other signal that was used before its declaration: `scan_*`, `edsk_*`,
  `spt_size`, `wdreg_sector`, `disk_track`, `buff_rd`, `rde` / `wre`, `state`,
  `wd_timer` and the `localparam A_*`. The `assign` statements at the start
  moved after those declarations. The logic does not change.

The clock domain crossings themselves are in `CORE/vhdl/main.vhd`, built with
`cdc_stable`.

Version 0.9.1 - MFM_DISK images and 2 MB images:

- `img_size`, `input_addr` and `buff_addr` are 21 bits wide; so are
  `scan_addr`, `buff_a`, `edsk_offset` and `disk_size`. `sd_lba` is `[20:9]`.
- The sector table `edsk` has 3072 entries of 55 bits (was 1992);
  `edsk_addr`, `edsk_start`, `edsk_size` and `secpos` are 12 bits wide.
- A parser for Oricutron `MFM_DISK` images inside the `EDSK` generate block:
  a 256-byte header (sides, tracks, geometry 1 = side 0 complete then side 1,
  geometry 2 = interleaved), raw 6400-byte tracks, and each sector found by
  its ID mark (`A1 A1 A1 FE C H R N`) and data mark (`A1 A1 A1 FB/F8`) goes
  into the same table as EDSK sectors, with the offset of its data.
  `blk_size` is computed for sectors that are not aligned to 512-byte blocks.
- **Bug fix of the original**: during the mount scan, `address_b` was
  `scan_addr[9:0]`, so with images of 512 KB or more every odd block was read
  from the other half of the buffer and half of the sector table was skipped.
  It is now `scan_addr[8:0]`. With the complete table, a SEDORIC 4 master disk
  has 2720 sectors, more than the 1992 MiSTer's table could hold.

### `rtl/microdisc.vhd`

Pass-through ports only: `CLK_SD`, `sd_ack_sys`, `sd_blk`, `sd_blk_sd` for
milestone 5, and in 0.9.1 `img_size(20 downto 0)` and 21-bit `input_addr` /
`buff_addr` in the `wd1793` component. The four `wd1793` instances stay inside
the Microdisc; `CORE/vhdl/oric_core.vhd` leaves drives C and D unmounted.

### Files not used from the MiSTer core

The Vivado file list in `CORE/build_core.tcl` is taken from `files.qip` and
leaves out: `rtl/video.vhd` (dead code), `rtl/rom/*` (the ROMs come from the SD
card), `pravetz8d_fdc.vhd` and `rtl/apple2_disk/*` (Pravetz), the snapshot and
savestate modules, `ddram.sv` (MiSTer's DDR3) and the whole MiSTer `sys/` tree,
which the framework replaces. `rtl/keyboard.sv` stays: it is the Oric matrix
that `CORE/vhdl/oric_keyb.vhd` feeds from the MEGA65 keyboard.

MiSTer2MEGA65 framework
-----------------------

### Template files

The files in `CORE/` (`main.vhd`, `mega65.vhd`, `clk.vhd`, `globals.vhd`,
`config.vhd`, `m2m-rom/m2m-rom.asm`, `m2m-rom/synth_pre.tcl`, the `.xpr`
projects) come from the template and are meant to be modified.

- The template's `CORE/vhdl/keyboard.vhd` is removed from the project by
  `build_core.tcl`: its entity `keyboard` clashes with the `keyboard` module of
  the Oric's `rtl/keyboard.sv`. The democore is removed as well.
- `AGENTS.md` and `CLAUDE.md` of the template are not part of this repository:
  they describe the framework's internals, not this core.

### R3 HyperRAM read timing (version 0.9)

On the R3 the disk images are buffered in HyperRAM, and the RWDS input delay
that the framework uses for every board did not work reliably on the R3 in
the QL core for the MEGA65 (QL4M65 V1.01). The same fix is applied here:

- `M2M/vhdl/controllers/hyperram/hyperram_rx.vhd`: new generic
  `G_IDELAY_VALUE` (was a fixed 20).
- `M2M/vhdl/controllers/hyperram/hyperram.vhd`: new generic
  `G_RWDS_IDELAY_VALUE`, passed down to `hyperram_rx`.
- `M2M/vhdl/framework.vhd`: function `f_hr_idelay(G_BOARD)`, which returns 8
  for `MEGA65_R3` and 20 for every other board, so R4, R5 and R6 are
  unchanged.

The HyperRAM placement pblock for the R3 was already in `M2M/MEGA65-R3.xdc`
in this framework version.

### `M2M/vhdl/av_pipeline/av_pipeline.vhd`: input crop disabled (V0.9.3)

`crop.vhd` blanks the input picture outside fixed C64 borders (left border 33,
top border 35, 320x200) whenever `qnice_zoom_crop_o` is `1`. Oric65 drives
`qnice_zoom_crop_o` to `1` permanently to use the cropped HDMI fit of
`HDMI_VIEW` (4:3 with an overscan-safe 15/16 size), so this crop cut the left
column and the top lines of the Oric picture. `i_crop` now gets
`video_crop_mode_i => '0'`; the cropped HDMI rectangle in `digital_pipeline`
still follows `qnice_zoom_crop_o`.
