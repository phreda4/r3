; r3 container for compile - NASM version (Haiku OS x86_64)
;
; asm/code.asm asm/data.asm asm/set.asm are made by r3/d4/r3comp4.r3 (nasm mode)
; build: asm/compilehai.sh
;
; Differences with the Linux version (r3fasm_lin.asm):
;  - nasm syntax
;  - Haiku has no stable syscall interface: mmap and exit are the functions of libroot.so
;  - dlopen / dlsym are in libroot.so too ( there is no libdl )
;  - the entry point is "main" ( called by the crt of Haiku, libroot is ready )
;  - MAP_ANONYMOUS is 0x08 in Haiku ( 0x20 in Linux )

bits 64
default rel

extern dlopen
extern dlsym
extern mmap
extern exit
global main

;----- SETINGS -----
%include "asm/set.asm"
;----- SETINGS -----

; call of a C function ( 16 bytes aligned stack )
; r11 is volatile in the System V ABI
%macro acall 1
  mov  r11, rsp
  sub  rsp, 8
  and  rsp, -16
  mov  [rsp], r11
  call %1 wrt ..plt
  mov  rsp, [rsp]
%endmacro

; lea with a label and an index: lea dst,[label+idx*scale]  ( position independent )
; ( Haiku executables are PIE: no absolute 32 bits addresses )
%macro lea_idx 4
 %ifidni %1, %3
  push r11
  lea  r11, [%2]
  lea  %1, [r11+%3*%4]
  pop  r11
 %else
  lea  %1, [%2]
  lea  %1, [%1+%3*%4]
 %endif
%endmacro

; mmap prot / flags ( Haiku: <sys/mman.h> )
PROT_READ   equ 0x1
PROT_WRITE  equ 0x2
MAP_PRIVATE equ 0x2
MAP_ANON    equ 0x8

section .text align=16

;===============================================
main:
  ; mmap(NULL, MEMSIZE, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)
  xor  rdi, rdi                   ; addr = NULL
  mov  rsi, MEMSIZE               ; length
  mov  rdx, PROT_READ + PROT_WRITE
  mov  rcx, MAP_PRIVATE + MAP_ANON
  mov  r8,  -1                    ; fd = -1
  xor  r9,  r9                    ; offset = 0
  acall mmap
  mov  [FREE_MEM], rax

  lea  rbp, [DATASTK-8]
  xor  rax, rax
  call INICIO

  ; exit(0)
  xor  rdi, rdi
  acall exit
  ret

;----- CODE -----
%include "asm/code_pic.asm"      ; code.asm made position independent by compilehai.sh
;----- CODE -----

;-----------------------------------------------
section .data align=16

align 16
FREE_MEM:  times 2 dq 0
DATASTK:   times 256 dq 0

;----- DATA -----
align 16
%include "asm/data.asm"
;----- DATA -----

; no executable stack
section .note.GNU-stack noalloc noexec nowrite progbits
