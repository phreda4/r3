# exegen

Ensambla los contenedores de asm/ y escribe el ejecutable sin fasm ni ld.

Desde la raíz del repo:

    ./r3lin r3/d4/r3compile.r3 archivo.r3 -genx64
    ./r3lin r3/d4/exegen/genx64.r3 asm/r3fasm.asm salida.exe

Con r3compile, si genx64 falla se usa el script de asm/.
Código de salida de genx64: 0 bien, 1 error, 2 mal uso.

- genx64, include, asmcore, x64enc: x86-64 (PE y ELF)
- genARM, a64enc: ARM64 (ELF estático)
- r3asm, asm: ensamblador x86-64 alternativo
