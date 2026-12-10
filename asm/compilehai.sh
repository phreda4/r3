#!/bin/bash
# Haiku build: asm/code.asm asm/data.asm asm/set.asm -> executable
# usage (from the r3 root):  asm/compilehai.sh [output]    default output: r3forth
# needs: nasm and gcc  ( pkgman install nasm )
#
# The executables of Haiku are position independent (PIE): no absolute 32 bits
# addresses. The code of r3comp4 has two forms of that:
#    mov reg,label[+n]        ->  lea reg,[label[+n]]
#    lea reg,[label+idx*s]    ->  lea_idx reg,label,idx,s   (macro of r3nasm_haiku.asm)
out=${1:-r3forth}
sed -E \
 -e 's/^\tmov (r[a-z0-9]+),((w|s_)[0-9A-F]+(\+[0-9]+)?)\r?$/\tlea \1,[\2]/' \
 -e 's/^\tlea (r[a-z0-9]+),\[((w|s_)[0-9A-F]+)\+(r[a-z0-9]+)\*([248])\]\r?$/\tlea_idx \1,\2,\4,\5/' \
 asm/code.asm > asm/code_pic.asm || exit 1
# any other use of a label as a value would fail in the link: show it now
grep -nE '^\s+[a-z]+ .*,(w|s_)[0-9A-F]+(\+[0-9]+)?\r?$|\[(w|s_)[0-9A-F]+[^]]*[a-z]' asm/code_pic.asm | grep -v '\[rel ' | sed 's/^/WARNING absolute label: /'
nasm -f elf64 asm/r3nasm_haiku.asm -o asm/r3nasmhai.o || exit 1
gcc -o "$out" asm/r3nasmhai.o -lroot || exit 1
chmod +x "$out"
