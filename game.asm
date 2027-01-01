; КАЗЕМАТ-06: игра от первого лица для Вектора-06Ц (КР580ВМ80А, 64 КБ, ВИ53)
; Сборка: любой ассемблер КР580 с синтаксисом Intel (проверено pretty-8080-assembler)
COLS equ 24		; ширина поля в байтах
X0 equ 4		; первая колонка поля
CY equ 176		; строка горизонта
GUNC equ 14		; первая колонка пистолета
MAXOBJ equ 24
OBJSZ equ 10
MAXVIS equ 6
	org 100h
	jmp start
;---------------------------------------------------------------- заставка
title:	xra a
	sta level
	sta gunon
	sta flash
	sta key
	sta still
	lxi h,0
	shld score
	call loadlvl
	call hudclr
	call logo
	lxi h,ttxt
	call prtab
	lxi h,mus0
	call muson
	mvi a,0FFh
	sta klat
	xra a
	sta klat
ti_lp:	call getdt
	add a
	mov e,a
	mvi d,0
	lhld pang
	dad d
	mov a,h
	ani 3
	mov h,a
	shld pang
	call render
	lda klat
	ani 5
	jz ti_lp
	call musoff
	mvi a,100
	sta hp
	mvi a,12
	sta ammo
;---------------------------------------------------------------- уровень
newlvl:	lhld score
	shld lvsco
	lda ammo	; на новый этаж - не меньше 12 патронов
	cpi 12
	jnc nl1
	mvi a,12
	sta ammo
nl1:	xra a
	sta key
	sta flash
	call loadlvl
	call hudclr
	call hudinit
	mvi a,1
	sta gunon
	xra a
	sta klat
	sta lvend
	call getdt
	mvi a,1
	sta moved
main:	call getdt
	call control
	call doors
	lxi h,moved
	mov a,m
	mvi m,0
	dcr a		; 1 -> 0: двигались; 0 -> FF: стоим
	sta still
	call objects
	call render
	call hud
	lda hp
	ora a
	jz death
	lda lvend
	ora a
	jnz lvdone
	lda k1
	ani 4		; АР2 - выход на заставку
	jz main
	call askq
	jnz title
	call getdt	; сбросить накопленное за паузу время
	jmp main
; ВЫЙТИ В МЕНЮ? NZ - да. Стрелки + ВК, либо Д / Н, либо АР2 = нет
askq:	mvi c,0
	push b
	lxi h,tq
	call prtab
aq0:	lda k1		; ждать отпускания АР2
	ani 4
	jnz aq0
aq1:	pop b
	push b
	mov a,c
	lxi h,tqn
	ora a
	jz aq2
	lxi h,tqy
aq2:	call prtab
	xra a
	sta klat
aq3:	lxi h,tick
	mov a,m
aq4:	cmp m
	jz aq4
	lda k0
	ani 50h
	jz aq6
	pop b
	ani 10h
	mov c,a
	push b
	jmp aq1
aq6:	lda klat
	ani 4
	jnz aq7
	lda k45
	mov b,a
	ani 10h
	jnz aq8
	mov a,b
	ani 40h
	jnz aq9
	lda k1
	ani 4
	jz aq3
aq5:	lda k1
	ani 4
	jnz aq5
aq9:	pop b
	mvi c,0
	push b
	jmp aq7
aq8:	pop b
	mvi c,1
	push b
aq7:	lxi h,tqc
	call prtab
	xra a
	sta klat
	pop b
	mov a,c
	ora a
	ret
render:	lda still
	ora a
	cz castall
	call project
	jmp drawall

; прошедшие кадры 1..8 -> A
getdt:	lxi h,tick
	lda oldt
	cmp m
	jz getdt
	mov b,a
	mov a,m
	sta oldt
	sub b
	cpi 9
	jc gd1
	mvi a,8
gd1:	sta dt
	mov b,a
	lda dt1
	add b
	sta dt2
	mov a,b
	sta dt1
	lxi h,frc
	inr m
	mov a,b
	ret

death:	mvi a,2
	sta palsel
	lxi h,pal1
	call setpal
	xra a
	sta gunon
	lxi h,snd_die
	call sndset
	mvi c,60
	call wait
	call hudclr
	lxi h,txdead
	call prtab
	call endscr
	lhld lvsco
	shld score
	mvi a,100
	sta hp
	lda ammo
	cpi 16
	jnc newlvl
	mvi a,16
	sta ammo
	jmp newlvl
endscr:	call prscore
	mvi c,25
	call wait
	xra a
	sta klat
es1:	lda klat
	ani 5
	jz es1
	lxi h,pal0
	call setpal
	xra a
	sta palsel
	sta klat
	ret
wait:	lxi h,tick
	mov a,m
wt1:	cmp m
	jz wt1
	dcr c
	jnz wait
	ret
lvdone:	lxi h,snd_win
	call sndset
	call hudclr
	lxi h,level
	inr m
	mov a,m
	cpi NLEV
	jz victory
	lxi h,txlev
	call prtab
	call lvstat
	call endscr
	jmp newlvl
victory:
	xra a
	sta gunon
	lxi h,txwin
	call prtab
	call lvstat
	lxi h,mus0
	call muson
	call endscr
	call musoff
	jmp title
lvstat:	lda kills
	mvi b,20
	mvi c,64
	call prnum3
	lda ktot
	mvi b,24
	mvi c,64
	call prnum3
	lda golds
	mvi b,20
	mvi c,52
	call prnum3
	lda gtot
	mvi b,24
	mvi c,52
	jmp prnum3

;---------------------------------------------------------------- управление
control:
	lhld pang
	call sincos
	lda k0
	mov b,a
	lda km
	ani 20h		; СС - шаг вбок
	jnz ct_st
	lda dt		; поворот: первые мгновения медленнее, для прицеливания
	mov c,a
	add a
	add a
	add c
	mov e,a
	mov a,b
	ani 50h
	jz ct_nt
	lxi h,turnt
	mov a,m
	inr m
	cpi 2
	jnc ct_t1
	ora a
	mov a,e
	jnz ct_t4
	rar
	ora a
ct_t4:	rar
	ani 7Fh
	mov e,a
	jmp ct_t2
ct_t1:	dcr m
ct_t2:	mvi d,0
	lhld pang
	mov a,b
	ani 10h
	jz ct_r
	mov a,l
	sub e
	mov l,a
	jnc ct_t3
	dcr h
	jmp ct_t3
ct_r:	dad d
ct_t3:	mov a,h
	ani 3
	mov h,a
	shld pang
	call mvd
	push b
	call sincos
	pop b
	jmp ct_mv
ct_nt:	xra a
	sta turnt
	jmp ct_mv
ct_st:	mov a,b
	ani 50h
	jz ct_mv
	push b
	push psw
	lhld pang
	inr h
	pop psw
	ani 10h
	jz ct_s1
	dcr h
	dcr h
ct_s1:	mov a,h
	ani 3
	mov h,a
	call sincos
	call walk
	lhld pang
	call sincos
	pop b
ct_mv:	mov a,b
	ani 0A0h
	jz ct_fr
	ani 20h
	jnz ct_m1
	lda scos
	cma
	sta scos
	lda ssin
	cma
	sta ssin
ct_m1:	call walk
ct_fr:	lda flash
	ora a
	jz ct_f1
	mov b,a
	lda dt
	mov c,a
	mov a,b
	sub c
	jnc ct_f0
	xra a
ct_f0:	sta flash
ct_f1:	lda gunt
	ora a
	jz ct_f2
	mov b,a
	lda dt
	mov c,a
	mov a,b
	sub c
	jnc ct_f3
	xra a
ct_f3:	sta gunt
	jmp ct_us
ct_f2:	lda klat
	ani 1
	cnz fire
ct_us:	lda klat
	ani 4
	cnz use
	xra a
	sta klat
	jmp palupd

; шаг на dt*14/256 клетки вдоль (vcos,scos),(vsin,ssin)
walk:	lda dt
	mov c,a
	rlc
	rlc
	rlc
	rlc
	sub c
	sub c
	mov b,a		; B=путь
	push b
	lda vcos
	mov e,a
	mov a,b
	call mulh
	mov c,a
	lda scos
	lxi h,px
	call tryx
	pop b
	lda vsin
	mov e,a
	mov a,b
	call mulh
	mov c,a
	lda ssin
	jmp tryy
; C=|шаг|, A=знак
tryx:	lhld px
	call step
	shld nx
	call probe	; HL += знак*50h
	mov c,h
	lhld py
	call two
	rnz
	lhld nx
	shld px
mvd:	mvi a,1
	sta moved
	ret
tryy:	lhld py
	call step
	shld nx
	call probe
	mov b,h
	lhld px
	lxi d,-40h
	dad d
	mov c,h
	call solid
	rnz
	lhld px
	lxi d,40h
	dad d
	mov c,h
	call solid
	rnz
	lhld nx
	shld py
	jmp mvd
two:	push h
	lxi d,-40h
	dad d
	mov b,h
	call solid
	pop h
	rnz
	lxi d,40h
	dad d
	mov b,h
; клетка B=y,C=x: Z если свободна
solid:	push b
	mov a,b
	adi MAPPG
	mov b,a
	ldax b
	pop b
	ora a
	ret
step:	sta sgn
	ora a
	jnz st1
	mvi b,0
	dad b
	ret
st1:	mov a,l
	sub c
	mov l,a
	rnc
	dcr h
	ret
probe:	lda sgn
	ora a
	lxi d,50h
	jz pb1
	lxi d,-50h
pb1:	dad d
	ret

; действие: дверь, лифт
use:	lhld pang
	call sincos
	mvi c,0
	mvi b,2		; щупаем на 0.5 и 1.0 клетки
us1:	push b
	mov a,b
	cpi 2
	mvi b,128
	jz us2
	mvi b,255
us2:	lda vcos
	mov e,a
	lda scos
	lhld px
	push b
	call smac
	pop b
	push h
	lda vsin
	mov e,a
	lda ssin
	lhld py
	call smac
	mov a,h
	adi MAPPG
	mov b,a
	pop h
	mov c,h
	ldax b
	pop h
	mov d,a
	ani 1Fh
	jz us3
	mov a,d
	ani 40h
	jnz usdoor
	mov a,d
	ani 1Fh
	cpi 0Eh
	rnz
	mvi a,1
	sta lvend
	ret
us3:	mov b,h
	mov c,l
	mov a,d
	ani 40h
	jnz usdr0
	dcr b
	jnz us1
	ret
usdr0:
usdoor:	mov a,d
	ani 0Fh
	mov c,a
	mvi b,0
	lxi h,DRLCK
	dad b
	mov a,m
	ora a
	jz opendoor
	lda key
	ora a
	jz nokey
	mvi m,0
	jmp opendoor
nokey:	lxi h,snd_no
	jmp sndset
; C=номер двери
opendoor:
	mvi b,0
	lxi h,DRST
	dad b
	mov a,m
	ora a
	rnz
	mvi m,1
	call areas
	lxi h,snd_door
	jmp sndset

; Области (как areabyplayer у id): открытая дверь сливает две области.
; Объекты недостижимых областей спят (бит 7 типа) и не тратят такты.
areas:	mvi d,0		; D - были изменения
	lxi b,0
ar1:	lxi h,DRST
	dad b
	mov a,m
	ora a
	jz ar3
	lxi h,DRAB
	dad b
	mov a,m
	push b
	push psw
	call arptr
	mov e,m
	pop psw
	push psw
	rrc
	rrc
	rrc
	rrc
	call arptr
	mov a,m
	cmp e
	jz ar2		; обе активны или обе спят
	mvi m,1
	pop psw
	push psw
	call arptr
	mvi m,1
	inr d
ar2:	pop psw
	pop b
ar3:	inr c
	mov a,c
	cpi 16
	jnz ar1
	mov a,d
	ora a
	jnz areas
; разбудить объекты
	lxi h,OBJ
	mvi b,MAXOBJ
ar4:	mov a,m
	ora a
	jp ar5
	push h
	push b
	xchg
	lxi h,6
	dad d
	mov a,m
	call arptr
	mov a,m
	xchg
	ora a
	jz ar6
	mov a,m
	ani 7Fh
	mov m,a
	lxi d,6
	dad d
	mvi m,0
ar6:	pop b
	pop h
ar5:	lxi d,OBJSZ
	dad d
	dcr b
	jnz ar4
	ret
arptr:	push d
	ani 0Fh
	mov e,a
	mvi d,0
	lxi h,AREAV
	dad d
	pop d
	ret

doors:	lxi b,0
do1:	lxi h,DRST
	dad b
	mov a,m
	dcr a
	jnz do3
	call mvd
	lxi d,DROPN-DRST
	dad d
	lda dt
	add a
	add a
	add m
	jc do2
	mov m,a
	cpi 250
	jc do3
do2:	mvi m,255
	lxi d,DRST-DROPN
	dad d
	mvi m,2
	lxi d,DRX-DRST
	dad d
	mov e,m
	lxi h,DRY
	dad b
	mov d,m
	xra a
	stax d
do3:	inr c
	mov a,c
	cpi 16
	jnz do1
	ret

;---------------------------------------------------------------- стрельба
fire:	lda ammo
	ora a
	jz nokey
	dcr a
	sta ammo
	mvi a,4
	sta flash
	mvi a,14
	sta gunt
	mvi a,1
	sta noise
	lxi h,snd_gun
	call sndset
; ближайший видимый враг под мушкой (по прошлому кадру)
	lda nvis
	ora a
	rz
	mov b,a
	mov e,a
	mvi d,0
	lxi h,VSORT
	dad d
fi1:	dcx h
	push h
	push b
	call fitest
	pop b
	pop h
	rc
	dcr b
	jnz fi1
	ret
fitest:	mov a,m
	rlc
	rlc
	rlc
	rlc
	mov l,a
	mvi h,VSPG
	mov b,m
	lda VARPG*256+192+11
	cmp b
	jc ft1
	lda VARPG*256+192+12
	cmp b
	rnc
ft1:	inr l
	mov e,m
	inr l
	mov d,m
	mov a,l
	adi 10
	mov l,a
	mov c,m		; отклонение
	inr l
	mov a,m		; полувысота
	ora a
	rar		; k/2 - по ширине тела
	adi 3
	cmp c
	jc ft_no
	xchg
	mov a,m
	cpi 3
	jnc ft_no
	mov a,l
	adi 5
	mov l,a
	jnc ft2
	inr h
ft2:	mov a,m
	cpi 4
	jnc ft_no
	push h
	call rnd
	ani 15
	adi 14
	mov c,a
	pop h
	push h
	inx h
	inx h
	mov a,m
	sub c
	mov m,a
	pop h
	jz ftk
	jc ftk
	mvi m,3		; боль
	inx h
	mvi m,12
	inx h
	inx h
	mvi m,3
	lxi h,snd_pain
	call sndset2
	stc
	ret
ftk:	mvi m,4
	inx h
	mvi m,14
	inx h
	inx h
	mvi m,3
	lxi h,kills
	inr m
	lxi d,100
	call addsc
	lxi h,snd_kill
	call sndset2
	stc
	ret
ft_no:	ora a
	ret

;---------------------------------------------------------------- объекты
objects:
	lda frc
	ani 1
	mov c,a
	lxi h,OBJ
	mvi b,MAXOBJ
ob1:	mov a,m
	ora a
	jz ob3
	jm ob3
	mov a,b
	xra c
	ani 1
	jnz ob3
	push h
	push b
	call obnear
	cnc object
	pop b
	pop h
ob3:	lxi d,OBJSZ
	dad d
	dcr b
	jnz ob1
	lda frc
	ani 1
	rz
	xra a
	sta noise
	ret
; CY - объект пока можно не трогать: предмет далеко, лампа, обысканный труп
obnear:	mov a,m
	cpi 7
	jz on_no
	push h
	inx h
	inx h
	mov c,m
	inx h
	inx h
	mov b,m
	inx h
	cpi 3
	jnc on_it
	mov a,m
	cpi 5
	pop h
	cmc
	rnc		; живой враг думает всегда
	push h
on_it:	pop h
	lda px+1
	sub c
	inr a
	cpi 3
	cmc
	rc
	lda py+1
	sub b
	inr a
	cpi 3
	cmc
	ret
on_no:	stc
	ret
object:	shld ob_p
	lxi d,o_type
	mvi b,OBJSZ
	call copy
	call dist	; |dx|,|dy| от игрока
	lda o_type
	cpi 3
	jnc items
	lda o_tm
	mov b,a
	lda dt2
	mov c,a
	mov a,b
	sub c
	jnc oj1
	xra a
oj1:	sta o_tm
	lda o_st
	lxi h,ob_ret
	push h
	add a
	mov e,a
	mvi d,0
	lxi h,obj_t
	dad d
	mov e,m
	inx h
	mov d,m
	xchg
	pchl
obj_t:	dw e_idle,e_chase,e_aim,e_pain,e_die,e_dead
ob_ret:	lhld ob_p
	xchg
	lxi h,o_type
	mvi b,OBJSZ
; HL->DE, B байт
copy:	mov a,m
	stax d
	inx h
	inx d
	dcr b
	jnz copy
	ret

; o_dx,o_dy - модуль; o_sx,o_sy - знак (к игроку); A,o_ds - старший байт максимума
dist:	lhld px
	xchg
	lxi h,o_x
	call subxy
	call abshl
	sta o_sx
	shld o_dx
	lhld py
	xchg
	lxi h,o_y
	call subxy
	call abshl
	sta o_sy
	shld o_dy
	lda o_dx+1
	cmp h
	jnc ds1
	mov a,h
ds1:	sta o_ds
	ret

e_idle:	lda o_ds
	cpi 7
	jnc ei1
	lda noise
	ora a
	jnz ei2
	lda o_ds
ei1:	cpi 14
	rnc
	call los
	rc
ei2:	mvi a,1
	sta o_st
	mvi a,30
	sta o_tm
	lxi h,snd_al
	jmp sndset2
e_chase:
	mvi a,1
	sta o_fr
	lda o_tm
	ora a
	jnz ec1
	call rnd
	ani 31
	adi 20
	sta o_tm
	lda level	; решительность врага: 50%..85%
	add a
	mov b,a
	add a
	add a
	add b
	adi 128
	mov b,a
	call rnds2
	cmp b
	jnc ec1
	lda o_ds
	cpi 12
	jnc ec1
	call los
	jc ec1
	mvi a,2
	sta o_st
	sta o_fr
	mvi a,22
	sta o_tm
	ret
ec1:	lda o_dx+1
	mov b,a
	lda o_dy+1
	ora b
	jz ec_nr	; вплотную не лезем
	lda dt2		; скорость 6/256 за кадр
	mov c,a
	add a
	add c
	add a
	sta o_sp
	xra a
	sta o_bl
	lda o_dx+1
	ora a
	jnz ec2
	lda o_dx
	cpi 28h
	jc ec4
ec2:	lda o_sp
	mov c,a
	lhld o_x
	lda o_sx
	call step
	shld nx
	call probe
	mov c,h
	lda o_y+1
	mov b,a
	call emok
	jnz ec4
	lhld nx
	shld o_x
ec4:	lda o_dy+1
	ora a
	jnz ec5
	lda o_dy
	cpi 28h
	rc
ec5:	lda o_sp
	mov c,a
	lhld o_y
	lda o_sy
	call step
	shld nx
	call probe
	mov b,h
	lda o_x+1
	mov c,a
	call emok
	rnz
	lhld nx
	shld o_y
	ret
ec_nr:	xra a
	sta o_fr
	ret
; можно ли врагу в клетку B,C; двери он открывает
emok:	call solid
	rz
	mov d,a
	ani 40h
	jz em1
	mov a,d
	ani 0Fh
	mov c,a
	mvi b,0
	lxi h,DRLCK
	dad b
	mov a,m
	ora a
	cz opendoor
em1:	ori 1
	ret
e_aim:	lda o_tm
	ora a
	rnz
	mvi a,1
	sta o_st
	mvi a,35
	sta o_tm
	lxi h,snd_eg
	call sndset2
	call los
	rc
	call rnd
	ani 15
	mov b,a
	lda o_ds
	add a
	adi 3
	cmp b
	rnc
	call rnd
	ani 7
	adi 2
	mov b,a
	lda level	; урон +0..4
	rar
	ani 7
	add b
	mov b,a
	lda o_type
	cpi 2
	jnz ea1
	mov a,b
	add b
	mov b,a
ea1:	lda hp
	sub b
	jz ea2
	jnc ea3
ea2:	xra a
ea3:	sta hp
	mvi a,8
	sta hurt
	lxi h,snd_hurt
	jmp sndset
e_pain:	lda o_tm
	ora a
	rnz
	mvi a,1
	sta o_st
	mvi a,10
	sta o_tm
	ret
e_die:	lda o_tm
	ora a
	rnz
	mvi a,5
	sta o_st
	mvi a,4
	sta o_fr
	ret
e_dead:	lda o_dir	; с убитого можно снять патроны
	ora a
	rnz
	call near
	rnc
	mvi a,1
	sta o_dir
	mvi a,5
	jmp addammo
; CY если игрок рядом
near:	lda o_ds
	ora a
	rnz
	lda o_dx
	cpi 0A0h
	rnc
	lda o_dy
	cpi 0A0h
	ret

items:	cpi 7
	rnc
	call near
	rnc
	lda o_type
	cpi 3
	jz itam
	cpi 4
	jz itmed
	cpi 5
	jz itgld
	mvi a,1
	sta key
	call prkey
	lxi h,snd_key
	jmp itake
itam:	mvi a,8
	call addammo
	jmp itk2
itmed:	lda hp
	cpi 100
	rnc
	adi 25
	cpi 100
	jc itm1
	mvi a,100
itm1:	sta hp
	lxi h,snd_med
	jmp itake
itgld:	lxi h,golds
	inr m
	lxi d,500
	call addsc
	lxi h,snd_gold
itake:	call sndset
	mvi a,6
	sta gain
itk2:	lhld ob_p
	mvi m,0
	ret
addammo:
	mov b,a
	lda ammo
	add b
	cpi 100
	jc aa1
	mvi a,99
aa1:	sta ammo
	mvi a,6
	sta gain
	lxi h,snd_am
	jmp sndset
addsc:	lhld score
	dad d
	shld score
	ret

; прямая видимость враг->игрок: 32 шага по отрезку. CY - закрыто
los:	lhld o_dx
	call sh5
	lda o_sx
	call cneg
	shld lsx
	lhld o_dy
	call sh5
	lda o_sy
	call cneg
	shld lsy
	lhld o_x
	xchg		; DE=x
	lhld o_y	; HL=y
	mvi a,31
	sta lsn
lo1:	mov b,h
	mov c,l
	lhld lsx
	dad d
	xchg
	lhld lsy
	dad b
	mov a,h
	adi MAPPG
	mov b,a
	mov c,d
	ldax b
	ora a
	jnz lo2
	push h
	lxi h,lsn
	dcr m
	pop h
	jnz lo1
	ora a
	ret
lo2:	stc
	ret
sh5:	dad h		; HL>>5 = (HL<<3)>>8
	dad h
	dad h
	mov l,h
	mvi h,0
	ret
cneg:	ora a
	rz
	mov a,l
	cma
	mov l,a
	mov a,h
	cma
	mov h,a
	inx h
	ret

rnds2:	push b
	call rnd
	pop b
	ret
rnd:	lda rnds
	mov b,a
	add a
	add a
	add b
	adi 17
	mov b,a
	lda tick
	rrc
	xra b
	sta rnds
	ret

;---------------------------------------------------------------- палитра-вспышки
palupd:	lxi h,hurt
	call decdt
	mvi c,1
	jnz pu1
	lxi h,gain
	call decdt
	mvi c,2
	jnz pu1
	mvi c,0
pu1:	lda palsel
	cmp c
	rz
	mov a,c
	sta palsel
	lxi h,pal0
	ora a
	jz setpal
	lxi h,pal1
	dcr a
	jz setpal
	lxi h,pal2
setpal:	shld palp
	mvi a,1
	sta palf
	ret
decdt:	mov a,m
	ora a
	rz
	mov b,a
	lda dt
	mov c,a
	mov a,b
	sub c
	jnc dd1
	xra a
dd1:	mov m,a
	ori 1
	ret

;---------------------------------------------------------------- прерывание 50 Гц
; Во время работы масштабаторов SP указывает внутрь таблицы, и RST портит
; последнее прочитанное слово. Обработчик восстанавливает его по PC.
isr:	shld is_hl+1
	pop h
	shld is_pc+1
	lxi h,0
	jc is1
	dad sp
	jmp is2
is1:	dad sp
	stc
is2:	lxi sp,ISTACK
	push h
	push psw
	push b
	push d
	shld is_sp
	lhld is_pc+1
	xchg
	lxi h,-blkend
	dad d
	jc is_ok
	lxi h,-blk0
	dad d
	jnc is_ok
	lxi h,blktab
is3:	mov a,e
	sub m
	inx h
	mov a,d
	sbb m
	inx h
	jc is3
	dcx h
	mov d,m
	dcx h
	mov e,m
	lhld is_sp
	dcx h
	mov m,d
	dcx h
	mov m,e
is_ok:	lxi h,tick
	inr m
	lda palf
	ora a
	jz is_np
	xra a
	sta palf
	lhld palp
	lxi d,15
	dad d
	mvi b,15
is_pl:	mov a,b
	out 2
	mov a,m
	out 0Ch
	push psw
	pop psw
	dcx h
	out 0Ch
	nop
	dcr b
	out 0Ch
	jp is_pl
is_np:	mvi a,8Ah
	out 0
	mvi a,0FEh
	out 3
	in 2
	cma
	sta k0
	mov b,a
	mvi a,0FDh
	out 3
	in 2
	cma
	sta k1
	mvi a,0CFh	; ряды 4 и 5: Д и Н
	out 3
	in 2
	cma
	sta k45
	mvi a,7Fh
	out 3
	in 2
	cma
	sta k7
	mov c,a
	in 1
	cma
	sta km
	mov d,a
	mvi a,88h
	out 0
	mvi a,0FFh
	out 3
	xra a
	out 2
; защёлка: бит0 - огонь (пробел/УС), бит2 - действие (ВК)
	mov a,c
	rlc
	ani 1
	mov c,a
	mov a,d
	ani 40h
	jz is4
	mvi c,1
is4:	mov a,b
	ani 4
	ora c
	mov c,a
	lxi h,klat
	ora m
	mov m,a
	call sndtick
	call mustick
	pop d
	pop b
	pop psw
	pop h
	sphl
is_hl:	lxi h,0
	ei
is_pc:	jmp 0

;---------------------------------------------------------------- звук ВИ53
; эффект: длительность, делитель мл., ст. (ст.=80h+n - шум), 0 - конец
sndset:	di
	shld sndp
	mvi a,1
	sta sndd
	mvi a,3
	sta sndpr
	ei
	ret
sndset2:		; вражеские звуки не перебивают свой выстрел
	lda sndpr
	cpi 3
	jnz sndset
	lda sndd
	ora a
	jz sndset
	ret
sndtick:
	lda sndd
	ora a
	rz
	dcr a
	sta sndd
	jnz sk2
	lhld sndp
	mov a,m
	ora a
	jz sk_off
	sta sndd
	inx h
	mov e,m
	inx h
	mov d,m
	inx h
	shld sndp
	xchg
	shld sndv
sk2:	lhld sndv
	mov a,h
	ora a
	jm sk3
	mov a,l
	out 0Bh
	mov a,h
	out 0Bh
	ret
sk3:	ani 7Fh
	mov h,a
	lda nseed
	mov l,a
	add a
	add a
	add l
	adi 57
	sta nseed
	out 0Bh
	ana h
	inr a
	out 0Bh
	ret
sk_off:	sta sndpr
	mvi a,36h
	out 8
	ret
muson:	di
	shld musb
	shld musp
	mvi a,1
	sta musd
	ei
	ret
musoff:	di
	xra a
	sta musd
	mvi a,76h
	out 8
	mvi a,0B6h
	out 8
	ei
	ret
; музыка: длительность, мелодия, бас (номера нот, 0 - пауза)
mustick:
	lda musd
	ora a
	rz
	dcr a
	sta musd
	rnz
	lhld musp
	mov a,m
	ora a
	jnz mt1
	lhld musb
	mov a,m
mt1:	sta musd
	inx h
	mov a,m
	inx h
	push h
	call note
	jz mt2
	mov a,e
	out 0Ah
	mov a,d
	out 0Ah
	jmp mt3
mt2:	mvi a,76h
	out 8
mt3:	pop h
	mov a,m
	inx h
	shld musp
	call note
	jz mt4
	mov a,e
	out 9
	mov a,d
	out 9
	ret
mt4:	mvi a,0B6h
	out 8
	ret
note:	ora a
	rz
	dcr a
	add a
	mov e,a
	mvi d,0
	lxi h,notes
	dad d
	mov e,m
	inx h
	mov d,m
	ori 1
	ret

;---------------------------------------------------------------- уровень
loadlvl:
	lda level
	add a
	mov e,a
	mvi d,0
	lxi h,t_lvl
	dad d
	mov e,m
	inx h
	mov d,m
	lxi h,LVSTATE
	mvi b,LVSEND-LVSTATE
	xra a
ll0:	mov m,a
	inx h
	dcr b
	jnz ll0
	lxi h,OBJ
	mvi b,MAXOBJ*OBJSZ
ll1:	mov m,a
	inx h
	dcr b
	jnz ll1
	lxi h,VARPG*256+128	; всё перерисовать
	mvi b,24
ll1a:	mvi m,64
	inr l
	dcr b
	jnz ll1a
	mvi l,160
	mvi b,24
ll1b:	mvi m,0
	inr l
	dcr b
	jnz ll1b
; этаж - битовый "чертёж": комнаты, колонны, двери, выход, старт, объекты.
; Поток лежит под табло в плане A000 (строки 70..109 каждой колонки).
	xchg
	shld lvp
	shld lvp0
	xra a
	sta lvn
	lxi h,rega
	lxi b,2001h
ll2:	mov m,c
	inr l
	mov a,l
	cpi 32
	jnz ll2
	mvi l,0
	inr h
	dcr b
	jnz ll2
; проход 1: вырезать комнаты (80h + номер области)
	lxi h,cv
	call rooms
; проход 2: облицевать стены по стилю комнаты
	lhld lvp0
	shld lvp
	xra a
	sta lvn
	lxi h,pt
	call rooms
; колонны
	mvi a,4
	call getn
	mov b,a
lp1:	dcr b
	jm lp2
	call rdxy
	mvi m,0Bh
	mvi a,1
	call getn
	ora a
	jz lp1
	mvi m,1
	jmp lp1
; двери: где слева и справа пусто или сверху и снизу
lp2:	mvi a,4
	call getn
	sta ndoor
	lxi b,0
lp3:	lda ndoor
	cmp c
	jz lp6
	call rdxy
	push h
	xchg
	lxi h,DRX
	dad b
	mov m,e
	lxi h,DRY
	dad b
	mov m,d
	lxi h,DRLCK
	dad b
	mvi a,1
	call getn
	mov m,a
	pop h
	push h
	dcr l
	mov d,m
	inr l
	inr l
	mov e,m
	mov a,d
	ora a
	jm lp4
	dcr l
	dcr h
	mov d,m
	inr h
	inr h
	mov e,m
lp4:	mov a,d
	rlc
	rlc
	rlc
	rlc
	ani 0F0h
	mov d,a
	mov a,e
	ani 0Fh
	ora d
	lxi h,DRAB
	dad b
	mov m,a
	pop h
	mov a,c
	ori 40h
	mov m,a
	inr c
	jmp lp3
lp6:	call rdxy
	mvi m,0Eh	; лифт
	call rdxy	; старт игрока
	mov a,l
	sta px+1
	mov a,h
	sui MAPPG
	sta py+1
	mvi a,80h
	sta px
	sta py
	mvi a,2
	call getn
	mov h,a
	mvi l,0
	shld pang
	mvi a,1
	sta AREAV
	mvi a,5
	call getn
	mov c,a
	lxi h,OBJ
ll7:	push b
	push h
	mvi a,3
	call getn
	mov b,a
	ori 80h
	mov m,a
	xchg
	call rdxy
	xchg		; HL - запись, DE - клетка
	inx h
	mvi m,80h
	inx h
	mov m,e
	inx h
	mvi m,80h
	inx h
	mov a,d
	sui MAPPG
	mov m,a
	inx h
	inx h
	ldax d
	ani 0Fh
	mov m,a		; область
	inx h
	mov a,b
	cpi 3
	jnc ll8
	mvi m,25
	cpi 2
	jnz ll7a
	mvi m,70
ll7a:	push h
	lxi h,ktot
	inr m
	pop h
	xra a
	jmp ll9
ll8:	cpi 5
	jnz ll8a
	push h
	lxi h,gtot
	inr m
	pop h
ll8a:	adi 2
ll9:	inx h
	mov m,a		; кадр
	pop h
	lxi b,OBJSZ
	dad b
	pop b
	dcr c
	jnz ll7
; снять пометки областей
	lxi h,rega
	lxi b,2000h
lp7:	mov a,m
	ora a
	jp lp8
	mov m,c
lp8:	inr l
	mov a,l
	cpi 32
	jnz lp7
	mov l,c
	inr h
	dcr b
	jnz lp7
	jmp areas

; HL - обработчик клетки: cv или pt
rooms:	shld rcop+1
	mvi a,5
	call getn
	mov c,a
rm1:	push b
	call rdxy
	push h
	mvi a,5
	call getn
	inr a
	mov b,a
	mvi a,5
	call getn
	inr a
	mov c,a
	mvi a,2
	call getn
	sta rsty
	mvi a,4
	call getn
	ori 80h
	sta rarea
	pop h
	lda rcop+1
	cpi pt & 0FFh
	jnz rc1
	dcr l		; облицовка - на клетку шире
	dcr h
	inr b
	inr b
	inr c
	inr c
rc1:	push h
	push b
rcop:	call cv
	inr l
	dcr b
	jnz rcop
	pop b
	pop h
	inr h
	dcr c
	jnz rc1
	pop b
	dcr c
	jnz rm1
	ret
cv:	lda rarea
	mov m,a
	ret
pt:	mov a,m
	ora a
	rm
	lda rsty
	mov d,a
	ani 2
	mvi e,1
	jz pt_1
	mvi e,0Bh
pt_1:	mov a,d
	rar
	jnc pt_2
	mov a,l
	add h
	adi (4-(MAPPG & 3)) & 3
	ani 3
	jnz pt_2
	inr e
pt_2:	mov m,e
	ret
rdxy:	mvi a,5
	call getn
	mov l,a
	mvi a,5
	call getn
	adi MAPPG
	mov h,a
	ret
; следующие A бит потока -> A
getn:	push h
	push d
	push b
	mov b,a
	mvi d,0
gn1:	lda lvn
	dcr a
	jp gn2
	lhld lvp
	mov a,m
	sta lvb
	inr l
	mov a,l
	cpi LVTOP
	jnz gn3
	mvi l,LVROW
	inr h
gn3:	shld lvp
	mvi a,7
gn2:	sta lvn
	lda lvb
	add a
	sta lvb
	mov a,d
	ral
	mov d,a
	dcr b
	jnz gn1
	pop b
	pop d
	pop h
	ret

;---------------------------------------------------------------- экран
hudclr:	mvi h,0E0h
hc1:	mvi l,0
hc2:	mvi m,0FFh
	inr l
	mov a,l
	cpi 110
	jnz hc2
	inr h
	jnz hc1
	mvi h,0C0h
	call hc3
	mvi h,80h
hc3:	mvi b,32
hc4:	mvi l,0
	xra a
hc5:	mov m,a
	inr l
	mov a,l
	cpi 110
	mvi a,0
	jnz hc5
	inr h
	dcr b
	jnz hc4
	ret

; B=колонка, C=нижняя строка, A=знак; prcol - цвет (бит1: план1, бит3: план3)
putch:	push h
	push d
	push b
	mov e,a
	mvi d,0
	lxi h,font
	dad d
	dad d
	dad d
	dad d
	dad d
	dad d
	dad d
	xchg
	mov a,b
	adi 0E0h
	mov h,a
	mov l,c
	mvi c,7
pc1:	push b
	push h
	ldax d
	inx d
	mov b,a
	lda prcol
	mov c,a
	ani 1
	mvi a,0FFh
	jnz pc2
	mov a,b
	cma
pc2:	mov m,a
	mov a,h
	sui 20h
	mov h,a
	mov a,c
	ani 2
	jz pc3
	mov a,b
pc3:	mov m,a
	mov a,h
	sui 40h
	mov h,a
	mov a,c
	ani 8
	jz pc4
	mov a,b
pc4:	mov m,a
	pop h
	inr l
	pop b
	dcr c
	jnz pc1
	pop b
	pop d
	pop h
	ret
; таблица строк: колонка, строка, цвет, знаки, 255 ... 255
prtab:	mov a,m
	cpi 0FFh
	rz
	mov b,a
	inx h
	mov c,m
	inx h
	mov a,m
	sta prcol
	inx h
pt1:	mov a,m
	inx h
	cpi 0FFh
	jz prtab
	call putch
	inr b
	jmp pt1
; A -> три знака в B,C
prnum3:	mvi h,0
	mov l,a
	push b
	mvi a,0FFh
	sta prz
	lxi d,-100
	call prdig
	jmp prn2
; HL -> пять знаков
prnum5:	push b
	xra a
	sta prz
	lxi d,-10000
	call prdig
	lxi d,-1000
	call prdig
	lxi d,-100
	call prdig
prn2:	lxi d,-10
	call prdig
	xra a
	sta prz
	lxi d,-1
	call prdig
	pop b
	ret
prdig:	mvi a,0FFh
pd1:	inr a
	shld prt
	dad d
	jc pd1
	lhld prt
	ora a
	jnz pd2
	lda prz		; гасим ведущие нули
	ora a
	mvi a,0
	jz pd3
	mvi a,SPACE
	jmp pd3
pd2:	push psw
	xra a
	sta prz
	pop psw
pd3:	call putch
	inr b
	ret

hudinit:
	lxi h,thud
	call prtab
	lda level
	inr a
	mvi b,8
	mvi c,20
	call prnum3
	mvi a,0FFh
	sta ohp
	sta oam
	lxi h,0FFFFh
	shld osc
	ret
prkey:	lxi h,tkey
	jmp prtab
hud:	mvi a,11
	sta prcol
	lda hp
	lxi h,ohp
	cmp m
	jz hu1
	mov m,a
	mvi b,8
	mvi c,80
	call prnum3
	call hpbar
hu1:	mvi a,11
	sta prcol
	lda ammo
	lxi h,oam
	cmp m
	jz hu2
	mov m,a
	mvi b,8
	mvi c,50
	call prnum3
hu2:	lhld score
	xchg
	lhld osc
	mov a,h
	cmp d
	jnz hu3
	mov a,l
	cmp e
	jz blip
hu3:	xchg
	shld osc
prscore:
	mvi a,11
	sta prcol
	lhld score
	mvi b,6
	mvi c,35
	call prnum5
; точка игрока на автокарте
blip:	lda bx
	mov c,a
	lda by
	mov b,a
	lda px+1
	mov e,a
	lda py+1
	mov d,a
	cmp b
	jnz bl1
	mov a,e
	cmp c
	rz
bl1:	push d
	mov a,b
	ora c
	mvi a,0
	cnz mapdot
	pop d
	mov c,e
	mov b,d
	mov a,c
	sta bx
	mov a,b
	sta by
	mvi a,10
	jmp mapdot
; полоска здоровья: 13 байт
hpbar:	lda hp
	mov c,a
	mvi b,3
hb1:	mvi e,0
	mov a,c
	cpi 8
	jc hb2
	mvi e,0FFh
	sui 8
	jmp hb3
hb2:	lxi h,barm
	add l
	mov l,a
	jnc hb2a
	inr h
hb2a:	mov e,m
	xra a
hb3:	mov c,a
	mvi d,6
	mov a,b
	adi 80h
	mov h,a
	mvi l,70
hb4:	mov m,e
	push h
	mov a,h
	adi 40h
	mov h,a
	mov m,e
	pop h
	inr l
	dcr d
	jnz hb4
	inr b
	mov a,b
	cpi 16
	jnz hb1
	ret
barm:	db 0,80h,0C0h,0E0h,0F0h,0F8h,0FCh,0FEh

; клетка B=y,C=x на автокарте 2x2, A=цвет (бит1, бит3; план 0 всегда 1)
mapdot:	mov d,a
	mov a,c
	ani 3
	mov e,a
	mvi a,0C0h
md_1:	dcr e
	jm md_2
	rrc
	rrc
	jmp md_1
md_2:	mov e,a
	mov a,c
	rrc
	rrc
	ani 7
	adi 0C0h+21
	mov h,a
	mov a,b
	add a
	cma
	adi 90
	mov l,a
	mov a,d
	ani 2
	call md_3
	mov a,h
	sui 40h
	mov h,a
	mov a,d
	ani 8
md_3:	push h
	jz md_4
	mov a,m
	ora e
	mov m,a
	inr l
	mov a,m
	ora e
	mov m,a
	pop h
	ret
md_4:	mov a,e
	cma
	mov e,a
	ana m
	mov m,a
	inr l
	mov a,m
	ana e
	mov m,a
	mov a,e
	cma
	mov e,a
	pop h
	ret
; первая встреча луча с клеткой: на автокарту. BC - адрес клетки
seen:	push h
	push d
	push b
	ldax b
	ori 20h
	stax b
	mov d,a
	lda gunon
	ora a
	jz se1
	mov a,d
	ani 40h
	mvi a,2
	jz se0
	mvi a,10
se0:	mov d,a
	mov a,b
	sui MAPPG
	mov b,a
	mov a,d
	call mapdot
se1:	pop b
	pop d
	pop h
	ret

; крупная надпись КАЗЕМАТ: знак 5x7 -> 3 байта на 28 строк
logo:	lxi h,logot
	mvi b,5
lg1:	mov a,m
	cpi 0FFh
	rz
	inx h
	push h
	push b
	mov e,a
	mvi d,0
	lxi h,font
	dad d
	dad d
	dad d
	dad d
	dad d
	dad d
	dad d
	xchg
	mvi c,72
	mvi a,7
lg2:	push psw
	ldax d
	inx d
	push d
	push b
	mov d,a
	mvi e,3
lg3:	mvi a,0
	mov l,a
	mov a,d
	add a
	mov d,a
	mov a,l
	jnc lg4
	ori 0F0h
lg4:	mov l,a
	mov a,d
	add a
	mov d,a
	mov a,l
	jnc lg5
	ori 0Fh
lg5:	push d
	mov e,a
	mov l,c
	mvi d,3
lg6:	mov a,b
	adi 80h
	mov h,a
	mov m,e
	mov a,b
	adi 0C0h
	mov h,a
	mov m,e
	mov a,c
	cpi 84
	jnc lg7
	mov a,b
	adi 0E0h
	mov h,a
	mov a,e
	cma
	mov m,a
lg7:	inr l
	dcr d
	jnz lg6
	pop d
	inr b
	dcr e
	jnz lg3
	pop b
	pop d
	mov a,c
	adi 4
	mov c,a
	pop psw
	dcr a
	jnz lg2
	pop b
	pop h
	inr b
	inr b
	inr b
	jmp lg1
