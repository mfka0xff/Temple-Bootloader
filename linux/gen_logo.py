#!/usr/bin/env python3
"""
Temple Bootloader - Logo Asset Generator (Linux)
Converts picture/templebootloader.jpg into raw 32-bit BGRA binary data with
TempleOS cyan chroma-keying (alpha transparency), linkable COFF object,
and NASM assembly for embedding into the UEFI binary.
"""

import sys
import os
import struct
import subprocess

def find_file(relative_paths, base_dir):
    for rel in relative_paths:
        full = os.path.normpath(os.path.join(base_dir, rel))
        if os.path.isfile(full):
            return full
    return None

def write_coff_object(binary_data: bytes, symbol_name: str, output_path: str):
    """
    Generates an AMD64 COFF object file (.obj) with the binary data placed in .rdata,
    matching the format produced by MSVC / PowerShell New-CoffObjectFile.
    """
    data_len = len(binary_data)
    hdr_size = 60
    data_offset = hdr_size
    pad = (4 - (data_len % 4)) % 4
    sym_offset = hdr_size + data_len + pad

    sym_bytes = symbol_name.encode('ascii')
    if len(sym_bytes) <= 8:
        sym_field = sym_bytes.ljust(8, b'\x00')
        str_table = struct.pack('<I', 4)
    else:
        sym_field = struct.pack('<II', 0, 4)
        str_table = struct.pack('<I', 4 + len(sym_bytes) + 1) + sym_bytes + b'\x00'

    # IMAGE_FILE_HEADER (20 bytes)
    # Machine = 0x8664 (AMD64), NumberOfSections = 1, TimeDateStamp = 0,
    # PointerToSymbolTable = sym_offset, NumberOfSymbols = 1, SizeOfOptionalHeader = 0, Characteristics = 0
    coff_header = struct.pack('<HHIIIHH', 0x8664, 1, 0, sym_offset, 1, 0, 0)

    # IMAGE_SECTION_HEADER (40 bytes)
    # Name = .rdata\0\0
    # Characteristics = 0x40500040 (IMAGE_SCN_CNT_INITIALIZED_DATA | IMAGE_SCN_MEM_READ | IMAGE_SCN_ALIGN_16BYTES)
    sec_name = b'.rdata\x00\x00'
    sec_header = struct.pack('<8sIIIIIIHHI', sec_name, 0, 0, data_len, data_offset, 0, 0, 0, 0, 0x40500040)

    # IMAGE_SYMBOL (18 bytes)
    # StorageClass = 2 (IMAGE_SYM_CLASS_EXTERNAL)
    sym_entry = sym_field + struct.pack('<IhHBB', 0, 1, 0, 2, 0)

    with open(output_path, 'wb') as f:
        f.write(coff_header)
        f.write(sec_header)
        f.write(binary_data)
        if pad > 0:
            f.write(b'\x00' * pad)
        f.write(sym_entry)
        f.write(str_table)

def write_nasm_file(bin_filename: str, symbol_name: str, output_path: str):
    """
    Generates a NASM source file that includes the binary data via incbin for EDK2 builds.
    """
    content = f"""DEFAULT REL
SECTION .rdata align=16

GLOBAL ASM_PFX({symbol_name})
ASM_PFX({symbol_name}):
    incbin "{bin_filename}"
"""
    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(content)

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = os.path.dirname(script_dir)
    src_dir = os.path.join(project_root, "src")
    os.makedirs(src_dir, exist_ok=True)

    possible_imgs = [
        os.path.join("picture", "templebootloader.jpg"),
        os.path.join("..", "picture", "templebootloader.jpg"),
        "templebootloader.jpg",
        os.path.join("picture", "templebootloader.png"),
        os.path.join("..", "picture", "templebootloader.png"),
        "templebootloader.png"
    ]
    img_path = find_file(possible_imgs, script_dir)
    if not img_path:
        img_path = find_file(possible_imgs, project_root)

    if not img_path:
        print("[ERROR] Temple Bootloader logo image (templebootloader.jpg) not found in picture directory.", file=sys.stderr)
        sys.exit(1)

    target_w, target_h = 640, 482
    bin_path = os.path.join(src_dir, "logo.bin")
    obj_path = os.path.join(src_dir, "logo.obj")
    nasm_path = os.path.join(src_dir, "logo.nasm")

    # Ensure Pillow is available
    try:
        from PIL import Image
    except ImportError:
        print("[INFO] Pillow not found. Attempting automatic installation via pip...")
        try:
            subprocess.check_call([sys.executable, "-m", "pip", "install", "pillow"])
            from PIL import Image
        except Exception as e:
            print(f"[ERROR] Could not load or install Pillow: {e}", file=sys.stderr)
            print("Please run: sudo apt install python3-pil  OR  pip install pillow", file=sys.stderr)
            sys.exit(1)

    print(f"[INFO] Processing Temple Bootloader logo: {img_path}")
    img = Image.open(img_path)
    src_w, src_h = img.size
    print(f"[INFO] Source dimensions: {src_w}x{src_h} -> Target dimensions: {target_w}x{target_h}")

    # High quality bicubic resize to target dimensions
    resized = img.resize((target_w, target_h), Image.Resampling.BICUBIC)
    rgb = resized.convert("RGB")
    pixels = bytearray(rgb.tobytes())

    # Output buffer: 32-bit BGRA (Little-Endian: B, G, R, A)
    bgra = bytearray(target_w * target_h * 4)

    # Process pixels: detect TempleOS cyan background and chroma-key to transparent
    print("[INFO] Applying chroma-keying for TempleOS cyan background...")
    for i in range(0, len(pixels), 3):
        r = pixels[i + 0]
        g = pixels[i + 1]
        b = pixels[i + 2]

        diff_g = g - r
        diff_b = b - r
        cyan_diff = min(diff_g, diff_b)

        if cyan_diff > 90 and g > 150:
            # Pure cyan background -> completely transparent
            a = 0
        elif cyan_diff > 50 and g > 140:
            # Anti-aliased transition edge -> smooth alpha ramp
            alpha_ratio = (90.0 - cyan_diff) / 40.0
            alpha_ratio = max(0.0, min(1.0, alpha_ratio))
            a = int(alpha_ratio * 255)
        else:
            # Logo artwork (sword, text, symbols) -> fully opaque
            a = 255

        out_idx = (i // 3) * 4
        bgra[out_idx + 0] = b
        bgra[out_idx + 1] = g
        bgra[out_idx + 2] = r
        bgra[out_idx + 3] = a

    # 1. Write raw binary file
    with open(bin_path, 'wb') as f:
        f.write(bgra)
    size_mb = len(bgra) / (1024 * 1024)
    print(f"[SUCCESS] logo.bin written: {len(bgra)} bytes ({size_mb:.2f} MB)")

    # 2. Write linkable COFF object file
    write_coff_object(bgra, "g_LogoData", obj_path)
    print(f"[SUCCESS] COFF Object generated: {obj_path} ({os.path.getsize(obj_path) / (1024 * 1024):.2f} MB)")

    # 3. Write NASM assembly file
    write_nasm_file("logo.bin", "g_LogoData", nasm_path)
    print(f"[SUCCESS] NASM assembly generated: {nasm_path}")

if __name__ == '__main__':
    main()
