;======================================================================
; РЕЙКАСТЕР
; Поле 192x128, два изменяемых битплана + "бесплатные" пол/потолок:
;  план 0E000h,0C000h - текстура (0 = прозрачно, видны пол/потолок)
;  план 0A000h        - статичен: 1 в нижней половине (пол)
;  план 08000h        - набор цветов столбца: камень / дерево и люди
;======================================================================
castall:
	lda py+1
	adi MAPPG
	mov h,a
	lda px+1
	mov l,a
	shld ca_map+1
	lda px
	sta tfy_a+1
	lda py
	sta tfx_a+1
	mvi a,0FFh
	sta ca_q+1
	lxi h,t_ang
	shld ca_ap
	lxi h,t_cof
	shld ca_cp
	xra a
	sta ray
ca_lp:
	lhld ca_ap
	mov e,m
	inx h
	mov d,m
	inx h
	shld ca_ap
	lhld pang
	dad d
	mov a,h
	ani 3
	mov e,l
ca_q:	cpi 0FFh
	cnz setq
	mov a,e
ca_odd:	xri 0
	mov e,a
	cma
	sta ca_tmp
	mvi d,t_dlo/256
	ldax d
	sta ca_yl+1
	mov c,a
	inr d
	ldax d
	sta ca_yh+1
	mov b,a
	inr d
	ldax d
	sta hx_s+1
ca_cy:	mvi a,0
	call muld
	push h
	lda ca_tmp
	mov e,a
	mvi d,t_dlo/256
	ldax d
	sta ca_xl+1
	mov c,a
	inr d
	ldax d
	sta ca_xh+1
	mov b,a
	inr d
	ldax d
	sta hy_s+1
ca_cx:	mvi a,0
	call muld
	pop d
ca_map:	lxi b,0
; обход сетки (DDA): HL - дальность до следующей вертикали, DE - до горизонтали
ca_loop:
	mov a,l
	sub e
	mov a,h
	sbb d
	jnc ca_y
ca_xop:	inr c
	ldax b
	ora a
	jnz hitx
ca_xc:	mov a,l
ca_xl:	adi 0
	mov l,a
	mov a,h
ca_xh:	aci 0
	mov h,a
	jmp ca_loop
ca_y:
ca_yop:	inr b
	ldax b
	ora a
	jnz hity
ca_yc:	mov a,e
ca_yl:	adi 0
	mov e,a
	mov a,d
ca_yh:	aci 0
	mov d,a
	jmp ca_loop

hitx:	cpi 40h
	jnc doorx
	mov e,a
	ani 20h
	cz seen
	mov a,e
	rlc
	rlc
	rlc
	rlc
	ani 0F0h
	mov d,a
	mov e,c
	push d
hx_s:	mvi e,0
	call mulu
	call tfx
	pop d
	jmp hitdone
hity:	xchg
	cpi 40h
	jnc doory
	mov e,a
	ani 20h
	cz seen
	mov a,e
	rlc
	rlc
	rlc
	rlc
	ani 0F0h
	ori 8
	mov d,a
	mov a,b
	ori 80h
	mov e,a
	push d
hy_s:	mvi e,0
	call mulu
	call tfy
	pop d
; A=u, D=текстура, E=грань, HL=дальность
hitdone:
	sta tu
	xchg
	shld tf
	lda ray
	adi 32
	mov l,a
	mvi h,VARPG
	lda tu
	mov m,a
	mov a,l
	adi 32
	mov l,a
	lda tf+1
	mov m,a
	mov a,l
	adi 32
	mov l,a
	lda tf
	mov m,a
	lhld ca_cp
	mov b,m
	inx h
	shld ca_cp
	call hgt
	mov b,a
	mvi h,VARPG
	lda ray
	mov l,a
	mov m,b
	inr a
	sta ray
	cpi COLS+1
	jnz ca_lp
	ret

; дальность DE (8.8), B - поправка -> A индекс высоты (через логарифмы)
hgt:	mov a,d
	ora a
	jz hg_a
	cpi 4
	jc hg_b
	mov a,e
	rlc
	rlc
	ani 3
	mov e,a
	mov a,d
	add a
	add a
	add e
	mov l,a
	mvi h,t_lc/256
	mov a,m
	sub b
	mov l,a
	mvi h,t_hc/256
	mov a,m
	ret
hg_b:	rrc
	rrc
	mov d,a
	mov a,e
	rrc
	rrc
	ani 3Fh
	ora d
	mov l,a
	mvi h,t_lb/256
	mov a,m
	sub b
	mov l,a
	mvi h,t_hb/256
	mov a,m
	ret
hg_a:	mov l,e
	mvi h,t_la/256
	mov a,m
	sub b
	mov l,a
	mvi h,t_ha/256
	mov a,m
	ret

; координата вдоль стены -> u, растущая слева направо
tfx:	xri 0
tfx_a:	adi 0
tfx_f:	xri 0
	ret
tfy:	xri 0
tfy_a:	adi 0
tfy_f:	xri 0
	ret

; смена квадранта луча: перенастройка кода DDA. E сохраняется
setq:	sta ca_q+1
	rrc
	sbb a
	sta ca_odd+1
	lda ca_q+1
	inr a
	ani 2
	mvi b,0Ch
	mvi c,0
	lda px
	jnz sq1
	cma
	jmp sq2
sq1:	mvi b,0Dh
	mvi c,0FFh
sq2:	sta ca_cx+1
	mov a,b
	sta ca_xop
	mov a,c
	sta tfx_f+1
	sta tfy+1
	lda ca_q+1
	ani 2
	mvi b,4
	mvi c,0
	lda py
	jnz sq3
	cma
	jmp sq4
sq3:	mvi b,5
	mvi c,0FFh
sq4:	sta ca_cy+1
	mov a,b
	sta ca_yop
	mov a,c
	sta tfx+1
	cma
	sta tfy_f+1
	ret

; HL = A*B + (A*C>>8)
muld:	mov e,a
	sub c
	jnc md1
	cma
	inr a
md1:	mov l,a
	mvi h,t_sqh/256
	mov d,m
	mov a,e
	add c
	mov l,a
	jnc md2
	inr h
md2:	mov a,m
	sub d
	mov l,a
	mvi h,0
	mov d,h
	mov a,b
	cpi 8
	jnc md4
md3:	dad d
	dcr a
	jnz md3
	ret
md4:	ani 7
	jz md6
md5:	dad d
	dcr a
	jnz md5
md6:	xchg
	dad h
	dad h
	dad h
	xchg
	mov a,b
	rrc
	rrc
	rrc
	ani 1Fh
	jmp md3

; A = мл.байт(H*E) + (L*E>>8); HL,DE сохраняются
mulu:	mov b,h
	mov a,l
	sub e
	jnc mu1
	cma
	inr a
mu1:	mov c,a
	push h
	mov a,l
	add e
	mvi h,t_sqh/256
	jnc mu2
	inr h
mu2:	mov l,a
	mov a,m
	mvi h,t_sqh/256
	mov l,c
	sub m
	inr b
mu3:	dcr b
	jz mu4
	add e
	jmp mu3
mu4:	pop h
	ret

; A = A*E>>8 (портит HL,C)
mulh:	mov l,a
	sub e
	jnc mh1
	cma
	inr a
mh1:	mov c,a
	mov a,l
	add e
	mvi h,t_sqh/256
	jnc mh2
	inr h
mh2:	mov l,a
	mov a,m
	mvi h,t_sqh/256
	mov l,c
	sub m
	rnc
	xra a
	ret

; двери: полотно утоплено на полклетки и уезжает вбок
doorx:	sta dcell
	push h
	push d
	push b
	lda ca_xh+1
	ora a
	rar
	mov b,a
	lda ca_xl+1
	rar
	mov c,a
	dad b
	mov a,l
	sub e
	mov a,h
	sbb d
	jnc dx_miss
	lda hx_s+1
	mov e,a
	call mulu
	call tfx
	call doorop
	jc dx_miss
	sta tu
	pop b
	pop d
	pop d
	mov a,c
	ori 20h
	mov e,a
dooend:	lda dcell
	ani 20h
	cz seen
	push h
	call doorptr
	lxi b,DRLCK-DROPN
	dad b
	mov a,m
	pop h
	mvi d,50h
	ora a
	jz de1
	mvi d,58h
de1:	lda tu
	jmp hitdone
dx_miss:
	pop b
	pop d
	pop h
	jmp ca_xc
doory:	sta dcell
	push h		; HL=до горизонтали, DE=до вертикали
	push d
	push b
	lda ca_yh+1
	ora a
	rar
	mov b,a
	lda ca_yl+1
	rar
	mov c,a
	dad b
	mov a,l
	sub e
	mov a,h
	sbb d
	jnc dy_miss
	lda hy_s+1
	mov e,a
	call mulu
	call tfy
	call doorop
	jc dy_miss
	sta tu
	pop b
	pop d
	pop d
	mov a,b
	ori 0A0h
	mov e,a
	jmp dooend
dy_miss:
	pop b
	pop d
	pop h
	xchg
	jmp ca_yc
; A=u -> A=u-открытие, CY если проём
doorop:	mov e,a
	push h
	call doorptr
	mov a,e
	sub m
	pop h
	ret
doorptr:
	lda dcell
	ani 0Fh
	mov c,a
	mvi b,0
	lxi h,DROPN
	dad b
	ret

;======================================================================
; ОТРИСОВКА СТОЛБЦОВ
;======================================================================
drawall:
; ничего не изменилось - не рисуем вовсе (контрольная сумма видимых спрайтов)
	lda nvis
	mov b,a
	mvi c,0
	lxi h,VSPG*256
	ora a
	jz dw2
	rlc
	rlc
	rlc
	rlc
	mov b,a
dw1:	mov a,c
	rlc
	add m
	mov c,a
	inr l
	dcr b
	jnz dw1
dw2:	lxi h,oldsum
	mov a,m
	mov m,c
	cmp c
	lda flash
	inx h
	mov b,m
	mov m,a
	jnz dw3
	ora b
	jnz dw3
	lda still
	ora a
	rnz
dw3:	lxi h,-2
	dad sp
	shld bexit+1
	xra a
	sta col
	mvi a,0E0h+X0
	sta wh1+2
	mvi a,0C0h+X0
	sta wh2+2
	mvi a,80h+X0
	sta ch3
	lxi h,VARPG*256
	shld colp
da_lp:	lda still		; игрок стоит: перерисовываем только столбцы со спрайтами
	ora a
	jz da_dr
	lhld colp
	mvi a,224
	add l
	mov l,a
	mov a,m
	ora a
	jnz da_dr
	mov a,l
	sui 64
	mov l,a
	mov a,m
	ani 7Fh
	jz da_dr
	xra a
	sta wtouch
	jmp da_sk
da_dr:	call wallcol
da_sk:	lda nvis
	ora a
	jz da_ns
	mov b,a
	lxi h,VSORT
da_s:	push h
	push b
	mov a,m
	call sprcol
	pop b
	pop h
	inx h
	dcr b
	jnz da_s
da_ns:	lda col
	sui GUNC-X0
	jc da_ng
	cpi 4
	jnc da_ng
	mov c,a
	lda gunon
	ora a
	jz da_ng
	lda wtouch
	cpi 25
	jc da_g2
	push b
	call gundraw
	pop b
da_g2:	lda flash
	ora a
	jz da_ng
	mov a,c
	dcr a
	cpi 2
	cc drflash
da_ng:	lxi h,wh1+2
	inr m
	lxi h,wh2+2
	inr m
	lxi h,ch3
	inr m
	lxi h,colp
	inr m
	lxi h,col
	inr m
	mov a,m
	cpi COLS
	jnz da_lp
	ret
gundraw:
	lxi h,guntab
	mvi b,0
	dad b
	dad b
	mov e,m
	inx h
	mov d,m
	xchg
	pchl
guntab:	dw gun0,gun1,gun2,gun3
; A=0/1 - половина вспышки
drflash:
	mov b,a
	lxi d,flashd
	ora a
	jz df1
	lxi d,flashd+14
df1:	mvi a,GUNC+1
	add b
	mov b,a
	mvi c,3
	mvi a,0E0h
df2:	push psw
	push d
	add b
	mov h,a
	mvi l,CY-64+38
df3:	ldax d
	ora m
	mov m,a
	inx d
	inr l
	mov a,l
	cpi CY-64+52
	jnz df3
	pop d
	pop psw
	sui 20h
	dcr c
	jz df4
	cpi 0A0h
	jnz df2
	mvi a,80h
	jmp df2
df4:	mvi h,VARPG
	lda col
	adi 128
	mov l,a
	mvi m,64
	adi 32
	mov l,a
	mvi m,0
	ret

wallcol:
	lhld colp
	mov b,m		; K[i]
	inr l
	mov c,m		; K[i+1]
	mov a,l
	adi 95
	mov l,a
	mov a,m
	inr l
	cmp m
	mov a,l
	jnz w_ne
	sui 32
	mov l,a
	mov a,m
	dcr l
	cmp m
	jnz w_ne2
; оба луча попали в одну грань: середину интерполируем
	sta wt
	mov a,l
	sui 32
	mov l,a
	mov e,m
	inr l
	mov a,m
	sub e
	jp w1
	xra a
w1:	ora a
	rar
	add e
	xra e
	ani 0F0h
	mvi d,0
	jnz w2
	mvi d,4
w2:	mov a,b
	add c
	inr a
	ora a
	rar
	mov c,a
	jmp w_go
w_ne:	sui 33
	mov l,a
w_ne2:	mov a,m
	sta wt
	mov a,l
	sui 32
	mov l,a
	mov e,m
	mov c,b
	mov a,b
	mvi d,4
	cpi 40
	jnc w_go
	mvi d,0
; B=высота слева, C=справа, D=вариант, E=u
w_go:	mov a,e
	rrc
	rrc
	rrc
	rrc
	ani 0Fh
	mov e,a
	xchg
	shld w_uv+1
; упорядочить высоты
	mov a,c
	cmp b
	mvi e,0Fh
	jnc w5
	mov a,b
	mov b,c
	mov c,a
	mvi e,0F0h
w5:	mov a,e
	sta wm
	lhld colp
	mov a,l
	adi 192
	mov l,a
	mov m,c		; z-буфер
	mov a,b
	sta w_ix+1
	mov a,c
	cpi 65
	jc w6
	mvi c,64
w6:	mov a,b
	cpi 65
	jc w7
	mvi b,64
; план 8000: набор цветов нужен только там, где стена
w7:	lda wt
	ani 80h
	mov d,a
	mov a,l
	sui 32
	mov l,a
	mov a,m
	xra d
	jm w_p3
	cmp c
	jc w_p3
	mov a,l
	sui 32
	mov l,a		; трогали ли область пистолета
	mov a,c
	cmp m
	jnc w9
	mov a,m
	jmp w9
w_p3:	mov a,d
	ral
	mvi a,64
	jc w_p4
	mov a,c
	adi 6
	cpi 65
	jc w_p4
	mvi a,64
w_p4:	mov e,a
	ora d
	mov m,a
	mov a,d
	ral
	sbb a
	mov d,a
	lda ch3
	mov h,a
	mvi a,CY
	sub e
	mov l,a
	push b
	mov b,e
	mov a,d
	call fillz
	call fillz
	pop b
	mvi a,64
w9:	sta wtouch
	mov h,b
	mov l,c
	shld wkx	; wkx, wkn
; тело столбца
w_ix:	lxi d,0
	lxi h,t_tab
	dad d
	dad d
	mov e,m
	inx h
	mov d,m
	xchg
	mov c,m
	inx h
	mov b,m
	inx h
	inx h
	inx h
	shld wsp1+1
	shld wsp2+1
	mov a,c
	sta wh1+1
	sta wh2+1
w_uv:	lxi d,0
	lda wt
	ani 7Fh
	add d
	adi t_desc-t_desc/256*256
	mov l,a
	mvi h,t_desc/256
	mov a,m
	add e
	sta wd1+2
	inr l
	mov a,m
	add b
	sta wd1+1
	inr l
	mov a,m
	add e
	sta wd2+2
	inr l
	mov a,m
	add b
	sta wd2+1
	lxi h,wp2
	shld bexj+1
wd1:	lxi d,0
wh1:	lxi h,0
wsp1:	lxi sp,0
	ret
wp2:	lxi h,wp3
	shld bexj+1
wd2:	lxi d,0
wh2:	lxi h,0
wsp2:	lxi sp,0
	ret
wp3:
; уголки: более высокая половина столбца
	lhld wkx
	mov a,l
	sub h
	jz w_ed
	mov b,a		; число строк
	lhld wd1+1
	xchg
	lda wh1+2
	push b
	call edge
	pop b
	lhld wd2+1
	xchg
	lda wh2+2
	call edge
w_ed:
; стереть то, что осталось от прошлого кадра
	lda wkx
	mov c,a
	lhld colp
	mov a,l
	adi 128
	mov l,a
	mov a,m
	mov m,c
	mov e,a
	sub c
	rc
	rz
	mov b,a
	mvi a,CY
	sub e
	mov l,a
	mvi a,CY
	add c
	push psw
	lda wh1+2
	mov h,a
	push h
	xra a
	call fillz
	pop h
	lda wh2+2
	mov h,a
	xra a
	call fillz
	pop psw
	mov l,a
	push h
	xra a
	call fillz
	pop h
	lda wh1+2
	mov h,a
	xra a
	jmp fillz
edge:	mov h,a
	mov a,e
	ani 0E0h
	mov e,a
	lda wkx
	mov c,a
	mvi a,CY
	sub c
	mov l,a
	lda wm
	mov c,a
	ldax d
	ana c
	push b
ed1:	mov m,a
	inr l
	dcr b
	jnz ed1
	pop b
	lda wkn
	adi CY
	mov l,a
	mov a,e
	ori 1Fh
	mov e,a
	ldax d
	ana c
ed2:	mov m,a
	inr l
	dcr b
	jnz ed2
	ret

; HL - адрес, A - байт, B - число строк 1..64. B сохраняется
fillz:	mov c,a
	mvi a,64
	sub b
	add a
	mov e,a
	mvi d,fst/256
	push d
	mov a,c
	ret

;======================================================================
; СПРАЙТЫ
;======================================================================
; столбец спрайта A в текущей колонке
sprcol:	mov e,a
	rlc
	rlc
	rlc
	rlc
	mov l,a
	mvi h,VSPG
	mov a,e
	mov b,m		; индекс высоты
	mov a,l
	adi 5
	mov l,a
	lda col
	cmp m
	rc
	inr l
	mov e,m
	inr l
	mov d,m		; DE=u
	mov a,d
	cpi 16
	jc sc0
	ora a
	rp		; спрайт кончился
sc0:	push b
	push h
	inr l
	mov c,m
	inr l
	mov a,b
	mov b,m
	cpi 60
	mov a,d
	xchg
	jc sc0a
	dad b		; вблизи - один столбец спрайта на байт экрана
	dcx h
	mov a,h
	inx h
	sta ul
	sta ur
	jmp sc0b
sc0a:	sta ul
	dad b
	mov a,h
	sta ur
sc0b:	dad b
	xchg
	pop h
	mov m,d
	dcr l
	mov m,e
	pop b
	mov d,h
	mov e,l		; DE -> +6
	mvi h,VARPG
	lda col
	adi 192
	mov l,a
	mov a,m
	cmp b
	rnc		; закрыт стеной
	mov a,l
	sui 32
	mov l,a
	mov a,m
	cpi 0C0h	; в "деревянном" столбце план 8000 уже зажжён целиком
	jz sc0c
	mvi m,0
sc0c:	sta sp3
	mov a,e
	adi 7
	mov e,a
	ldax d		; +13 видимая полувысота
	mov b,a
	mov a,l
	sui 32
	mov l,a
	mov a,m
	cmp b
	jnc sc1
	mov m,b
sc1:	lxi h,wtouch
	mov a,m
	cmp b
	jnc sc2
	mov m,b
sc2:	mov a,e
	sui 10
	mov e,a
	ldax d
	mov l,a
	inr e
	ldax d
	mov h,a
	shld sfr
	mov a,e
	adi 6
	mov e,a
	ldax d
	mov c,a		; отражение
	inr e
	ldax d
	sta sd_vl+1
	lda ul
	cpi 16
	jnc sc3
	xra c
sc3:	sta ul
	mov b,a
	lda ur
	cpi 16
	jnc sc4
	xra c
sc4:	sta ur
	cmp b
	jnz sc5
	cpi 16
	rnc
	mvi b,0FFh
	jmp sprdraw
sc5:	mov a,b
	mvi b,0F0h
	cpi 16
	cc sprdraw
	lda ur
	mvi b,0Fh
	cpi 16
	rnc
; A=столбец спрайта, B=маска
sprdraw:
	add a
	mov e,a
	mvi d,0
	lhld sfr
	dad d
	mov e,m
	inx h
	mov d,m
	mov a,b
	sta sd_or+1
	lda wh1+2
	sta so_h0+1
	sta sf_h0+1
	lda wh2+2
	sta so_h1+1
	sta sf_h1+1
	lda ch3
	sta so_h3+1
	sta sf_h3+1
	lda sd_vl+1
	mov l,a
	mvi h,VRPG
	mov b,m
; «пост»: пары (верхняя граница, цвет)
sd_l:	ldax d
	cpi 0FFh
	rz
	inx d
sd_vl:	adi 0
	mov l,a
	mvi h,VRPG
	mov c,m
	ldax d
	inx d
	ora a
	jz sd_n
	mov h,a
	mov a,c
	sub b
	jz sd_n
	push d
	push b
	mov d,a		; D - строк, H - цвет, B - нижняя строка
	lda sd_or+1
	inr a
	jz sd_ff
; половина байта: OR/AND-блоки до 31 строки; маски и входы готовим один раз
	dcr a
	mov e,a
	mov a,h
	ani 1
	mov a,e
	mvi l,0
	jnz so3
	cma
	mvi l,125
so3:	sta so_m0+1
	mov a,l
	sta so_o0+1
	mov a,h
	ani 2
	mov a,e
	mvi l,0
	jnz so4
	cma
	mvi l,125
so4:	sta so_m1+1
	mov a,l
	sta so_o1+1
so1:	mov a,d
	cpi 32
	jc so2
	mvi a,31
so2:	mov e,a
	mov a,d
	sub e
	mov d,a
	mov a,e
	add a
	add a
	cma
	adi 125
	sta so_c3+1
	mov e,a
so_o0:	adi 0
	sta so_c0+1
	mov a,e
so_o1:	adi 0
	sta so_c1+1
	mov c,b
so_h0:	mvi h,0
	mov l,c
so_m0:	mvi b,0
so_c0:	call orblk
so_h1:	mvi h,0
	mov l,c
so_m1:	mvi b,0
so_c1:	call orblk
	lda sp3
	cpi 0C0h
	jz so6
so_h3:	mvi h,0
	mov l,c
sd_or:	mvi b,0
so_c3:	call orblk
so6:	mov b,l
	mov a,d
	ora a
	jnz so1
	jmp sd_n1
; целый байт: блоки записи
sd_ff:	mov a,h
	rar
	sbb a
	mov e,a
	mov a,h
	rar
	rar
	sbb a
	mov c,a
sf1:	mov a,d
	cpi 65
	jc sf2
	mvi a,64
sf2:	mov h,a
	mov a,d
	sub h
	mov d,a
	mvi a,64
	sub h
	add a
	sta sf_c0+1
	sta sf_c1+1
	sta sf_c3+1
	mov a,e
sf_h0:	mvi h,0
	mov l,b
sf_c0:	call fst
	mov a,c
sf_h1:	mvi h,0
	mov l,b
sf_c1:	call fst
	lda sp3
	cpi 0C0h
	jz sf3
	mvi a,0FFh
sf_h3:	mvi h,0
	mov l,b
sf_c3:	call fst
sf3:	mov b,l
	mov a,d
	ora a
	jnz sf1
sd_n1:	pop b
	pop d
sd_n:	mov b,c
	jmp sd_l

;----------------------------------------------------------------------
; проекция объектов на экран
;----------------------------------------------------------------------
project:
	xra a
	sta nvis
	lxi h,VARPG*256+224
	mvi b,COLS
pj_0:	mov a,m
	ani 1
	add a
	mov m,a
	inr l
	dcr b
	jnz pj_0
	; синус и косинус взгляда
	lhld pang
	call sincos
	lxi h,OBJ
	mvi b,MAXOBJ
pj_l:	mov a,m
	ora a
	jz pj_n
	jm pj_n
	push b
	push h
	call projone
	pop h
	pop b
pj_n:	lxi d,OBJSZ
	dad d
	dcr b
	jnz pj_l
	ret

; HL=угол -> vsin,ssin,vcos,scos (модуль, знак 0/FF)
sincos:	mov a,h
	ani 3
	mov b,a
	rrc
	sbb a
	xra l
	mov e,a
	mvi d,t_sin/256
	ldax d
	sta vsin
	mov a,e
	cma
	mov e,a
	ldax d
	sta vcos
	mov a,b
	ani 2
	jz sn_1
	mvi a,0FFh
sn_1:	sta ssin
	mov a,b
	inr a
	ani 2
	jz sn_2
	mvi a,0FFh
sn_2:	sta scos
	ret

; |HL| -> HL, A=знак
abshl:	mov a,h
	ral
	sbb a
	rz
	mov a,l
	cma
	mov l,a
	mov a,h
	cma
	mov h,a
	inx h
	mvi a,0FFh
	ret
; HL += B*E>>8 со знаком A   (портит всё, кроме D)
smac:	push psw
	push h
	mov a,b
	call mulh
	pop h
	mov c,a
	pop psw
	ora a
	jnz sm1
	mov b,a
	dad b
	ret
sm1:	mov a,l
	sub c
	mov l,a
	rnc
	dcr h
	ret

projone:
	shld pj_o
; быстрый отказ: оба слагаемых dx*cos и dy*sin отрицательны - объект сзади
	inx h
	inx h
	lda px+1
	mov b,a
	mov a,m
	sub b
	jz pj_00
	ral
	sbb a
	mov c,a
	lda scos
	xra c
	jz pj_00
	inx h
	inx h
	lda py+1
	mov b,a
	mov a,m
	sub b
	jz pj_00
	ral
	sbb a
	mov c,a
	lda ssin
	xra c
	rnz
pj_00:	lhld pj_o
	inx h
	mov e,m
	inx h
	mov d,m
	inx h
	push h
	lxi h,px
	call subxy	; HL = объект - игрок
	call abshl
	sta sgx
	shld adx
	pop h
	mov e,m
	inx h
	mov d,m
	lxi h,py
	call subxy
	call abshl
	sta sgy
	xchg		; DE=|dy|
	lhld adx
	mvi c,0
pj_1:	mov a,h
	ora d
	jz pj_2
	mov a,h
	rar
	mov h,a
	mov a,l
	rar
	mov l,a
	mov a,d
	ora a
	rar
	mov d,a
	mov a,e
	rar
	mov e,a
	inr c
	jmp pj_1
pj_2:	mov a,c
	sta psh
	mov a,l
	sta pax
	mov a,e
	sta pay
; tz = dx*cos + dy*sin
	lxi h,0
	lda vcos
	mov e,a
	lda pax
	mov b,a
	lda sgx
	mov c,a
	lda scos
	xra c
	call smac
	lda vsin
	mov e,a
	lda pay
	mov b,a
	lda sgy
	mov c,a
	lda ssin
	xra c
	call smac
	mov a,h
	ora a
	rm
	jnz pj_3
	mov a,l
	cpi 6
	rc
pj_3:	push h
; tx = dy*cos - dx*sin
	lxi h,0
	lda vcos
	mov e,a
	lda pay
	mov b,a
	lda sgy
	mov c,a
	lda scos
	xra c
	call smac
	lda vsin
	mov e,a
	lda pax
	mov b,a
	lda sgx
	mov c,a
	lda ssin
	xra c
	cma
	call smac
	call abshl
	sta sgtx
	pop d		; DE=tz HL=|tx|
	lda psh
	mov c,a
pj_4:	mov a,h
	ora d
	jz pj_5
	mov a,h
	ora a
	rar
	mov h,a
	mov a,l
	rar
	mov l,a
	mov a,d
	ora a
	rar
	mov d,a
	mov a,e
	rar
	mov e,a
	inr c
	jmp pj_4
pj_5:	mov a,l
	rar
	cmp e
	rnc		; далеко в стороне
	push h
	push d
	mov l,e
	mvi h,0
pj_6:	dcr c
	jm pj_7
	dad h
	jmp pj_6
pj_7:	mov a,h
	ora a
	jnz pj_8
	mov a,l
	cpi 60h
	jnc pj_8
	pop d
	pop h
	ret
pj_8:	xchg
	mvi b,0
	call hgt
	sta pidx
	mov e,a
	mvi d,0
	lxi h,t_kr
	dad d
	mov a,m
	sta pk
	lxi h,t_kv
	dad d
	mov a,m
	sta pkv
	pop d
	pop h
; q = |tx|*128/tz
	mov a,l
	lxi b,0008h
pj_9:	cmp e
	jc pj_a
	sub e
	stc
	jmp pj_b
pj_a:	ora a
pj_b:	mov d,a
	mov a,b
	ral
	mov b,a
	mov a,d
	dcr c
	jz pj_d
	add a
	jnc pj_9
	sub e		; остаток не влез в байт
	stc
	jmp pj_b
pj_d:	mov a,b
	cpi 220
	rnc
; px = q*148/128
	rrc
	rrc
	rrc
	ani 1Fh
	mov c,a
	rrc
	rrc
	ani 7
	add c
	add b
	jc pj_ret
	sta ppx
	mov e,a
	mvi d,0
	lda sgtx
	ora a
	lxi h,96
	jnz pj_e
	dad d
	jmp pj_f
pj_e:	mov a,l
	sub e
	mov l,a
	mov a,h
	sbb d
	mov h,a
pj_f:	lda pk
	mov e,a
	mov a,l
	sub e
	mov l,a
	mov a,h
	sbb d
	mov h,a		; HL=x0
	ora a
	jm pj_g
	rnz
	mov a,l
	cpi COLS*8
	rnc
	jmp pj_h
pj_g:	push h		; x0+2k<=0 ?
	mov l,e
	mov h,d
	dad h
	xchg
	pop h
	push h
	dad d
	mov a,h
	pop h
	ora a
	rm
pj_h:	shld px0
; отсечение по z-буферу лучей: рисуем, только если спрайт где-то ближе стены
	mov a,h
	ora a
	mvi a,0
	jm pj_v1
	mov a,l
	rrc
	rrc
	rrc
	ani 1Fh
pj_v1:	mov c,a
	push b
	lda pk
	mov e,a
	mvi d,0
	dad d
	dad d
	dcx h
	pop b
	mov a,h
	ora a
	mvi a,COLS-1
	jnz pj_v2
	mov a,l
	rrc
	rrc
	rrc
	ani 1Fh
	cpi COLS
	jc pj_v2
	mvi a,COLS-1
pj_v2:	sub c
	inr a
	mov b,a
	mov l,c
	mvi h,VARPG
	lda pidx
	mov c,a
	mvi d,0
pj_v3:	mov a,m
	cmp c
	jnc pj_v4
	mov d,h
	mov a,l
	adi 224
	mov l,a
	mov a,m
	ori 1
	mov m,a
	mov a,l
	sui 224
	mov l,a
pj_v4:	inr l
	dcr b
	jnz pj_v3
	mov a,d
	ora a
	rz
; место в списке видимых
	lda nvis
	cpi MAXVIS
	jc pj_i
	lda VSORT	; самый дальний
	rlc
	rlc
	rlc
	rlc
	mov l,a
	mvi h,VSPG
	lda pidx
	cmp m
	rc
	lda VSORT
	sta pslot
	lxi h,VSORT	; убрать первого
	mvi b,MAXVIS-1
pj_i1:	inx h
	mov a,m
	dcx h
	mov m,a
	inx h
	dcr b
	jnz pj_i1
	mvi a,MAXVIS-1
	jmp pj_j
pj_i:	sta pslot
pj_j:	mov c,a		; C=сколько уже в списке
	inr a
	sta nvis
; вставка по возрастанию высоты
	mov e,c
	mvi d,0
	lxi h,VSORT
	dad d		; HL -> конец
pj_k:	mov a,c
	ora a
	jz pj_m
	dcx h
	mov a,m
	push h
	rlc
	rlc
	rlc
	rlc
	mov l,a
	mvi h,VSPG
	lda pidx
	cmp m
	pop h
	jnc pj_l1
	mov a,m
	inx h
	mov m,a
	dcx h
	dcr c
	jmp pj_k
pj_l1:	inx h
pj_m:	lda pslot
	mov m,a
; запись спрайта
	rlc
	rlc
	rlc
	rlc
	mov l,a
	mvi h,VSPG
	lda pidx
	mov m,a
	inr l
	xchg
	lhld pj_o
	xchg
	mov m,e
	inr l
	mov m,d
	inr l
	push h
	lxi h,8
	dad d
	mov a,m
	sta pfr
	add a
	mov e,a
	mvi d,0
	lxi h,t_fr
	dad d
	mov e,m
	inx h
	mov d,m
	pop h
	mov m,e
	inr l
	mov m,d
	inr l
	push h
; c0 и начальная u
	lhld px0
	mov a,h
	ora a
	jm pj_n1
	mov a,l
	ani 7
	mov b,a
	mvi a,2
	sub b
	mov e,a
	ral
	sbb a
	mov d,a		; DE=o
	mov a,l
	rrc
	rrc
	rrc
	ani 1Fh
	jmp pj_n2
pj_n1:	mvi a,2
	sub l
	mov e,a
	mvi a,0
	sbb h
	mov d,a
	xra a
pj_n2:	pop h
	mov m,a
	inr l
	push h
	push d
	lda pidx
	mov e,a
	mvi d,0
	lxi h,t_du
	dad d
	dad d
	mov e,m
	inx h
	mov d,m
	xchg
	shld pdu
	xchg
	pop h
	call abshl
	sta psg
; HL=|o| (9 бит) * DE
	mov b,h
	mov c,l
	lxi h,0
	mov a,b
	rar
	jnc pj_o1
	mov h,d
	mov l,e
pj_o1:	mov a,c
	mvi c,8
pj_o2:	dad h
	ral
	jnc pj_o3
	dad d
pj_o3:	dcr c
	jnz pj_o2
	mov a,h
	ora a
	rar
	mov h,a
	mov a,l
	rar
	mov l,a
	mov a,h
	ora a
	rar
	mov h,a
	mov a,l
	rar
	mov l,a
	lda psg
	ora a
	jz pj_o4
	mov a,l
	cma
	mov l,a
	mov a,h
	cma
	mov h,a
	inx h
pj_o4:	xchg
	pop h
	mov m,e
	inr l
	mov m,d
	inr l
	xchg
	lhld pdu
	xchg
	mov m,e
	inr l
	mov m,d
	inr l
	lda pfr		; шаги: зеркалим кадр
	cpi 1
	mvi a,0
	jnz pj_p
	lda tick
	ani 8
	jz pj_p
	mvi a,15
pj_p:	mov m,a
	inr l
	lda pslot
	mov b,a
	add a
	add a
	add b
	add a
	add a
	add a		; *40
	mov m,a
	mov c,a
	inr l
	lda ppx
	mov m,a
	inr l
	lda pkv
	mov m,a
; таблица строк: v -> экранная строка
	lda pk
	mov e,a
	mvi d,0
	xchg
	dad h
	dad h
	dad h
	dad h
	xchg
	lda pk
	mov b,a
	mvi a,CY
	sub b
	mov h,a
	mvi l,0
	mov a,c
	sta pvr
	mvi b,33
pj_q:	mov a,h
	cpi CY-64
	jnc pj_r
	mvi a,CY-64
pj_r:	cpi CY+64
	jc pj_s
	mvi a,CY+64
pj_s:	push h
	mvi h,VRPG
	mov l,c
	mov m,a
	pop h
	inr c
	dcr b
	rz
	dad d
	jnc pj_q
	mvi h,VRPG
pj_t:	mov l,c
	mvi m,CY+64
	inr c
	dcr b
	jnz pj_t
pj_ret:	ret
; DE - (HL)
subxy:	mov a,e
	sub m
	mov c,a
	inx h
	mov a,d
	sbb m
	mov h,a
	mov l,c
	ret

