Oric65 Changelog
================

Version 1.0
-----------

First release, tested on MEGA65 R3 and R6 boards over HDMI and VGA.

- Oric Atmos and Oric-1, with the ROMs loaded from `/ORIC65/ROM/` on the SD
  card, and a custom 16 KB ROM from the menu.
- MEGA65-native keyboard: keys by position, except where the symbols match;
  `RESTORE` is the Oric reset button.
- Sound through the AY-3-8912, in mono, stereo ABC or stereo ACB.
- `.TAP` tapes with `Fast`, `Ultra` and `Off` loading, `Autoload CLOAD`,
  rewind and tape sound.
- Microdisc with two drives, auto boot on insert and write protection per
  drive (on by default).
- Disk images in EDSK `.DSK` format and in the Oricutron `MFM_DISK` format,
  without conversion, up to 2 MB.
- Fixed a bug of the original MiSTer core: with disk images of 512 KB or
  more, half of the sector table was skipped when the image was mounted.
- Joystick as keyboard (cursors and Space), PASE or IJK, with swappable ports.
- HDMI 720p 50 Hz, 576p 50 Hz and 640x480 60 Hz, with a small border so that
  monitors that overscan do not cut the picture (`HDMI: Zoom-in` shows it at
  full height); VGA output, CRT emulation and zoom.
- Settings remembered in `/ORIC65/oric65.cfg`.
