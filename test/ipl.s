| arranque minimo: espera a que la prueba cargue el programa
	.org 0
	.long	0x2000,0xFF0010
	.space	8
	move.w	#0x2700,%sr
1:	cmpi.l	#0x474F474F,0x1ffff8
	bne.s	1b
	movea.l	0x1ffffc,%a0
	jmp	(%a0)
