; r3 container for compile
; Linux ELF64 version (fasm object file + ld, see compilelin.sh)
;
format ELF64

extrn dlopen
extrn dlsym
public start

;----- SETINGS -----
include 'set.asm'
;----- SETINGS -----

; Macro para llamar funciones que requieren alineacion a 16 bytes (libc, SSE, etc.)
; Guarda rsp en r11, alinea, llama, restaura.
; NOTA: r11 es volatile en el ABI de Linux, no hace falta salvarlo.
macro acall target {
  mov  r11, rsp
  sub  rsp, 8
  and  rsp, -16
  mov  [rsp], r11
  call target
  mov  rsp, [rsp]
}

; Linux syscall numbers (x86_64)
SYS_EXIT    = 60
SYS_MMAP    = 9
SYS_READ    = 0
SYS_WRITE   = 1
SYS_IOCTL   = 16

; terminal (ioctl on fd 0 / fd 1)
TCGETS      = 5401h
TCSETS      = 5402h
TCSETSF     = 5404h             ; set and discard the pending input
T_ICRNL     = 0100h             ; c_iflag
T_OPOST     = 1h                ; c_oflag
T_ONLCR     = 4h
T_ISIG      = 1h                ; c_lflag
T_ICANON    = 2h
T_ECHO      = 8h
T_IEXTEN    = 8000h

; mmap flags/prot
PROT_READ   = 1h
PROT_WRITE  = 2h
MAP_PRIVATE = 02h
MAP_ANON    = 20h

section '.text' executable align 16

;===============================================
start:
  call term_init                  ; sanitize the terminal

  ; mmap(NULL, MEMSIZE, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)
  xor  rdi, rdi                   ; addr = NULL
  mov  rsi, MEMSIZE               ; length
  mov  rdx, PROT_READ + PROT_WRITE
  mov  r10, MAP_PRIVATE + MAP_ANON
  mov  r8,  -1                    ; fd = -1
  xor  r9,  r9                    ; offset = 0
  mov  rax, SYS_MMAP
  syscall
  mov  [FREE_MEM], rax

  mov  rbp, DATASTK-8
  xor  rax, rax
  call INICIO

  call term_done                  ; sanitize the terminal

  ; exit(0)
  xor  rdi, rdi
  mov  rax, SYS_EXIT
  syscall
  ret

;-----------------------------------------------
; Terminal sanitize (no libc, only ioctl/write).
; term_init: saves the termios of stdin, forces cooked mode
;   (ISIG ICANON ECHO IEXTEN ICRNL OPOST ONLCR) and resets the
;   escape state (mouse, alt screen, colors, cursor).
; term_done: the same reset, then restores the (sane) termios,
;   discarding the pending input.
; Nothing is written if stdout is not a terminal, and nothing is
; changed if stdin is not a terminal (pipes, redirections).
;-----------------------------------------------
term_init:
  xor  edi, edi                   ; fd 0
  mov  esi, TCGETS
  mov  rdx, TSAVE
  mov  eax, SYS_IOCTL
  syscall
  test rax, rax
  jnz  .noin                      ; stdin is not a terminal
  or   dword [TSAVE],    T_ICRNL
  or   dword [TSAVE+4],  T_OPOST + T_ONLCR
  or   dword [TSAVE+12], T_ISIG + T_ICANON + T_ECHO + T_IEXTEN
  mov  dword [TOK], 1
  xor  edi, edi
  mov  esi, TCSETS
  mov  rdx, TSAVE
  mov  eax, SYS_IOCTL
  syscall
.noin:
  jmp  term_reset

term_done:
  call term_reset
  cmp  dword [TOK], 0
  je   .nodone
  xor  edi, edi
  mov  esi, TCSETSF
  mov  rdx, TSAVE
  mov  eax, SYS_IOCTL
  syscall
.nodone:
  ret

term_reset:
  mov  edi, 1                     ; fd 1 must be a terminal
  mov  esi, TCGETS
  mov  rdx, TTMP
  mov  eax, SYS_IOCTL
  syscall
  test rax, rax
  jnz  .noout
  mov  edi, 1
  mov  rsi, TRESET
  mov  edx, TRESET_LEN
  mov  eax, SYS_WRITE
  syscall
.noout:
  ret

;----- CODE -----
include 'code.asm'
;----- CODE -----

;-----------------------------------------------
section '.data' writeable align 16

align 16
  ; mouse off, bracketed paste off, leave alt screen, colors reset, cursor shape default, show cursor
  TRESET    db 27,'[?1000l',27,'[?1002l',27,'[?1003l',27,'[?1006l',27,'[?2004l'
            db 27,'[?1049l',27,'[0m',27,'[0 q',27,'[?25h'
  TRESET_LEN = $ - TRESET
  TSAVE     rb 64                 ; termios of stdin (sane)
  TTMP      rb 64
  TOK       rq 1                  ; 1 = TSAVE is valid
  FREE_MEM  rq 2
  DATASTK   rq 256

;----- DATA -----
align 16
  include 'data.asm'
;----- DATA -----
