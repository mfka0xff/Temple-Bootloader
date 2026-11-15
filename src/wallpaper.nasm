DEFAULT REL
SECTION .rdata align=16

GLOBAL ASM_PFX(g_WallpaperData)
ASM_PFX(g_WallpaperData):
    incbin "wallpaper.bin"
