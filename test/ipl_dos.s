| arranque minimo que simula lo justo de Human68k: modo usuario, DOS _SUPER y _EXIT, IOCS
	.org 0
	.long	0x2000,0xFF0010
	.space	8
	move.w	#0x2700,%sr
	move.l	#0xFF0100,0xbc.w	| trap 15
	move.l	#0xFF0200,0x2c.w	| linea F
1:	cmpi.l	#0x474F474F,0x1ffff8
	bne.s	1b
	clr.l	0x1ffff8
	movea.l	0x1ffffc,%a0
	lea	0x3000.w,%a1
	move.l	%a1,%usp
	lea	0x2000.w,%sp
	move.w	#0,-(%sp)
	move.w	2(%sp),%d0
	move.l	%a0,-(%sp)
	move.w	#0x0700,-(%sp)		| usuario, sin interrupciones (aqui no hay manejadores)
	rte
	.org 0x100
	movem.l	%d0-%d3/%a1,0x1fffd0
	move.l	#0x494F4353,0x1ffff8
2:	tst.l	0x1ffff8
	bne.s	2b
	move.l	0x1fffd0,%d0
	rte
	.org 0x200
	move.l	%a0,-(%sp)
	movea.l	6(%sp),%a0
	cmpi.w	#0xff20,(%a0)
	bne.s	5f
	addq.l	#2,%a0
	btst	#5,4(%sp)		| ya en supervisor: volver a usuario
	bne.s	4f
	move.l	%sp,%d0
	addi.l	#10,%d0
	move.l	%a0,0x1fff00
	movea.l	(%sp),%a0
	move.l	%a0,0x1fff04
	move.l	%usp,%a0
	movea.l	%a0,%sp
	movea.l	0x1fff04,%a0
	move.l	0x1fff00,-(%sp)
	rts
4:	move.l	%a0,0x1fff00
	movea.l	(%sp)+,%a0
	addq.l	#6,%sp
	move.l	%sp,%usp
	movea.l	(%sp),%sp
	move.l	0x1fff00,-(%sp)
	move.w	#0x0700,-(%sp)		| usuario, sin interrupciones (aqui no hay manejadores)
	rte
5:	move.w	(%a0),0x1fff08
6:	bra.s	6b
