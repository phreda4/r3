#!/bin/bash
# Haiku build: asm/code.asm asm/data.asm asm/set.asm -> executable
# usage (from the r3 root):  asm/compilehai.sh [container] [output]
#   container: asm file with the container, default asm/r3nasm_haiku.asm
#              ( asm/r3nasm_haiku_t.asm = terminal-safe )
#   output   : default r3forth
# needs: nasm and gcc  ( pkgman install nasm )
# the output of the tools is in mem/bin.log ; the exit code is 0 only if the executable was made
cont=${1:-asm/r3nasm_haiku.asm}
out=${2:-r3forth}
obj=${cont%.asm}.o
rm -f "$out" "$obj"
{
nasm -f elf64 "$cont" -o "$obj" &&
gcc -o "$out" "$obj" -lroot &&
chmod +x "$out"
} > mem/bin.log 2>&1
rc=$?
cat mem/bin.log
exit $rc
