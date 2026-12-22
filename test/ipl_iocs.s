| arranque minimo con IOCS atendido desde Python
	.org 0
	.long	0x2000,0xFF0010
	.space	8
	move.w	#0x2700,%sr
	move.l	#0xFF0100,0xbc.w
1:	cmpi.l	#0x474F474F,0x1ffff8
	bne.s	1b
	clr.l	0x1ffff8
	movea.l	0x1ffffc,%a0
	jmp	(%a0)
	.org 0x100
	movem.l	%d0-%d3/%a1,0x1fffd0
	move.l	#0x494F4353,0x1ffff8
2:	tst.l	0x1ffff8
	bne.s	2b
	move.l	0x1fffd0,%d0
	rte
