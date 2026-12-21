#!/bin/bash
# Linux build: asm/code.asm asm/data.asm asm/set.asm -> executable
# usage (from the r3 root):  asm/compilelin.sh [container] [output]
#   container: asm file with the ELF container, default asm/r3fasm_lin.asm
#              ( asm/r3fasm_lin_t.asm = terminal-safe )
#   output   : default r3forth
# the output of the tools is in mem/bin.log ; the exit code is 0 only if the executable was made
cont=${1:-asm/r3fasm_lin.asm}
out=${2:-r3forth}
obj=${cont%.asm}.o
rm -f "$out" "$obj"
{
fasm -m 262144 "$cont" "$obj" &&
ld -e start -o "$out" "$obj" -ldl -lc --dynamic-linker /lib64/ld-linux-x86-64.so.2 &&
chmod +x "$out"
} > mem/bin.log 2>&1
rc=$?
cat mem/bin.log
exit $rc
