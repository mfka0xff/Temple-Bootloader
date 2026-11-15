DEFAULT REL
SECTION .rdata align=16

GLOBAL ASM_PFX(g_LogoData)
ASM_PFX(g_LogoData):
    incbin "logo.bin"
