| ============================================================
|  Capa de hardware X68000 para el port (68000, gas)
|  Mapa: 000000 programa  100000 RAM juego  110000 VRAM sombra
|        120000 RAM Z80 virtual  122000 bss  130000 este codigo
| ============================================================
	.equ GRAM,0x100000
	.equ VRAM,0x110000
	.equ ZRAM,0x120000
	.equ CRTC,0xE80000
	.equ GPAL,0xE82000
	.equ SPAL,0xE82200
	.equ VCR1,0xE82500
	.equ VCR2,0xE82600
	.equ MFP,0xE88000
	.equ SPR,0xEB0000
	.equ BGSC,0xEB0800
	.equ PCG,0xEB8000
	.equ BGM0,0xEBC000
	.equ BGM1,0xEBE000
	.equ VSTART,34
	.equ NSLOT,127
	.equ CPUTHR,5500
	.equ TCACHE,0x1A0000		| cache de bloques convertidos
	.equ TCN,2048
	.equ TCSIZE,162
	.text
	.globl _start
_start:
	.word	0x6000,x_start-_start-2
	.long	tab_end-tab		| cabecera de tabla de entradas para el parcheador
tab:	.long	x_vbl_entry,x_vbl_pre,x_commit_hook,x_trap1,x_trap2,x_trap3,x_trap4,x_trap5
	.long	x_trap6,x_trap7,x_trap8,x_linea,x_raster,x_fill,x_cramclr,x_paldma
	.long	x_vword,x_dma,x_dma2,x_satdma,x_sat2dma,x_tilemap,x_pads,x_cram64
	.long	x_cram3384,x_vsall,x_vscopy,x_ctrl_d0,x_ctrl_d1,x_ctrl_a0p,x_ctrll_d5,x_ctrll_d6
	.long	x_data_d0,x_data_d1,x_data_d2,x_data_d3,x_data_d6,x_spur,x_sound_tick,x_opm_irq
	.long	x_idle
tab_end:

| ------------------------------------------------ arranque
x_start:
	move.w	#0x2700,%sr
	lea	0x10FF00,%sp
	lea	bss_start,%a0
	move.l	#(bss_end-bss_start)/4-1,%d0
1:	clr.l	(%a0)+
	subq.l	#1,%d0
	jbpl	1b
	cmpi.l	#0x30313030,%d6		| el cargador avisa de CPU 68010 o superior
	seq	is010
| perifericos que el IPL deja con interrupciones
	clr.b	0xE9C001		| IOC: disquete, disco, impresora
	tst.b	0xE98005
	move.b	#9,0xE98005		| SCC (raton): reinicio completo
	nop
	move.b	#0xC0,0xE98005
	clr.b	0xE84007
	clr.b	0xE84047
	clr.b	0xE84087
	clr.b	0xE840C7
	lea	GRAM,%a0
	move.w	#0x7fff,%d0
2:	clr.l	(%a0)+			| RAM de juego + VRAM sombra
	dbra	%d0,2b
	lea	ZRAM,%a0
	move.w	#0x7ff,%d0
3:	clr.l	(%a0)+
	dbra	%d0,3b
| MFP: todo apagado
	lea	MFP,%a0
	clr.b	0x07(%a0)
	clr.b	0x09(%a0)
	clr.b	0x13(%a0)
	clr.b	0x15(%a0)
	movem.l	%d0-%d7/%a0-%a6,-(%sp)
	jbsr	pcm_conv		| con el mensaje de carga aun visible
	movem.l	(%sp)+,%d0-%d7/%a0-%a6
| video apagado mientras se prepara
	move.w	#0,VCR2
	lea	crtc_tab(%pc),%a0
	lea	CRTC,%a1
	moveq	#8,%d0
4:	move.w	(%a0)+,(%a1)+
	dbra	%d0,4b
	move.w	#0x0111,CRTC+0x28	| 256 colores, 31kHz, 512 puntos, 256 lineas
	moveq	#0,%d0
	jbsr	set_timing
	move.w	#0,CRTC+0x2a
	lea	CRTC+0x14,%a1
	moveq	#9,%d0
5:	clr.w	(%a1)+
	dbra	%d0,5b
	move.w	#0x0001,0xE82400
	move.w	#0x12E4,VCR1		| texto > sprites > graficos, pagina 0 delante
| sprites/BG
	move.w	#0,BGSC+8
	clr.l	BGSC
	clr.l	BGSC+4
	move.w	#VSTART,BGSC+0x0e
	move.w	#0x10,BGSC+0x10		| 256 lineas, celdas 8x8, 31kHz
	lea	SPR,%a0
	move.w	#255,%d0
6:	clr.l	(%a0)+
	dbra	%d0,6b
	lea	PCG,%a0
	move.w	#0x1fff,%d0
7:	clr.l	(%a0)+
	dbra	%d0,7b
| GVRAM y TVRAM a cero
	lea	0xC00000,%a0
	move.w	#0x100000/256-1,%d0
	jbsr	clr256
	lea	0xE00000,%a0
	move.w	#0x80000/256-1,%d0
	jbsr	clr256
	jbsr	mk_luts
| estado inicial
	lea	TCACHE,%a0
	move.w	#(TCN*TCSIZE)/256-1,%d0
	jbsr	clr256
| velocidad de la CPU: vueltas de bucle en un cuadro
11:	btst	#4,MFP+1
	jbeq	11b
12:	btst	#4,MFP+1
	jbne	12b
	moveq	#0,%d0
13:	addq.w	#1,%d0
	btst	#4,MFP+1
	jbeq	13b
14:	addq.w	#1,%d0
	btst	#4,MFP+1
	jbne	14b
	move.w	%d0,cpuspd
	cmpi.w	#CPUTHR,%d0
	scs	slowcpu
	move.l	#HBLAT,%d1		| lineas que tarda en llegar un cambio de sombra
	divu.w	%d0,%d1
	move.w	%d1,hlead
	lea	cramold,%a0		| obliga a convertir todo la primera vez
	move.w	#6*32-1,%d0
14:	move.l	#0xffffffff,(%a0)+
	dbra	%d0,14b
	move.w	#1,frame
	moveq	#-1,%d0
	lea	slotkey,%a0
	move.w	#NSLOT-1,%d1
10:	move.l	%d0,(%a0)+
	dbra	%d1,10b
	lea	drawn,%a0
	move.w	#6143,%d1
11:	move.l	%d0,(%a0)+
	dbra	%d1,11b
	move.l	#tileq,tqp
	move.l	#tileq,tqr
	move.l	#cellq,cqp
	move.b	#0xff,regs+10*2+1
| ADPCM parado, OPM en silencio
	jbsr	x_sound_init
| MFP: V-DISP (GPIP4) y raster (GPIP6), fin de interrupcion automatico
	lea	MFP,%a0
	move.b	#0x40,0x17(%a0)
	move.b	0x03(%a0),%d0
	andi.b	#0xA7,%d0		| flancos de bajada en GPIP4, GPIP6 y GPIP3
	move.b	%d0,0x03(%a0)
	move.w	#1023,CRTC+0x12
	clr.b	0x0b(%a0)
	clr.b	0x0d(%a0)
	clr.b	0x1b(%a0)		| USART del teclado: 2400 baudios con el timer B
	move.b	#0x0d,0x21(%a0)
	move.b	#0x01,0x1b(%a0)
	move.b	#0x88,0x29(%a0)
	move.b	#0x01,0x2b(%a0)
	move.b	#0x58,0x13(%a0)
	move.b	#0x48,0x15(%a0)
	move.b	#0x58,0x07(%a0)
	move.b	#0x48,0x09(%a0)
	moveq	#7,%d0			| vacia teclas pulsadas durante la carga
12:	tst.b	0x2b(%a0)
	tst.b	0x2f(%a0)
	dbra	%d0,12b
	move.w	#0x0219,BGSC+8		| BG0 en EBC000, BG1 en EBE000
	jsr	0xa98
	jsr	0xb50
	jmp	0x360

crtc_tab:
	.word	69,6,17,57
	.word	517,1,VSTART,VSTART+448
	.word	27

| Temporizaciones (F1-F4 durante el juego). En una maquina real R00, R02 y R03 tienen que ser
| impares: con valores pares las paginas graficas solo salen bien en los primeros 256 puntos.
| R00, R01, R02 (H40), R04, puerto de sistema E8E007 (HRL + KEY CTRL)
timtab:	.word	69,6,17,517,0x0A	| F1: 31,05 kHz, 59,9 Hz
	.word	67,6,15,532,0x0A	| F2: 31,96 kHz, 60,0 Hz
	.word	91,9,29,524,0x08	| F3: reloj estandar de 512 puntos, imagen mas estrecha
	.word	68,7,16,524,0x0A	| F4: la de la version 6 (valores pares)
| d0 = temporizacion 0-3
set_timing:
	movem.l	%d0/%a0,-(%sp)
	move.w	%d0,timsel
	mulu	#10,%d0
	lea	timtab(%pc),%a0
	adda.w	%d0,%a0
	move.w	(%a0)+,%d0
	move.w	%d0,CRTC
	move.w	%d0,BGSC+0x0a
	move.w	(%a0)+,CRTC+2
	move.w	(%a0)+,hstart
	move.w	(%a0)+,CRTC+8
	move.b	1(%a0),0xE8E007		| HRL: reloj de punto /4 + KEY CTRL (el teclado puede enviar)
	jbsr	set_width
	movem.l	(%sp)+,%d0/%a0
	rts
| ventana horizontal segun hstart y hmode
set_width:
	movem.l	%d0-%d1,-(%sp)
	move.w	hstart,%d0
	moveq	#40,%d1
	tst.b	hmode
	jbeq	1f
	addq.w	#4,%d0
	moveq	#32,%d1
1:	add.w	%d0,%d1
	move.w	%d0,CRTC+4
	move.w	%d1,CRTC+6
	addq.w	#4,%d0
	move.w	%d0,BGSC+0x0c
	movem.l	(%sp)+,%d0-%d1
	rts

| ------------------------------------------------ tablas
| borra d0+1 bloques de 256 bytes desde a0
clr256:	moveq	#0,%d1
	moveq	#0,%d2
	moveq	#0,%d3
	moveq	#0,%d4
	moveq	#0,%d5
	moveq	#0,%d6
	moveq	#0,%d7
	suba.l	%a1,%a1
	lea	256(%a0),%a0
1:	.rept	8
	movem.l	%d1-%d7/%a1,-(%a0)
	.endr
	lea	512(%a0),%a0
	dbra	%d0,1b
	rts
mk_luts:
| lut[pal][byte] -> dos pixeles de GVRAM (y version invertida)
	lea	lut,%a0
	lea	lutf,%a1
	moveq	#0,%d7			| pal
1:	moveq	#0,%d6			| byte
2:	move.w	%d6,%d0
	lsr.w	#4,%d0
	jbeq	3f
	or.w	%d7,%d0
3:	move.w	%d6,%d1
	andi.w	#15,%d1
	jbeq	4f
	or.w	%d7,%d1
4:	move.w	%d0,(%a0)+
	move.w	%d1,(%a0)+
	move.w	%d1,(%a1)+
	move.w	%d0,(%a1)+
	addq.w	#1,%d6
	cmpi.w	#256,%d6
	jbne	2b
	addi.w	#16,%d7
	cmpi.w	#64,%d7
	jbne	1b
| paleta: color MD (0BBB0GGG0RRR0) -> GRBI
	lea	paltab,%a0
	moveq	#0,%d7
5:	move.w	%d7,%d0
	lsr.w	#1,%d0
	andi.w	#7,%d0
	jbsr	cv
	lsl.w	#6,%d0
	move.w	%d0,%d1			| R
	move.w	%d7,%d0
	lsr.w	#5,%d0
	andi.w	#7,%d0
	jbsr	cv
	ror.w	#5,%d0
	or.w	%d0,%d1			| G
	move.w	%d7,%d0
	lsr.w	#8,%d0
	lsr.w	#1,%d0
	andi.w	#7,%d0
	jbsr	cv
	add.w	%d0,%d0
	or.w	%d0,%d1			| B
	move.w	%d1,(%a0)+
	addq.w	#2,%d7
	cmpi.w	#0x1000,%d7
	jbne	5b
	move.w	#1,paltab		| el valor 0 seria transparente en sprites y texto
| nibbles -> planos de texto
	lea	planes,%a0
	moveq	#0,%d7
6:	moveq	#0,%d0
	moveq	#3,%d1
7:	lsl.l	#8,%d0
	btst	%d1,%d7
	jbeq	8f
	bset	#0,%d0
8:	move.w	%d1,%d2
	addq.w	#4,%d2
	btst	%d2,%d7
	jbeq	9f
	bset	#1,%d0
9:	dbra	%d1,7b
	move.l	%d0,(%a0)+
	addq.w	#1,%d7
	cmpi.w	#256,%d7
	jbne	6b
	rts
cv:	move.w	%d0,%d2			| 3 bits -> 5 bits
	lsl.w	#2,%d0
	lsr.w	#1,%d2
	or.w	%d2,%d0
	rts

| ------------------------------------------------ puerto de control del VDP
| d0.w valor. Conserva todo.
ctrl_w:
	movem.l	%d0-%d2/%a0,-(%sp)
	tst.b	pend
	jbne	ctrl2
	move.w	%d0,%d1
	andi.w	#0xC000,%d1
	cmpi.w	#0x8000,%d1
	jbeq	ctrlreg
	move.w	%d0,cmdhi
	st	pend
	jbra	ctrl_x
ctrl2:	clr.b	pend
	move.w	cmdhi,%d1
	move.w	%d1,%d2
	andi.w	#0x3fff,%d1
	ror.w	#2,%d0
	andi.w	#0xC000,%d0
	or.w	%d0,%d1
	move.w	%d1,vaddr
	rol.w	#2,%d2
	andi.w	#3,%d2
	move.w	2(%sp),%d0		| CD2..
	lsr.w	#2,%d0
	andi.w	#4,%d0
	or.w	%d0,%d2
	move.w	%d2,vcode
ctrl_x:	movem.l	(%sp)+,%d0-%d2/%a0
	rts
ctrlreg:
	move.w	%d0,%d1
	lsr.w	#8,%d1
	andi.w	#0x1f,%d1
	add.w	%d1,%d1
	lea	regs,%a0
	andi.w	#0xff,%d0
	move.w	%d0,(%a0,%d1.w)
	move.w	regj(%pc,%d1.w),%d1
	jmp	regj(%pc,%d1.w)
regj:	.word	rg_h-regj,rg_vc-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_sat-regj,rg_n-regj,rg_n-regj
	.word	rg_n-regj,rg_n-regj,rg_h-regj,rg_n-regj,rg_sh-regj,rg_n-regj,rg_n-regj,rg_n-regj
	.word	rg_n-regj,rg_n-regj,rg_vc-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj
	.word	rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj,rg_n-regj
rg_n:	jbra	ctrl_x
rg_h:	tst.b	inhint
	jbne	ctrl_x
	jbsr	frame_arm
	jbra	ctrl_x
rg_vc:	tst.b	inhint
	jbeq	1f
	st	winhint
	jbsr	calc_vc
	move.w	%d0,VCR2
	jbra	ctrl_x
1:	st	evdirty
	btst	#6,regs+3		| pantalla apagada: efecto inmediato
	jbne	ctrl_x
	move.w	#0,VCR2
	jbra	ctrl_x
rg_sh:	tst.b	inhint
	jbne	1f
	move.w	%d0,r12top		| valor para el principio del cuadro
	move.w	r12now,%d1
	eor.w	%d0,%d1
	btst	#3,%d1
	jbeq	3f
	st	paldirty
3:
	btst	#0,%d0			| H40: 320 puntos; H32: 256 centrados
	seq	%d1
	cmp.b	hmode,%d1
	jbeq	ctrl_x
	move.b	%d1,hmode
	jbsr	set_width
	jbra	ctrl_x
1:	move.w	r12top,%d1
	eor.w	%d0,%d1
	btst	#3,%d1
	jbeq	1f
	st	shchg
1:	jbsr	pal_hw
	jbra	ctrl_x
rg_sat:	tst.b	inhint
	jbeq	1f
	move.w	%d0,sat2
	move.w	hlead,sat2line
	tst.b	shchg
	jbne	2f
	clr.w	sat2line
2:	move.w	curline,%d0
	add.w	%d0,sat2line
	jbra	ctrl_x
1:	move.w	%d0,sat1
	jbra	ctrl_x

| valor de VCR2 para la linea curline -> d0 (usa d1)
calc_vc:
	moveq	#0,%d0
	btst	#6,regs+3
	jbeq	9f
	tst.b	blank			| encendida, pero aun sin dibujar
	jbne	9f
	moveq	#0x4f,%d0
	move.w	regs+18*2,%d1
	bclr	#7,%d1
	jbne	2f
	lsl.w	#3,%d1			| ventana arriba: lineas < n*8
	cmp.w	curline,%d1
	jbls	8f
	jbra	3f
2:	lsl.w	#3,%d1			| ventana abajo: lineas >= n*8
	cmp.w	curline,%d1
	jbhi	8f
3:	moveq	#0x6f,%d0
8:	tst.b	maskm
	jbeq	9f
	ori.w	#0x1e00,%d0		| semitransparencia entre paginas graficas
9:	rts

ctrl_l:	swap	%d0
	jbsr	ctrl_w
	swap	%d0
	jbra	ctrl_w

| ------------------------------------------------ puerto de datos
data_l:	swap	%d0
	jbsr	data_w
	swap	%d0
data_w:	movem.l	%d0-%d2/%a0,-(%sp)
	move.w	vaddr,%d1
	move.w	regs+15*2,%d2
	add.w	%d2,vaddr
	move.w	vcode,%d2
	cmpi.w	#1,%d2
	jbne	1f
	jbsr	vram_w
	jbra	9f
1:	cmpi.w	#3,%d2
	jbne	2f
	andi.w	#0x7e,%d1
	lea	cram,%a0
	move.w	%d0,(%a0,%d1.w)
	tst.b	inhint
	jbeq	3f
	st	palhint
	jbsr	pal_one
	jbra	9f
3:	lea	cramtop,%a0
	move.w	%d0,(%a0,%d1.w)
	st	paldirty
	jbra	9f
2:	cmpi.w	#5,%d2
	jbne	9f
	andi.w	#0x7e,%d1
	lea	vsram,%a0
	move.w	%d0,(%a0,%d1.w)
	tst.b	inhint
	jbne	5f
	cmpi.w	#4,%d1
	jbcc	9f
	lea	vstop,%a0
	move.w	%d0,(%a0,%d1.w)
	jbra	9f
5:
	st	vshint
	andi.w	#511,%d0
	cmpi.w	#4,%d1			| solo columna 0
	jbcc	9f
	tst.b	shchg			| la sombra cambia en esta linea: junto con la paleta
	jbeq	4f
	st	scrpend
	jbra	9f
4:
	tst.w	%d1
	jbne	3f
	move.w	%d0,CRTC+0x1a
	move.w	%d0,CRTC+0x1e
	move.w	%d0,BGSC+2
	jbra	9f
3:	move.w	%d0,CRTC+0x22
	move.w	%d0,CRTC+0x26
	move.w	%d0,BGSC+6
9:	movem.l	(%sp)+,%d0-%d2/%a0
	rts

| escribe palabra d0 en VRAM d1.w marcando sucio (usa d2,a0)
vram_w:	moveq	#0,%d2
	move.w	%d1,%d2
	lea	VRAM,%a0
	move.w	%d0,(%a0,%d2.l)
	moveq	#2,%d0
	jbra	mark

| ------------------------------------------------ marcado de zonas sucias
| d2.l direccion VRAM, d0.l longitud en bytes
mark:	movem.l	%d0-%d7/%a0-%a5,-(%sp)
	move.l	%d2,%d7
	add.l	%d0,%d7			| fin
	cmpi.l	#0x10000,%d7
	jbls	0f
	move.l	#0x10000,%d7
0:	cmpi.l	#0xA800,%d2
	jbcc	mk_nt
| ---- tiles
	move.l	%d7,%d1
	cmpi.l	#0xA800,%d1
	jbls	1f
	move.w	#0xA800,%d1
	andi.l	#0xffff,%d1
1:	subq.l	#1,%d1
	lsr.l	#5,%d1
	move.l	%d2,%d0
	lsr.l	#5,%d0			| d0..d1 tiles
	move.w	frame,%d3
	move.w	%d3,laststamp
	lea	stamp,%a0
	adda.w	%d0,%a0
	adda.w	%d0,%a0
	lea	head,%a1
	adda.w	%d0,%a1
	adda.w	%d0,%a1
	lea	tdirty,%a2
	adda.w	%d0,%a2
	movea.l	tqp,%a3
	sub.w	%d0,%d1
2:	move.w	%d3,(%a0)+
	tst.w	(%a1)+
	jbeq	3f
	tst.b	(%a2)
	jbne	3f
	st	(%a2)
	move.w	%d0,(%a3)+
3:	addq.l	#1,%a2
	addq.w	#1,%d0
	dbra	%d1,2b
	move.l	%a3,tqp
	cmpi.l	#0xA800,%d7
	jbls	mk_x
	move.l	#0xA800,%d2
mk_nt:	cmpi.l	#0xB000,%d7
	jbls	mk_x
	cmpi.l	#0xB000,%d2
	jbcc	1f
	move.l	#0xB000,%d2
1:	bclr	#0,%d2
	lea	VRAM,%a0
	adda.l	%d2,%a0
	move.l	%d7,%d1
	sub.l	%d2,%d1
	addq.l	#1,%d1
	lsr.l	#1,%d1
	subq.w	#1,%d1			| celdas-1
	subi.l	#0xC000,%d2
	jbpl	2f
	addi.l	#0x5000,%d2		| ventana: nodo 8192+
2:	lsr.l	#1,%d2			| nodo
	lea	drawn,%a1
	adda.l	%d2,%a1
	adda.l	%d2,%a1
	lea	cdirty,%a2
	adda.l	%d2,%a2
	movea.l	cqp,%a3
	cmpi.w	#8192,%d2
	jbcs	4f
| ventana: puede desbordar hacia el plano A
	move.w	#8192+2048,%d3
	sub.w	%d2,%d3			| celdas hasta C000
	subq.w	#1,%d3
	cmp.w	%d3,%d1
	jbls	4f
	move.w	%d1,%d4
	sub.w	%d3,%d4
	subq.w	#1,%d4
	move.w	%d3,%d1
	jbsr	mkc
	move.w	%d4,%d1
	moveq	#0,%d2
	lea	drawn,%a1
	lea	cdirty,%a2
4:	jbsr	mkc
	move.l	%a3,cqp
mk_x:	movem.l	(%sp)+,%d0-%d7/%a0-%a5
	rts
mkc:	move.w	(%a0)+,%d0
	cmp.w	(%a1)+,%d0
	jbeq	1f
	tst.b	(%a2)
	jbne	1f
	st	(%a2)
	move.w	%d2,(%a3)+
1:	addq.l	#1,%a2
	addq.w	#1,%d2
	dbra	%d1,mkc
	rts

| ------------------------------------------------ DMA
| x_dma: d4 origen, d5 destino (formato direccion), d6 palabras, d7 autoincremento
x_dma:	move.w	%d5,%d1
	andi.w	#0x3fff,%d1
	move.w	%d5,%d0
	andi.w	#0xC000,%d0
	or.w	%d0,%d1
	movea.l	%d4,%a4
	move.w	%d6,%d0
	move.w	#2,regs+15*2
	andi.w	#0xff,%d7
	cmpi.w	#2,%d7
	jbne	dma_inc
| copia lineal: a4 origen, d1.w destino, d0.w palabras
dma_lin:
	movem.l	%d2-%d7/%a0-%a3,-(%sp)
	lea	VRAM,%a0
	moveq	#0,%d2
	move.w	%d1,%d2
	adda.l	%d2,%a0
	moveq	#0,%d3
	move.w	%d0,%d3
	jbeq	9f
	move.l	%d3,-(%sp)
	move.w	%d3,%d4
	lsr.w	#4,%d4
	jbeq	2f
	subq.w	#1,%d4
1:	.rept	8
	move.l	(%a4)+,(%a0)+
	.endr
	dbra	%d4,1b
2:	andi.w	#15,%d3
	jbeq	4f
	subq.w	#1,%d3
3:	move.w	(%a4)+,(%a0)+
	dbra	%d3,3b
4:	move.l	(%sp)+,%d0
	add.l	%d0,%d0
	jbsr	mark
9:	movem.l	(%sp)+,%d2-%d7/%a0-%a3
	rts
dma_inc:
	movem.l	%d2-%d4/%a0-%a3,-(%sp)
	move.w	%d0,%d3
	jbeq	9f
	subq.w	#1,%d3
	lea	VRAM,%a0
	moveq	#0,%d2
	cmpi.w	#0xC000,%d1
	jbcc	7f
	cmpi.w	#0xA800,%d1
	jbcs	1f
	cmpi.w	#0xAC02,%d1
	jbhi	1f
	cmpi.w	#4,%d7
	jbne	1f
	cmpi.w	#256,%d3
	jbcc	1f
	lea	hpend,%a1		| tabla de scroll horizontal
	btst	#1,%d1
	jbeq	11f
	addq.l	#8,%a1
11:	tst.b	late
	jbeq	13f
	tst.l	(%a1)
	jbeq	12f
	cmp.w	4(%a1),%d1
	jbne	14f
12:	move.l	%a4,(%a1)		| paso sin dibujo: se copiara cuando haga falta
	move.w	%d1,4(%a1)
	move.w	%d3,6(%a1)
	jbra	9f
13:	clr.l	(%a1)
14:	move.w	%d1,%d2
	adda.l	%d2,%a0
	move.w	%d3,%d4
	lsr.w	#3,%d4
	not.w	%d3
	andi.w	#7,%d3
	add.w	%d3,%d3
	add.w	%d3,%d3
	jmp	10f(%pc,%d3.w)
10:	.rept	8
	move.w	(%a4)+,(%a0)+
	addq.l	#2,%a0
	.endr
	dbra	%d4,10b
	jbra	9f
7:	cmpi.w	#64,%d3
	jbcc	1f
	move.w	%d1,%d2			| columna de un plano: todo dentro de A o B
	move.w	%d2,%d4
	andi.w	#0x1fff,%d4
	add.w	%d7,%d1			| d1 se deja como tras un paso (no se usa despues)
	move.w	%d3,%d0
	addq.w	#1,%d0
	mulu	%d7,%d0
	add.w	%d4,%d0
	cmpi.w	#0x2100,%d0
	jbcc	8f
	adda.l	%d2,%a0
	subi.w	#0xC000,%d2
	lea	drawn,%a1
	adda.w	%d2,%a1
4:	move.w	(%a4)+,%d4
	move.w	%d4,(%a0)
	cmp.w	(%a1),%d4
	jbne	6f
5:	adda.w	%d7,%a0
	adda.w	%d7,%a1
	dbra	%d3,4b
	jbra	9f
6:	move.l	%a1,%d2
	subi.l	#drawn,%d2
	lsr.w	#1,%d2
	lea	cdirty,%a2
	tst.b	(%a2,%d2.w)
	jbne	5b
	st	(%a2,%d2.w)
	movea.l	cqp,%a3
	move.w	%d2,(%a3)+
	move.l	%a3,cqp
	jbra	5b
8:	sub.w	%d7,%d1
	moveq	#0,%d2
1:	move.w	%d1,%d2
	move.w	(%a4)+,%d4
	move.w	%d4,(%a0,%d2.l)
	cmpi.w	#0xC000,%d1
	jbcs	2f
	subi.w	#0xC000,%d2		| nombre de plano A/B: ruta rapida
	lea	drawn,%a1
	cmp.w	(%a1,%d2.w),%d4
	jbeq	3f
	lsr.w	#1,%d2
	lea	cdirty,%a2
	tst.b	(%a2,%d2.w)
	jbne	3f
	st	(%a2,%d2.w)
	movea.l	cqp,%a3
	move.w	%d2,(%a3)+
	move.l	%a3,cqp
	jbra	3f
2:	cmpi.w	#0xB000,%d1
	jbcs	3f
	moveq	#2,%d0
	jbsr	mark
3:	add.w	%d7,%d1
	dbra	%d3,1b
9:	movem.l	(%sp)+,%d2-%d4/%a0-%a3
	rts

| variante: d0 bytes, d1 destino, d3 origen
x_dma2:	movea.l	%d3,%a4
	lsr.l	#1,%d0
	move.w	#2,regs+15*2
	jbra	dma_lin

x_satdma:
	movem.l	%d0-%d1/%a4,-(%sp)
	lea	GRAM+0xEEB0,%a4
	move.w	#0xA800,%d1
	move.w	#0x140,%d0
	jbsr	dma_lin
	movem.l	(%sp)+,%d0-%d1/%a4
	jmp	0x32686
x_sat2dma:
	movem.l	%d0-%d1/%a4,-(%sp)
	lea	GRAM+0xAC00,%a4
	move.w	#0x9C00,%d1
	move.w	#0x140,%d0
	jbsr	dma_lin
	movem.l	(%sp)+,%d0-%d1/%a4
	rts

| relleno: d5 orden de control (direccion), d7 longitud-1, valor 0
x_fill:	movem.l	%d0-%d3/%a0,-(%sp)
	move.l	%d5,%d0
	swap	%d0
	andi.w	#0x3fff,%d0
	move.w	%d5,%d1
	ror.w	#2,%d1
	andi.w	#0xC000,%d1
	or.w	%d1,%d0
	moveq	#0,%d2
	move.w	%d0,%d2
	lea	VRAM,%a0
	adda.l	%d2,%a0
	moveq	#0,%d0
	move.w	%d7,%d0
	addq.l	#1,%d0
	move.w	%d0,%d3
	lsr.w	#1,%d3
	subq.w	#1,%d3
	jbmi	2f
1:	clr.w	(%a0)+
	dbra	%d3,1b
2:	jbsr	mark
	movem.l	(%sp)+,%d0-%d3/%a0
	moveq	#0,%d6
	rts

x_cramclr:
	movem.l	%d0/%a0-%a1,-(%sp)
	lea	cram,%a0
	lea	cramtop,%a1
	moveq	#31,%d0
1:	clr.l	(%a0)+
	clr.l	(%a1)+
	dbra	%d0,1b
	st	paldirty
	movem.l	(%sp)+,%d0/%a0-%a1
	move.w	#2,regs+15*2
	rts

x_paldma:
	movem.l	%d0-%d1/%a0-%a2,-(%sp)
	lea	GRAM+0xF880,%a0
	lea	cram,%a1
	lea	cramtop,%a2
	moveq	#31,%d0
1:	move.l	(%a0)+,%d1
	move.l	%d1,(%a1)+
	move.l	%d1,(%a2)+
	dbra	%d0,1b
	st	paldirty
	move.w	#2,regs+15*2
	movem.l	(%sp)+,%d0-%d1/%a0-%a2
	rts

| palabra d7 en VRAM d6
x_vword:
	movem.l	%d0-%d2/%a0,-(%sp)
	move.w	%d7,%d0
	move.w	%d6,%d1
	jbsr	vram_w
	movem.l	(%sp)+,%d0-%d2/%a0
	rts

| mapa de tiles: d5 orden, d6 filas-1, d7 columnas-1, a6 datos
x_tilemap:
1:	move.l	%d5,%d0
	jbsr	ctrl_l
	move.w	%d7,%d2
2:	move.w	(%a6)+,%d0
	jbsr	data_w
	dbra	%d2,2b
	addi.l	#0x800000,%d5
	dbra	%d6,1b
	rts

| ------------------------------------------------ envoltorios llamados con jsr
x_ctrl_d0:
	jbra	ctrl_w
x_ctrl_d1:
	exg	%d0,%d1
	jbsr	ctrl_w
	exg	%d0,%d1
	rts
x_ctrl_a0p:
	move.l	%d0,-(%sp)
	move.w	(%a0)+,%d0
	jbsr	ctrl_w
	move.l	(%sp)+,%d0
	rts
x_ctrll_d5:
	exg	%d0,%d5
	jbsr	ctrl_l
	exg	%d0,%d5
	rts
x_ctrll_d6:
	exg	%d0,%d6
	jbsr	ctrl_l
	exg	%d0,%d6
	rts
x_data_d0:
	jbra	data_w
x_data_d1:
	exg	%d0,%d1
	jbsr	data_w
	exg	%d0,%d1
	rts
x_data_d2:
	exg	%d0,%d2
	jbsr	data_w
	exg	%d0,%d2
	rts
x_data_d3:
	exg	%d0,%d3
	jbsr	data_w
	exg	%d0,%d3
	rts
x_data_d6:
	exg	%d0,%d6
	jbsr	data_w
	exg	%d0,%d6
	rts

| ------------------------------------------------ TRAPs: ocupan solo el codigo de
| operacion y leen los operandos originales, asi el codigo automodificable sigue valiendo
	.macro	TENTER
	movem.l	%d0/%a0,-(%sp)
	movea.l	10(%sp),%a0
	.endm
	.macro	TEXIT
	movem.l	(%sp)+,%d0/%a0
	rte
	.endm
x_trap1:				| move.w #imm,VDP
	TENTER
	move.w	(%a0),%d0
	addq.l	#6,10(%sp)
	btst	#2,5(%a0)
	jbne	1f
	jbsr	data_w
	TEXIT
1:	jbsr	ctrl_w
	TEXIT
x_trap2:				| move.l #imm,VDP
	TENTER
	move.l	(%a0),%d0
	addq.l	#8,10(%sp)
	btst	#2,7(%a0)
	jbne	1f
	jbsr	data_l
	TEXIT
1:	jbsr	ctrl_l
	TEXIT
x_trap3:				| move.w abs,abs
	TENTER
	addq.l	#8,10(%sp)
	cmpi.w	#0x00C0,(%a0)
	jbeq	3f
	btst	#2,7(%a0)
	jbne	1f
	movea.l	(%a0),%a0
	move.w	(%a0),%d0
	jbsr	data_w
	TEXIT
1:	movea.l	(%a0),%a0
	move.w	(%a0),%d0
	jbsr	ctrl_w
	TEXIT
3:	movea.l	4(%a0),%a0		| contador HV
	move.w	curline,%d0
	lsl.w	#8,%d0
	move.w	%d0,(%a0)
	TEXIT
x_trap4:				| cmpi.b #imm,HV
	TENTER
	addq.l	#6,10(%sp)
	move.b	curline+1,%d0
	cmp.b	1(%a0),%d0
	move.w	%sr,%d0
	andi.w	#0x1f,%d0
	andi.b	#0xE0,9(%sp)
	or.b	%d0,9(%sp)
	TEXIT
x_trap5:				| move.w #imm,(a0) control
	TENTER
	move.w	(%a0),%d0
	addq.l	#2,10(%sp)
	jbsr	ctrl_w
	TEXIT
x_trap6:				| move.l #imm,(a0) control
	TENTER
	move.l	(%a0),%d0
	addq.l	#4,10(%sp)
	jbsr	ctrl_l
	TEXIT
x_trap7:				| move.l abs,-4(a0) datos
	TENTER
	addq.l	#6,10(%sp)
	movea.l	(%a0),%a0
	move.l	(%a0),%d0
	jbsr	data_l
	TEXIT
x_trap8:				| move.w d0,(a0) control
	jbsr	ctrl_w
	rte
x_linea:				| codigos A00x: accesos indirectos por (a5)
	move.l	%a1,-(%sp)
	movea.l	6(%sp),%a1
	cmpi.b	#5,1(%a1)
	jbcs	9f
	jbne	8f
	movea.w	(%a0)+,%a4		| A005: movea.w (a0)+,a4
	adda.l	#0x110000,%a4
	jbra	7f
8:	movea.w	(%a0)+,%a5		| A006: movea.w (a0)+,a5
	adda.l	#0x110000,%a5
7:	movea.l	(%sp)+,%a1
	addq.l	#2,2(%sp)
	rte
9:	movea.l	(%sp)+,%a1
	TENTER
	move.w	(%a0)+,%d0
	andi.w	#15,%d0
	subq.w	#1,%d0
	jbne	1f
	addq.l	#4,10(%sp)		| move.l d5,4(a5)
	move.l	%d5,%d0
	jbsr	ctrl_l
	TEXIT
1:	subq.w	#1,%d0
	jbne	2f
	addq.l	#2,10(%sp)		| move.w d4,(a5)
	move.w	%d4,%d0
	jbsr	data_w
	TEXIT
2:	subq.w	#1,%d0
	jbne	3f
	addq.l	#8,10(%sp)		| move.l #imm,4(a5)
	move.l	(%a0),%d0
	jbsr	ctrl_l
	TEXIT
3:	addq.l	#4,10(%sp)		| move.w #imm,(a5)
	move.w	(%a0),%d0
	jbsr	data_w
	TEXIT
x_spur:	rte

| ------------------------------------------------ bloques de los manejadores HBlank
x_cram64:				| 64 colores desde a0 (B180)
	movem.l	%d0/%a1,-(%sp)
	lea	cram,%a1
	moveq	#31,%d0
1:	move.l	(%a0)+,(%a1)+
	dbra	%d0,1b
	jbsr	pal_hw
	st	palhint
	movem.l	(%sp)+,%d0/%a1
	rts
x_cram3384:
	movem.l	%d0/%a1,-(%sp)
	lea	cram+4,%a1
	moveq	#6,%d0
1:	move.l	(%a0)+,(%a1)+
	dbra	%d0,1b
	lea	cram+0x40,%a1
	moveq	#3,%d0
2:	move.l	(%a0)+,(%a1)+
	dbra	%d0,2b
	jbsr	pal_hw
	st	palhint
	movem.l	(%sp)+,%d0/%a1
	rts
x_vsall:				| todas las columnas = F530, plano B = -32
	move.l	GRAM+0xF530,%d0
	move.w	#-32,%d0
	move.l	%d0,vsram
	rts
x_vs20:	move.l	GRAM+0xF530,vstop
	move.l	GRAM+0xF530,vsram	| de las 20 columnas solo se usa la primera
	rts
x_vscopy:				| 20 columnas desde a1: se usa la primera
	movem.l	%d0-%d1,-(%sp)
	move.l	(%a1),%d0
	tst.b	inhint
	jbne	1f
	move.l	%d0,vstop
	jbra	2f
1:	st	vshint
2:	move.l	%d0,vsram
	move.w	%d0,%d1
	swap	%d0
	andi.w	#511,%d0
	andi.w	#511,%d1
	move.w	%d0,CRTC+0x1a
	move.w	%d0,CRTC+0x1e
	move.w	%d0,BGSC+2
	move.w	%d1,CRTC+0x22
	move.w	%d1,CRTC+0x26
	move.w	%d1,BGSC+6
	movem.l	(%sp)+,%d0-%d1
	rts

| ------------------------------------------------ mandos
| el juego espera en 9300: tipo, y en 930a: {1, nuevos, actuales} (formato SACBRLDU)
x_pads:	movem.l	%d0-%d4/%a0-%a2,-(%sp)
	andi.b	#0x0f,0xE9A005		| los bits bajos son del ADPCM
	jbsr	readkeys		| d3 = teclado
	move.b	0xE9A001,%d0
	jbsr	padcv
	or.b	%d3,%d0
	lea	GRAM+0x9060,%a0
	jbsr	padst
	move.b	0xE9A003,%d0
	jbsr	padcv
	lea	GRAM+0x9062,%a0
	jbsr	padst
	movem.l	(%sp)+,%d0-%d4/%a0-%a2
	rts
| d0 = estado puerto -> formato del juego
padcv:	not.b	%d0
	move.b	%d0,%d1
	andi.w	#0x0f,%d0
	move.b	%d1,%d2
	andi.b	#0x0c,%d2
	cmpi.b	#0x0c,%d2		| izq+der = START
	jbne	1f
	andi.b	#0x03,%d0
	bset	#7,%d0
1:	move.b	%d1,%d2
	andi.b	#0x03,%d2
	cmpi.b	#0x03,%d2		| arriba+abajo = SELECT -> boton A
	jbne	2f
	andi.b	#0xfc,%d0
	bset	#6,%d0
2:	btst	#6,%d1			| TRG1
	jbeq	3f
	bset	#4,%d0
3:	btst	#5,%d1			| TRG2
	jbeq	4f
	bset	#5,%d0
4:	cmpi.w	#9,GRAM+0x9002
	jbeq	5f
	moveq	#0x30,%d1		| fuera de la partida: los dos botones = START
	and.b	%d0,%d1
	cmpi.b	#0x30,%d1
	jbne	5f
	andi.b	#0xcf,%d0
	bset	#7,%d0
5:	rts
| aplica la configuracion de botones del juego y calcula pulsaciones nuevas
padst:	cmpi.w	#9,GRAM+0x9002
	jbne	5f
	move.b	%d0,%d2
	andi.b	#0x8f,%d0
	lea	GRAM+0x9068,%a1
	btst	#6,%d2
	jbeq	1f
	or.b	(%a1),%d0
1:	btst	#4,%d2
	jbeq	2f
	or.b	1(%a1),%d0
2:	btst	#5,%d2
	jbeq	5f
	or.b	2(%a1),%d0
5:	move.b	(%a0),%d1
	eor.b	%d0,%d1
	move.b	%d0,(%a0)
	and.b	%d0,%d1
	move.b	%d1,1(%a0)
	clr.w	4(%a0)
	rts
| teclado por MFP (USART): cursores, Z/X/C, Return -> d3
readkeys:
	btst	#7,MFP+0x2b		| dato recibido sin interrupcion: no perderlo
	jbeq	1f
	move.w	%sr,-(%sp)
	move.w	#0x2700,%sr
	jbsr	key_rd
	move.w	(%sp)+,%sr
1:
	lea	keymap,%a2
	moveq	#0,%d3
	lea	keytab(%pc),%a1
3:	move.w	(%a1)+,%d0
	jbmi	4f
	move.w	(%a1)+,%d1
	tst.b	(%a2,%d0.w)
	jbeq	3b
	or.b	%d1,%d3
	jbra	3b
4:	moveq	#3,%d0			| F1-F4: temporizacion de video
5:	tst.b	0x63(%a2,%d0.w)
	jbne	6f
	dbra	%d0,5b
	rts
6:	cmp.w	timsel,%d0
	jbeq	7f
	jbra	set_timing
7:	rts
x_key:	jbsr	key_rd
	rte
key_rd:	movem.l	%d0-%d1/%a0,-(%sp)
	moveq	#0,%d0
	move.b	MFP+0x2b,%d0		| leer RSR limpia los errores de recepcion
	move.b	MFP+0x2f,%d0
	move.b	%d0,%d1
	andi.w	#0x7f,%d0
	lea	keymap,%a0
	not.b	%d1
	smi	(%a0,%d0.w)
	movem.l	(%sp)+,%d0-%d1/%a0
	rts
keytab:	.word	0x3c,1,0x3e,2,0x3b,4,0x3d,8	| cursores
	.word	0x2a,0x40,0x2b,0x10,0x2c,0x20	| Z=A X=B C=C
	.word	0x44,1,0x4c,2,0x47,4,0x49,8	| teclado numerico 8 2 4 6
	.word	0x35,0x20,0x01,0x80		| Espacio=C, ESC=START
	.word	0x1d,0x80,0x4e,0x80,-1		| Return / Enter = START

| ------------------------------------------------ paleta
| escribe un color (d1 = offset CRAM) durante el raster
pal_one:
	movem.l	%d0-%d2/%a0-%a1,-(%sp)
	jbsr	pal_cv
	move.w	%d0,%d2
	lea	GPAL,%a0
	move.w	%d1,%d0
	andi.w	#0x1e,%d0
	jbne	1f
	tst.w	%d1
	jbne	2f
1:	move.w	%d2,(%a0,%d1.w)
2:	tst.w	%d0			| el color 0 es transparente en sprites y BG
	jbne	3f
	moveq	#0,%d2
3:	lea	SPAL+0x20,%a0
	move.w	%d2,(%a0,%d1.w)
	movem.l	(%sp)+,%d0-%d2/%a0-%a1
	rts
pal_cv:	andi.w	#0x0eee,%d0
	lea	paltab,%a1
	move.w	(%a1,%d0.w),%d0
	btst	#3,regs+12*2+1		| sombra: mitad de brillo
	jbeq	1f
	lsr.w	#1,%d0
	andi.w	#0x7bde,%d0
	ori.w	#1,%d0
1:	rts
| paleta completa CRAM -> hardware
pal_hw:	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	jbsr	pal_sync
	move.w	regs+12*2,r12now
	lea	128(%a4),%a0		| a4 = banco (de pal_sync)
	btst	#3,regs+12*2+1
	jbeq	1f
	lea	256(%a4),%a0
1:	tst.b	scrpend
	jbeq	3f
	jbsr	scr_fl
3:	movea.l	%a0,%a3
	tst.b	maskm			| mascara de luz: los planos con brillo normal
	jbeq	4f
	lea	128(%a4),%a0
4:	lea	GPAL,%a1
	.irp	k,0,32,64,96
	movem.l	(%a0)+,%d0-%d7
	movem.l	%d0-%d7,\k(%a1)
	.endr
	lea	SPAL+0x20,%a1
	.irp	k,0,32,64,96
	movem.l	(%a3)+,%d0-%d7
	andi.l	#0x0000ffff,%d0		| color 0 transparente en sprites y BG
	movem.l	%d0-%d7,\k(%a1)
	.endr
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
	rts
| scroll vertical aplazado
scr_fl:	movem.l	%d0-%d1,-(%sp)
	clr.b	scrpend
	move.l	vsram,%d0
	andi.l	#0x01ff01ff,%d0
	move.w	%d0,%d1
	swap	%d0
	move.w	%d0,CRTC+0x1a
	move.w	%d0,CRTC+0x1e
	move.w	%d1,CRTC+0x22
	move.w	%d1,CRTC+0x26
	move.w	%d0,BGSC+2
	move.w	%d1,BGSC+6
	movem.l	(%sp)+,%d0-%d1
	rts
| convierte solo los colores que han cambiado
pal_sync:
	lea	cramold,%a4		| banco normal / banco del HBlank
	tst.b	inhint
	jbeq	3f
	lea	cramold2,%a4
3:	lea	cram,%a0
	movea.l	%a4,%a1
	moveq	#31,%d7
1:	move.l	(%a0)+,%d0
	cmp.l	(%a1)+,%d0
	dbne	%d7,1b
	jbne	2f
	rts
2:	move.l	%d0,-4(%a1)
	andi.l	#0x0eee0eee,%d0
	lea	paltab,%a2
	move.w	(%a2,%d0.w),%d1
	swap	%d0
	swap	%d1
	move.w	(%a2,%d0.w),%d1
	swap	%d1
	lea	128-4(%a1),%a3
	move.l	%d1,(%a3)
	lsr.l	#1,%d1
	andi.l	#0x7bde7bde,%d1
	ori.l	#0x00010001,%d1
	move.l	%d1,128(%a3)
	dbra	%d7,1b
	rts
| paleta de texto (HUD) = paleta 0
pal_text:
	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	jbsr	pal_sync
	movem.l	128(%a4),%d0-%d7
	andi.l	#0xfffeffff,%d0
	movem.l	%d0-%d7,SPAL
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
	rts

| ------------------------------------------------ interrupcion de raster
x_raster:
	movem.l	%d0-%d1/%a0,-(%sp)
	movea.l	evp,%a0
	move.w	nextline,%d0
	move.w	%d0,curline
	cmp.w	(%a0),%d0
	jbne	2f
	addq.l	#2,%a0
	move.w	(%a0)+,%d1
	move.w	%d1,CRTC+0x18
	move.w	%d1,CRTC+0x1c
	move.w	%d1,BGSC
	move.w	(%a0)+,%d1
	move.w	%d1,CRTC+0x20
	move.w	%d1,CRTC+0x24
	move.w	%d1,BGSC+4
	cmpi.w	#1,(%a0)+
	jbne	1f
	jbsr	calc_vc
	move.w	%d0,VCR2
	move.w	nextline,%d0
1:	move.l	%a0,evp
2:	cmp.w	hline,%d0
	jbeq	4f
	move.w	(%a0),%d0		| programa la siguiente linea
	cmp.w	hline,%d0
	jbls	1f
	move.w	hline,%d0
1:	move.w	%d0,nextline
	cmpi.w	#224,%d0
	jbcc	3f
	add.w	%d0,%d0
	addi.w	#VSTART,%d0
	move.w	%d0,CRTC+0x12
	jbsr	setvec
	movem.l	(%sp)+,%d0-%d1/%a0
	rte
| sin HBlank del juego ni cambios de ventana pendientes: rutina minima
setvec:	cmpi.w	#224,hline
	jbcs	1f
	cmpa.l	evflag,%a0
	jbcs	1f
	move.l	#x_rfast,0x4e*4
	rts
1:	move.l	#x_raster,0x4e*4
	rts
x_rfast:
	move.l	%a0,-(%sp)
	movea.l	evp,%a0
	addq.l	#2,%a0
	move.w	(%a0),CRTC+0x18
	move.w	(%a0),CRTC+0x1c
	move.w	(%a0)+,BGSC
	move.w	(%a0),CRTC+0x20
	move.w	(%a0),CRTC+0x24
	move.w	(%a0)+,BGSC+4
	move.w	(%a0)+,CRTC+0x12	| linea siguiente, ya calculada
	move.l	%a0,evp
	movea.l	(%sp)+,%a0
	rte
3:	move.w	#1023,CRTC+0x12
	movem.l	(%sp)+,%d0-%d1/%a0
	rte
4:	movem.l	(%sp)+,%d0-%d1/%a0
	movem.l	%d0-%d3/%a0-%a1,-(%sp)
	move.w	hline,%d0
| HBlank del juego
	move.w	regs+10*2,%d1
	addq.w	#1,%d1
	add.w	%d0,%d1
	move.w	%d1,hline
	st	inhint
	move.l	cmdhi,-(%sp)		| estado del VDP emulado del codigo interrumpido
	move.w	vcode,-(%sp)
	move.w	regs+15*2,-(%sp)
	move.b	pend,-(%sp)
	clr.b	pend
	tst.b	is010
	jbeq	4f
	clr.w	-(%sp)
4:	pea	5f(%pc)
	move.w	%sr,-(%sp)
	jmp	GRAM+0xAA00
5:	clr.b	inhint
	tst.b	scrpend
	jbeq	8f
	jbsr	scr_fl
8:	move.w	r12now,%d0
	cmp.w	r12top,%d0
	jbeq	7f
6:	st	palhint
7:	move.b	(%sp)+,pend
	move.w	(%sp)+,regs+15*2
	move.w	(%sp)+,vcode
	move.l	(%sp)+,cmdhi
	movea.l	evp,%a0
	move.w	curline,%d0		| linea en que entro + lo que suele tardar
	add.w	hlead,%d0
	suba.l	%a1,%a1
8:	cmp.w	(%a0),%d0
	jbcs	9f
	movea.l	%a0,%a1
	addq.l	#8,%a0
	jbra	8b
9:	move.l	%a1,%d0
	jbeq	3f
	move.l	%a0,evp
	addq.l	#2,%a1
	move.w	(%a1),CRTC+0x18
	move.w	(%a1),CRTC+0x1c
	move.w	(%a1)+,BGSC
	move.w	(%a1),CRTC+0x20
	move.w	(%a1),CRTC+0x24
	move.w	(%a1),BGSC+4
	jbsr	calc_vc
	move.w	%d0,VCR2
3:	jbsr	arm_next
	jbsr	setvec
	movem.l	(%sp)+,%d0-%d3/%a0-%a1
	rte
| programa la siguiente linea (a0 = evp); usa d0,d1
arm_next:
	move.w	(%a0),%d0
	cmp.w	hline,%d0
	jbls	1f
	move.w	hline,%d0
1:	move.w	%d0,nextline
	cmpi.w	#224,%d0
	jbcs	2f
	move.w	#1023,CRTC+0x12
	rts
2:	add.w	%d0,%d0
	addi.w	#VSTART,%d0
	move.w	%d0,CRTC+0x12
	rts

| estado de principio de cuadro (usa d0,d1,a0)
frame_arm:
	btst	#4,MFP+1		| V-DISP=1: pantalla activa, se armara en el proximo VBlank
	jbeq	0f
	rts
0:	move.w	%sr,-(%sp)
	ori.w	#0x700,%sr
	movem.l	%d0-%d2/%a0-%a1,-(%sp)
	move.w	#0xff,%d0
	btst	#4,regs+1
	jbeq	1f
	move.w	regs+10*2,%d0
	tst.b	shchg			| cambio de sombra a media pantalla: se adelanta
	jbeq	1f
	cmp.w	hlead,%d0
	jbls	1f
	sub.w	hlead,%d0
1:	move.w	%d0,hline
	clr.w	curline
	movea.l	evlist,%a0
	move.l	-4(%a0),evflag
	lea	CRTC,%a1
	move.w	2(%a0),%d1
	move.w	4(%a0),%d2
	move.w	%d1,0x18(%a1)
	move.w	%d1,0x1c(%a1)
	move.w	%d2,0x20(%a1)
	move.w	%d2,0x24(%a1)
	move.w	%d1,BGSC
	move.w	%d2,BGSC+4
	move.w	vsram,%d1
	move.w	vsram+2,%d2
	andi.w	#511,%d1
	andi.w	#511,%d2
	move.w	%d1,0x1a(%a1)
	move.w	%d1,0x1e(%a1)
	move.w	%d2,0x22(%a1)
	move.w	%d2,0x26(%a1)
	move.w	%d1,BGSC+2
	move.w	%d2,BGSC+6
	jbsr	calc_vc
	move.w	%d0,VCR2
	addq.l	#8,%a0
	move.l	%a0,evp
	jbsr	arm_next
	jbsr	setvec
	movem.l	(%sp)+,%d0-%d2/%a0-%a1
	move.w	(%sp)+,%sr
	rts

| ------------------------------------------------ VBlank
x_vbl_entry:
	addq.w	#1,vblcnt
	move.l	%d0,-(%sp)
	tst.b	palhint			| la paleta cambio a mitad de pantalla?
	jbeq	6f
	clr.b	palhint
	movem.l	%d7/%a0-%a1,-(%sp)
	lea	cramtop,%a0
	lea	cram,%a1
	moveq	#31,%d7
5:	move.l	(%a0)+,(%a1)+
	dbra	%d7,5b
	movem.l	(%sp)+,%d7/%a0-%a1
	move.w	r12top,regs+12*2
	tst.b	paldirty
	jbeq	7f
	clr.b	paldirty
	jbsr	pal_text
7:	jbsr	pal_hw
	jbra	1f
6:	clr.b	shchg
1:	move.l	vstop,vsram		| scroll del principio, por si lo cambio el HBlank
	tst.l	evlist
	jbeq	2f
	jbsr	frame_arm
2:	move.l	(%sp)+,%d0
	move.w	#-1,memokey
	tst.b	idlelock
	jbeq	vbl_go
	st	vblpend			| se esta dibujando una celda: enseguida
	rte
vbl_go:	tst.b	vbusy
	jbne	3f
	tst.b	GRAM+0x906e
	jbne	3f
	st	vbusy
	move.w	#0x2500,%sr		| el raster puede entrar durante el VBlank del juego
	jmp	0x47c
3:	movem.l	%d0-%d7/%a0-%a6,-(%sp)	| como el original: rearma los efectos de linea
	move.l	cmdhi,-(%sp)
	move.w	vcode,-(%sp)
	move.w	regs+15*2,-(%sp)
	move.b	pend,-(%sp)
	clr.b	pend
	jsr	0x323e
	move.b	(%sp)+,pend
	move.w	(%sp)+,regs+15*2
	move.w	(%sp)+,vcode
	move.l	(%sp)+,cmdhi
	jbsr	frame_arm
	movem.l	(%sp)+,%d0-%d7/%a0-%a6
3:	cmpi.b	#2,lag			| la logica no ha acabado: queda un paso pendiente
	jbcc	4f
	addq.b	#1,lag
4:	rte

x_vbl_pre:
	rts

| llamado desde el VBlank del juego tras sus transferencias (sustituye a jsr afa6)
x_commit_hook:
	st	sndinit
	jsr	0xafa6
	jbsr	x_commit
	clr.b	vbusy
	rts

x_commit:
	tst.b	late			| paso de recuperacion: no se dibuja (max. 2 seguidos)
	jbeq	1f
	clr.b	late
	addq.b	#1,skipd
	cmpi.b	#3,skipd
	jbcc	1f
	rts
1:	clr.b	skipd
	lea	hpend,%a1		| scroll aplazado
	jbsr	hp_run
	addq.l	#8,%a1
	jbsr	hp_run
	jbsr	mask_chk
	jbsr	build_events
	tst.b	paldirty
	jbeq	1f
	tst.b	palhint			| ya se esta viendo la zona inferior: se aplica en el VBlank
	jbne	1f
	clr.b	paldirty
	jbsr	pal_text
	jbsr	pal_hw
1:	btst	#6,regs+3
	jbne	1f
	st	blank			| pantalla apagada: todo queda en cola y se dibuja al encenderla
	jbsr	frame_arm
	rts
1:	jbsr	frame_arm
	jbsr	sprites
	move.w	%sr,-(%sp)
	move.w	#0x2500,%sr		| el dibujo puede ser interrumpido
	move.w	#-1,memokey
	tst.b	blank
	jbeq	1f
	move.l	cqp,%d0
	subi.l	#cellq+2*2500,%d0
	jbcs	1f
	jbsr	rebuild
1:	jbsr	vis_update
	jbsr	draw_cells
	jbsr	bg_trim
	move.w	#-1,memokey
	move.w	(%sp)+,%sr
	tst.b	blank
	jbeq	1f
	clr.b	blank
	clr.w	curline			| encendido inmediato, con la ventana del principio
	jbsr	calc_vc
	move.w	%d0,VCR2
1:
	addq.w	#1,frame
	jbne	9f
| el contador dio la vuelta: invalidar cache
	move.w	#1,frame
	clr.w	laststamp
	lea	stamp,%a0
	move.w	#1023,%d0
2:	clr.l	(%a0)+
	dbra	%d0,2b
	lea	slotkey,%a0
	moveq	#-1,%d1
	move.w	#NSLOT-1,%d0
3:	move.l	%d1,(%a0)+
	dbra	%d0,3b
	lea	slotof,%a0
	move.w	#0x3fff,%d0
4:	clr.l	(%a0)+
	dbra	%d0,4b
9:	rts

hp_run:	move.l	(%a1),%d0
	jbeq	2f
	clr.l	(%a1)
	movea.l	%d0,%a2
	moveq	#0,%d0
	move.w	4(%a1),%d0
	lea	VRAM,%a0
	adda.l	%d0,%a0
	move.w	6(%a1),%d0
1:	move.w	(%a2)+,(%a0)+
	addq.l	#2,%a0
	dbra	%d0,1b
2:	rts

| ------------------------------------------------ mascara de luz (modo sombra a pantalla completa)
| Si el juego oscurece todo el cuadro y el plano B esta vacio, sus celdas prioritarias
| solo iluminan. La pagina del plano B pasa delante: codigo impar = mezcla con negro (mitad
| de brillo), codigo 0 = transparente (brillo normal).
	.equ	HBLAT,47000
	.equ	MASKC,0x41		| color 0x40: fuera de los 64 del juego
mask_chk:
	btst	#4,regs+1		| con efectos de linea la sombra es por zonas
	jbne	1f
	btst	#3,r12top+1
	jbeq	1f
	movem.l	VRAM,%d0-%d7		| tile 0 vacio?
	.irp	x,%d1,%d2,%d3,%d4,%d5,%d6,%d7
	or.l	\x,%d0
	.endr
	jbne	1f
	moveq	#-1,%d0
	jbra	2f
1:	moveq	#0,%d0
2:	cmp.b	maskm,%d0
	jbeq	9f
	move.b	%d0,maskm
	st	paldirty
	move.w	#0x12E4,%d1
	tst.b	%d0
	jbeq	3f
	move.w	#0x124E,%d1		| pagina 1 delante
3:	move.w	%d1,VCR1
	move.w	#1,GPAL+(MASKC-1)*2
	lea	stale+4096,%a0		| todo el plano B por dibujar
	move.w	#1023,%d1
	moveq	#-1,%d0
4:	move.l	%d0,(%a0)+
	dbra	%d1,4b
	lea	visx+64,%a0
	lea	visy+64,%a1
	moveq	#15,%d1
5:	clr.l	(%a0)+
	clr.l	(%a1)+
	dbra	%d1,5b
	move.w	#-1,visreg+8
9:	rts
| a1 pagina, d0 desplazamiento, d5 entrada
draw_mask:
	adda.l	%d0,%a1
	moveq	#0,%d0
	tst.w	%d5
	jbmi	1f
	move.l	#MASKC*0x10001,%d0
1:	move.l	%d0,%d1
	move.l	%d0,%d2
	move.l	%d0,%d3
	.irp	k,0,1024,2048,3072,4096,5120,6144,7168
	movem.l	%d0-%d3,\k(%a1)
	.endr
	rts

| ------------------------------------------------ lista de cambios de scroll por linea
| entrada: {linea, scrollA, scrollB, ventana}
build_events:
	lea	evbuf0,%a1
	cmpa.l	evlist,%a1
	jbne	1f
	lea	evbuf1,%a1
1:	move.l	%a1,-(%sp)
	move.l	%a1,evmark		| fin del ultimo cambio de ventana (va en la cabecera)
	moveq	#0,%d0
	move.w	regs+13*2,%d0
	andi.w	#0x3f,%d0
	moveq	#10,%d1
	lsl.l	%d1,%d0
	lea	VRAM,%a0
	adda.l	%d0,%a0
	movea.l	%a0,%a2
	move.w	regs+18*2,%d6
	bclr	#7,%d6
	lsl.w	#3,%d6			| linea del borde de la ventana
	moveq	#0,%d5
	move.w	regs+11*2,%d4
	andi.w	#3,%d4
	move.w	#511,%d3
	move.w	#1,-2(%a1)		| la primera entrada no enlaza con nada (pisa la cabecera)
	jbsr	ev_put
	cmpi.w	#2,%d4
	jbcs	ev_full
	jbeq	ev_cell
| por linea
	move.l	(%a0)+,%d1
	move.w	%d6,%d7
	jbeq	3f
	cmpi.w	#224,%d6
	jbcc	3f
	subq.w	#1,%d7			| lineas 1..borde-1
	tst.b	slowcpu
	jbeq	5f
	subq.w	#1,%d7			| y una libre delante
5:	tst.w	%d7
	jbeq	2f
	jbsr	ev_run
2:	move.w	%d6,%d5			| el borde de la ventana
	move.w	%d6,%d0
	add.w	%d0,%d0
	add.w	%d0,%d0
	lea	(%a2,%d0.w),%a0
	jbsr	ev_put
	move.l	(%a0)+,%d1
	move.w	#223,%d7
	sub.w	%d6,%d7
	jbeq	ev_end
	tst.b	slowcpu			| la rutina del borde es larga: 2 lineas sin eventos detras
	jbeq	4f
	subq.w	#2,%d7
	jbls	ev_end
	addq.l	#8,%a0
	jbra	4f
3:	move.w	#223,%d7
4:	jbsr	ev_run
	jbra	ev_end
| d7 lineas desde a0, d1 valor vigente
ev_run:	subq.w	#1,%d7
1:	cmp.l	(%a0)+,%d1
	dbne	%d7,1b
	jbne	2f
	rts
2:	subq.l	#4,%a0
	move.l	%a0,%d5
	sub.l	%a2,%d5
	lsr.w	#2,%d5
	jbsr	ev_put
	move.l	(%a0)+,%d1
	tst.b	slowcpu			| a 10 MHz, como mucho un cambio cada 2 lineas
	jbeq	3f
	tst.w	%d7
	jbeq	3f
	addq.l	#4,%a0
	subq.w	#1,%d7
3:	dbra	%d7,1b
	rts
ev_cell:
	moveq	#8,%d5
	move.l	(%a0),%d1
4:	lea	32(%a0),%a0
	cmp.l	(%a0),%d1
	jbne	5f
	cmp.w	%d5,%d6
	jbne	6f
5:	move.l	(%a0),%d1
	jbsr	ev_put
6:	addq.w	#8,%d5
	cmpi.w	#224,%d5
	jbne	4b
	jbra	ev_end
ev_full:
	move.w	%d6,%d5
	jbeq	ev_end
	cmpi.w	#224,%d5
	jbcc	ev_end
	jbsr	ev_put
ev_end:	movea.l	(%sp),%a0
	move.l	evmark,-4(%a0)
	cmpi.w	#1,-2(%a1)
	jbeq	1f
	move.w	#1023,-2(%a1)
1:	move.w	#0x7fff,(%a1)+
	clr.l	(%a1)+
	clr.w	(%a1)+
	move.l	(%sp)+,evlist
	rts
| a0 par de scroll, d5 linea: {linea, A, B, 1 = ventana / raster siguiente}
ev_put:	cmpi.w	#1,-2(%a1)
	jbeq	1f
	move.w	%d5,%d0
	add.w	%d0,%d0
	addi.w	#VSTART,%d0
	move.w	%d0,-2(%a1)
1:	move.w	%d5,(%a1)+
	move.w	(%a0),%d0
	neg.w	%d0
	and.w	%d3,%d0
	move.w	%d0,(%a1)+
	move.w	2(%a0),%d0
	neg.w	%d0
	and.w	%d3,%d0
	move.w	%d0,(%a1)+
	clr.w	(%a1)+
	cmp.w	%d5,%d6
	jbne	2f
	move.w	#1,-2(%a1)
	move.l	%a1,evmark
2:	rts

| ------------------------------------------------ sprites
| recorre la tabla del VDP y la convierte a sprites 16x16 con cache de PCG
sprites:
	lea	sprbuf,%a6
	move.w	#128,sprleft
	move.w	#-1,ylo
	move.w	#0x7fff,yhi
	move.w	sat1,%d0
	tst.w	sat2line
	jbeq	1f
	move.w	sat2line,%d1
	addi.w	#16,%d1
	move.w	%d1,yhi
	jbsr	sat_walk
	move.w	yhi,ylo
	move.w	#0x7fff,yhi
	clr.w	sat2line
	jbsr	sat_walk2
	jbra	2f
1:	jbsr	sat_walk
2:
| rellena el resto con sprites apagados
	moveq	#0,%d6
	move.w	#128,%d6
	sub.w	sprleft,%d6		| usados
	move.w	sprprev,%d7
	move.w	%d6,sprprev
	sub.w	%d6,%d7
	jbls	3f
	add.w	%d7,%d6
	subq.w	#1,%d7
2:	clr.l	(%a6)+
	clr.l	(%a6)+
	dbra	%d7,2b
3:	lea	sprbuf,%a0
	lea	SPR,%a1
	jbra	5f
4:	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
5:	dbra	%d6,4b
	rts

| d0 = registro 5
sat_walk:
	andi.l	#0x7f,%d0
	moveq	#9,%d1
	lsl.l	%d1,%d0
	lea	VRAM,%a5
	adda.l	%d0,%a5
	moveq	#79,%d7
	moveq	#0,%d6			| enlace
sw_next:
	lsl.w	#3,%d6
	lea	(%a5,%d6.w),%a4
	move.w	(%a4),%d1
	andi.w	#0x3ff,%d1
	subi.w	#112,%d1		| y + 16
	move.w	6(%a4),%d0
	andi.w	#0x1ff,%d0
	subi.w	#112,%d0		| x + 16
	moveq	#0,%d2
	move.b	2(%a4),%d2		| tamano
	cmpi.w	#240,%d1
	jbge	sw_skip
	cmpi.w	#-16,%d1
	jble	sw_skip
	cmpi.w	#336,%d0
	jbge	sw_skip
	cmpi.w	#-16,%d0
	jble	sw_skip
	jbsr	sw_one
	tst.w	sprleft
	jbeq	sw_x
sw_skip:
	moveq	#0x7f,%d6
	and.b	3(%a4),%d6
	jbeq	sw_x
	dbra	%d7,sw_next
sw_x:	rts

| zona inferior: el VDP guarda Y, tamano y enlace de la tabla activa durante la
| transferencia (sat1); de la nueva (sat2) solo lee X y el dibujo
sat_walk2:
	moveq	#9,%d1
	moveq	#0x7f,%d0
	and.w	sat1,%d0
	lsl.l	%d1,%d0
	lea	VRAM,%a5
	adda.l	%d0,%a5
	moveq	#0x7f,%d0
	and.w	sat2,%d0
	lsl.l	%d1,%d0
	lea	VRAM,%a3
	adda.l	%d0,%a3
	moveq	#79,%d7
	moveq	#0,%d6
1:	lsl.w	#3,%d6
	lea	(%a3,%d6.w),%a4
	move.w	(%a5,%d6.w),%d1
	andi.w	#0x3ff,%d1
	subi.w	#112,%d1
	move.w	6(%a4),%d0
	andi.w	#0x1ff,%d0
	subi.w	#112,%d0
	moveq	#0,%d2
	move.b	2(%a5,%d6.w),%d2
	cmpi.w	#240,%d1
	jbge	2f
	cmpi.w	#-16,%d1
	jble	2f
	cmpi.w	#336,%d0
	jbge	2f
	cmpi.w	#-16,%d0
	jble	2f
	movem.l	%a3/%a5,-(%sp)
	jbsr	sw_one
	movem.l	(%sp)+,%a3/%a5
	tst.w	sprleft
	jbeq	3f
2:	move.b	3(%a5,%d6.w),%d6
	andi.w	#0x7f,%d6
	jbeq	3f
	dbra	%d7,1b
3:	rts

	.macro	SPRSLOT skip
	moveq	#0,%d3
	move.w	%d5,%d3
	ror.w	#4,%d3
	add.w	%d2,%d3
	add.w	%d2,%d3
	lea	slotof,%a0
	move.w	(%a0,%d3.l),%d3		| patron + 1
	jbeq	7f
	lea	slotst-2,%a1
	adda.w	%d3,%a1
	adda.w	%d3,%a1
	move.w	(%a1),%d4
	cmp.w	laststamp,%d4		| ningun tile ha cambiado desde que se comprobo
	jbcc	9f
	lea	stamp,%a2
	adda.w	%d2,%a2
	adda.w	%d2,%a2
	cmp.w	(%a2)+,%d4
	jbcs	7f
	btst	#1,%d5
	jbeq	8f
	cmp.w	(%a2),%d4
	jbcs	7f
8:	btst	#0,%d5
	jbeq	11f
	adda.w	spr_h,%a2
	adda.w	spr_h,%a2
	cmp.w	-2(%a2),%d4
	jbcs	7f
	btst	#1,%d5
	jbeq	11f
	cmp.w	(%a2),%d4
	jbcs	7f
11:	move.w	frame,(%a1)		| comprobado en este cuadro
9:	move.w	frame,NSLOT*2(%a1)	| slotuse
	jbra	10f
7:	move.w	spr_a,%d4
	jbsr	getslot			| d3 = numero de patron, o <0
	tst.w	%d3
	jbmi	\skip
10:	move.w	%d0,(%a6)+
	move.w	%d1,(%a6)+
	or.w	spr_at,%d3		| volteos y paleta
	move.w	%d3,(%a6)+
	move.w	spr_at+2,(%a6)+		| prioridad
	move.w	spr_a,%d4
	.endm

	.macro	SPRATTR			| d4 atributo -> palabras fijas del sprite (usa d3,d5)
	move.w	%d4,%d3
	andi.w	#0x1800,%d3
	lsl.w	#3,%d3
	move.w	%d4,%d5
	lsr.w	#5,%d5
	andi.w	#0x300,%d5
	addi.w	#0x100,%d5
	or.w	%d5,%d3
	move.w	%d3,spr_at
	moveq	#1,%d3
	tst.w	%d4
	jbpl	6f
	moveq	#3,%d3
6:	move.w	%d3,spr_at+2
	.endm

| un sprite: d0 x, d1 y, d2 tamano, a4 entrada
| hasta 16x16: un solo trozo, sin bucles
sw_one:	andi.w	#0x0f,%d2
	moveq	#0x0a,%d3
	and.w	%d2,%d3
	jbne	sw_big
	cmp.w	ylo,%d1
	jblt	2f
	cmp.w	yhi,%d1
	jbge	2f
	move.w	4(%a4),%d4
	move.w	%d4,spr_a
	btst	#2,%d2			| ancho 1 con espejo: 8 puntos a la izquierda
	jbne	1f
	btst	#11,%d4
	jbeq	1f
	subq.w	#8,%d0
	jble	2f
1:	btst	#0,%d2
	jbne	1f
	btst	#12,%d4
	jbeq	1f
	subq.w	#8,%d1
	jble	2f
1:	SPRATTR
	lea	sform(%pc),%a0
	move.b	(%a0,%d2.w),%d5
	ext.w	%d5
	moveq	#1,%d3
	and.w	%d2,%d3
	addq.w	#1,%d3
	move.w	%d3,spr_h
	move.w	%d4,%d2
	andi.w	#0x7ff,%d2
	SPRSLOT	2f
	subq.w	#1,sprleft
2:	rts
sform:	.byte	0,2,0,0,1,7		| tamano -> forma del trozo
	.even
sw_big:	movem.l	%d6-%d7,-(%sp)
	move.w	%d2,%d3
	andi.w	#3,%d3
	addq.w	#1,%d3			| alto en tiles
	lsr.w	#2,%d2
	addq.w	#1,%d2			| ancho en tiles
	move.w	4(%a4),%d4		| atributo
	move.w	%d4,spr_a
	move.w	%d4,spr_ct		| primer tile de la columna
	move.w	%d3,spr_h
	move.w	%d0,spr_x
	move.w	%d1,spr_y
	move.w	%d2,spr_w
	moveq	#0,%d6			| columna
	SPRATTR
so_col:	move.w	%d6,%d0
	move.w	spr_w,%d1
	sub.w	%d6,%d1			| columnas que quedan
	btst	#11,%d4
	jbeq	1f
	move.w	%d1,%d0
	subq.w	#2,%d0			| espejo (si ancho 1 queda -8: compensado)
1:	lsl.w	#3,%d0
	add.w	spr_x,%d0
	jble	so_nc
	cmpi.w	#336,%d0
	jbge	so_nc
| forma del trozo: bit0 = 2 de ancho, bit1 = 2 de alto, bits 2-3 = alto total-1
	moveq	#0,%d5
	cmpi.w	#2,%d1
	jbcs	2f
	move.w	spr_h,%d5
	subq.w	#1,%d5
	lsl.w	#2,%d5
	addq.w	#1,%d5
2:	move.w	%d5,spr_f
	moveq	#0,%d7			| fila
so_row:	move.w	spr_f,%d5
	move.w	spr_h,%d1
	sub.w	%d7,%d1
	cmpi.w	#2,%d1
	jbcs	3f
	addq.w	#2,%d5
3:	subq.w	#2,%d1
	btst	#12,%d4
	jbne	5f
	move.w	%d7,%d1
5:	lsl.w	#3,%d1
	add.w	spr_y,%d1
	jble	so_nx
	cmpi.w	#240,%d1
	jbge	so_nx
	cmp.w	ylo,%d1
	jblt	so_nx
	cmp.w	yhi,%d1
	jbge	so_nx
	move.w	spr_ct,%d2
	add.w	%d7,%d2
	andi.w	#0x7ff,%d2
	SPRSLOT	so_nx
	subq.w	#1,sprleft
	jbeq	so_x
so_nx:	addq.w	#2,%d7
	cmp.w	spr_h,%d7
	jbcs	so_row
so_nc:	move.w	spr_h,%d0
	add.w	%d0,%d0
	add.w	%d0,spr_ct
	addq.w	#2,%d6
	cmp.w	spr_w,%d6
	jbcs	so_col
so_x:	movem.l	(%sp)+,%d6-%d7
	rts

| d2 = tile, d5 = forma -> d3 patron. Conserva d0,d1,d4,d6,d7
getslot:
	movem.l	%d0-%d1/%d4/%d6-%d7/%a0-%a3,-(%sp)
	moveq	#0,%d6
	move.w	%d5,%d6
	moveq	#11,%d0
	lsl.l	%d0,%d6
	or.w	%d2,%d6
	add.l	%d6,%d6			| indice en slotof
	lea	slotof,%a0
	adda.l	%d6,%a0
	move.w	(%a0),%d3
	jbeq	gs_new
| en cache: comprobar que sus tiles no han cambiado
	subq.w	#1,%d3
	move.w	%d3,%d1
	add.w	%d1,%d1
	lea	slotst,%a1
	move.w	(%a1,%d1.w),%d4
	lea	stamp,%a2
	adda.w	%d2,%a2
	adda.w	%d2,%a2
	cmp.w	(%a2),%d4
	jbcs	gs_load
	btst	#1,%d5
	jbeq	1f
	cmp.w	2(%a2),%d4
	jbcs	gs_load
1:	btst	#0,%d5
	jbeq	gs_ok
	move.w	%d5,%d0
	lsr.w	#2,%d0
	addq.w	#1,%d0
	add.w	%d0,%d0
	adda.w	%d0,%a2
	cmp.w	(%a2),%d4
	jbcs	gs_load
	btst	#1,%d5
	jbeq	gs_ok
	cmp.w	2(%a2),%d4
	jbcs	gs_load
gs_ok:	lea	slotuse,%a1
	move.w	%d3,%d1
	add.w	%d1,%d1
	move.w	frame,(%a1,%d1.w)
	addq.w	#1,%d3			| el patron 0 es la celda vacia
	movem.l	(%sp)+,%d0-%d1/%d4/%d6-%d7/%a0-%a3
	rts
gs_new:
	move.w	slotrr,%d3
	moveq	#NSLOT-1,%d7
	move.w	frame,%d4
	lea	slotuse,%a1
1:	addq.w	#1,%d3
	cmpi.w	#NSLOT,%d3
	jbcs	2f
	move.w	spmin,%d3
2:	move.w	%d3,%d1
	add.w	%d1,%d1
	cmp.w	(%a1,%d1.w),%d4
	dbne	%d7,1b
	jbne	3f
	moveq	#-1,%d3			| sin patrones libres
	movem.l	(%sp)+,%d0-%d1/%d4/%d6-%d7/%a0-%a3
	rts
3:	move.w	%d3,slotrr
	add.w	%d1,%d1
	lea	slotkey,%a1
	move.l	(%a1,%d1.w),%d0
	jbmi	4f
	lea	slotof,%a2
	clr.w	(%a2,%d0.l)
4:	move.l	%d6,(%a1,%d1.w)
	move.w	%d3,%d0
	addq.w	#1,%d0
	move.w	%d0,(%a0)
gs_load:
	move.w	%d3,%d1
	add.w	%d1,%d1
	lea	slotst,%a1
	move.w	frame,(%a1,%d1.w)
	moveq	#0,%d0
	move.w	%d3,%d0
	addq.w	#1,%d0
	lsl.l	#7,%d0
	lea	PCG,%a1
	adda.l	%d0,%a1
	moveq	#0,%d0
	move.w	%d2,%d0
	lsl.l	#5,%d0
	lea	VRAM,%a2
	adda.l	%d0,%a2
	jbsr	gs_col
	btst	#0,%d5
	jbeq	5f
	move.w	%d5,%d0
	lsr.w	#2,%d0
	addq.w	#1,%d0
	lsl.w	#5,%d0
	adda.w	%d0,%a2
	jbsr	gs_col
	jbra	gs_ok
5:	moveq	#0,%d1
	.rept	16
	move.l	%d1,(%a1)+
	.endr
	jbra	gs_ok
gs_col:	.rept	8
	move.l	(%a2)+,(%a1)+
	.endr
	btst	#1,%d5
	jbeq	1f
	.rept	8
	move.l	(%a2)+,(%a1)+
	.endr
	lea	-64(%a2),%a2
	rts
1:	moveq	#0,%d1
	.rept	8
	move.l	%d1,(%a1)+
	.endr
	lea	-32(%a2),%a2
	rts

| ------------------------------------------------ dibujo de celdas
| ------------------------------------------------ region visible de cada plano (celdas)
| al cambiar, dibuja las celdas pendientes que entran en pantalla
vis_update:
	movea.l	evlist,%a0		| scroll horizontal igual en todas las lineas?
	move.w	2(%a0),%d0
	move.w	4(%a0),%d1
	moveq	#43,%d2			| 320 puntos + 1 celda de margen a cada lado
	moveq	#43,%d3
1:	cmpi.w	#0x7fff,(%a0)
	jbeq	4f
	cmp.w	2(%a0),%d0
	jbeq	2f
	moveq	#64,%d2
2:	cmp.w	4(%a0),%d1
	jbeq	3f
	moveq	#64,%d3
3:	addq.l	#8,%a0
	cmpi.w	#64,%d2
	jbne	1b
	cmpi.w	#64,%d3
	jbne	1b
4:	cmpi.w	#64,%d2
	jbne	9f
	move.w	#180,fullA
9:	cmpi.w	#64,%d3
	jbne	9f
	move.w	#180,fullB
9:	tst.w	fullA
	jbeq	9f
	subq.w	#1,fullA
	moveq	#64,%d2
9:	tst.w	fullB
	jbeq	9f
	subq.w	#1,fullB
	moveq	#64,%d3
9:	moveq	#31,%d4			| 224 lineas + margen
	tst.b	vshint
	jbeq	5f
	tst.b	winhint
	jbeq	8f
	moveq	#64,%d2
	moveq	#64,%d3
8:	moveq	#64,%d4
	clr.b	vshint
5:	lea	visreg,%a1
	lea	visx,%a2
	move.w	vsram,%d5
	jbsr	vis_plane
	move.w	%d1,%d0
	move.w	%d3,%d2
	move.w	vsram+2,%d5
	lea	8(%a1),%a1
	lea	64(%a2),%a2
	jbsr	vis_plane
| ventana: solo las filas que se muestran
	lea	8(%a1),%a1
	lea	64(%a2),%a2
	moveq	#8,%d0			| la celda 0 cae en la columna 0
	moveq	#64,%d2
	moveq	#8,%d5
	move.w	regs+18*2,%d4
	bclr	#7,%d4
	jbeq	6f
	move.w	%d4,%d5
	lsl.w	#3,%d5
	addq.w	#8,%d5
	neg.w	%d4
	addi.w	#28,%d4
	jbpl	6f
	moveq	#0,%d4
6:	cmpi.w	#64,%d4
	jbls	7f
	moveq	#64,%d4
7:	tst.b	winhint
	jbeq	vis_plane
	clr.b	winhint
	moveq	#64,%d4
| d0 scroll x, d2 columnas, d5 scroll y, d4 filas, a1 region anterior, a2 mapa (filas en +192)
vis_plane:
	lsr.w	#3,%d0
	subq.w	#1,%d0
	andi.w	#63,%d0
	cmpi.w	#64,%d2
	jbne	1f
	moveq	#0,%d0
1:	lsr.w	#3,%d5
	subq.w	#1,%d5
	andi.w	#63,%d5
	cmp.w	(%a1),%d0
	jbne	2f
	cmp.w	2(%a1),%d2
	jbne	2f
	cmp.w	4(%a1),%d5
	jbne	2f
	cmp.w	6(%a1),%d4
	jbne	2f
	rts
2:	movem.l	%d0-%d7/%a0-%a6,-(%sp)
	movem.w	%d0/%d2,(%a1)
	move.w	%d5,4(%a1)
	move.w	%d4,6(%a1)
	lea	visold,%a3		| guarda el mapa viejo y crea el nuevo
	movea.l	%a2,%a4
	moveq	#15,%d1
3:	move.l	(%a4),(%a3)+
	clr.l	(%a4)+
	dbra	%d1,3b
	lea	192(%a2),%a4
	moveq	#15,%d1
4:	move.l	(%a4),(%a3)+
	clr.l	(%a4)+
	dbra	%d1,4b
	lea	colall,%a5
	lea	colnew,%a6
	lea	visold,%a3
	jbra	6f
5:	st	(%a2,%d0.w)
	move.w	%d0,(%a5)+
	tst.b	(%a3,%d0.w)
	jbne	7f
	move.w	%d0,(%a6)+
7:	addq.w	#1,%d0
	andi.w	#63,%d0
6:	dbra	%d2,5b
	move.w	#-1,(%a5)
	move.w	#-1,(%a6)
	move.l	%a2,%d6
	subi.l	#visx,%d6
	lsl.w	#6,%d6			| primer nodo del plano
	lea	192(%a2),%a4
	lea	64(%a3),%a3
	jbra	9f
8:	st	(%a4,%d5.w)
	lea	colall,%a5
	tst.b	(%a3,%d5.w)
	jbeq	10f
	lea	colnew,%a5
	tst.w	(%a5)
	jbmi	13f			| fila ya visible y sin columnas nuevas
10:	move.w	%d5,%d3
	lsl.w	#6,%d3
	add.w	%d6,%d3
	lea	stale,%a6
	adda.w	%d3,%a6			| fila en el mapa de pendientes
11:	move.w	(%a5)+,%d7
	jbmi	13f
	tst.b	(%a6,%d7.w)
	jbeq	11b
	clr.b	(%a6,%d7.w)
	add.w	%d3,%d7
	movem.l	%d3-%d6/%a3-%a6,-(%sp)
	lea	drawn,%a0
	adda.w	%d7,%a0
	adda.w	%d7,%a0
	move.w	(%a0),%d5
	lea	linked,%a1
	tst.b	(%a1,%d7.w)
	jbne	12f
	jbsr	link
12:	jbsr	draw_now
	movem.l	(%sp)+,%d3-%d6/%a3-%a6
	jbra	11b
13:	addq.w	#1,%d5
	andi.w	#63,%d5
9:	dbra	%d4,8b
	movem.l	(%sp)+,%d0-%d7/%a0-%a6
	rts

| tras una carga ha cambiado casi todo: se rehacen las listas de una vez y todo queda
| pendiente; vis_update dibuja lo visible y fill_step el resto en el tiempo muerto
rebuild:
	movea.l	tqr,%a4			| tiles cambiados: solo importan los que tienen copia en BG
	lea	tdirty,%a5
	lea	bgslot,%a3
1:	cmpa.l	tqp,%a4
	jbcc	2f
	moveq	#0,%d0
	move.w	(%a4)+,%d0
	clr.b	(%a5,%d0.w)
	tst.b	(%a3,%d0.w)
	jbeq	1b
	movem.l	%a3-%a5,-(%sp)
	jbsr	bg_upload
	movem.l	(%sp)+,%a3-%a5
	jbra	1b
2:	move.l	#tileq,tqp
	move.l	#tileq,tqr
	clr.w	curnode
	clr.w	starve
	move.l	#cellq,cqp
	lea	head,%a0
	move.w	#1023,%d0
3:	clr.l	(%a0)+
	dbra	%d0,3b
	lea	linked,%a0
	lea	cdirty,%a1
	lea	stale,%a2
	moveq	#-1,%d1
	move.w	#10240/4-1,%d0
4:	clr.l	(%a0)+
	clr.l	(%a1)+
	move.l	%d1,(%a2)+
	dbra	%d0,4b
	lea	VRAM+0xC000,%a4
	lea	drawn,%a5
	moveq	#0,%d7
	move.w	#8191,%d6
5:	move.w	(%a5),%d4
	move.w	(%a4)+,%d5
	move.w	%d5,(%a5)+
	move.w	%d4,%d0
	or.w	%d5,%d0
	jbmi	7f
6:	addq.w	#1,%d7
	dbra	%d6,5b
	lea	VRAM+0xB000,%a4
	move.w	#2048/2-1,%d6
8:	move.l	(%a4)+,(%a5)+
	dbra	%d6,8b
	lea	visreg,%a0		| nada visible aun: vis_plane lo recorre entero
	moveq	#5,%d0
9:	move.l	#-1,(%a0)+
	dbra	%d0,9b
	lea	visx,%a0
	lea	visy,%a1
	moveq	#47,%d0
10:	clr.l	(%a0)+
	clr.l	(%a1)+
	dbra	%d0,10b
	rts
7:	cmp.w	%d4,%d5
	jbeq	11f
	jbsr	bg_cell
11:	tst.w	%d5			| las prioritarias siguen enlazadas por su copia en BG
	jbpl	6b
	lea	linked,%a1
	jbsr	link
	jbra	6b

draw_cells:
	lea	cellq,%a6		| celdas con entrada nueva
4:	cmpa.l	cqp,%a6
	jbcc	5f
	moveq	#0,%d7
	move.w	(%a6)+,%d7
	lea	cdirty,%a0
	clr.b	(%a0,%d7.w)
	jbsr	newcell
	jbra	4b
5:	move.l	#cellq,cqp
| compacta la cola de tiles animados
	movea.l	tqr,%a0
	lea	tileq,%a1
	cmpa.l	%a1,%a0
	jbeq	3f
1:	cmpa.l	tqp,%a0
	jbcc	2f
	move.w	(%a0)+,(%a1)+
	jbra	1b
2:	move.l	%a1,tqp
	move.l	#tileq,tqr
3:	tst.b	blank
	jbne	4f
	cmpi.w	#9,GRAM+0x9002		| carga: se vacia entera
	jbne	4f
	cmpi.w	#4,GRAM+0x90d0
	jbcc	5f
4:	jbsr	tile_step
	jbne	4b
	rts
| en juego: tanto mas cuanto mas atraso acumule la cola
5:	move.l	tqp,%d0
	subi.l	#tileq,%d0
	jbeq	6f
	addq.w	#1,starve
	lsr.w	#1,%d0			| tiles pendientes
	cmpi.w	#8,starve
	jbcs	6f
	addq.w	#8,%d0
	cmpi.w	#64,%d0
	jbls	8f
	moveq	#64,%d0
8:	move.w	%d0,-(%sp)
	jbsr	tile_step
	jbeq	9f
	move.w	(%sp)+,%d0
	subq.w	#1,%d0
	jbne	8b
	rts
9:	addq.l	#2,%sp
6:	rts

| avanza un paso (un tile o una celda) en la cola de animacion. Z = nada que hacer
tile_step:
	move.w	curnode,%d6
	jbne	2f
	movea.l	tqr,%a0
	cmpa.l	tqp,%a0
	jbcs	1f
	move.l	#tileq,tqp
	move.l	#tileq,tqr
	clr.w	starve
	moveq	#0,%d0
	rts
1:	moveq	#0,%d0
	move.w	(%a0)+,%d0
	move.l	%a0,tqr
	lea	tdirty,%a0
	clr.b	(%a0,%d0.w)
	lea	bgslot,%a0		| tile con copia en BG
	tst.b	(%a0,%d0.w)
	jbeq	10f
	jbsr	bg_upload
10:	add.w	%d0,%d0
	lea	head,%a0
	move.w	(%a0,%d0.w),curnode
	moveq	#1,%d0
	rts
2:	moveq	#0,%d7
	move.w	%d6,%d7
	subq.w	#1,%d7
	lea	nextn,%a0
	adda.w	%d7,%a0
	adda.w	%d7,%a0
	move.w	(%a0),curnode
	lea	cdirty,%a0
	tst.b	(%a0,%d7.w)
	jbne	11f
	move.w	%d7,%d0			| visible?
	lsr.w	#6,%d0
	lea	visy,%a0
	tst.b	(%a0,%d0.w)
	jbeq	16f
	move.w	%d0,%d1
	andi.w	#0xc0,%d1
	moveq	#63,%d2
	and.w	%d7,%d2
	or.w	%d2,%d1
	lea	visx,%a0
	tst.b	(%a0,%d1.w)
	jbne	17f
16:	lea	stale,%a0
	st	(%a0,%d7.w)
	lea	drawn,%a0
	adda.w	%d7,%a0
	adda.w	%d7,%a0
	move.w	(%a0),%d4
	jbmi	11f			| las prioritarias siguen enlazadas por su copia en BG
	jbsr	unlink
	clr.b	(%a1,%d7.w)		| fuera de la lista hasta que entre en pantalla
	jbra	11f
17:	lea	stale,%a0
	clr.b	(%a0,%d7.w)
	lea	drawn,%a0
	adda.w	%d7,%a0
	adda.w	%d7,%a0
	move.w	(%a0),%d5
	jbsr	draw_now
11:	moveq	#1,%d0
	rts

| ------------------------------------------------ tiempo muerto (bucle principal del juego)
| el bloqueo dura una celda; si entra el VBlank mientras, se atiende al terminarla
x_idle:	tst.b	lag			| pasos atrasados: sin esperar al VBlank
	jbeq	5f
	ori.w	#0x0700,%sr
	subq.b	#1,lag
	st	late
	jbra	6f
5:	andi.w	#0xf8ff,%sr
	jsr	0x404			| numeros aleatorios, como el original
	st	idlelock
1:	tst.b	vblpend
	jbne	3f
	jbsr	tile_step
	jbne	1b
	jbsr	fill_step
	jbne	1b
	tst.b	vblpend
	jbne	3f
2:	clr.b	idlelock
	tst.b	vblpend			| entro justo antes de quitar el bloqueo
	jbeq	x_idle
3:	ori.w	#0x0700,%sr
	clr.b	vblpend
	clr.b	idlelock
6:	tst.b	is010
	jbeq	4f
	clr.w	-(%sp)
4:	pea	x_idle(%pc)
	move.w	#0x2000,-(%sp)
	jbra	vbl_go
| dibuja por adelantado celdas de fuera de la pantalla. Z = vuelta completa sin nada
fill_step:
	move.w	fillpos,%d7
	lea	stale,%a0
	adda.w	%d7,%a0
	moveq	#31,%d0
1:	tst.l	(%a0)+
	dbne	%d0,1b
	jbne	2f
	addi.w	#128,%d7
	cmpi.w	#12288,%d7
	jbcs	3f
	moveq	#0,%d7
3:	move.w	%d7,fillpos
	addq.w	#1,fillcnt		| 96 pasos vacios = nada pendiente
	cmpi.w	#96,fillcnt
	jbcs	5f
	clr.w	fillcnt
	moveq	#0,%d0
	rts
2:	subq.l	#4,%a0
4:	tst.b	(%a0)+
	jbeq	4b
	subq.l	#1,%a0
	clr.w	fillcnt
	clr.b	(%a0)
	suba.l	#stale,%a0
	moveq	#0,%d7
	move.w	%a0,%d7
	lea	cdirty,%a0
	tst.b	(%a0,%d7.w)
	jbne	5f
	lea	drawn,%a0
	adda.w	%d7,%a0
	adda.w	%d7,%a0
	move.w	(%a0),%d5
	lea	linked,%a1
	tst.b	(%a1,%d7.w)
	jbne	6f
	jbsr	link
6:	jbsr	draw_now
5:	moveq	#1,%d0
	rts

| d7 = nodo: actualiza listas y dibuja
newcell:
	lea	VRAM+0xC000,%a0
	cmpi.w	#8192,%d7
	jbcs	1f
	lea	VRAM+0xB000-16384,%a0
1:	move.w	%d7,%d0
	add.w	%d0,%d0
	move.w	(%a0,%d0.w),%d5		| entrada nueva
	lea	drawn,%a1
	move.w	(%a1,%d0.w),%d4		| anterior
	cmp.w	%d4,%d5
	jbeq	9f
	move.w	%d5,(%a1,%d0.w)
	move.w	%d4,%d1
	eor.w	%d5,%d1
	andi.w	#0x7ff,%d1
	jbeq	2f
	lea	linked,%a1
	tst.b	(%a1,%d7.w)
	jbeq	3f
	jbsr	unlink
3:	jbsr	link
2:	cmpi.w	#8192,%d7
	jbcc	4f
	move.w	%d4,%d0
	or.w	%d5,%d0
	jbpl	4f
	jbsr	bg_cell
4:	jbra	draw1
9:	rts

link:	st	(%a1,%d7.w)
	lea	head,%a0
	lea	nextn,%a1
	lea	prevn,%a2
	move.w	%d5,%d0
	andi.w	#0x7ff,%d0
	add.w	%d0,%d0
	move.w	%d7,%d1
	add.w	%d1,%d1
	move.w	(%a0,%d0.w),%d2		| antigua cabeza (nodo+1)
	move.w	%d2,(%a1,%d1.w)
	clr.w	(%a2,%d1.w)
	move.w	%d7,%d3
	addq.w	#1,%d3
	move.w	%d3,(%a0,%d0.w)
	tst.w	%d2
	jbeq	1f
	add.w	%d2,%d2
	move.w	%d3,-2(%a2,%d2.w)
1:	rts
unlink:	lea	nextn,%a1
	lea	prevn,%a2
	move.w	%d7,%d1
	add.w	%d1,%d1
	move.w	(%a1,%d1.w),%d2		| siguiente
	move.w	%d7,%d3
	addq.w	#1,%d3
	cmp.w	curnode,%d3
	jbne	4f
	move.w	%d2,curnode
4:	move.w	(%a2,%d1.w),%d3		| previo
	jbne	1f
	lea	head,%a0
	move.w	%d4,%d0
	andi.w	#0x7ff,%d0
	add.w	%d0,%d0
	move.w	%d2,(%a0,%d0.w)
	jbra	2f
1:	move.w	%d3,%d0
	add.w	%d0,%d0
	move.w	%d2,-2(%a1,%d0.w)
2:	tst.w	%d2
	jbeq	3f
	add.w	%d2,%d2
	move.w	%d3,-2(%a2,%d2.w)
3:	lea	linked,%a1
	rts

| dibuja nodo d7 con entrada d5 en GVRAM/TVRAM
draw1:	move.w	%d7,%d0
	lsr.w	#6,%d0			| plano*64+fila
	move.w	%d0,%d1
	andi.w	#0xc0,%d1
	moveq	#63,%d2
	and.w	%d7,%d2
	or.w	%d2,%d1			| plano*64+columna
	lea	visy,%a0
	move.b	(%a0,%d0.w),%d2
	lea	visx,%a0
	and.b	(%a0,%d1.w),%d2
	lea	stale,%a0
	jbne	1f
	st	(%a0,%d7.w)		| fuera de pantalla: se dibujara al entrar
	rts
1:	clr.b	(%a0,%d7.w)
draw_now:
	moveq	#0,%d0
	move.w	%d5,%d0
	andi.w	#0x7ff,%d0
	lsl.l	#5,%d0
	lea	VRAM,%a0
	adda.l	%d0,%a0
	cmpi.w	#8192,%d7
	jbcc	draw_text
	moveq	#0,%d0
	move.w	%d7,%d0
	andi.w	#0x0fc0,%d0
	lsl.l	#7,%d0			| fila*64*128 = fila*8*1024
	move.w	%d7,%d1
	andi.w	#0x3f,%d1
	lsl.w	#4,%d1
	add.w	%d1,%d0
	lea	0xC00000,%a1
	btst	#12,%d7
	jbeq	1f
	lea	0xC80000,%a1
	tst.b	maskm
	jbne	draw_mask
1:	adda.l	%d0,%a1
	move.w	%d5,%d6
	andi.w	#0x7fff,%d6
	cmp.w	memokey,%d6		| mismo bloque que el anterior de este cuadro
	jbne	3f
	movea.l	memoptr,%a0
	jbra	tc_copy
3:	move.w	%d6,memokey
	andi.w	#0x7800,%d6
	addq.w	#1,%d6			| atributos + valido
	movem.l	(%a0),%d0-%d3/%a2-%a5
	move.l	%d0,%d4			| suma de comprobacion -> ranura
	.irp	x,%d1,%d2,%d3,%a2,%a3,%a4,%a5
	add.l	%d4,%d4
	add.l	\x,%d4
	.endr
	add.w	%d6,%d4
	move.l	%d4,%d7
	swap	%d7
	eor.w	%d7,%d4
	move.w	%d4,%d7
	lsr.w	#7,%d7
	eor.w	%d7,%d4
	andi.w	#TCN-1,%d4
	mulu	#TCSIZE,%d4
	lea	TCACHE,%a0
	adda.l	%d4,%a0
	cmp.w	(%a0)+,%d6
	jbne	tc_m2
	.irp	x,%d0,%d1,%d2,%d3,%a2,%a3,%a4,%a5
	cmp.l	(%a0)+,\x
	jbne	tc_miss
	.endr
	move.l	%a0,memoptr
tc_copy:
	.irp	k,0,1024,2048,3072,4096,5120,6144,7168
	movem.l	(%a0)+,%d0-%d3
	movem.l	%d0-%d3,\k(%a1)
	.endr
	rts
tc_miss:
	lea	TCACHE+2,%a0
	adda.l	%d4,%a0
tc_m2:	move.w	%d6,-2(%a0)
	movem.l	%d0-%d3/%a2-%a5,(%a0)
	lea	32(%a0),%a3		| destino de la conversion
	move.l	%a3,memoptr
	move.w	%d5,%d1			| paleta -> 1 KB de tabla
	andi.w	#0x6000,%d1
	lsr.w	#3,%d1
	moveq	#4,%d4
	btst	#12,%d5
	jbeq	3f
	lea	28(%a0),%a0		| volteo vertical
	moveq	#-4,%d4
3:	moveq	#7,%d2
	lea	lut,%a2
	btst	#11,%d5
	jbne	4f
	adda.w	%d1,%a2
5:	.irp	o,0,1,2,3
	moveq	#0,%d0
	move.b	\o(%a0),%d0
	add.w	%d0,%d0
	add.w	%d0,%d0
	move.l	(%a2,%d0.w),(%a3)+
	.endr
	adda.w	%d4,%a0
	dbra	%d2,5b
	movea.l	memoptr,%a0
	jbra	tc_copy
4:	lea	lutf,%a2
	adda.w	%d1,%a2
5:	.irp	o,3,2,1,0
	moveq	#0,%d0
	move.b	\o(%a0),%d0
	add.w	%d0,%d0
	add.w	%d0,%d0
	move.l	(%a2,%d0.w),(%a3)+
	.endr
	adda.w	%d4,%a0
	dbra	%d2,5b
	movea.l	memoptr,%a0
	jbra	tc_copy

| ventana -> pantalla de texto (4 planos)
draw_text:
	move.w	%d7,%d0
	subi.w	#8192,%d0
	move.w	%d0,%d1
	andi.w	#0x3f,%d1		| columna
	lsr.w	#6,%d0			| fila
	cmpi.w	#28,%d0
	jbcc	9f
	moveq	#10,%d2
	ext.l	%d0
	lsl.l	%d2,%d0			| fila*8*128
	add.w	%d1,%d0
	lea	0xE00000,%a1
	adda.l	%d0,%a1
	lea	planes,%a2
	moveq	#4,%d4
	btst	#12,%d5
	jbeq	1f
	lea	28(%a0),%a0
	moveq	#-4,%d4
1:	move.l	#0x20000,%d0
	movea.l	%a1,%a3
	adda.l	%d0,%a3
	movea.l	%a3,%a4
	adda.l	%d0,%a4
	movea.l	%a4,%a5
	adda.l	%d0,%a5
	moveq	#7,%d2
	btst	#11,%d5
	jbne	4f
2:	moveq	#0,%d1
	.irp	o,0,1,2,3
	moveq	#0,%d0
	move.b	\o(%a0),%d0
	add.w	%d0,%d0
	add.w	%d0,%d0
	lsl.l	#2,%d1
	or.l	(%a2,%d0.w),%d1
	.endr
	jbsr	5f
	dbra	%d2,2b
	rts
4:	moveq	#0,%d1
	.irp	o,3,2,1,0
	moveq	#0,%d0
	move.b	\o(%a0),%d0
	rol.b	#4,%d0
	add.w	%d0,%d0
	add.w	%d0,%d0
	lsl.l	#2,%d1
	or.l	(%a2,%d0.w),%d1
	.endr
	jbsr	5f
	dbra	%d2,4b
	rts
5:	move.b	%d1,(%a1)
	lsr.l	#8,%d1
	move.b	%d1,(%a3)
	lsr.l	#8,%d1
	move.b	%d1,(%a4)
	lsr.w	#8,%d1
	move.b	%d1,(%a5)
	lea	128(%a1),%a1
	lea	128(%a3),%a3
	lea	128(%a4),%a4
	lea	128(%a5),%a5
	adda.w	%d4,%a0
9:	rts
| ------------------------------------------------ tiles prioritarios en los BG
| nodo d7, entrada nueva d5, anterior d4
bg_cell:
	movem.l	%d0-%d6/%a0-%a3,-(%sp)
	lea	bgslot,%a0
	lea	bgref,%a1
	lea	BGM0,%a2
	move.w	%d7,%d6
	add.w	%d6,%d6
	adda.w	%d6,%a2			| BGM1 sigue a BGM0: nodo 4096+ cae alli
	tst.w	%d4
	jbpl	2f
| libera el anterior
	cmpi.w	#-1,%d4
	jbeq	2f
	lea	bgcell,%a3
	moveq	#0,%d0
	move.b	(%a3,%d7.w),%d0
	jbne	20f
	subq.w	#1,bgmiss
	jbra	2f
20:
	clr.b	(%a3,%d7.w)
	move.w	%d0,%d1
	add.w	%d1,%d1
	subq.w	#1,(%a1,%d1.w)
	jbne	2f
	lea	bgtile,%a3		| ya nadie lo usa
	move.w	(%a3,%d1.w),%d2
	clr.b	(%a0,%d2.w)
2:	moveq	#0,%d3			| celda vacia
	tst.w	%d5
	jbpl	8f
	move.w	%d5,%d2
	andi.w	#0x7ff,%d2
	moveq	#0,%d0
	move.b	(%a0,%d2.w),%d0
	jbne	5f
| busca un hueco
	moveq	#1,%d0
	lea	2(%a1),%a3
3:	tst.w	(%a3)+
	jbeq	4f
	addq.w	#1,%d0
	cmpi.w	#256,%d0
	jbne	3b
	addq.w	#1,bgmiss
	jbra	8f			| sin huecos: solo se ve en GVRAM
4:	jbsr	bg_steal
	move.b	%d0,(%a0,%d2.w)
	lea	bgtile,%a3
	move.w	%d0,%d1
	add.w	%d1,%d1
	move.w	%d2,(%a3,%d1.w)
	exg	%d0,%d2
	jbsr	bg_upload
	exg	%d0,%d2
5:	move.w	%d0,%d1
	add.w	%d1,%d1
	addq.w	#1,(%a1,%d1.w)
	lea	bgcell,%a3
	move.b	%d0,(%a3,%d7.w)
	move.w	%d5,%d3			| volteos y paleta
	andi.w	#0x1800,%d3
	lsl.w	#3,%d3
	move.w	%d5,%d1
	lsr.w	#5,%d1
	andi.w	#0x300,%d1
	addi.w	#0x100,%d1
	or.w	%d1,%d3
	or.w	%d0,%d3
8:	move.w	%d3,(%a2)
	movem.l	(%sp)+,%d0-%d6/%a0-%a3
	rts
| el tile BG d0 ocupa un patron que podia ser de un sprite
bg_steal:
	movem.l	%d0-%d2/%a0-%a1,-(%sp)
	lsr.w	#2,%d0
	jbeq	9f
	cmp.w	spmin,%d0		| ranuras < spmin reservadas a BG
	jbls	9f
	move.w	spmin,%d1
	move.w	%d0,spmin
	cmp.w	slotrr,%d0
	jbls	1f
	move.w	%d0,slotrr
1:	move.w	%d1,%d2			| invalida ranuras d1..d0-1
	add.w	%d2,%d2
	add.w	%d2,%d2
	lea	slotkey,%a0
	adda.w	%d2,%a0
	move.l	(%a0),%d2
	jbmi	2f
	lea	slotof,%a1
	clr.w	(%a1,%d2.l)
	moveq	#-1,%d2
	move.l	%d2,(%a0)
2:	addq.w	#2,%d1
	cmp.w	%d0,%d1
	jbcs	1b
9:	movem.l	(%sp)+,%d0-%d2/%a0-%a1
	rts
| libera reserva si los tiles altos ya no se usan; enciende/apaga los BG
bg_trim:
	move.w	spmin,%d0
	jbeq	2f
	move.w	%d0,%d1			| tiles d0*4 .. d0*4+3
	lsl.w	#3,%d1
	lea	bgref,%a0
	adda.w	%d1,%a0
	move.l	(%a0),%d1
	or.l	4(%a0),%d1
	jbne	2f
	subq.w	#1,spmin
	jbra	bg_trim
2:	move.w	#0x0219,%d0
	tst.w	bgmiss
	jbeq	3f
	move.w	#0x0200,%d0		| no caben: solo sprites
3:	move.w	%d0,BGSC+8
	rts
| copia el tile d0 a su patron BG
bg_upload:
	movem.l	%d0-%d1/%a0-%a1,-(%sp)
	lea	bgslot,%a0
	moveq	#0,%d1
	move.b	(%a0,%d0.w),%d1
	lsl.w	#5,%d1
	lea	PCG,%a1
	adda.w	%d1,%a1
	andi.l	#0x7ff,%d0
	lsl.l	#5,%d0
	lea	VRAM,%a0
	adda.l	%d0,%a0
	.rept	8
	move.l	(%a0)+,(%a1)+
	.endr
	movem.l	(%sp)+,%d0-%d1/%a0-%a1
	rts

	.include "sound.s"

	.section .bss
bss_start:
	.globl	vblcnt,frame,curline,regs,is010
regs:	.ds.w	32
cram:	.ds.w	64
cramold: .ds.w	3*64			| CRAM, normal, sombra
cramold2: .ds.w	3*64
cramtop: .ds.w	64
vsram:	.ds.w	64
vstop:	.ds.l	1
cmdhi:	.ds.w	1
vaddr:	.ds.w	1
vcode:	.ds.w	1
curline: .ds.w	1
nextline: .ds.w	1
hline:	.ds.w	1
sat1:	.ds.w	1
sat2:	.ds.w	1
sat2line: .ds.w	1
frame:	.ds.w	1
vblcnt:	.ds.w	1
sprleft: .ds.w	1
ylo:	.ds.w	1
yhi:	.ds.w	1
spr_x:	.ds.w	1
spr_y:	.ds.w	1
spr_w:	.ds.w	1
spr_h:	.ds.w	1
spr_a:	.ds.w	1
spr_ct:	.ds.w	1
spr_f:	.ds.w	1
sprprev: .ds.w	1
slotrr:	.ds.w	1
hmode:	.ds.w	1
hstart:	.ds.w	1
timsel:	.ds.w	1
r12top:	.ds.w	1
r12now:	.ds.w	1
pend:	.ds.b	1
inhint:	.ds.b	1
paldirty: .ds.b	1
palhint: .ds.b	1
evdirty: .ds.b	1
redraw:	.ds.b	1
is010:	.ds.b	1
vbusy:	.ds.b	1
skipd:	.ds.b	1
lag:	.ds.b	1
late:	.ds.b	1
	.even
evp:	.ds.l	1
evlist:	.ds.l	1
tqp:	.ds.l	1
tqr:	.ds.l	1
cqp:	.ds.l	1
	.ds.l	1
evbuf0:	.ds.w	4*230
	.ds.l	1
evbuf1:	.ds.w	4*230
evmark:	.ds.l	1
evflag:	.ds.l	1
sprbuf:	.ds.l	256
slotkey: .ds.l	NSLOT
slotst:	.ds.w	NSLOT
slotuse: .ds.w	NSLOT
bgref:	.ds.w	260
bgtile:	.ds.w	260
spmin:	.ds.w	1
bgmiss:	.ds.w	1
keymap:	.ds.b	128
visx:	.ds.b	192			| visy va justo detras
visy:	.ds.b	192
visold:	.ds.b	128
visreg:	.ds.w	12
colall:	.ds.w	66
colnew:	.ds.w	66
curnode: .ds.w	1
starve:	.ds.w	1
fullA:	.ds.w	1
fullB:	.ds.w	1
fillpos: .ds.w	1
fillcnt: .ds.w	1
cpuspd:	.ds.w	1
memokey: .ds.w	1
memoptr: .ds.l	1
vshint:	.ds.b	1
idlelock: .ds.b	1
vblpend: .ds.b	1
slowcpu: .ds.b	1
	.even
hpend:	.ds.l	4
laststamp: .ds.w 1
spr_at:	.ds.w	2
hlead:	.ds.w	1
winhint: .ds.b	1
maskm:	.ds.b	1
blank:	.ds.b	1
shchg:	.ds.b	1
scrpend: .ds.b	1
	.even				| se recorre de 4 en 4 bytes
stale:	.ds.b	12288
	.even
stamp:	.ds.w	2048
head:	.ds.w	2048
tdirty:	.ds.b	2048
bgslot:	.ds.b	2048
bgcell:	.ds.b	8192
tileq:	.ds.w	2048
cellq:	.ds.w	12288
cdirty:	.ds.b	12288
linked:	.ds.b	12288
drawn:	.ds.w	12288
nextn:	.ds.w	12288
prevn:	.ds.w	12288
lut:	.ds.l	1024
lutf:	.ds.l	1024
paltab:	.ds.w	2048
planes:	.ds.l	256
slotof:	.ds.w	32768
	.even
snd_bss:
	.include "sound_bss.s"
	.balign 4
bss_end:
pcmbuf:
