#!/bin/sh
# Descarga y compila los dos emuladores de prueba en emu/ y genera los arranques minimos
set -e
cd "$(dirname "$0")/.."
P=${CROSS:-m68k-linux-gnu-}
get(){ [ -d "emu/$1" ] || { git clone -q "https://github.com/$2/$1" "emu/$1"; git -C "emu/$1" checkout -q "$3"; }; }
mkdir -p emu build
get px68k-libretro libretro d61c37ba7d744137642d0f871fd2296ac3337527
get Genesis-Plus-GX ekeeke 6f6d34f43e4bb691588361f99f0733b78424c698
git -C emu/px68k-libretro apply --check ../../test/px68k.patch 2>/dev/null && git -C emu/px68k-libretro apply ../../test/px68k.patch
make -s -C emu/px68k-libretro -j4
make -s -C emu/Genesis-Plus-GX -f Makefile.libretro -j4
for i in ipl ipl_iocs ipl_dos; do
  mkdir -p build/$i/keropi
  "${P}as" -m68000 --register-prefix-optional test/$i.s -o build/$i.o
  "${P}objcopy" -O binary -j .text build/$i.o build/$i.bin
  python3 -c "
import sys
d=open('build/$i.bin','rb').read()
open('build/$i/keropi/iplrom.dat','wb').write((bytes(0x10000)+d).ljust(0x20000,b'\0'))
open('build/$i/keropi/cgrom.dat','wb').write(bytes(0xC0000))"
done
