| ================================================= sonido: YM2612 -> YM2151, PCM -> ADPCM
	.equ OPMA,0xE90001
	.equ OPMD,0xE90003
	.equ PCMC,0xE92001
	.equ PPIC,0xE9A005
	.equ DMA3,0xE840C0
	.equ NPCM,12
	.equ PCMTAB,0xEBD74		| ids 2..13 en la tabla del juego

| escribe d7 en el registro d5 del YM2151 (con copia para no repetir)
opw:	move.l	%a0,-(%sp)
	andi.w	#0xff,%d5
	lea	opmsh,%a0
	cmp.b	(%a0,%d5.w),%d7
	jbeq	9f
	move.b	%d7,(%a0,%d5.w)
	jbsr	opraw
9:	movea.l	(%sp)+,%a0
	rts
opraw:	tst.b	OPMD
	jbmi	opraw
	move.b	%d5,OPMA
	nop
	move.b	%d7,OPMD
	rts

| registro global: d0 registro, d4 dato
L_8:	cmpi.b	#0x28,%d0
	jbne	1f
	move.b	%d4,%d7
	andi.w	#0xf7,%d7
	move.w	%d7,%d5
	andi.w	#7,%d5
	cmpi.w	#4,%d5
	jbcs	2f
	subq.w	#1,%d5
2:	andi.w	#0xf0,%d7
	lsr.w	#1,%d7
	or.w	%d5,%d7
	moveq	#8,%d5
	jbsr	opraw
	jbra	9f
1:	cmpi.b	#0x22,%d0
	jbne	9f
	btst	#3,%d4
	jbeq	3f
	moveq	#7,%d7
	and.w	%d4,%d7
	move.l	%a0,-(%sp)
	lea	ym_lfo,%a0
	move.b	(%a0,%d7.w),%d7
	movea.l	(%sp)+,%a0
	moveq	#0x18,%d5
	jbsr	opw
	moveq	#0x19,%d5
	moveq	#0xffffffff,%d7		| PMD 127
	jbsr	opraw
	moveq	#31,%d7			| AMD
	jbsr	opraw
	jbra	9f
3:	moveq	#0x19,%d5
	moveq	#0xffffff80,%d7
	jbsr	opraw
	moveq	#0,%d7
	jbsr	opraw
9:	exg	%d0,%d4
	rts

| registro de canal: d0 registro base, d4 dato, canal en 1D05
L_18:	movem.l	%d1-%d3/%a0,-(%sp)
	moveq	#7,%d1
	and.b	0x1d05(%a6),%d1
	moveq	#0,%d2
	move.b	%d0,%d2
	cmpi.w	#0x90,%d2
	jbcc	1f
	move.w	%d2,%d3			| operadores 30-8F
	lsr.w	#4,%d3
	lea	opmap-3(%pc),%a0
	move.b	(%a0,%d3.w),%d5
	andi.w	#0x0c,%d2
	add.w	%d2,%d2
	or.w	%d2,%d5
	or.w	%d1,%d5
	move.b	%d4,%d7
	jbsr	opw
	jbra	9f
1:	cmpi.w	#0xA4,%d2
	jbeq	fr_hi
	cmpi.w	#0xA0,%d2
	jbeq	fr_lo
	cmpi.w	#0xB0,%d2
	jbeq	2f
	cmpi.w	#0xB4,%d2
	jbne	9f
	move.b	%d4,%d7			| paneo (L/R al reves) + AMS/PMS
	andi.w	#0xc0,%d7
	lsr.w	#6,%d7
	move.b	pantab(%pc,%d7.w),%d7
	lea	ympan,%a0
	move.b	%d7,(%a0,%d1.w)
	moveq	#7,%d7
	and.w	%d4,%d7
	move.b	pmstab(%pc,%d7.w),%d7
	moveq	#0x30,%d3
	and.w	%d4,%d3
	lsr.w	#4,%d3
	or.b	amstab(%pc,%d3.w),%d7
	moveq	#0x38,%d5
	or.w	%d1,%d5
	jbsr	opw
	jbra	3f
2:	lea	ymfb,%a0
	moveq	#0x3f,%d7
	and.w	%d4,%d7
	move.b	%d7,(%a0,%d1.w)
3:	lea	ympan,%a0
	move.b	(%a0,%d1.w),%d7
	lea	ymfb,%a0
	or.b	(%a0,%d1.w),%d7
	moveq	#0x20,%d5
	or.w	%d1,%d5
	jbsr	opw
9:	movem.l	(%sp)+,%d1-%d3/%a0
	exg	%d0,%d4
	rts
opmap:	.byte	0x40,0x60,0x80,0xa0,0xc0,0xe0
pantab:	.byte	0,0x80,0x40,0xc0
pmstab:	.byte	0,0x10,0x10,0x20,0x20,0x30,0x40,0x50
amstab:	.byte	0,0,1,2
	.even
fr_hi:	lea	ymhi,%a0
	move.b	%d4,(%a0,%d1.w)
	jbra	9b
fr_lo:	lea	ymhi,%a0
	moveq	#0,%d3
	move.b	(%a0,%d1.w),%d3
	move.w	%d3,%d2
	andi.w	#7,%d3
	lsl.w	#8,%d3
	move.b	%d4,%d3			| fnum
	jbeq	4f
5:	lsr.w	#3,%d2
	andi.w	#7,%d2
	mulu	#768,%d2
	addi.w	#YMBASE,%d2
6:	cmpi.w	#1024,%d3
	jbcc	7f
	add.w	%d3,%d3
	subi.w	#768,%d2
	jbra	6b
4:	tst.w	%d3
	jbne	5b
	jbra	9b
7:	andi.w	#0x3fe,%d3
	lea	ym_log,%a0
	add.w	(%a0,%d3.w),%d2
	jbpl	8f
	moveq	#0,%d2
8:	cmpi.w	#96*64,%d2
	jbcs	8f
	move.w	#96*64-1,%d2
8:	move.w	%d2,%d7
	lsl.w	#2,%d7
	moveq	#0x30,%d5
	or.w	%d1,%d5
	jbsr	opw
	lsr.w	#6,%d2
	lea	ym_kc,%a0
	move.b	(%a0,%d2.w),%d7
	moveq	#0x28,%d5
	or.w	%d1,%d5
	jbsr	opw
	jbra	9b

L_1f9:	rts				| PSG: el driver solo lo silencia
L_1e40:	move.b	%d0,0x1e31(%a6)		| banco de 32K
	moveq	#0,%d7
	move.b	%d0,%d7
	swap	%d7
	lsr.l	#1,%d7
	subi.l	#0x8000,%d7
	movea.l	%d7,%a4
	rts
L_550:	move.w	%d3,%d2			| HL = H*L
	andi.w	#0xff,%d2
	lsr.w	#8,%d3
	mulu	%d2,%d3
	rts
L_538:	moveq	#0,%d7			| HL/E -> L cociente, H resto
	move.b	%d2,%d7
	jbeq	1f
	andi.l	#0xffff,%d3
	divu	%d7,%d3
	move.b	%d3,%d7
	swap	%d3
	lsl.w	#8,%d3
	move.b	%d7,%d3
	move.b	%d2,%d0
	rts
1:	lsl.w	#8,%d3
	move.b	#0xff,%d3
	rts

| ------------------------------------------------ arranque
x_sound_init:
	movem.l	%d0-%d7/%a0-%a6,-(%sp)
	move.b	#1,PCMC
	moveq	#0,%d5			| OPM en silencio
	moveq	#0,%d7
1:	cmpi.w	#0x60,%d5
	jbcs	2f
	cmpi.w	#0x80,%d5
	jbcc	2f
	moveq	#0x7f,%d7
2:	jbsr	opraw
	lea	opmsh,%a0
	move.b	%d7,(%a0,%d5.w)
	moveq	#0,%d7
	addq.w	#1,%d5
	cmpi.w	#0x100,%d5
	jbne	1b
	moveq	#7,%d3			| teclas fuera
3:	moveq	#8,%d5
	move.b	%d3,%d7
	jbsr	opraw
	dbra	%d3,3b
	moveq	#0x1b,%d5		| CT1=0 (ADPCM 8 MHz), LFO triangular
	moveq	#2,%d7
	jbsr	opw
	moveq	#0x10,%d5		| timer A: 8,34 ms como el original
	moveq	#503/4,%d7
	jbsr	opraw
	moveq	#0x11,%d5
	moveq	#503%4,%d7
	jbsr	opraw
	moveq	#0x14,%d5
	moveq	#0x15,%d7
	jbsr	opraw
	movem.l	(%sp)+,%d0-%d7/%a0-%a6
x_sound_tick:
	rts

| ------------------------------------------------ interrupcion a 120 Hz
x_opm_irq:
	tst.b	sndbusy
	jbne	9f
	st	sndbusy
	move.w	#0x2500,%sr
	movem.l	%d0-%d7/%a0-%a6,-(%sp)
	moveq	#3,%d0
	move.w	%d0,sndloop
1:	moveq	#0x14,%d5
	moveq	#0x15,%d7
	jbsr	opraw
	tst.b	sndinit
	jbeq	2f
	jbsr	snd120
2:	move.w	#0x2700,%sr
	btst	#0,OPMD			| vencio otra vez mientras tanto
	jbeq	3f
	subq.w	#1,sndloop
	jbmi	3f
	move.w	#0x2500,%sr
	jbra	1b
3:	moveq	#0x14,%d5
	moveq	#0x15,%d7
	btst	#0,OPMD
	jbeq	4f
	jbsr	opraw
4:	movem.l	(%sp)+,%d0-%d7/%a0-%a6
	clr.b	sndbusy
9:	rte

snd120:	lea	ZRAM,%a6
	addq.w	#1,sndcnt
	btst	#7,DMA3			| ADPCM terminado
	jbeq	1f
	tst.b	pcmon
	jbeq	1f
	move.b	#1,PCMC
	clr.b	pcmon
1:	move.b	0x1e30(%a6),%d0
	jbeq	4f
	clr.b	0x1e30(%a6)
	cmpi.b	#2,%d0
	jbne	3f
	tst.b	0x1e32(%a6)
	jbne	4f
	move.b	#1,0x1e32(%a6)
	jbsr	L_1e3			| al entrar en modo PCM el original apaga el FM
	jbra	4f
3:	tst.b	0x1e32(%a6)
	jbeq	4f
	clr.b	0x1e32(%a6)
	jbsr	pcm_stop
4:	tst.b	0x1e32(%a6)
	jbne	5f
	jbsr	L_300
	jbra	L_55f
5:	lea	0x1e00(%a6),%a0
	jbsr	pcm_req
	lea	0x1e08(%a6),%a0
pcm_req:
	tst.b	(%a0)
	jbeq	9f
	clr.b	(%a0)
	move.b	4(%a0),%d0
	or.b	5(%a0),%d0
	jbeq	pcm_stop
	lea	PCMTAB,%a1
	moveq	#0,%d1
1:	move.b	1(%a1),%d0
	cmp.b	1(%a0),%d0
	jbne	2f
	move.b	2(%a1),%d0
	cmp.b	2(%a0),%d0
	jbne	2f
	move.b	3(%a1),%d0
	cmp.b	3(%a0),%d0
	jbeq	3f
2:	addq.l	#8,%a1
	addq.w	#1,%d1
	cmpi.w	#NPCM,%d1
	jbne	1b
9:	rts
3:	moveq	#15,%d0
	and.b	6(%a0),%d0
	cmpi.w	#3,%d0
	jbcs	9b
	cmpi.w	#10,%d0
	jbcc	4f
	addi.w	#NPCM,%d1		| version a media amplitud
4:	lsl.w	#3,%d1
	lea	pcmdir,%a1
	adda.w	%d1,%a1
	jbsr	pcm_stop
	lea	DMA3,%a0
	move.b	#0xff,(%a0)
	move.b	#0x80,4(%a0)
	move.b	#0x32,5(%a0)
	move.b	#0x04,6(%a0)
	move.b	#5,0x29(%a0)
	move.b	#5,0x31(%a0)
	move.l	#0xE92003,0x14(%a0)
	move.l	(%a1)+,0x0c(%a0)
	move.w	2(%a1),0x0a(%a0)
	move.b	#0x80,7(%a0)
	move.b	PPIC,%d0
	andi.b	#0xf0,%d0
	ori.b	#0x04,%d0		| 8 MHz/768 = 10,4 kHz, ambos lados
	move.b	%d0,PPIC
	move.b	#2,PCMC
	st	pcmon
	rts
pcm_stop:
	move.b	#1,PCMC
	move.b	#0x10,DMA3+7
	move.b	#0xff,DMA3
	clr.b	pcmon
	rts

| ------------------------------------------------ PCM de 8 bits (8,5 kHz) -> ADPCM MSM6258 (10,4 kHz)
	.equ PCMSTEP,53476		| 8500/10417 en 16.16
pcm_conv:
	lea	pcmdir,%a3
	lea	pcmbuf,%a1
	moveq	#3,%d6			| desplazamiento a 12 bits, -6 dB
1:	lea	PCMTAB,%a2
	moveq	#NPCM-1,%d7
2:	moveq	#0,%d0
	move.b	1(%a2),%d0
	swap	%d0
	lsr.l	#1,%d0
	moveq	#0,%d1
	move.b	2(%a2),%d1
	andi.w	#0x7f,%d1
	lsl.w	#8,%d1
	move.b	3(%a2),%d1
	add.l	%d1,%d0
	movea.l	%d0,%a0			| origen
	moveq	#0,%d1
	move.b	4(%a2),%d1
	lsl.w	#8,%d1
	move.b	5(%a2),%d1
	lea	(%a0,%d1.l),%a4		| fin
	move.l	%a1,(%a3)+
	movem.l	%d6-%d7/%a1-%a3,-(%sp)
	jbsr	enc
	move.l	%a1,%d0
	movem.l	(%sp)+,%d6-%d7/%a1-%a3
	movea.l	%d0,%a1
	sub.l	-4(%a3),%d0
	move.l	%d0,(%a3)+
	addq.l	#8,%a2
	dbra	%d7,2b
	subq.w	#1,%d6
	cmpi.w	#2,%d6
	jbeq	1b
	rts
| a0..a4 -> a1 ; d6 desplazamiento
enc:	moveq	#0,%d2			| prediccion
	moveq	#0,%d3			| indice de paso *2
	moveq	#0,%d4			| fraccion
	moveq	#0,%d7			| mitad de byte
	lea	steps(%pc),%a2
	lea	idxadj(%pc),%a3
1:	move.b	(%a0),%d0
	ext.w	%d0
	asl.w	%d6,%d0
	sub.w	%d2,%d0			| diferencia
	moveq	#0,%d1
	move.w	(%a2,%d3.w),%d5
	tst.w	%d0
	jbpl	2f
	neg.w	%d0
	moveq	#8,%d1
2:	move.w	%d5,-(%sp)
	lsr.w	(%sp)
	lsr.w	(%sp)
	lsr.w	(%sp)
	cmp.w	%d5,%d0
	jbcs	3f
	sub.w	%d5,%d0
	add.w	%d5,(%sp)
	addq.w	#4,%d1
3:	lsr.w	#1,%d5
	cmp.w	%d5,%d0
	jbcs	3f
	sub.w	%d5,%d0
	add.w	%d5,(%sp)
	addq.w	#2,%d1
3:	lsr.w	#1,%d5
	cmp.w	%d5,%d0
	jbcs	3f
	add.w	%d5,(%sp)
	addq.w	#1,%d1
3:	move.w	(%sp)+,%d0
	btst	#3,%d1
	jbeq	4f
	neg.w	%d0
4:	add.w	%d0,%d2
	cmpi.w	#2047,%d2
	jble	5f
	move.w	#2047,%d2
5:	cmpi.w	#-2048,%d2
	jbge	6f
	move.w	#-2048,%d2
6:	moveq	#7,%d0
	and.w	%d1,%d0
	move.b	(%a3,%d0.w),%d0
	ext.w	%d0
	add.w	%d0,%d3
	jbpl	7f
	moveq	#0,%d3
7:	cmpi.w	#96,%d3
	jble	8f
	moveq	#96,%d3
8:	not.b	%d7			| primero el cuarteto bajo
	jbeq	10f
	move.b	%d1,(%a1)
	jbra	11f
10:	lsl.b	#4,%d1
	or.b	%d1,(%a1)+
11:	addi.w	#PCMSTEP,%d4
	jbcc	1b
	addq.l	#1,%a0
	cmpa.l	%a4,%a0
	jbcs	1b
	tst.b	%d7
	jbeq	12f
	addq.l	#1,%a1
12:	rts
idxadj:	.byte	-2,-2,-2,-2,4,8,12,16
steps:	.word	16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157
	.word	173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060
	.word	1166,1282,1411,1552
	.include "zdrv.s"
