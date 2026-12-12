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
extern isatty
extern write
extern tcgetattr
extern tcsetattr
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

; terminal ( Haiku termios: c_iflag 0, c_oflag 4, c_cflag 8, c_lflag 12, 16 bits each; see lib/posix/hai-term.r3 )
TCSANOW     equ 0x1
T_ICRNL     equ 0x100           ; c_iflag
T_OPOST     equ 0x1             ; c_oflag
T_LSANE     equ 0xB             ; c_lflag: ISIG + ICANON + ECHO

section .text align=16

;===============================================
main:
  call term_init                  ; sanitize the terminal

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

  call term_done                  ; sanitize the terminal

  ; exit(0)
  xor  rdi, rdi
  acall exit
  ret

;-----------------------------------------------
; Terminal sanitize.
; term_init: saves the termios of stdin, forces cooked mode
;   ( ISIG ICANON ECHO ICRNL OPOST ) and resets the escape state
;   ( mouse, alt screen, colors, cursor ).
; term_done: the same reset, then restores the ( sane ) termios.
; Nothing is written if stdout is not a terminal, and nothing is
; changed if stdin is not a terminal ( pipes, redirections ).
;-----------------------------------------------
term_init:
  xor  edi, edi                   ; fd 0
  lea  rsi, [TSAVE]
  acall tcgetattr
  test eax, eax
  jnz  .noin                      ; stdin is not a terminal
  or   word [TSAVE],    T_ICRNL
  or   word [TSAVE+4],  T_OPOST
  or   word [TSAVE+12], T_LSANE
  mov  dword [TOK], 1
  xor  edi, edi
  mov  esi, TCSANOW
  lea  rdx, [TSAVE]
  acall tcsetattr
.noin:
  jmp  term_reset

term_done:
  call term_reset
  cmp  dword [TOK], 0
  je   .nodone
  xor  edi, edi
  mov  esi, TCSANOW
  lea  rdx, [TSAVE]
  acall tcsetattr
.nodone:
  ret

term_reset:
  mov  edi, 1                     ; fd 1 must be a terminal
  acall isatty
  test eax, eax
  jz   .noout
  mov  edi, 1
  lea  rsi, [TRESET]
  mov  edx, TRESET_LEN
  acall write
.noout:
  ret

;----- CODE -----
%include "asm/code_pic.asm"      ; code.asm made position independent by compilehai.sh
;----- CODE -----

;-----------------------------------------------
section .data align=16

align 16
; mouse off, bracketed paste off, leave alt screen, colors reset, cursor shape default, show cursor
TRESET:    db 27,'[?1000l',27,'[?1002l',27,'[?1003l',27,'[?1006l',27,'[?2004l'
           db 27,'[?1049l',27,'[0m',27,'[0 q',27,'[?25h'
TRESET_LEN equ $ - TRESET
TSAVE:     times 64 db 0        ; termios of stdin ( sane )
TOK:       dq 0                 ; 1 = TSAVE is valid
FREE_MEM:  times 2 dq 0
DATASTK:   times 256 dq 0

;----- DATA -----
align 16
%include "asm/data.asm"
;----- DATA -----

; no executable stack
section .note.GNU-stack noalloc noexec nowrite progbits
