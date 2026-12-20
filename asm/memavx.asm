; DLL for avx memory moves - OPTIMIZED v3
; PHREDA 2025
;
; Requisitos: AVX2 (vpshufb/vpmaskmovd/vbroadcasti128 sobre ymm).
;
; Cambios respecto a v2:
;   - ABI Win64: ya no se tocan xmm6-xmm15 / rbx / rsi / rdi (eran no-volatiles
;     y se corrompian en el llamador). Solo se usan ymm0-5 y rax,rcx,rdx,r8-r11.
;   - memcpy_rgb3f/bgr3f : un solo nucleo comun; vpshufb (1 uop) en vez de
;     shift+and (2 uops) por canal; sin prefetch (el HW prefetcher ya lo hace);
;     acepta cualquier N y direcciones sin alinear (cola con mascara).
;   - memcpy_rgbf        : reescrita. 3 vpshufb + 3 stores de 32 bytes cada 8
;     pixeles (antes 24 stores escalares + shuffles muertos). Cola solapada.
;   - memcpy_f32p16/p16f32: unroll x4, operando directo desde memoria, cola con
;     mascara (sigue siendo valido in-place, src == dst).
;   - memcpy_avx         : BUG corregido: vmovntdq con destino sin alinear
;     daba #GP. Ahora: rutas sin saltos para n<=128, bucle con destino alineado
;     a 32, NT stores solo para bloques MUY grandes (NT_THRESHOLD) + sfence.
;     Devuelve dst en rax como memcpy. No admite solapamiento (como memcpy).
;
format PE64 DLL
entry DllMain

; A partir de este tamano (bytes) memcpy_avx usa stores non-temporal.
; Conviene ajustarlo midiendo en la maquina destino (ver tamano de L3).
NT_THRESHOLD = 4*1024*1024

;--------------------------------------------------------------------
section '.code' code readable executable

; DllMain(hinstDLL = rcx, fdwReason = rdx, lpvReserved = r8) -> TRUE
DllMain:
    mov     eax, 1
    ret

; ---- macros ---------------------------------------------------------

; 4 dwords con 1 byte c/u (zero-extend) por vpshufb: indices a,b,c,d de la lane
macro shuf4 a,b,c,d {
    db a,80h,80h,80h, b,80h,80h,80h, c,80h,80h,80h, d,80h,80h,80h
}

; mascara de cnt (1..7) dwords activos en reg (ymm). Destruye cnt y rax.
macro load_tail_mask reg, cnt {
    lea     rax, [mask_tbl + 32]
    shl     cnt, 2
    sub     rax, cnt
    vmovdqu reg, [rax]
}

; 8 pixeles -> 3 planos. ymm0/1/2 = controles B/G/R, ymm3 = 1/255
; rcx = src, rdx = plano B, r9 = plano G, r10 = plano R
macro conv8 o {
    vmovdqu   ymm4, [rcx+o]
    vpshufb   ymm5, ymm4, ymm0
    vcvtdq2ps ymm5, ymm5
    vmulps    ymm5, ymm5, ymm3
    vmovups   [rdx+o], ymm5
    vpshufb   ymm5, ymm4, ymm1
    vcvtdq2ps ymm5, ymm5
    vmulps    ymm5, ymm5, ymm3
    vmovups   [r9+o], ymm5
    vpshufb   ymm4, ymm4, ymm2
    vcvtdq2ps ymm4, ymm4
    vmulps    ymm4, ymm4, ymm3
    vmovups   [r10+o], ymm4
}

; 8 pixeles -> 24 floats BGR intercalados (96 bytes)
; ymm0/1/2 = controles a/b/c, ymm3 = 1/255, rcx = src, rdx = dst
macro rgbf8 {
    vbroadcasti128 ymm4, [rcx]              ; px0-3 | px0-3
    vpshufb   ymm4, ymm4, ymm0
    vcvtdq2ps ymm4, ymm4
    vmulps    ymm4, ymm4, ymm3
    vmovups   [rdx], ymm4
    vmovdqu   ymm5, [rcx]                   ; px0-3 | px4-7
    vpshufb   ymm5, ymm5, ymm1
    vcvtdq2ps ymm5, ymm5
    vmulps    ymm5, ymm5, ymm3
    vmovups   [rdx+32], ymm5
    vbroadcasti128 ymm4, [rcx+16]           ; px4-7 | px4-7
    vpshufb   ymm4, ymm4, ymm2
    vcvtdq2ps ymm4, ymm4
    vmulps    ymm4, ymm4, ymm3
    vmovups   [rdx+64], ymm4
}

; memcpy_avx, n > 256: copia 32 bytes iniciales sin alinear y deja rcx alineado
; a 32. Salida: rcx = dst alineado, rdx = src-dst, r9 = dst+n, r8 = restante-128
macro bulk_prologue {
    vmovdqu ymm4, [rdx]
    vmovdqu [rcx], ymm4
    lea     r9, [rcx + r8]
    lea     r10, [rcx + 32]
    and     r10, -32
    sub     rdx, rcx
    mov     rcx, r10
    mov     r8, r9
    sub     r8, rcx
    sub     r8, 128
}

; =============================================================================
; memcpy_rgb3f / memcpy_bgr3f
; Convierte N pixeles 0x00RRGGBB -> 3 planos float32 normalizados (x 1/255)
;   rgb3f: planos R | G | B      bgr3f: planos B | G | R
; Cualquier N, direcciones sin alinear (alineadas a 32 es lo mas rapido).
; RCX = src (uint32_t*)   RDX = dst (float*, 3*N floats)   R8 = N
; =============================================================================
align 16
memcpy_rgb3f:
    lea     r9,  [rdx + r8*4]               ; plano G
    mov     r10, rdx                        ; plano R = dst
    lea     rdx, [rdx + r8*8]               ; plano B
    jmp     planar3f

align 16
memcpy_bgr3f:
    lea     r9,  [rdx + r8*4]               ; plano G
    lea     r10, [rdx + r8*8]               ; plano R (rdx = plano B = dst)

; rcx = src, rdx = plano B (byte 0), r9 = plano G (byte 1), r10 = plano R (byte 2)
planar3f:
    vbroadcastss ymm3, [norm_1_over_255_avx]
    vmovdqu ymm0, [shuf_b0]
    vmovdqu ymm1, [shuf_b1]
    vmovdqu ymm2, [shuf_b2]

    mov     r11, r8
    shr     r11, 4                          ; bloques de 16 pixeles
    jz      .blk8
align 16
.loop16:
    conv8   0
    conv8   32
    add     rcx, 64
    add     rdx, 64
    add     r9, 64
    add     r10, 64
    dec     r11
    jnz     .loop16

.blk8:
    test    r8, 8
    jz      .tail
    conv8   0
    add     rcx, 32
    add     rdx, 32
    add     r9, 32
    add     r10, 32

.tail:                                      ; 0-7 pixeles con mascara
    and     r8, 7
    jz      .done
    load_tail_mask ymm5, r8
    vpmaskmovd ymm4, ymm5, [rcx]
    vpshufb   ymm0, ymm4, ymm0
    vcvtdq2ps ymm0, ymm0
    vmulps    ymm0, ymm0, ymm3
    vmaskmovps [rdx], ymm5, ymm0
    vpshufb   ymm1, ymm4, ymm1
    vcvtdq2ps ymm1, ymm1
    vmulps    ymm1, ymm1, ymm3
    vmaskmovps [r9], ymm5, ymm1
    vpshufb   ymm2, ymm4, ymm2
    vcvtdq2ps ymm2, ymm2
    vmulps    ymm2, ymm2, ymm3
    vmaskmovps [r10], ymm5, ymm2
.done:
    vzeroupper
    ret

; =============================================================================
; memcpy_rgbf
; Convierte N pixeles 0x00RRGGBB -> floats intercalados B,G,R,B,G,R,... (x 1/255)
; Cada 8 pixeles: 3 vpshufb (uno por cada 32 bytes de salida) + cvt + mul.
; Cualquier N, direcciones sin alinear. src y dst no deben solaparse.
; RCX = src (uint32_t*)   RDX = dst (float*, 3*N floats)   R8 = N
; =============================================================================
align 16
memcpy_rgbf:
    cmp     r8, 8
    jb      .small

    vbroadcastss ymm3, [norm_1_over_255_avx]
    vmovdqu ymm0, [shuf_ca]
    vmovdqu ymm1, [shuf_cb]
    vmovdqu ymm2, [shuf_cc]

    lea     r9,  [rcx + r8*4 - 32]          ; ultimo bloque de 8 px (src)
    lea     r10, [r8 + r8*2]
    lea     r10, [rdx + r10*4 - 96]         ; ultimo bloque de 8 px (dst)
    mov     r11, r8
    shr     r11, 3                          ; bloques completos (>= 1)
align 16
.loop:
    rgbf8
    add     rcx, 32
    add     rdx, 96
    dec     r11
    jnz     .loop

    test    r8, 7                           ; cola: rehacer los ultimos 8 px
    jz      .done                           ; (solapa con el bloque anterior,
    xor     r8d, r8d                        ;  escribe los mismos valores)
    mov     rcx, r9
    mov     rdx, r10
    mov     r11d, 1
    jmp     .loop
.done:
    vzeroupper
    ret

.small:                                     ; N < 8
    test    r8, r8
    jz      .ret
    vxorps  xmm4, xmm4, xmm4
    vmovss  xmm3, [norm_1_over_255_avx]
.sloop:
    movzx   eax, byte [rcx]
    vcvtsi2ss xmm0, xmm4, eax
    vmulss  xmm0, xmm0, xmm3
    vmovss  [rdx], xmm0
    movzx   eax, byte [rcx + 1]
    vcvtsi2ss xmm0, xmm4, eax
    vmulss  xmm0, xmm0, xmm3
    vmovss  [rdx + 4], xmm0
    movzx   eax, byte [rcx + 2]
    vcvtsi2ss xmm0, xmm4, eax
    vmulss  xmm0, xmm0, xmm3
    vmovss  [rdx + 8], xmm0
    add     rcx, 4
    add     rdx, 12
    dec     r8
    jnz     .sloop
.ret:
    ret

; =============================================================================
; memcpy_f32p16
; Convierte N floats [0.0-1.0] -> int32 escalados x65536 (redondeo al par)
; Valido in-place (src == dst). Cualquier N, sin requisitos de alineacion.
; RCX = src (float*)   RDX = dst (int32_t*)   R8 = N
; =============================================================================
align 16
memcpy_f32p16:
    vbroadcastss ymm2, [scale_65536]
    cmp     r8, 32
    jb      .rem
    sub     r8, 32
align 16
.loop32:
    vmulps    ymm0, ymm2, [rcx]
    vmulps    ymm1, ymm2, [rcx + 32]
    vmulps    ymm3, ymm2, [rcx + 64]
    vmulps    ymm4, ymm2, [rcx + 96]
    vcvtps2dq ymm0, ymm0
    vcvtps2dq ymm1, ymm1
    vcvtps2dq ymm3, ymm3
    vcvtps2dq ymm4, ymm4
    vmovdqu   [rdx], ymm0
    vmovdqu   [rdx + 32], ymm1
    vmovdqu   [rdx + 64], ymm3
    vmovdqu   [rdx + 96], ymm4
    add     rcx, 128
    add     rdx, 128
    sub     r8, 32
    jae     .loop32
    add     r8, 32                          ; restante (0-31)

.rem:
    cmp     r8, 8
    jb      .tail
.loop8:
    vmulps    ymm0, ymm2, [rcx]
    vcvtps2dq ymm0, ymm0
    vmovdqu   [rdx], ymm0
    add     rcx, 32
    add     rdx, 32
    sub     r8, 8
    cmp     r8, 8
    jae     .loop8

.tail:                                      ; 0-7 elementos con mascara
    test    r8, r8
    jz      .done
    load_tail_mask ymm1, r8
    vpmaskmovd ymm0, ymm1, [rcx]
    vmulps    ymm0, ymm0, ymm2
    vcvtps2dq ymm0, ymm0
    vpmaskmovd [rdx], ymm1, ymm0
.done:
    vzeroupper
    ret

; =============================================================================
; memcpy_p16f32
; Convierte N int32 escalados x65536 -> floats [0.0-1.0]
; Valido in-place (src == dst). Cualquier N, sin requisitos de alineacion.
; RCX = src (int32_t*)   RDX = dst (float*)   R8 = N
; =============================================================================
align 16
memcpy_p16f32:
    vbroadcastss ymm2, [inv_65536]
    cmp     r8, 32
    jb      .rem
    sub     r8, 32
align 16
.loop32:
    vcvtdq2ps ymm0, [rcx]
    vcvtdq2ps ymm1, [rcx + 32]
    vcvtdq2ps ymm3, [rcx + 64]
    vcvtdq2ps ymm4, [rcx + 96]
    vmulps    ymm0, ymm0, ymm2
    vmulps    ymm1, ymm1, ymm2
    vmulps    ymm3, ymm3, ymm2
    vmulps    ymm4, ymm4, ymm2
    vmovups   [rdx], ymm0
    vmovups   [rdx + 32], ymm1
    vmovups   [rdx + 64], ymm3
    vmovups   [rdx + 96], ymm4
    add     rcx, 128
    add     rdx, 128
    sub     r8, 32
    jae     .loop32
    add     r8, 32

.rem:
    cmp     r8, 8
    jb      .tail
.loop8:
    vcvtdq2ps ymm0, [rcx]
    vmulps    ymm0, ymm0, ymm2
    vmovups   [rdx], ymm0
    add     rcx, 32
    add     rdx, 32
    sub     r8, 8
    cmp     r8, 8
    jae     .loop8

.tail:
    test    r8, r8
    jz      .done
    load_tail_mask ymm1, r8
    vpmaskmovd ymm0, ymm1, [rcx]
    vcvtdq2ps ymm0, ymm0
    vmulps    ymm0, ymm0, ymm2
    vmaskmovps [rdx], ymm1, ymm0
.done:
    vzeroupper
    ret

; =============================================================================
; memcpy_avx
; Copia de bytes (semantica memcpy: src y dst NO deben solaparse; devuelve dst).
;   n <= 128 : todas las cargas antes de los stores, con bloques solapados
;              (first+last), sin bucles ni cascadas de cmp/sub.
;   n  > 128 : 128..256 en dos tandas; > 256 con destino alineado a 32 y
;              bucle de 128 bytes/iter; cola = ultimos 128 bytes solapados.
;   n >= NT_THRESHOLD: igual pero con vmovntdq + sfence.
; RCX = dst   RDX = src   R8 = size (bytes)
; =============================================================================
align 16
memcpy_avx:
    mov     rax, rcx                        ; valor de retorno
    cmp     r8, 32
    ja      .gt32
    cmp     r8, 16
    jae     .b16
    cmp     r8, 8
    jae     .b8
    cmp     r8, 4
    jae     .b4
    cmp     r8, 2
    jae     .b2
    test    r8, r8
    jz      .ret
    mov     r9b, [rdx]                      ; n == 1
    mov     [rcx], r9b
.ret:
    ret
.b2:                                        ; 2..3
    movzx   r9d, word [rdx]
    movzx   r10d, word [rdx + r8 - 2]
    mov     [rcx], r9w
    mov     [rcx + r8 - 2], r10w
    ret
.b4:                                        ; 4..7
    mov     r9d, [rdx]
    mov     r10d, [rdx + r8 - 4]
    mov     [rcx], r9d
    mov     [rcx + r8 - 4], r10d
    ret
.b8:                                        ; 8..15
    mov     r9, [rdx]
    mov     r10, [rdx + r8 - 8]
    mov     [rcx], r9
    mov     [rcx + r8 - 8], r10
    ret
.b16:                                       ; 16..32
    vmovdqu xmm0, [rdx]
    vmovdqu xmm1, [rdx + r8 - 16]
    vmovdqu [rcx], xmm0
    vmovdqu [rcx + r8 - 16], xmm1
    ret

.gt32:
    cmp     r8, 64
    ja      .gt64
    vmovdqu ymm0, [rdx]                     ; 33..64
    vmovdqu ymm1, [rdx + r8 - 32]
    vmovdqu [rcx], ymm0
    vmovdqu [rcx + r8 - 32], ymm1
    vzeroupper
    ret
.gt64:
    cmp     r8, 128
    ja      .gt128
    vmovdqu ymm0, [rdx]                     ; 65..128
    vmovdqu ymm1, [rdx + 32]
    vmovdqu ymm2, [rdx + r8 - 64]
    vmovdqu ymm3, [rdx + r8 - 32]
    vmovdqu [rcx], ymm0
    vmovdqu [rcx + 32], ymm1
    vmovdqu [rcx + r8 - 64], ymm2
    vmovdqu [rcx + r8 - 32], ymm3
    vzeroupper
    ret
.gt128:
    cmp     r8, 256
    ja      .gt256
    vmovdqu ymm0, [rdx]                     ; 129..256: primeros y ultimos 128
    vmovdqu ymm1, [rdx + 32]
    vmovdqu ymm2, [rdx + 64]
    vmovdqu ymm3, [rdx + 96]
    vmovdqu [rcx], ymm0
    vmovdqu [rcx + 32], ymm1
    vmovdqu [rcx + 64], ymm2
    vmovdqu [rcx + 96], ymm3
    vmovdqu ymm0, [rdx + r8 - 128]
    vmovdqu ymm1, [rdx + r8 - 96]
    vmovdqu ymm2, [rdx + r8 - 64]
    vmovdqu ymm3, [rdx + r8 - 32]
    vmovdqu [rcx + r8 - 128], ymm0
    vmovdqu [rcx + r8 - 96], ymm1
    vmovdqu [rcx + r8 - 64], ymm2
    vmovdqu [rcx + r8 - 32], ymm3
    vzeroupper
    ret

.gt256:
    cmp     r8, NT_THRESHOLD
    jae     .nt
    bulk_prologue
align 16
.loop:
    vmovdqu ymm0, [rcx + rdx]
    vmovdqu ymm1, [rcx + rdx + 32]
    vmovdqu ymm2, [rcx + rdx + 64]
    vmovdqu ymm3, [rcx + rdx + 96]
    vmovdqa [rcx], ymm0
    vmovdqa [rcx + 32], ymm1
    vmovdqa [rcx + 64], ymm2
    vmovdqa [rcx + 96], ymm3
    add     rcx, 128
    sub     r8, 128
    ja      .loop
    jmp     .tail128

.nt:                                        ; bloques enormes: no ensuciar cache
    bulk_prologue
align 16
.ntloop:
    vmovdqu ymm0, [rcx + rdx]
    vmovdqu ymm1, [rcx + rdx + 32]
    vmovdqu ymm2, [rcx + rdx + 64]
    vmovdqu ymm3, [rcx + rdx + 96]
    vmovntdq [rcx], ymm0                    ; rcx alineado a 32 (obligatorio)
    vmovntdq [rcx + 32], ymm1
    vmovntdq [rcx + 64], ymm2
    vmovntdq [rcx + 96], ymm3
    add     rcx, 128
    sub     r8, 128
    ja      .ntloop
    sfence

.tail128:                                   ; ultimos 128 bytes (solapados)
    vmovdqu ymm0, [r9 + rdx - 128]
    vmovdqu ymm1, [r9 + rdx - 96]
    vmovdqu ymm2, [r9 + rdx - 64]
    vmovdqu ymm3, [r9 + rdx - 32]
    vmovdqu [r9 - 128], ymm0
    vmovdqu [r9 - 96], ymm1
    vmovdqu [r9 - 64], ymm2
    vmovdqu [r9 - 32], ymm3
    vzeroupper
    ret

;--------------------------------------------------------------------
section '.rdata' data readable

align 32
; controles vpshufb para memcpy_rgb3f/bgr3f: byte 0 / 1 / 2 de cada dword
shuf_b0: shuf4 0,4,8,12
         shuf4 0,4,8,12
shuf_b1: shuf4 1,5,9,13
         shuf4 1,5,9,13
shuf_b2: shuf4 2,6,10,14
         shuf4 2,6,10,14
; controles para memcpy_rgbf (bytes B,G,R de 4 pixeles -> 12 floats por lane):
;   c0 = B0 G0 R0 B1 | c1 = G1 R1 B2 G2 | c2 = R2 B3 G3 R3
shuf_ca: shuf4 0,1,2,4                      ; lane0: c0
         shuf4 5,6,8,9                      ; lane1: c1
shuf_cb: shuf4 10,12,13,14                  ; lane0: c2
         shuf4 0,1,2,4                      ; lane1: c0
shuf_cc: shuf4 5,6,8,9                      ; lane0: c1
         shuf4 10,12,13,14                  ; lane1: c2
; mascara de cola: 8 dwords a -1 seguidos de 8 a 0 (se lee con desplazamiento)
mask_tbl: dd 8 dup (-1), 8 dup (0)
norm_1_over_255_avx dd 0.0039215686274509803   ; 1/255
scale_65536         dd 65536.0
inv_65536           dd 0.0000152587890625       ; 1/65536

section '.edata' export data readable

; Tabla de exportacion escrita a mano (sin la macro 'export' de win64a.inc).
; Los nombres DEBEN estar en orden alfabetico (el cargador usa busqueda binaria).
    dd 0                                    ; Characteristics
    dd 0                                    ; TimeDateStamp
    dw 0, 0                                 ; version mayor / menor
    dd rva exp_dllname
    dd 1                                    ; ordinal base
    dd 6                                    ; cantidad de funciones
    dd 6                                    ; cantidad de nombres
    dd rva exp_funcs
    dd rva exp_names
    dd rva exp_ords

exp_funcs:
    dd rva memcpy_avx
    dd rva memcpy_bgr3f
    dd rva memcpy_f32p16
    dd rva memcpy_p16f32
    dd rva memcpy_rgb3f
    dd rva memcpy_rgbf
exp_names:
    dd rva exp_n0, rva exp_n1, rva exp_n2, rva exp_n3, rva exp_n4, rva exp_n5
exp_ords:
    dw 0, 1, 2, 3, 4, 5

exp_dllname db 'memavx.dll',0
exp_n0 db 'memcpy_avx',0
exp_n1 db 'memcpy_bgr3f',0
exp_n2 db 'memcpy_f32p16',0
exp_n3 db 'memcpy_p16f32',0
exp_n4 db 'memcpy_rgb3f',0
exp_n5 db 'memcpy_rgbf',0

section '.reloc' fixups data readable discardable
    if $=$$
        dd 0,8
    end if
