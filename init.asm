; ==== код инициализации: лежит в хвосте файла, потом его место занимают переменные ====
start:	di
	lxi h,8000h	; экран (стек живёт в нём, поэтому очистка без CALL)
cs1:	mvi m,0
	inr l
	jnz cs1
	inr h
	jnz cs1
	lxi sp,STACK
	lxi d,lvdata	; чертежи этажей - под табло, в невидимый там план
	lxi h,0A000h+LVROW
	lxi b,LVLEN
cp1:	ldax d
	mov m,a
	inx d
	inr l
	mov a,l
	cpi LVTOP
	jnz cp2
	mvi l,LVROW
	inr h
cp2:	dcx b
	mov a,b
	ora c
	jnz cp1
	mvi a,0C3h
	sta 38h
	lxi h,isr
	shld 39h
	lxi h,OBJ
	lxi d,BSSEND-OBJ
cl0:	mvi m,0
	inx h
	dcx d
	mov a,d
	ora e
	jnz cl0
	mvi a,36h
	out 8
	mvi a,76h
	out 8
	mvi a,0B6h
	out 8
	lxi h,pal0
	shld palp
	mvi a,1
	sta palf
	mvi a,40
	sta rnds
	ei
	call frame
	call hudclr
	call genrows

	jmp title
; рамка и половина "пол" (план A000)
frame:	mvi h,0A0h+X0
fr1:	mvi l,CY-64
	xra a
	cma
	mvi b,64
	call fillz
	inr h
	mov a,h
	cpi 0A0h+X0+COLS
	jnz fr1
; рамка вокруг окна: планы 0 и 1 (цвет 3) в две строки
	mvi h,0E0h+X0
fr2:	mvi a,0FFh
	mvi l,CY+65
	mov m,a
	inr l
	mov m,a
	mvi l,CY-66
	mov m,a
	inr l
	mov m,a
	inr h
	mov a,h
	cpi 0E0h+X0+COLS
	jnz fr2
	lxi h,0E000h+X0*256-256+CY-66
	mvi b,132+1
fr3:	mvi m,3
	inr l
	dcr b
	jnz fr3
	lxi h,0E000h+(X0+COLS)*256+CY-66
	mvi b,132+1
fr4:	mvi m,0C0h
	inr l
	dcr b
	jnz fr4
	ret
;----------------------------------------------------------------------
; построение таблиц масштабаторов (один раз при старте)
; формат: строка экрана, начальный v, 0,0, адреса блоков..., bexit
;----------------------------------------------------------------------
genrows:
	mvi a,2
gr_l:	sta gidx
	mov e,a
	mvi d,0
	lxi h,t_du
	dad d
	dad d
	mov c,m
	inx h
	mov b,m
	mov a,b
	ora a
	rar
	mov b,a
	mov a,c
	rar
	mov c,a		; BC=16/k, шаг v на строку
	lxi h,t_kv
	dad d
	mov a,m
	sta gkv
	lxi h,t_kr
	dad d
	mov a,m
	lxi h,gkv
	sub m
	push psw
	lxi h,t_tab
	dad d
	dad d
	mov e,m
	inx h
	mov d,m
	xchg
	shld gptr
	pop psw
	mov e,a
	mov a,b
	ora a
	rar
	mov h,a
	mov a,c
	rar
	mov l,a		; полшага
	mov a,e
	ora a
gr_1:	jz gr_2
	dad b
	dcr a
	jmp gr_1
gr_2:	xchg		; DE=накопитель v
	lhld gptr
	lda gkv
	mov l,a
	mvi a,CY
	sub l
	push psw
	lhld gptr
	pop psw
	mov m,a
	inx h
	mov m,d
	inx h
	inx h
	inx h
	shld gptr
	lda gkv
	add a
	sta gcnt
	mov a,d
	sta gv
	mvi a,1
	sta grun
gr_3:	lxi h,gcnt
	dcr m
	jz gr_9
	xchg
	dad b
	xchg
	mov a,d
	cpi 32
	jc gr_4
	mvi a,31
gr_4:	lxi h,gv
	cmp m
	jnz gr_5
	lxi h,grun
	inr m
	jmp gr_3
gr_5:	mov l,m
	mov h,a
	sub l		; A=сколько v пройдено
	push h
	call gremit
	pop h
	mov a,h
	sta gv
	mvi a,1
	sta grun
	jmp gr_3
gr_9:	mvi a,1
	call gremit
	mvi a,24	; bexit
	call gremi2
	lda gidx
	inr a
	cpi NK
	jnz gr_l
	ret
gremit:	cpi 1
	jz ge1
	adi 15		; bs s: 9-s -> 24-(15+s)
	jmp gremi2
ge1:	lda grun	; br n: 24-n
gremi2:	push d
	mov e,a
	mvi a,24
	sub e
	add a
	mov e,a
	mvi d,0
	lxi h,blktab
	dad d
	mov e,m
	inx h
	mov d,m
	lhld gptr
	mov m,e
	inx h
	mov m,d
	inx h
	shld gptr
	pop d
	ret
