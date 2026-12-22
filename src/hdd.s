| Ejecutable de Human68k (.X, independiente de la posicion): cabecera de 64 bytes,
| este cargador, el programa parcheado (1 MB) y el motor. No vuelve al DOS.
	.text
head:	.ascii	"HU"
	.word	0
	.long	0,0			| direccion base y de entrada
	.long	TOTAL-64,0,0,0		| texto, datos, bss, reubicacion
	.space	64-28
start:	clr.l	-(%sp)
	.word	0xff20			| _SUPER: modo supervisor
	addq.l	#4,%sp
	move.l	%d0,%d6
	lea	m_mem(%pc),%a1
	cmpi.l	#0x200000,0xED0008	| memoria instalada segun SRAM
	bcs.s	fail
	lea	m_hi(%pc),%a1
	lea	start(%pc),%a0
	cmpa.l	#0x1E0000-(TOTAL-64),%a0
	bhi.s	fail
	moveq	#0x10,%d1		| _CRTMOD 16
	moveq	#0x10,%d0
	trap	#15
	lea	m_load(%pc),%a1
	moveq	#0x21,%d0		| _B_PRINT
	trap	#15
	move.w	#0x2700,%sr
	lea	0x1FF000,%sp
	move.b	0xCBC.w,%d7		| tipo de CPU
	moveq	#0,%d6
	tst.b	%d7
	beq.s	1f
	move.l	#0x30313030,%d6
	cmpi.b	#2,%d7
	bcs.s	1f
	moveq	#0,%d0
	.word	0x4e7b,0x0002		| movec d0,cacr: caches fuera (el juego se automodifica)
1:	lea	prog(%pc),%a0
	lea	copy(%pc),%a2		| la copia pisa este codigo: ejecutarla arriba
	lea	0x1F0000,%a1
	moveq	#(cend-copy)/2,%d0
2:	move.w	(%a2)+,(%a1)+
	dbra	%d0,2b
	jmp	0x1F0000
fail:	moveq	#0x21,%d0
	trap	#15
	move.l	%d6,-(%sp)
	.word	0xff20			| de vuelta a modo usuario
	addq.l	#4,%sp
	.word	0xff00			| _EXIT
| a0 origen, siempre por encima de 0: la copia ascendente es segura
copy:	suba.l	%a1,%a1
	move.l	#0x40000,%d0
1:	move.l	(%a0)+,(%a1)+
	subq.l	#1,%d0
	bne.s	1b
	lea	0x130000,%a1		| el motor puede solaparse por cualquier lado
	move.w	#PORTLEN/4,%d0
	cmpa.l	%a1,%a0
	bcs.s	3f
2:	move.l	(%a0)+,(%a1)+
	dbra	%d0,2b
	jmp	0x130000
3:	adda.l	#(PORTLEN/4+1)*4,%a0
	adda.l	#(PORTLEN/4+1)*4,%a1
4:	move.l	-(%a0),-(%a1)
	dbra	%d0,4b
	jmp	0x130000
cend:	.even
m_load:	.byte	26
	.asciz	"\r\n  Loading...\r\n"
m_mem:	.asciz	"\r\nThis program needs 2 MB of RAM (see SWITCH / memory setting).\r\n"
m_hi:	.asciz	"\r\nNot enough free memory: remove drivers or RAM disk.\r\n"
	.balign	4
prog:
