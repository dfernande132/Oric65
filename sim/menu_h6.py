# Genera OPTM_ITEMS / OPTM_GROUPS (config.vhd) y C_MENU_* (mega65.vhd) del Hito 6
M=[ # (texto, grupos, C_MENU name or None)
(" Oric65","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" TAP: %s","OPTM_G_TAP + OPTM_G_LOAD_ROM + OPTM_G_START",None),
(" Drive A: %s","OPTM_G_DriveA + OPTM_G_MOUNT_DRV",None),
(" Drive B: %s","OPTM_G_DriveB + OPTM_G_MOUNT_DRV",None),
("","OPTM_G_LINE",None),
(" Machine: %s","OPTM_G_SUBMENU",None),
(" Machine","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" Oric Atmos","OPTM_G_Model + OPTM_G_STDSEL","MODEL_ATMOS"),
(" Oric-1","OPTM_G_Model","MODEL_ORIC1"),
("","OPTM_G_LINE",None),
(" Custom ROM: %s","OPTM_G_AltROM + OPTM_G_LOAD_ROM",None),
("","OPTM_G_LINE",None),
(" FDD controller: Auto","OPTM_G_FDD + OPTM_G_STDSEL","FDD_AUTO"),
(" FDD controller: Off","OPTM_G_FDD","FDD_OFF"),
(" FDD controller: On","OPTM_G_FDD","FDD_ON"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
(" Tape: %s","OPTM_G_SUBMENU",None),
(" Tape Settings","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" Fast loading","OPTM_G_TapeMode + OPTM_G_STDSEL","TAPE_FAST"),
(" Ultra (instant)","OPTM_G_TapeMode","TAPE_ULTRA"),
(" Off (real tape)","OPTM_G_TapeMode","TAPE_OFF"),
("","OPTM_G_LINE",None),
(" Autoload CLOAD","OPTM_G_Autoload + OPTM_G_SINGLESEL + OPTM_G_STDSEL","TAPE_AUTOLOAD"),
(" Named CLOAD rewind","OPTM_G_NamedRW + OPTM_G_SINGLESEL + OPTM_G_STDSEL","TAPE_NAMED_RW"),
(" Rewind tape","OPTM_G_Rewind + OPTM_G_SINGLESEL","TAPE_REWIND"),
("","OPTM_G_LINE",None),
(" Tape sound: Mute","OPTM_G_TapeSnd + OPTM_G_STDSEL","TAPE_SND_MUTE"),
(" Tape sound: Low","OPTM_G_TapeSnd","TAPE_SND_LOW"),
(" Tape sound: High","OPTM_G_TapeSnd","TAPE_SND_HIGH"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
(" Disks","OPTM_G_SUBMENU",None),
(" Disk Settings","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" Auto boot on insert","OPTM_G_AutoBoot + OPTM_G_SINGLESEL + OPTM_G_STDSEL","DISK_AUTOBOOT"),
(" Write protect A","OPTM_G_WPA + OPTM_G_SINGLESEL + OPTM_G_STDSEL","DISK_WP_A"),
(" Write protect B","OPTM_G_WPB + OPTM_G_SINGLESEL + OPTM_G_STDSEL","DISK_WP_B"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
(" Joystick: %s","OPTM_G_SUBMENU",None),
(" Joystick Adapter","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" None","OPTM_G_JoyAd + OPTM_G_STDSEL","JOY_NONE"),
(" PASE","OPTM_G_JoyAd","JOY_PASE"),
(" IJK","OPTM_G_JoyAd","JOY_IJK"),
(" Keyboard","OPTM_G_JoyAd","JOY_KEYS"),
(" Swap ports 1 and 2","OPTM_G_JoySwap + OPTM_G_SINGLESEL","JOY_SWAP"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
(" Audio: %s","OPTM_G_SUBMENU",None),
(" Audio Mode","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" Mono","OPTM_G_Stereo + OPTM_G_STDSEL","AUDIO_MONO"),
(" Stereo ABC","OPTM_G_Stereo","AUDIO_ABC"),
(" Stereo ACB","OPTM_G_Stereo","AUDIO_ACB"),
("","OPTM_G_LINE",None),
(" Audio improvements","OPTM_G_Audio + OPTM_G_SINGLESEL","IMPROVE_AUDIO"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
(" Video: %s","OPTM_G_SUBMENU",None),
(" Video Settings","OPTM_G_TEXT + OPTM_G_HEADLINE",None),
("","OPTM_G_LINE",None),
(" HDMI: 720p 50 Hz","OPTM_G_HDMI + OPTM_G_STDSEL","HDMI_720P_50"),
(" HDMI: 576p 50 Hz","OPTM_G_HDMI","HDMI_576P_50"),
(" HDMI: 640x480 60 Hz","OPTM_G_HDMI","HDMI_640_60"),
("","OPTM_G_LINE",None),
(" HDMI: CRT emulation","OPTM_G_CRT + OPTM_G_SINGLESEL","CRT_EMULATION"),
(" HDMI: Zoom-in","OPTM_G_Zoom + OPTM_G_SINGLESEL","HDMI_ZOOM"),
("","OPTM_G_LINE",None),
(" VGA: Standard","OPTM_G_VGA + OPTM_G_STDSEL","VGA_STD"),
(" VGA: Retro 15 kHz","OPTM_G_VGA","VGA_15KHZ"),
(" VGA: 15 kHz CSync","OPTM_G_VGA","VGA_15KHZ_CS"),
("","OPTM_G_LINE",None),
(" Back to main menu","OPTM_G_CLOSE + OPTM_G_SUBMENU",None),
("","OPTM_G_LINE",None),
(" Help","OPTM_G_HELP",None),
(" Close Menu","OPTM_G_CLOSE",None),
("","OPTM_G_LINE",None),
(" Oric65 V1.0","OPTM_G_TEXT",None),
]
assert all(len(t)<=26 for t,_,_ in M), [t for t,_,_ in M if len(t)>26]
items="constant OPTM_ITEMS        : string :=\n\n"
for i,(t,g,c) in enumerate(M):
    s='"'+t+'\\n"'
    end=' &' if i<len(M)-1 else ';'
    items+=f"   {(s+end):<28}  -- {i}\n"
groups="constant OPTM_GROUPS       : OPTM_GTYPE := (\n"
for i,(t,g,c) in enumerate(M):
    sep=',' if i<len(M)-1 else ' '
    groups+=f"   {g+sep:<64}  -- {i}{(' '+t.strip()) if t else ''}\n"
groups+=");\n"
consts=""
for i,(t,g,c) in enumerate(M):
    if c: consts+=f"constant C_MENU_{c:<16}: natural := {i};\n"
open('/tmp/work/h6/items.txt','w').write(items)
open('/tmp/work/h6/groups.txt','w').write(groups)
open('/tmp/work/h6/consts.txt','w').write(consts)
print(len(M))
vis=0; insub=False
for t,g,c in M:
    if 'OPTM_G_SUBMENU' in g and 'CLOSE' not in g:
        if not insub: vis+=1; insub=True
        else: insub=False  # shouldn't happen
    elif 'CLOSE + OPTM_G_SUBMENU' in g: insub=False
    elif not insub: vis+=1
print('visible',vis)
