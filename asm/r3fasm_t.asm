; r3 container for compile
;
format PE64 GUI 5.0

entry start

;----- SETINGS -----
include 'set.asm'
;----- SETINGS -----

include 'r3f.inc'

macro cinvoke64 name, [args]{
common
	mov rdx, rsp
	sub rsp, 8
	and rsp, -16
	mov [rsp], rdx
	cinvoke name, args
	mov rsp, [rsp]
}

section '.text' code readable executable

STD_INPUT_HANDLE	= -10
STD_OUTPUT_HANDLE	= -11

; console modes
CM_IN_SANE		= 0E7h		; PROCESSED + LINE + ECHO + INSERT + QUICK_EDIT + EXTENDED
CM_IN_NOT		= 218h		; VT input + window input + mouse input (cleared)
CM_OUT_VT		= 7h		; PROCESSED + WRAP + VT processing (the reset sequence needs it)

MEM_COMMIT		= 001000h
MEM_RESERVE		= 002000h
PAGE_READWRITE	= 004h

;===============================================
start:
  sub rsp,40
  call term_init                ; sanitize the terminal
  invoke VirtualAlloc,0,MEMSIZE,MEM_COMMIT+MEM_RESERVE,PAGE_READWRITE
  mov [FREE_MEM],rax
  mov rbp,DATASTK-8
  xor rax,rax
  call INICIO
  call term_done                ; sanitize the terminal
  add rsp,40
  invoke ExitProcess,0
  ret

;-----------------------------------------------
; Terminal sanitize (only if the process has a console).
; term_init: saves the console modes and code pages, forces cooked
;   input and VT output, and resets the escape state ( mouse, alt
;   screen, colors, cursor ).
; term_done: the same reset, then restores the input mode ( sane ),
;   the output mode and the code pages saved by term_init.
; The handles are read again at the end: the program may have
; created the console itself ( AllocConsole ); then only the reset
; sequence is written and nothing is restored.
;-----------------------------------------------
term_init:
  sub rsp,40
  mov dword [TFLAGS],0
  invoke GetStdHandle,STD_INPUT_HANDLE
  mov [HIN],rax
  invoke GetStdHandle,STD_OUTPUT_HANDLE
  mov [HOUT],rax
  invoke GetConsoleMode,[HIN],addr TMIN
  test eax,eax
  jz .noin
  or dword [TFLAGS],1
  mov eax,[TMIN]
  or eax,CM_IN_SANE
  and eax,not CM_IN_NOT
  mov [TMIN],eax                ; the sane mode is what is restored at the end
  invoke SetConsoleMode,[HIN],eax
.noin:
  invoke GetConsoleMode,[HOUT],addr TMOUT
  test eax,eax
  jz .noout
  or dword [TFLAGS],2
  mov eax,[TMOUT]
  or eax,CM_OUT_VT
  invoke SetConsoleMode,[HOUT],eax
  invoke GetConsoleCP
  mov [TCP],eax
  invoke GetConsoleOutputCP
  mov [TOCP],eax
.noout:
  call term_reset
  add rsp,40
  ret

term_done:
  sub rsp,40
  call term_reset
  test dword [TFLAGS],2
  jz .noout
  invoke SetConsoleMode,[HOUT],[TMOUT]
  invoke SetConsoleOutputCP,[TOCP]
  invoke SetConsoleCP,[TCP]
.noout:
  test dword [TFLAGS],1
  jz .noin
  invoke SetConsoleMode,[HIN],[TMIN]
  invoke FlushConsoleInputBuffer,[HIN]
.noin:
  add rsp,40
  ret

; writes the reset sequence to stdout if it is a console
term_reset:
  sub rsp,40
  invoke GetStdHandle,STD_OUTPUT_HANDLE
  mov [HOUT],rax
  invoke GetConsoleMode,[HOUT],addr TTMP
  test eax,eax
  jz .nocon
  mov eax,[TTMP]
  or eax,CM_OUT_VT
  invoke SetConsoleMode,[HOUT],eax
  invoke WriteFile,[HOUT],addr TRESET,TRESET_LEN,addr TWR,0
  invoke SetConsoleMode,[HOUT],[TTMP]
.nocon:
  add rsp,40
  ret
;----- CODE -----
include 'code.asm'
;----- CODE -----

;-----------------------------------------------
;-----------------------------------------------
section '.data' data readable writeable

align 16
  ; mouse off, bracketed paste off, leave alt screen, colors reset, cursor shape default, show cursor
  TRESET	db 27,'[?1000l',27,'[?1002l',27,'[?1003l',27,'[?1006l',27,'[?2004l'
  	db 27,'[?1049l',27,'[0m',27,'[0 q',27,'[?25h'
  TRESET_LEN = $ - TRESET
  HIN	rq 1			; stdin / stdout handles
  HOUT	rq 1
  TMIN	rd 1			; input mode ( sane ) to restore
  TMOUT	rd 1			; output mode to restore
  TTMP	rd 1
  TWR	rd 1
  TCP	rd 1			; code pages to restore
  TOCP	rd 1
  TFLAGS	rd 1			; 1 = stdin is a console, 2 = stdout is a console
  FREE_MEM	rq 2
  DATASTK	rq 256

;----- CODE -----
align 16
  include 'data.asm'
;----- CODE -----

section '.idata' import readable

library kernel32,'KERNEL32'

r3f_kernel32

