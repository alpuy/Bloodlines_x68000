| sector de arranque: carga el programa desde disquete 2HD (IOCS _B_READ)
	.text
start:	bra.w	go
	.ascii	"MD->X68000 loader"
	.even
go:	lea	0x2000.w,%sp
	lea	start(%pc),%a5
	moveq	#0x10,%d1		| _CRTMOD 16: 768x512
	moveq	#0x10,%d0
	trap	#15
	moveq	#0xffffff8e,%d0		| _BOOTINF
	trap	#15
	move.w	#0x9070,%d7
	cmpi.b	#0x90,%d0
	bcs.s	1f
	cmpi.b	#0x93,%d0
	bhi.s	1f
	lsl.w	#8,%d0
	move.b	#0x70,%d0
	move.w	%d0,%d7
1:	lea	m_load(%pc),%a1
	bsr	print
	cmpi.l	#0x200000,0xED0008	| memoria instalada segun SRAM
	bcs	nomem
| tramos: {sectores, destino}
	moveq	#1,%d6			| sector logico (0 = este)
	lea	parts(%pc),%a4
2:	move.w	(%a4)+,%d5
	beq.s	run
	movea.l	(%a4)+,%a3
3:	move.w	%d6,%d0			| cuantos quedan en esta pista
	andi.w	#7,%d0
	moveq	#8,%d4
	sub.w	%d0,%d4
	cmp.w	%d5,%d4
	bls.s	4f
	move.w	%d5,%d4
4:	moveq	#9,%d3			| reintentos
	move.w	%d3,-(%sp)
5:	moveq	#0,%d2
	move.w	%d6,%d2
	lsr.w	#4,%d2			| cilindro
	ori.w	#0x0300,%d2		| 1024 bytes por sector
	swap	%d2
	move.w	%d6,%d0
	lsr.w	#3,%d0
	andi.w	#1,%d0			| cara
	lsl.w	#8,%d0
	move.w	%d6,%d1
	andi.w	#7,%d1
	addq.w	#1,%d1
	or.w	%d1,%d0
	move.w	%d0,%d2
	moveq	#0,%d3
	move.w	%d4,%d3
	moveq	#10,%d1
	lsl.l	%d1,%d3
	moveq	#0,%d1
	move.w	%d7,%d1
	movea.l	%a3,%a1
	moveq	#0x46,%d0
	trap	#15
	andi.l	#0xC0000000,%d0
	beq.s	6f
	subq.w	#1,(%sp)
	bpl.s	5b
	lea	m_err(%pc),%a1
	bra.s	die
6:	addq.l	#2,%sp
	moveq	#0,%d0
	move.w	%d4,%d0
	moveq	#10,%d1
	lsl.l	%d1,%d0
	adda.l	%d0,%a3
	add.w	%d4,%d6
	sub.w	%d4,%d5
	bne.s	3b
	bra.s	2b
nomem:	lea	m_mem(%pc),%a1
die:	bsr.s	print
7:	bra.s	7b
print:	moveq	#0x21,%d0
	trap	#15
	rts
run:	move.w	#0x2700,%sr
	lea	0x1FF000,%sp
	move.b	0xCBC.w,%d7		| tipo de CPU
	moveq	#0,%d6
	tst.b	%d7
	beq.s	8f
	move.l	#0x30313030,%d6
	cmpi.b	#2,%d7
	bcs.s	8f
	moveq	#0,%d0
	.word	0x4e7b,0x0002		| movec d0,cacr: caches fuera (el juego se automodifica)
8:	lea	final(%pc),%a0		| el copiador pisa 0-FFFF: ejecutarlo arriba
	lea	0x1F0000,%a1
	moveq	#(fend-final)/2,%d0
9:	move.w	(%a0)+,(%a1)+
	dbra	%d0,9b
	jmp	0x1F0000
final:	lea	0x180000,%a0
	suba.l	%a1,%a1
	move.w	#0x3fff,%d0
1:	move.l	(%a0)+,(%a1)+
	dbra	%d0,1b
	jmp	0x130000
fend:
	.even
parts:	.word	64
	.long	0x180000
	.word	960
	.long	0x010000
	.word	PORTSEC
	.long	0x130000
	.word	0
m_load:	.byte	26
	.asciz	"\r\n  Loading...\r\n"
m_err:	.asciz	"\r\n  Disk read error.\r\n"
m_mem:	.asciz	"\r\n  This program needs 2 MB of RAM (see SWITCH / memory setting).\r\n"
	.even
