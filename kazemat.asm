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
	mvi d,(t_dlo >> 8)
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
	mvi d,(t_dlo >> 8)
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
	mvi h,(t_lc >> 8)
	mov a,m
	sub b
	mov l,a
	mvi h,(t_hc >> 8)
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
	mvi h,(t_lb >> 8)
	mov a,m
	sub b
	mov l,a
	mvi h,(t_hb >> 8)
	mov a,m
	ret
hg_a:	mov l,e
	mvi h,(t_la >> 8)
	mov a,m
	sub b
	mov l,a
	mvi h,(t_ha >> 8)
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
	mvi h,(t_sqh >> 8)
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
	mvi h,(t_sqh >> 8)
	jnc mu2
	inr h
mu2:	mov l,a
	mov a,m
	mvi h,(t_sqh >> 8)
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
	mvi h,(t_sqh >> 8)
	jnc mh2
	inr h
mh2:	mov l,a
	mov a,m
	mvi h,(t_sqh >> 8)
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
	adi t_desc & 0FFh
	mov l,a
	mvi h,(t_desc >> 8)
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
	mvi d,(fst >> 8)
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
	mvi d,(t_sin >> 8)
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


; ================= ДАННЫЕ (создано gen.py) =================
SPACE equ 53
NLEV equ 10
pal0:
	db 82,73,155,245,83,73,155,245,82,10,21,119,83,10,21,119
pal1:	; ранение
	db 5,73,155,245,14,73,155,245,5,10,21,119,14,10,21,119
pal2:	; находка
	db 99,73,155,245,108,73,155,245,99,10,21,119,108,10,21,119
blk0:
br1:	ldax d
	inr e
	mov m,a
	inr l
	ret
br2:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br3:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br4:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br5:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br6:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br7:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br8:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br9:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br10:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br11:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br12:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br13:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br14:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br15:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
br16:	ldax d
	inr e
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
bs2:	ldax d
	inr e
	inr e
	mov m,a
	inr l
	ret
bs3:	ldax d
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bs4:	ldax d
	inr e
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bs5:	ldax d
	inr e
	inr e
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bs6:	ldax d
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bs7:	ldax d
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bs8:	ldax d
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	inr e
	mov m,a
	inr l
	ret
bexit:	lxi sp,0
bexj:	jmp 0
blkend:
blktab:	dw bexit,bs8,bs7,bs6,bs5,bs4,bs3,bs2,br16,br15,br14,br13,br12,br11,br10,br9,br8,br7,br6,br5,br4,br3,br2,br1
t_tab:	dw rowbuf+2638,rowbuf+2638,rowbuf+2638,rowbuf+2620,rowbuf+2598,rowbuf+2450,rowbuf+2362,rowbuf+2228,rowbuf+2114,rowbuf+2030,rowbuf+1894,rowbuf+1794,rowbuf+1632,rowbuf+1516,rowbuf+1392,rowbuf+1260,40960,41216,41472,41728,41984,42240,42496,42752,43008,43264,43520,43776,44032,44288,44544,44800,45056,45312,45568,45824,46080,46336,46592,46848,47104,47360,47616,47872,48128,48384,48640,rowbuf+0,rowbuf+70,rowbuf+140,rowbuf+210,rowbuf+280,rowbuf+350,rowbuf+420,rowbuf+490,rowbuf+560,rowbuf+630,rowbuf+700,rowbuf+770,rowbuf+840,rowbuf+910,rowbuf+980,rowbuf+1050,rowbuf+1120,rowbuf+1190,rowbuf+1326,rowbuf+1454,rowbuf+1574,rowbuf+1686,rowbuf+1740,rowbuf+1844,rowbuf+1940,rowbuf+1986,rowbuf+2072,rowbuf+2152,rowbuf+2190,rowbuf+2262,rowbuf+2296,rowbuf+2330,rowbuf+2392,rowbuf+2422,rowbuf+2476,rowbuf+2502,rowbuf+2526,rowbuf+2550,rowbuf+2574
NK equ 86
t_fr:	dw fr_stand,fr_walk,fr_shoot,fr_die,fr_dead,fr_ammo,fr_med,fr_gold,fr_key,fr_lamp
fr_stand:	dw spc0,spc0,spc0,spc1,spc2,spc3,spc4,spc5,spc5,spc6,spc3,spc2,spc1,spc0,spc0,spc0
fr_walk:	dw spc0,spc0,spc7,spc8,spc9,spc10,spc11,spc12,spc12,spc13,spc14,spc15,spc1,spc0,spc0,spc0
fr_shoot:	dw spc0,spc0,spc0,spc16,spc17,spc18,spc19,spc20,spc20,spc21,spc18,spc17,spc16,spc0,spc0,spc0
fr_die:	dw spc0,spc22,spc23,spc24,spc25,spc26,spc27,spc28,spc29,spc30,spc31,spc32,spc33,spc34,spc35,spc0
fr_dead:	dw spc0,spc36,spc37,spc37,spc38,spc39,spc40,spc41,spc42,spc43,spc39,spc39,spc44,spc45,spc46,spc46
fr_ammo:	dw spc0,spc0,spc0,spc0,spc47,spc48,spc49,spc48,spc49,spc48,spc49,spc50,spc0,spc0,spc0,spc0
fr_med:	dw spc0,spc0,spc0,spc0,spc47,spc51,spc52,spc53,spc53,spc52,spc51,spc47,spc0,spc0,spc0,spc0
fr_gold:	dw spc0,spc0,spc0,spc0,spc54,spc55,spc56,spc57,spc58,spc59,spc55,spc54,spc0,spc0,spc0,spc0
fr_key:	dw spc0,spc0,spc0,spc60,spc61,spc62,spc62,spc61,spc60,spc60,spc63,spc63,spc60,spc63,spc0,spc0
fr_lamp:	dw spc0,spc0,spc0,spc64,spc65,spc65,spc66,spc67,spc67,spc66,spc65,spc65,spc64,spc0,spc0,spc0
spc0:	db 255
spc1:	db 10,0,12,3,17,2,255
spc2:	db 1,1,11,0,18,2,255
spc3:	db 4,1,10,2,11,1,12,2,16,1,19,2,255
spc4:	db 4,1,10,2,11,1,12,2,13,1,19,2,20,0,22,3,23,1,24,3,25,1,26,2,27,1,255
spc5:	db 5,0,7,1,10,2,11,1,12,2,13,1,15,2,16,1,17,2,18,3,19,2,20,3,21,1,24,3,25,1,27,2,255
spc6:	db 4,1,10,2,11,1,12,2,13,1,19,2,20,0,22,3,23,1,24,3,25,1,27,2,255
spc7:	db 1,1,255
spc8:	db 4,1,10,0,12,3,17,2,255
spc9:	db 4,1,7,2,11,0,18,2,255
spc10:	db 3,0,4,1,10,2,11,1,12,2,16,1,19,2,255
spc11:	db 5,0,10,2,11,1,12,2,13,1,19,2,20,0,22,3,23,1,24,3,25,1,26,2,27,1,255
spc12:	db 6,0,7,1,10,2,11,1,12,2,13,1,15,2,16,1,17,2,18,3,19,2,20,3,21,1,24,3,25,1,27,2,255
spc13:	db 2,0,3,1,6,0,10,2,11,1,12,2,13,1,19,2,20,0,22,3,23,1,24,3,25,1,27,2,255
spc14:	db 2,0,5,1,10,2,11,1,12,2,16,1,19,2,255
spc15:	db 2,0,5,1,8,2,11,0,18,2,255
spc16:	db 14,0,17,2,255
spc17:	db 1,1,13,0,18,2,255
spc18:	db 4,1,10,2,12,1,19,2,255
spc19:	db 4,1,10,2,15,1,19,2,20,0,22,3,23,1,24,3,25,1,26,2,27,1,255
spc20:	db 5,0,7,1,9,2,11,1,15,3,17,2,18,3,19,2,20,3,21,1,24,3,25,1,27,2,255
spc21:	db 4,1,10,2,15,1,19,2,20,0,22,3,23,1,24,3,25,1,27,2,255
spc22:	db 8,0,9,3,255
spc23:	db 1,1,8,0,9,3,10,2,255
spc24:	db 2,1,3,2,8,0,11,2,255
spc25:	db 2,1,5,2,9,0,11,2,255
spc26:	db 2,1,6,2,9,1,12,2,255
spc27:	db 3,0,6,2,7,1,12,2,14,0,15,1,16,0,17,1,18,2,255
spc28:	db 4,0,6,2,7,1,10,2,11,3,12,2,13,1,14,3,15,1,16,3,17,1,19,2,255
spc29:	db 3,0,6,2,9,1,12,2,13,1,16,3,17,1,19,2,255
spc30:	db 2,1,6,2,7,1,12,2,14,3,15,1,16,3,17,1,19,2,255
spc31:	db 2,1,6,2,7,1,12,2,13,0,16,3,17,1,19,2,255
spc32:	db 2,1,6,2,7,0,8,2,10,0,11,2,16,0,17,1,18,2,255
spc33:	db 1,1,9,0,11,2,255
spc34:	db 8,0,9,3,11,2,255
spc35:	db 8,0,9,3,10,2,255
spc36:	db 3,1,255
spc37:	db 4,1,255
spc38:	db 1,1,3,2,255
spc39:	db 4,2,255
spc40:	db 5,2,255
spc41:	db 2,1,5,2,255
spc42:	db 1,2,2,1,4,2,255
spc43:	db 1,2,2,1,3,2,255
spc44:	db 1,1,2,2,3,1,4,2,255
spc45:	db 3,3,255
spc46:	db 2,3,255
spc47:	db 6,1,255
spc48:	db 1,1,2,2,3,1,4,2,5,3,6,1,255
spc49:	db 1,1,2,2,6,1,255
spc50:	db 3,1,4,2,5,3,6,1,255
spc51:	db 1,1,6,3,7,1,255
spc52:	db 1,1,3,3,4,1,6,3,7,1,255
spc53:	db 1,1,2,3,5,1,6,3,7,1,255
spc54:	db 6,0,8,2,9,3,255
spc55:	db 1,2,5,0,7,2,9,3,255
spc56:	db 2,2,4,0,6,2,9,3,255
spc57:	db 2,3,3,2,9,3,255
spc58:	db 9,3,255
spc59:	db 1,3,2,2,4,0,6,2,9,3,255
spc60:	db 2,0,4,3,255
spc61:	db 1,0,5,3,255
spc62:	db 1,0,2,3,4,1,5,3,255
spc63:	db 4,3,255
spc64:	db 25,0,27,1,255
spc65:	db 24,0,27,3,28,1,255
spc66:	db 24,0,27,3,28,2,29,1,255
spc67:	db 24,0,27,3,28,2,32,1,255
; пистолет: скомпилированный спрайт, по столбцам
gun0:
	mvi h,224+GUNC+0
	mvi l,112
	mov a,m
	ani 240
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	mvi h,192+GUNC+0
	mvi l,112
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	mov m,a
	inr l
	mov a,m
	ani 254
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	mov m,a
	mvi h,128+GUNC+0
	mvi l,112
	mov a,m
	ani 240
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 252
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 254
	ori 1
	mov m,a
	ret
gun1:
	mvi h,224+GUNC+1
	mvi l,112
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,0
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,0
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,0
	inr l
	mvi m,255
	inr l
	mvi m,240
	inr l
	mvi m,255
	inr l
	mvi m,248
	inr l
	mvi m,255
	inr l
	mov a,m
	ani 192
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 63
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 63
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 12
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 6
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 6
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 7
	mov m,a
	mvi h,192+GUNC+1
	mvi l,112
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,127
	inr l
	mvi m,112
	inr l
	mvi m,95
	inr l
	mvi m,16
	inr l
	mov a,m
	ani 192
	ori 31
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 16
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 31
	mov m,a
	inr l
	mov a,m
	ani 192
	ori 24
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 224
	ori 15
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 240
	ori 7
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 3
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 2
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 2
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 1
	mov m,a
	inr l
	mov a,m
	ani 248
	ori 1
	mov m,a
	mvi h,128+GUNC+1
	mvi l,112
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,192
	inr l
	mvi m,192
	inr l
	mvi m,192
	inr l
	mvi m,192
	inr l
	mov a,m
	ani 192
	mov m,a
	inr l
	mov a,m
	ani 192
	mov m,a
	inr l
	mov a,m
	ani 192
	mov m,a
	inr l
	mov a,m
	ani 192
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 224
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 240
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	inr l
	mov a,m
	ani 248
	mov m,a
	ret
gun2:
	mvi h,224+GUNC+2
	mvi l,112
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,254
	inr l
	mvi m,254
	inr l
	mvi m,126
	inr l
	mvi m,254
	inr l
	mvi m,252
	inr l
	mvi m,252
	inr l
	mvi m,124
	inr l
	mvi m,252
	inr l
	mvi m,248
	inr l
	mvi m,248
	inr l
	mvi m,120
	inr l
	mvi m,248
	inr l
	mvi m,93
	inr l
	mvi m,253
	inr l
	mvi m,61
	inr l
	mvi m,255
	inr l
	mov a,m
	ani 3
	ori 60
	mov m,a
	inr l
	mov a,m
	ani 3
	ori 252
	mov m,a
	inr l
	mov a,m
	ani 3
	ori 60
	mov m,a
	inr l
	mov a,m
	ani 3
	ori 252
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 56
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 112
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 96
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 96
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	mvi h,192+GUNC+2
	mvi l,112
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,191
	inr l
	mvi m,162
	inr l
	mvi m,2
	inr l
	mvi m,194
	inr l
	mvi m,0
	inr l
	mov a,m
	ani 3
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 3
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 7
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	mvi h,128+GUNC+2
	mvi l,112
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,255
	inr l
	mvi m,67
	inr l
	mvi m,67
	inr l
	mvi m,3
	inr l
	mvi m,3
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 3
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 7
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 15
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	inr l
	mov a,m
	ani 31
	mov m,a
	ret
gun3:
	mvi h,224+GUNC+3
	mvi l,112
	mov a,m
	ani 15
	ori 16
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 16
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 32
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 32
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 32
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 32
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 64
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 64
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 64
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 64
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	mvi h,192+GUNC+3
	mvi l,112
	mov a,m
	ani 15
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	mov m,a
	inr l
	mov a,m
	ani 127
	mov m,a
	inr l
	mov a,m
	ani 127
	mov m,a
	inr l
	mov a,m
	ani 127
	mov m,a
	mvi h,128+GUNC+3
	mvi l,112
	mov a,m
	ani 15
	ori 240
	mov m,a
	inr l
	mov a,m
	ani 15
	ori 240
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 31
	ori 224
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 63
	ori 192
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	inr l
	mov a,m
	ani 127
	ori 128
	mov m,a
	ret
flashd:
	db 6,7,3,3,127,63,3,6,14,12,8,0,0,0,16,48
	db 112,96,192,252,254,192,192,224,96,32,0,0
font:	; 7 байт на знак, снизу вверх
	db 56,68,100,84,76,68,56,56,16,16,16,16,48,16,124,64
	db 32,24,4,68,56,120,4,4,56,4,4,120,8,8,124,72
	db 40,24,8,56,68,4,4,120,64,124,56,68,68,120,64,32
	db 24,32,32,32,16,8,4,124,56,68,68,56,68,68,56,48
	db 8,4,60,68,68,56,68,68,68,124,68,68,56,120,68,68
	db 120,64,64,124,120,68,68,120,68,68,120,64,64,64,64,64
	db 64,124,68,124,40,40,40,40,24,124,64,64,120,64,64,124
	db 84,84,56,16,56,84,84,56,68,4,24,4,68,56,68,68
	db 100,84,76,68,68,68,68,100,84,76,68,84,68,72,80,96
	db 80,72,68,68,36,36,36,36,36,28,68,68,68,84,84,108
	db 68,68,68,68,124,68,68,68,56,68,68,68,68,68,56,68
	db 68,68,68,68,68,124,64,64,64,120,68,68,120,56,68,64
	db 64,64,68,56,16,16,16,16,16,16,124,56,68,4,60,68
	db 68,68,16,16,56,84,84,56,16,68,40,16,16,16,40,68
	db 4,124,72,72,72,72,72,4,4,4,60,68,68,68,124,84
	db 84,84,84,84,84,4,124,84,84,84,84,84,56,36,36,56
	db 32,32,96,100,84,84,100,68,68,68,120,68,68,120,64,64
	db 64,56,68,4,28,4,68,56,72,84,84,116,84,84,72,68
	db 36,20,60,68,68,60,0,0,0,56,0,0,0,48,48,0
	db 0,0,0,0,32,16,48,0,0,0,0,16,0,16,16,16
	db 16,16,0,48,48,0,48,48,0,76,44,32,16,8,104,100
	db 64,32,32,16,8,8,4,8,16,32,32,32,16,8,32,16
	db 8,8,8,16,32,16,0,16,8,4,68,56,32,48,56,60
	db 56,48,32,0,0,0,0,0,0,0,0,16,16,124,16,16
	db 0
ttxt:
	db 14,59,11,42,0,6,42,255
	db 1,44,3,27,28,26,15,21,20,18,53,42,53,18,14,28,18,53,18,53,25,24,12,24,26,10,33,18,12,10,28,38,255
	db 1,34,3,27,27,53,42,53,34,10,13,53,12,11,24,20,53,53,53,10,26,2,53,42,53,12,37,31,24,14,255
	db 1,24,3,25,26,24,11,15,21,44,53,29,27,53,42,53,24,13,24,23,38,53,53,12,20,53,42,53,14,12,15,26,38,255
	db 10,14,11,23,10,16,22,18,53,25,26,24,11,15,21,255
	db 0,3,3,10,12,28,24,26,46,53,20,10,22,37,34,10,23,24,12,53,25,10,12,15,21,44,53,2,0,2,7,49,27,50,255
	db 255
thud:
	db 3,92,3,16,18,17,23,38,255
	db 3,62,3,25,10,28,26,24,23,37,255
	db 3,35,3,255
	db 3,20,3,39,28,10,16,255
	db 1,35,3,27,33,15,28,255
	db 23,96,3,20,10,26,28,10,255
	db 255
tkey:
	db 13,20,11,20,21,40,33,255
	db 255
txdead:
	db 11,80,11,12,37,53,25,24,13,18,11,21,18,255
	db 8,35,3,255
	db 9,14,3,25,26,24,11,15,21,53,42,53,27,23,24,12,10,255
	db 1,35,3,27,33,15,28,255
	db 255
txlev:
	db 9,84,11,39,28,10,16,53,25,26,24,19,14,15,23,45,255
	db 8,64,3,12,26,10,13,18,255
	db 23,64,3,48,255
	db 8,52,3,20,21,10,14,37,255
	db 23,52,3,48,255
	db 1,35,3,27,33,15,28,255
	db 8,8,3,25,26,24,11,15,21,53,42,53,14,10,21,38,34,15,255
	db 255
txwin:
	db 9,94,11,12,37,53,23,10,53,27,12,24,11,24,14,15,45,255
	db 9,80,3,20,10,17,15,22,10,28,53,25,24,17,10,14,18,255
	db 8,64,3,12,26,10,13,18,255
	db 23,64,3,48,255
	db 8,52,3,20,21,10,14,37,255
	db 23,52,3,48,255
	db 1,35,3,27,33,15,28,255
	db 255
logot:	db 20,10,17,15,22,10,28,255
snd_gun:
	db 2,0,131,3,0,135,4,0,143,4,0,159,0
snd_eg:
	db 2,0,135,3,0,143,4,0,159,0
snd_no:
	db 3,141,32,1,26,65,4,218,41,0
snd_door:
	db 2,180,83,2,32,78,2,62,73,2,239,68,2,26,65,2
	db 173,61,2,152,58,2,205,55,2,68,53,2,243,50,2,212
	db 48,2,224,46,0
snd_pain:
	db 2,184,11,2,243,13,3,193,17,0
snd_kill:
	db 2,196,9,2,184,11,2,166,14,3,136,19,3,162,26,4
	db 16,39,3,0,159,0
snd_hurt:
	db 2,106,24,2,0,143,3,159,36,0
snd_al:
	db 3,224,8,3,168,6,5,224,8,0
snd_am:
	db 2,130,6,2,226,4,0
snd_med:
	db 3,224,8,3,168,6,4,112,4,0
snd_gold:
	db 2,112,4,2,84,3,2,169,2,4,56,2,0
snd_key:
	db 3,220,5,3,232,3,3,220,5,5,238,2,0
snd_win:
	db 6,52,11,6,228,8,6,121,7,14,152,5,0
snd_die:
	db 6,166,14,6,189,16,6,136,19,8,106,24,20,212,48,0
mus0:
	db 9,1,2,9,0,2,9,1,3,9,4,3,9,5,2,9
	db 0,2,9,4,3,9,1,3,9,6,7,9,0,7,9,6
	db 8,9,9,8,9,4,7,9,0,7,9,1,8,9,9,8
	db 9,1,2,9,0,2,9,5,3,9,10,3,9,11,2,9
	db 0,2,9,5,3,9,4,3,9,5,7,9,4,7,9,1
	db 8,9,9,8,9,1,2,9,0,2,9,0,3,9,0,3
	db 9,12,13,9,0,13,9,1,14,9,5,14,9,15,13,9
	db 0,13,9,10,14,9,11,14,9,6,14,9,0,14,9,16
	db 17,9,5,17,9,10,14,9,0,14,9,11,17,9,5,17
	db 9,11,7,9,5,7,9,4,8,9,1,8,9,9,7,9
	db 0,7,9,6,8,9,0,8,9,1,2,9,0,2,9,6
	db 7,9,0,7,9,18,2,9,0,2,9,0,0,9,0,0
	db 0
notes:	dw 3409,13636,9101,3037,2867,4551,18202,12149,3612,2275,2554,4295,17181,11467,2148,3827,15306,6818
; чертежи этажей лежат в плане A000 под табло
t_lvl:	dw 41030,41568,42337,43117,43875,44629,45399,46180,46947,47956
LVROW equ 70
LVTOP equ 110
LVLEN equ 1237
tqy:
	db 20,6,11,52,14,10,255
	db 25,6,3,53,23,15,28,255
	db 255
tqn:
	db 20,6,3,53,14,10,255
	db 25,6,11,52,23,15,28,255
	db 255
tq:
	db 3,6,3,12,37,19,28,18,53,12,53,22,15,23,40,51,255
	db 255
tqc:
	db 3,6,3,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,53,255
	db 255
	org ($+255) & 0FF00h
fst:		mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	mov m,a
	inr l
	ret
t_desc:	; стр.плана0, мл., стр.плана1, мл.
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db (rega >> 8)+0,32,(rega >> 8)+0,64,(rega >> 8)+0,96,(rega >> 8)+0,128
	db (rega >> 8)+0,64,(rega >> 8)+0,32,(rega >> 8)+0,128,(rega >> 8)+0,96
	db (rega >> 8)+0,160,(rega >> 8)+0,192,(rega >> 8)+0,224,(rega >> 8)+16,32
	db (rega >> 8)+0,192,(rega >> 8)+0,160,(rega >> 8)+16,32,(rega >> 8)+0,224
	db (rega >> 8)+16,64,(rega >> 8)+16,96,(rega >> 8)+16,128,(rega >> 8)+16,160
	db (rega >> 8)+16,96,(rega >> 8)+16,64,(rega >> 8)+16,160,(rega >> 8)+16,128
	db (rega >> 8)+16,192,(rega >> 8)+16,224,(rega >> 8)+16,192,(rega >> 8)+16,224
	db (rega >> 8)+16,224,(rega >> 8)+16,192,(rega >> 8)+16,224,(rega >> 8)+16,192
	db (rega >> 8)+32,0,(rega >> 8)+32,32,(rega >> 8)+32,64,(rega >> 8)+32,96
	db (rega >> 8)+32,32,(rega >> 8)+32,0,(rega >> 8)+32,96,(rega >> 8)+32,64
	db (rega >> 8)+32,128,(rega >> 8)+32,160,(rega >> 8)+32,192,(rega >> 8)+32,224
	db (rega >> 8)+32,160,(rega >> 8)+32,128,(rega >> 8)+32,224,(rega >> 8)+32,192
t_ang:
	dw 65444,65450,65457,65464,65471,65479,65487,65495,65503,65512,65521,65529,2,11,20,28,37,45,53,61,68,76,82,89,95
t_cof:	; поправка "рыбьего глаза" в логарифмах
	db 16,13,11,9,7,6,4,3,2,1,0,0,0,0,1,1
	db 2,4,5,7,8,10,12,15,17
t_kv:	; видимая полувысота
	db 2,2,2,3,4,5,6,7,8,9,10,11,12,13,14,15
	db 16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
	db 32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47
	db 48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63
	db 64,64,64,64,64,64,64,64,64,64,64,64,64,64,64,64
	db 64,64,64,64,64,64
t_kr:	; полная полувысота
	db 2,2,2,3,4,5,6,7,8,9,10,11,12,13,14,15
	db 16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
	db 32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47
	db 48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63
	db 64,70,74,80,85,91,98,104,112,119,128,137,146,157,168,179
	db 192,205,220,235,252,255
t_du:	; шаг текстуры спрайта на 4 пикселя, 8.8
	dw 4096,4096,4096,2731,2048,1638,1365,1170,1024,910,819,745,683,630,585,546,512,482,455,431,410,390,372,356,341,328,315,303,293,282,273,264,256,248,241,234,228,221,216,210,205,200,195,191,186,182,178,174,171,167,164,161,158,155,152,149,146,144,141,139,137,134,132,130,128,117,111,102,96,90,84,79,73,69,64,60,56,52,49,46,43,40,37,35,33,32
	org ($+255) & 0FF00h
orblk:		mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	mov a,m
	ora b
	mov m,a
	inr l
	ret
anblk:		mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	mov a,m
	ana b
	mov m,a
	inr l
	ret
	org ($+255) & 0FF00h
; ---- таблицы, выровненные на страницу ----
t_dlo:	; 256/sin, мл.
	db 0,0,49,145,57,163,20,189,47,42,136,47,13,22,65,136
	db 229,85,212,97,249,154,68,246,173,107,45,244,191,142,96,53
	db 12,230,194,161,129,98,70,43,17,248,225,203,181,161,142,123
	db 105,88,72,56,41,26,12,254,241,229,217,205,194,183,172,162
	db 152,142,133,124,115,107,99,91,83,75,68,61,54,47,41,34
	db 28,22,16,10,5,255,250,245,239,234,230,225,220,216,211,207
	db 203,199,194,191,187,183,179,176,172,168,165,162,158,155,152,149
	db 146,143,140,137,135,132,129,126,124,121,119,116,114,112,109,107
	db 105,103,101,99,96,94,92,90,89,87,85,83,81,79,78,76
	db 74,73,71,70,68,66,65,63,62,61,59,58,56,55,54,53
	db 51,50,49,48,46,45,44,43,42,41,40,39,38,37,36,35
	db 34,33,32,31,30,29,28,28,27,26,25,24,24,23,22,21
	db 21,20,19,19,18,17,17,16,16,15,14,14,13,13,12,12
	db 11,11,10,10,9,9,9,8,8,7,7,7,6,6,6,5
	db 5,5,4,4,4,3,3,3,3,2,2,2,2,2,1,1
	db 1,1,1,1,1,1,0,0,0,0,0,0,0,0,0,0
t_dhi:	; 256/sin, ст.
	db 100,100,65,46,36,29,25,21,19,17,15,14,13,12,11,10
	db 9,9,8,8,7,7,7,6,6,6,6,5,5,5,5,5
	db 5,4,4,4,4,4,4,4,4,3,3,3,3,3,3,3
	db 3,3,3,3,3,3,3,2,2,2,2,2,2,2,2,2
	db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
	db 2,2,2,2,2,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
t_sin:	; sin четверти
	db 1,2,4,5,7,9,10,12,13,15,16,18,20,21,23,24
	db 26,27,29,31,32,34,35,37,38,40,41,43,45,46,48,49
	db 51,52,54,55,57,58,60,61,63,64,66,68,69,71,72,74
	db 75,77,78,80,81,83,84,86,87,88,90,91,93,94,96,97
	db 99,100,102,103,104,106,107,109,110,112,113,114,116,117,119,120
	db 121,123,124,125,127,128,130,131,132,134,135,136,138,139,140,142
	db 143,144,145,147,148,149,151,152,153,154,156,157,158,159,161,162
	db 163,164,165,167,168,169,170,171,173,174,175,176,177,178,179,180
	db 182,183,184,185,186,187,188,189,190,191,192,193,194,195,196,197
	db 198,199,200,201,202,203,204,205,206,207,208,209,210,211,212,212
	db 213,214,215,216,217,218,218,219,220,221,222,222,223,224,225,225
	db 226,227,228,228,229,230,230,231,232,232,233,234,234,235,236,236
	db 237,237,238,239,239,240,240,241,241,242,242,243,243,244,244,245
	db 245,246,246,247,247,247,248,248,249,249,249,250,250,250,251,251
	db 251,252,252,252,252,253,253,253,253,254,254,254,254,254,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
t_sqh:	; n*n/4, старший байт (умножение по квадратам)
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,2,2
	db 2,2,2,2,2,2,2,2,3,3,3,3,3,3,3,3
	db 4,4,4,4,4,4,4,4,5,5,5,5,5,5,5,6
	db 6,6,6,6,6,7,7,7,7,7,7,8,8,8,8,8
	db 9,9,9,9,9,9,10,10,10,10,10,11,11,11,11,12
	db 12,12,12,12,13,13,13,13,14,14,14,14,15,15,15,15
	db 16,16,16,16,17,17,17,17,18,18,18,18,19,19,19,19
	db 20,20,20,21,21,21,21,22,22,22,23,23,23,24,24,24
	db 25,25,25,25,26,26,26,27,27,27,28,28,28,29,29,29
	db 30,30,30,31,31,31,32,32,33,33,33,34,34,34,35,35
	db 36,36,36,37,37,37,38,38,39,39,39,40,40,41,41,41
	db 42,42,43,43,43,44,44,45,45,45,46,46,47,47,48,48
	db 49,49,49,50,50,51,51,52,52,53,53,53,54,54,55,55
	db 56,56,57,57,58,58,59,59,60,60,61,61,62,62,63,63
	db 64,64,65,65,66,66,67,67,68,68,69,69,70,70,71,71
	db 72,72,73,73,74,74,75,76,76,77,77,78,78,79,79,80
	db 81,81,82,82,83,83,84,84,85,86,86,87,87,88,89,89
	db 90,90,91,92,92,93,93,94,95,95,96,96,97,98,98,99
	db 100,100,101,101,102,103,103,104,105,105,106,106,107,108,108,109
	db 110,110,111,112,112,113,114,114,115,116,116,117,118,118,119,120
	db 121,121,122,123,123,124,125,125,126,127,127,128,129,130,130,131
	db 132,132,133,134,135,135,136,137,138,138,139,140,141,141,142,143
	db 144,144,145,146,147,147,148,149,150,150,151,152,153,153,154,155
	db 156,157,157,158,159,160,160,161,162,163,164,164,165,166,167,168
	db 169,169,170,171,172,173,173,174,175,176,177,178,178,179,180,181
	db 182,183,183,184,185,186,187,188,189,189,190,191,192,193,194,195
	db 196,196,197,198,199,200,201,202,203,203,204,205,206,207,208,209
	db 210,211,212,212,213,214,215,216,217,218,219,220,221,222,223,224
	db 225,225,226,227,228,229,230,231,232,233,234,235,236,237,238,239
	db 240,241,242,243,244,245,246,247,248,249,250,251,252,253,254,255
t_la:	; log2 дальности <1
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 20,23,26,28,31,33,36,38,41,43,45,47,49,51,54,55
	db 57,59,61,63,65,67,68,70,72,73,75,76,78,80,81,83
	db 84,85,87,88,90,91,92,94,95,96,97,99,100,101,102,103
	db 105,106,107,108,109,110,111,112,113,114,115,116,118,119,119,120
	db 121,122,123,124,125,126,127,128,129,130,131,131,132,133,134,135
	db 136,136,137,138,139,140,140,141,142,143,144,144,145,146,147,147
	db 148,149,149,150,151,152,152,153,154,154,155,156,156,157,158,158
	db 159,160,160,161,161,162,163,163,164,164,165,166,166,167,167,168
	db 169,169,170,170,171,171,172,173,173,174,174,175,175,176,176,177
	db 177,178,178,179,179,180,180,181,182,182,183,183,183,184,184,185
	db 185,186,186,187,187,188,188,189,189,190,190,191,191,191,192,192
	db 193,193,194,194,195,195,195,196,196,197,197,198,198,198,199,199
	db 200,200,200,201,201,202,202,203,203,203,204,204,204,205,205,206
	db 206,206,207,207,208,208,208,209,209,209,210,210,211,211,211,212
t_lb:	; log2 дальности 1..4
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 21,22,24,25,26,28,29,30,32,33,34,35,36,38,39,40
	db 41,42,43,45,46,47,48,49,50,51,52,53,54,55,56,57
	db 58,59,60,61,62,63,63,64,65,66,67,68,69,70,70,71
	db 72,73,74,75,75,76,77,78,78,79,80,81,81,82,83,84
	db 84,85,86,86,87,88,89,89,90,91,91,92,93,93,94,95
	db 95,96,96,97,98,98,99,100,100,101,101,102,103,103,104,104
	db 105,105,106,107,107,108,108,109,109,110,110,111,112,112,113,113
	db 114,114,115,115,116,116,117,117,118,118,119,119,120,120,121,121
	db 122,122,123,123,124,124,125,125,125,126,126,127,127,128,128,129
	db 129,129,130,130,131,131,132,132,133,133,133,134,134,135,135,135
	db 136,136,137,137,138,138,138,139,139,140,140,140,141,141,141,142
	db 142,143,143,143,144,144,145,145,145,146,146,146,147,147,147,148
t_lc:	; log2 дальности >4
	db 20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20
	db 23,28,33,38,43,47,51,55,59,63,67,70,73,76,80,83
	db 85,88,91,94,96,99,101,103,106,108,110,112,114,116,119,120
	db 122,124,126,128,130,131,133,135,136,138,140,141,143,144,146,147
	db 149,150,152,153,154,156,157,158,160,161,162,163,164,166,167,168
	db 169,170,171,173,174,175,176,177,178,179,180,181,182,183,184,185
	db 186,187,188,189,190,191,191,192,193,194,195,196,197,198,198,199
	db 200,201,202,203,203,204,205,206,206,207,208,209,209,210,211,212
	db 212,213,214,214,215,216,217,217,218,219,219,220,221,221,222,223
	db 223,224,224,225,226,226,227,228,228,229,229,230,231,231,232,232
	db 233,233,234,235,235,236,236,237,237,238,238,239,240,240,241,241
	db 242,242,243,243,244,244,245,245,246,246,247,247,248,248,249,249
	db 250,250,251,251,252,252,253,253,253,254,254,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
t_ha:	; -> индекс высоты
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,85,85,85,85,85,85,85,85,85,85,85,85,85
	db 85,85,85,84,84,84,84,83,83,83,83,83,83,82,82,82
	db 82,82,82,81,81,81,81,81,81,80,80,80,80,80,80,80
	db 79,79,79,79,79,79,78,78,78,78,78,78,77,77,77,77
	db 77,77,76,76,76,76,76,76,76,75,75,75,75,75,75,74
	db 74,74,74,74,74,73,73,73,73,73,73,72,72,72,72,72
	db 72,72,71,71,71,71,71,71,70,70,70,70,70,70,69,69
	db 69,69,69,69,69,68,68,68,68,68,67,67,67,67,67,67
	db 67,66,66,66,66,66,66,65,65,65,65,65,65,65,64,64
	db 64,64,64,63,62,62,61,60,60,59,58,58,57,56,56,55
	db 55,54,53,53,52,52,51,51,50,50,49,49,48,47,47,46
t_hb:
	db 69,69,69,69,69,68,68,68,68,68,67,67,67,67,67,67
	db 67,66,66,66,66,66,66,65,65,65,65,65,65,65,64,64
	db 64,64,64,63,62,62,61,60,60,59,58,58,57,56,56,55
	db 55,54,53,53,52,52,51,51,50,50,49,49,48,47,47,46
	db 46,45,45,44,44,44,43,43,42,42,41,41,40,40,39,39
	db 39,38,38,37,37,37,36,36,35,35,35,34,34,34,33,33
	db 32,32,32,31,31,31,30,30,30,29,29,29,29,28,28,28
	db 27,27,27,26,26,26,26,25,25,25,25,24,24,24,23,23
	db 23,23,22,22,22,22,22,21,21,21,21,20,20,20,20,20
	db 19,19,19,19,18,18,18,18,18,18,17,17,17,17,17,16
	db 16,16,16,16,16,15,15,15,15,15,15,14,14,14,14,14
	db 14,14,13,13,13,13,13,13,13,12,12,12,12,12,12,12
	db 11,11,11,11,11,11,11,11,11,10,10,10,10,10,10,10
	db 10,10,9,9,9,9,9,9,9,9,9,9,8,8,8,8
	db 8,8,8,8,8,8,8,8,7,7,7,7,7,7,7,7
	db 7,7,7,7,7,6,6,6,6,6,6,6,6,6,6,6
t_hc:
	db 23,23,22,22,22,22,22,21,21,21,21,20,20,20,20,20
	db 19,19,19,19,18,18,18,18,18,18,17,17,17,17,17,16
	db 16,16,16,16,16,15,15,15,15,15,15,14,14,14,14,14
	db 14,14,13,13,13,13,13,13,13,12,12,12,12,12,12,12
	db 11,11,11,11,11,11,11,11,11,10,10,10,10,10,10,10
	db 10,10,9,9,9,9,9,9,9,9,9,9,8,8,8,8
	db 8,8,8,8,8,8,8,8,7,7,7,7,7,7,7,7
	db 7,7,7,7,7,6,6,6,6,6,6,6,6,6,6,6
	db 6,6,6,6,6,5,5,5,5,5,5,5,5,5,5,5
	db 5,5,5,5,5,5,5,4,4,4,4,4,4,4,4,4
	db 4,4,4,4,4,4,4,4,4,4,4,4,4,4,3,3
	db 3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
	db 3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2
	db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
	db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
	db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
rega:	; карта 32x32 с шагом 256 и текстуры в тех же страницах
MAPPG equ (rega >> 8)

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,245,240,240,250,240,240,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,165,85,170,85,255
	db 0,10,15,15,5,15,15,15,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,250,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,245,245,250,245,250,245,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,165,170,85,255
	db 0,10,15,15,15,15,15,15,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,95,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,170,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,170,0,0,255,255,85,0,0,0,0,0,255
	db 255,95,15,15,15,15,15,255,255,85,85,90,85,170,85,255
	db 0,170,255,255,85,255,255,255,0,170,255,255,255,255,255,255
	db 0,160,240,240,240,240,240,240,0,170,255,175,255,255,255,255
	db 255,85,0,0,170,0,0,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,85,85,170,85,255
	db 0,170,255,255,85,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,170,255,255,255,255
	db 255,85,85,170,85,170,90,255,255,85,5,0,0,0,5,255
	db 255,95,15,15,15,15,15,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,245,255,0,170,255,255,255,255,255,255
	db 0,160,240,240,240,240,240,240,0,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,160,0,0,255,255,85,0,0,0,0,10,255
	db 255,245,245,250,245,250,245,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,95,255,255,255,0,170,255,255,255,255,245,255
	db 0,10,15,15,15,15,15,15,0,170,255,255,255,255,255,255
	db 255,85,0,0,170,0,0,255,255,85,0,0,0,0,0,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,85,255,255,255,0,170,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,165,255,255,95,95,15,15,15,95,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,95,255,0,175,255,255,255,255,255,255
	db 15,15,15,15,15,15,15,15,15,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,170,255,255,85,85,0,0,0,85,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,0,5,0,255,255,85,0,0,0,0,160,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,250,255,255,0,170,255,255,255,255,95,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,85,0,0,0,0,170,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,90,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255
	db 0,170,245,255,255,255,255,255,0,255,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,240,255,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,0,85,0,255,255,95,15,15,15,15,15,255
	db 255,85,85,165,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,170,255,255,0,160,240,240,240,240,240,240
	db 0,170,255,250,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,85,0,255,255,85,0,0,0,0,0,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,170,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,165,170,85,165,85,255,255,255,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,255,85,85,170,85,170,85,255
	db 0,170,95,255,255,250,255,255,0,255,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,255,170,255,255,255,255,255,255
	db 255,85,170,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,0,80,0,255,255,245,245,250,245,250,245,255
	db 255,85,85,90,85,165,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,175,255,255,0,10,15,15,15,15,15,15
	db 0,170,255,175,255,250,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,85,0,255,255,255,255,255,255,255,255,255
	db 255,85,85,85,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,170,255,255,0,0,0,0,0,0,0,0
	db 0,170,255,170,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,85,170,85,90,85,255,255,255,95,175,95,175,95,175
	db 95,175,95,175,95,175,95,175,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,175,255,255,0,255,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,240,255,170,255,255,255,255,255,255
	db 255,85,85,170,85,85,85,255,255,255,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,90,85,255,255,95,95,175,95,175,95,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,175,255,255,0,160,240,240,240,240,240,240
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,85,85,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,170,255,255,0,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,255,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,255,95,95,175,95,175,95,255
	db 0,170,255,255,255,255,255,255,0,255,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,255,160,240,240,240,240,240,240
	db 255,85,85,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,90,255
	db 255,85,85,170,90,170,85,255,255,245,245,250,250,250,245,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,245,255
	db 0,170,255,255,245,255,255,255,0,10,15,15,5,15,15,15
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,0,0,0,0,0,0,0
	db 255,85,85,170,85,170,85,255,255,255,95,175,95,175,95,175
	db 95,175,95,175,95,175,95,175,255,245,240,240,240,240,240,255
	db 0,170,255,255,255,255,255,255,0,255,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,240,255,10,15,15,15,15,15,15
	db 255,85,85,170,85,170,85,255,255,255,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,255,255,255,255,255,255,255,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,95,15,15,15,15,15,255,255,85,85,170,85,170,165,255
	db 255,85,85,170,165,170,85,255,255,85,85,170,165,170,85,255
	db 0,160,240,240,240,240,240,240,0,170,255,255,255,255,95,255
	db 0,170,255,255,95,255,255,255,0,170,255,255,95,255,255,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,170,255
	db 255,85,85,170,170,170,85,255,255,85,85,170,170,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,85,255
	db 0,170,255,255,85,255,255,255,0,170,255,255,85,255,255,255
	db 255,95,95,175,95,175,95,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255
	db 0,160,240,240,240,240,240,240,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,245,245,250,245,250,245,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,170,85,255,255,85,90,170,85,170,85,255
	db 0,10,15,15,15,15,15,15,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,245,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,85,255
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,245,240,240,240,240,240,255,255,255,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,255,85,0,5,0,0,0,255
	db 0,10,15,15,15,15,15,15,0,255,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,255,170,255,250,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,90,255
	db 255,95,95,175,95,175,95,255,255,85,165,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,245,255
	db 0,160,240,240,240,240,240,240,0,170,95,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,85,255
	db 255,85,85,170,85,170,85,255,255,85,170,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,85,255,255,255,255,255
	db 255,85,0,10,0,0,0,255,255,255,95,175,95,175,95,175
	db 95,175,95,175,95,175,95,175,255,85,0,80,0,0,0,255
	db 0,170,255,255,255,255,255,255,0,255,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,240,255,170,255,175,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,255,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,255,85,0,85,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,170,255
	db 255,245,240,240,240,240,240,255,255,85,90,165,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,85,255
	db 0,10,15,15,15,15,15,15,0,170,245,250,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,170,255
	db 255,255,255,255,255,255,255,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,85,255
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 255,85,0,160,10,0,0,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255
	db 0,170,255,255,245,255,255,255,0,255,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,255,170,255,255,255,255,255,255
	db 255,85,0,170,0,0,0,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,85,170,85,170,85,255,255,95,95,175,95,175,175,255
	db 255,85,0,0,5,0,0,255,255,85,165,90,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,160,240,240,240,240,80,240
	db 0,170,255,255,255,255,255,255,0,170,95,175,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,85,85,170,85,170,170,255
	db 255,85,0,0,0,0,0,255,255,85,170,85,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,85,255
	db 0,170,255,255,255,255,255,255,0,170,85,170,255,255,255,255
	db 255,85,0,0,160,0,0,255,255,255,255,255,255,255,255,255
	db 255,245,240,240,240,240,240,255,255,85,0,0,0,0,0,255
	db 0,170,255,255,95,255,255,255,0,240,240,240,240,240,240,240
	db 240,250,255,255,255,255,255,255,240,170,255,255,255,255,255,255
	db 255,85,0,0,170,0,0,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,85,0,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,90,170,85,170,85,255,255,245,240,240,240,240,240,255
	db 255,85,0,0,80,0,0,255,255,85,85,170,85,170,85,255
	db 0,170,245,255,255,255,255,255,0,10,15,15,15,15,15,15
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,85,170,85,170,85,255,255,255,255,255,255,255,255,255
	db 255,85,0,0,85,0,0,255,255,85,85,170,85,170,85,255
	db 0,170,255,255,255,255,255,255,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,245,240,240,240,240,240,255
	db 255,85,0,0,10,0,0,255,255,85,5,0,0,0,0,255
	db 0,170,255,255,255,255,255,255,0,10,15,15,15,15,15,15
	db 0,170,255,255,245,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,255,255,255,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,85,0,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,85,170,170,85,170,85,255,255,85,0,0,0,0,0,255
	db 255,85,0,5,0,0,0,255,255,95,95,175,95,175,95,255
	db 0,170,85,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,250,255,255,255,255,0,160,240,240,240,240,240,240
	db 255,85,170,170,85,170,85,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,0,0,0,255,255,85,85,170,85,170,85,255
	db 0,170,85,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 255,85,0,0,0,0,0,255,255,85,0,0,0,0,0,255
	db 255,85,5,0,160,0,0,255,255,95,95,15,15,15,15,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,95,255,255,255,0,160,240,240,240,240,240,240
	db 255,85,0,0,0,0,0,255,255,85,0,0,0,0,0,255
	db 255,85,0,0,170,0,0,255,255,85,85,0,0,0,0,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,95,175,175,95,175,95,255,255,85,0,0,0,0,0,255
	db 255,85,0,80,0,0,0,255,255,245,245,250,245,250,245,255
	db 0,160,80,240,240,240,240,240,0,170,255,255,255,255,255,255
	db 0,170,255,175,255,255,255,255,0,10,15,15,15,15,15,15
	db 255,85,170,170,85,170,85,255,255,85,0,0,0,0,0,255
	db 255,85,0,85,0,0,0,255,255,255,255,255,255,255,255,255
	db 0,170,85,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,170,255,255,255,255,0,0,0,0,0,0,0,0
	db 255,95,15,15,15,15,15,255,255,85,0,0,0,0,0,255
	db 255,85,80,0,0,0,0,255,255,245,245,250,250,250,245,255
	db 0,160,240,240,240,240,240,240,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,10,15,15,5,15,15,15
	db 255,85,0,0,0,0,0,255,255,85,0,0,0,0,0,255
	db 255,85,85,0,0,0,0,255,255,255,255,255,255,255,255,255

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,85,255,255,255
	db 170,85,255,170,245,250,245,250,245,250,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,245,250,245,250,85,255,170,85
	db 85,170,0,255,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,15,15,15,15,255,0,85,170
	db 170,85,255,170,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,85,255,170,85
	db 85,170,0,255,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,255,0,85,170
	db 170,85,255,170,245,250,245,250,245,250,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,245,250,245,250,85,255,170,85
	db 85,170,0,255,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,15,15,15,15,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 170,85,255,170,80,165,90,160,80,160,80,160,80,160,80,160
	db 80,160,80,160,80,165,80,160,80,165,80,160,85,255,170,85
	db 85,170,0,255,255,250,245,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,250,255,255,255,250,255,255,255,0,85,170
	db 170,85,255,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,80,165,90,160,80,160,80,160,80,175,95,175
	db 95,175,95,175,95,175,95,175,95,175,95,160,85,255,170,85
	db 85,170,0,255,255,250,245,255,255,255,255,255,255,240,240,240
	db 240,240,240,240,240,240,240,240,240,240,240,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,85,255,0,170,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,170,255,255,255,255,255,255
	db 170,85,255,170,0,85,160,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,80,0,0,0,80,0,0,85,255,170,85
	db 85,170,0,255,255,170,95,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,175,255,255,255,175,255,255,255,0,85,170
	db 170,85,255,170,0,85,170,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,85,0,0,0,85,0,0,85,255,170,85
	db 85,170,0,255,255,170,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,170,255,255,255,170,255,255,255,0,85,170
	db 170,85,255,170,0,85,160,0,0,0,0,0,15,255,240,240
	db 240,240,240,240,240,240,240,240,240,240,255,0,85,255,170,85
	db 85,170,0,255,255,170,95,255,255,255,255,255,240,0,15,15
	db 15,15,15,15,15,15,15,15,15,15,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,170,255,255,255,255,255,255
	db 170,85,255,170,10,80,0,0,0,0,0,5,0,5,0,0
	db 0,0,0,0,0,5,0,5,0,0,0,0,85,255,170,85
	db 85,170,0,255,245,175,255,255,255,255,255,250,255,250,255,255
	db 255,255,255,255,255,250,255,250,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,85,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,170,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,10,80,0,0,0,0,0,5,255,240,0,0
	db 0,0,0,0,15,15,15,0,0,0,255,0,85,255,170,85
	db 85,170,0,255,245,175,255,255,255,255,255,250,0,15,255,255
	db 255,255,255,255,255,255,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,85,255,255,255,255,255,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 170,85,255,170,160,0,0,0,0,0,0,80,0,80,0,0
	db 0,5,0,0,10,80,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,95,255,255,255,255,255,255,175,255,175,255,255
	db 255,250,255,255,245,175,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,170,0,0,0,0,0,0,85,0,85,0,0
	db 0,0,0,0,0,85,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,85,255,255,255,255,255,255,170,255,170,255,255
	db 255,255,255,255,255,170,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,160,0,0,0,0,0,0,95,240,0,0,15
	db 0,0,0,15,240,240,240,15,0,0,255,0,85,255,170,85
	db 85,170,0,255,95,255,255,255,255,255,255,160,15,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,170,255,255,0,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,170,255,255,255,255,255,255
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,5,0,0
	db 0,80,0,0,160,0,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,250,255,255
	db 255,175,255,255,95,255,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,85,0,0,170,0,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,170,255,255,85,255,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,0,255,0,0,0,240
	db 0,0,15,240,0,15,0,240,15,0,255,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,0,255,255,255,255
	db 255,255,255,255,255,240,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,80,10,0
	db 0,0,0,0,0,0,0,80,10,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,175,245,255
	db 255,255,255,255,255,255,255,175,245,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,85,0,0
	db 0,0,0,0,0,0,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,170,255,255
	db 255,255,255,255,255,255,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,15,240,0,0,0,15
	db 0,0,255,0,15,255,15,0,255,0,255,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,240,15,255,255,255,255
	db 255,255,255,255,240,0,240,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,0,0,0,0,0,0,0
	db 170,85,255,170,15,15,15,15,15,15,15,15,15,15,175,15
	db 15,15,15,15,15,15,15,15,175,15,15,15,85,255,170,85
	db 85,170,0,255,240,240,240,240,240,240,240,240,240,240,80,240
	db 240,240,240,240,240,240,240,240,80,240,240,240,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,0,170,0
	db 0,0,0,0,0,0,0,0,170,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,255,85,255
	db 255,255,255,255,255,255,255,255,85,255,255,255,255,0,85,170
	db 170,85,255,170,15,15,15,15,15,15,255,0,0,0,0,240
	db 0,0,255,0,255,255,255,0,255,0,255,15,85,255,170,85
	db 85,170,0,255,240,240,240,240,240,240,0,255,255,255,255,255
	db 255,255,255,255,0,0,0,255,255,255,0,240,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 170,85,255,170,245,250,245,250,245,250,245,250,245,250,245,250
	db 245,250,245,250,245,250,245,250,245,250,245,250,85,255,170,85
	db 85,170,0,255,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,15,15,15,15,255,0,85,170
	db 170,85,255,170,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,85,255,170,85
	db 85,170,0,255,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,255,0,85,170
	db 170,85,255,170,245,250,245,250,245,250,245,15,0,0,0,15
	db 0,0,255,0,240,255,240,0,255,0,255,250,85,255,170,85
	db 85,170,0,255,15,15,15,15,15,15,15,240,255,255,255,255
	db 255,255,255,255,15,0,15,255,255,255,0,15,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 170,85,255,170,80,160,80,165,80,160,80,165,80,160,80,160
	db 80,160,90,160,80,160,80,160,80,160,80,160,85,255,170,85
	db 85,170,0,255,255,255,255,250,255,255,255,250,255,255,255,255
	db 255,255,245,255,255,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,80,160,80,165,80,160,80,255,0,0,0,240
	db 0,0,240,15,0,240,0,15,240,0,255,160,85,255,170,85
	db 85,170,0,255,255,255,255,250,255,255,255,0,255,255,255,255
	db 255,255,255,255,255,15,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,170,255,170,255,255,255,255
	db 170,85,255,170,0,0,0,80,0,5,0,80,10,0,0,0
	db 0,0,160,5,10,5,10,5,0,0,10,0,85,255,170,85
	db 85,170,0,255,255,255,255,175,255,250,255,175,245,255,255,255
	db 255,255,95,250,245,250,245,250,255,255,245,255,255,0,85,170
	db 170,85,255,170,0,0,0,85,0,0,0,85,0,0,0,0
	db 0,0,170,0,0,0,0,0,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,170,255,255,255,170,255,255,255,255
	db 255,255,85,255,255,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,0,80,0,5,0,240,15,0,0,15
	db 0,0,0,240,15,15,15,240,0,0,255,0,85,255,170,85
	db 85,170,0,255,255,255,255,175,255,250,255,15,240,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,255,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,255,170,255,255,255,255,255,255
	db 170,85,255,170,10,0,0,0,10,80,0,0,160,0,0,0
	db 0,0,0,80,160,80,160,80,0,0,170,0,85,255,170,85
	db 85,170,0,255,245,255,255,255,245,175,255,255,95,255,255,255
	db 255,255,255,175,95,175,95,175,255,255,85,255,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,85,0,0,170,0,0,0
	db 0,0,0,85,170,85,170,85,0,0,170,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,170,255,255,85,255,255,255
	db 255,255,255,170,85,170,85,170,255,255,85,255,255,0,85,170
	db 170,85,255,170,10,0,0,0,10,80,0,0,255,15,0,240
	db 0,0,0,0,240,240,240,0,0,0,255,0,85,255,170,85
	db 85,170,0,255,245,255,255,255,245,175,255,255,0,240,255,255
	db 255,255,255,255,255,255,255,255,255,255,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,85,255,255,255,0,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,170,255,255,255,255,255,255
	db 170,85,255,170,170,0,0,0,160,0,0,0,10,0,10,0
	db 0,5,10,5,0,0,10,0,10,0,160,0,85,255,170,85
	db 85,170,0,255,85,255,255,255,95,255,255,255,245,255,245,255
	db 255,250,245,250,255,255,245,255,245,255,95,255,255,0,85,170
	db 170,85,255,170,170,0,0,0,170,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,170,0,85,255,170,85
	db 85,170,0,255,85,255,255,255,85,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,85,255,255,0,85,170
	db 170,85,255,170,170,0,0,0,160,0,0,0,250,255,15,15
	db 15,15,15,15,15,15,15,15,15,15,255,0,85,255,170,85
	db 85,170,0,255,85,255,255,255,95,255,255,255,5,0,240,240
	db 240,240,240,240,240,240,240,240,240,240,0,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 170,85,255,170,160,0,10,0,0,0,0,0,160,0,160,0
	db 0,80,160,80,10,0,160,0,160,0,0,0,85,255,170,85
	db 85,170,0,255,95,255,245,255,255,255,255,255,95,255,95,255
	db 255,175,95,175,245,255,95,255,95,255,255,255,255,0,85,170
	db 170,85,255,170,170,0,0,0,0,0,0,0,170,0,170,0
	db 0,85,170,85,0,0,170,0,170,0,0,0,85,255,170,85
	db 85,170,0,255,85,255,255,255,255,255,255,255,85,255,85,255
	db 255,170,85,170,255,255,85,255,85,255,255,255,255,0,85,170
	db 170,85,255,170,160,0,10,0,0,0,0,0,160,240,240,240
	db 240,240,240,240,250,240,240,240,240,240,240,0,85,255,170,85
	db 85,170,0,255,95,255,245,255,255,255,255,255,95,15,15,15
	db 15,15,15,15,5,15,15,15,15,15,15,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,85,255,255,255,0,170,255,255,255,255,255,255
	db 170,85,255,170,0,0,160,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,160,0,0,5,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,95,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,95,255,255,250,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,170,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,170,0,0,0,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,85,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,85,255,255,255,255,255,255,255,255,0,85,170
	db 170,85,255,170,0,0,160,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,160,0,0,5,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,95,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,95,255,255,250,255,255,255,255,255,0,85,170

	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,170,255,255,255,255,255,255,0,170,255,255,255,255,255,255
	db 0,170,255,255,255,255,255,255,0,0,0,0,0,0,0,0
	db 170,85,255,170,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,95,15,15,15,15,85,255,170,85
	db 85,170,0,255,240,240,240,240,240,240,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,160,240,240,240,240,255,0,85,170
	db 170,85,255,170,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,85,0,0,0,0,85,255,170,85
	db 85,170,0,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,170,255,255,255,255,255,0,85,170
	db 170,85,255,170,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,95,15,15,15,15,85,255,170,85
	db 85,170,0,255,240,240,240,240,240,240,240,240,240,240,240,240
	db 240,240,240,240,240,240,240,160,240,240,240,240,255,0,85,170

	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
	db 15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,240,250,245,250,245,250,245,250,245,250,245,250,245,250,245
	db 250,245,250,245,250,245,250,245,250,245,250,245,250,245,240,255
	db 0,15,5,10,5,10,5,10,5,10,5,10,5,10,5,10
	db 5,10,5,10,5,10,5,10,5,10,5,10,5,10,15,0
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

	db 255,240,240,240,240,240,240,240,240,255,255,240,240,240,240,240
	db 240,240,240,240,255,255,240,240,240,240,240,240,240,240,255,255
	db 240,255,255,255,255,255,255,255,255,255,240,255,255,255,255,255
	db 255,255,255,255,255,240,255,255,255,255,255,255,255,255,255,240
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0

	db 255,0,0,0,15,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,0,0,0,15,0,0,0,255,255
	db 0,255,255,255,240,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,255,255,255,240,255,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,0,0,0,0,0,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,255,255,255,255,255,255,255,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,95,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,175,85,170,85,170,85,170,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0

	db 255,0,0,0,240,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,5,10,5,250,5,0,0,255,255
	db 0,255,255,255,15,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,250,245,250,5,250,255,255,255,0
	db 255,0,0,0,255,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,0,0,0,255,0,0,0,255,255
	db 0,255,255,255,0,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,255,255,255,0,255,255,255,255,0
	db 255,0,170,85,170,95,175,95,175,95,175,95,175,95,170,85
	db 170,85,170,85,170,85,170,255,175,85,170,85,170,85,0,255
	db 0,255,85,170,85,160,80,160,80,160,80,160,80,160,85,170
	db 85,170,85,170,85,170,85,255,95,170,85,170,85,170,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,255,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,255,85,170,85,170,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,240,240,240,240,240,240,240,255,170,85
	db 170,85,170,85,170,85,170,255,255,95,170,85,170,85,0,255
	db 0,255,85,170,85,0,15,15,15,15,15,15,15,0,85,170
	db 85,170,85,170,85,170,85,255,255,175,85,170,85,170,255,0
	db 255,0,170,85,170,255,255,255,255,255,255,255,255,255,170,85
	db 170,85,170,85,170,85,170,255,255,85,170,85,170,85,0,255
	db 0,255,85,170,85,0,0,0,0,0,0,0,0,0,85,170
	db 85,170,85,170,85,170,85,255,255,170,85,170,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,175,95,175,95,175,255,255,255,175,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,95,175,95,175,95,255,255,255,95,170,85,170,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,170,85,170,85,170,255,255,255,170,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,85,170,85,170,85,255,255,255,85,170,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,0,0,15,15,15,15,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,95,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,175,85,170,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,170,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,0,0,255,255,255,255,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,255,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,255,85,170,255,0
	db 255,0,170,85,170,255,0,0,255,255,255,255,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,255,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,255,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,0,0,240,240,240,240,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,245,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,250,85,170,255,0
	db 255,0,170,85,170,255,0,0,255,255,255,255,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,255,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,255,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,80,160,80,160,80,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,175,95,175,95,175,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,85,170,85,170,85,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,170,85,170,85,170,255,255,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,250,245,250,245,250,255,255,255,250,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,245,250,245,250,245,255,255,255,245,170,85,170,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,255,255,255,255,255,255,255,255,255,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,255,255,255,255,255,255,255,255,255,170,85,170,255,0

	db 255,0,0,0,0,0,0,0,0,255,255,0,0,15,15,15
	db 15,15,0,0,255,255,0,0,0,0,0,0,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,240,255,255
	db 255,240,255,255,255,0,255,255,255,255,255,255,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,0,0,0,0,0,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,255,255,255,255,255,255,255,255,0
	db 255,0,170,85,170,255,15,15,15,15,15,15,15,255,170,85
	db 170,85,170,85,170,85,170,255,255,245,170,85,170,85,0,255
	db 0,255,85,170,85,0,240,240,240,240,240,240,240,0,85,170
	db 85,170,85,170,85,170,85,255,255,250,85,170,85,170,255,0
	db 255,0,170,85,170,255,0,0,0,0,0,0,0,255,170,85
	db 170,85,170,85,170,85,170,255,255,255,170,85,170,85,0,255
	db 0,255,85,170,85,0,255,255,255,255,255,255,255,0,85,170
	db 85,170,85,170,85,170,85,255,255,255,85,170,85,170,255,0

	db 255,0,0,0,15,0,0,0,0,255,255,0,0,255,255,255
	db 255,255,0,0,255,255,0,0,0,0,15,0,0,0,255,255
	db 0,255,255,255,240,255,255,255,255,255,0,255,255,0,255,255
	db 255,0,255,255,255,0,255,255,255,255,240,255,255,255,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,255,255,255
	db 255,255,0,0,255,255,0,0,0,0,0,0,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,0,255,255
	db 255,0,255,255,255,0,255,255,255,255,255,255,255,255,255,0
	db 255,0,170,85,170,245,250,245,250,245,250,245,250,245,170,85
	db 170,85,170,85,170,85,170,255,250,85,170,85,170,85,0,255
	db 0,255,85,170,85,10,5,10,5,10,5,10,5,10,85,170
	db 85,170,85,170,85,170,85,255,245,170,85,170,85,170,255,0
	db 255,0,170,85,170,255,255,255,255,255,255,255,255,255,170,85
	db 170,85,170,85,170,85,170,255,255,85,170,85,170,85,0,255
	db 0,255,85,170,85,0,0,0,0,0,0,0,0,0,85,170
	db 85,170,85,170,85,170,85,255,255,170,85,170,85,170,255,0

	db 255,0,0,0,240,0,0,0,0,255,255,0,0,240,240,240
	db 240,240,0,0,255,255,0,0,0,0,240,0,0,0,255,255
	db 0,255,255,255,15,255,255,255,255,255,0,255,255,15,255,255
	db 255,15,255,255,255,0,255,255,255,255,15,255,255,255,255,0
	db 255,0,0,0,255,0,0,0,0,255,255,0,0,255,255,255
	db 255,255,0,0,255,255,0,0,0,0,255,0,0,0,255,255
	db 0,255,255,255,0,255,255,255,255,255,0,255,255,0,255,255
	db 255,0,255,255,255,0,255,255,255,255,0,255,255,255,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,245,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,250,85,170,85,170,85,170,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,255,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,255,85,170,85,170,85,170,255,0

	db 255,5,10,5,10,5,10,5,10,255,255,5,10,5,10,5
	db 10,5,10,5,255,255,10,5,10,5,10,5,10,5,255,255
	db 0,250,245,250,245,250,245,250,245,255,0,250,245,250,245,250
	db 245,250,245,250,255,0,245,250,245,250,245,250,245,250,255,0
	db 255,0,0,0,0,0,0,0,0,255,255,0,0,0,0,0
	db 0,0,0,0,255,255,0,0,0,0,0,0,0,0,255,255
	db 0,255,255,255,255,255,255,255,255,255,0,255,255,255,255,255
	db 255,255,255,255,255,0,255,255,255,255,255,255,255,255,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0

	db 255,95,175,95,175,95,175,95,175,255,255,95,175,95,175,95
	db 175,95,175,95,255,255,175,95,175,95,175,95,175,95,255,255
	db 0,160,80,160,80,160,80,160,80,240,0,160,80,160,80,160
	db 80,160,80,160,240,0,80,160,80,160,80,160,80,160,240,0
	db 255,85,170,85,170,85,170,85,170,255,255,85,170,85,170,85
	db 170,85,170,85,255,255,170,85,170,85,170,85,170,85,255,255
	db 0,170,85,170,85,170,85,170,85,255,0,170,85,170,85,170
	db 85,170,85,170,255,0,85,170,85,170,85,170,85,170,255,0
	db 255,15,175,95,175,95,175,95,175,95,175,95,175,95,175,95
	db 175,95,175,95,175,95,175,95,175,95,175,95,175,95,15,255
	db 0,240,80,160,80,160,80,160,80,160,80,160,80,160,80,160
	db 80,160,80,160,80,160,80,160,80,160,80,160,80,160,240,0
	db 255,0,170,85,170,85,170,85,170,85,170,85,170,85,170,85
	db 170,85,170,85,170,85,170,85,170,85,170,85,170,85,0,255
	db 0,255,85,170,85,170,85,170,85,170,85,170,85,170,85,170
	db 85,170,85,170,85,170,85,170,85,170,85,170,85,170,255,0

	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
BSS equ $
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

INITEND equ $
lvdata:	; чертежи этажей, битовый поток
	db 104,178,66,32,141,152,4,62,197,57,17,120,10,50,144,226
	db 234,52,20,1,136,100,82,122,80,128,38,198,39,9,49,24
	db 113,36,72,28,54,193,201,79,38,1,142,141,82,170,53,106
	db 173,82,39,68,37,12,169,23,57,36,106,229,213,208,251,32
	db 99,225,142,77,177,232,179,126,57,51,188,135,124,84,88,195
	db 100,216,164,144,164,171,195,27,49,15,31,248,139,129,27,17
	db 44,118,5,156,205,230,206,55,6,160,123,180,49,128,250,4
	db 134,37,205,39,2,113,71,62,28,81,210,57,128,141,11,6
	db 43,91,152,6,221,238,99,54,245,4,66,168,107,40,66,25
	db 132,141,198,98,198,67,128,162,109,64,16,208,199,38,227,36
	db 156,141,38,68,180,249,31,137,34,197,144,199,164,70,158,210
	db 32,188,3,147,114,62,103,229,226,191,126,59,248,227,210,250
	db 149,188,210,61,144,243,130,43,232,226,116,249,216,146,234,159
	db 140,93,57,214,231,38,56,154,83,35,119,150,140,100,196,90
	db 51,162,0,128,136,82,32,209,152,129,84,69,42,33,113,138
	db 35,24,114,106,44,28,157,186,196,55,54,177,13,212,82,0
	db 134,53,0,98,66,64,16,227,168,2,66,176,32,23,76,0
	db 6,36,195,0,73,120,64,54,9,241,74,103,205,43,154,115
	db 209,106,47,19,34,108,124,143,183,80,148,25,20,6,148,86
	db 67,203,122,17,14,136,84,59,155,132,240,174,20,17,207,99
	db 91,106,165,90,177,134,140,108,100,115,145,153,148,177,197,238
	db 55,193,12,201,93,38,56,72,199,13,156,141,144,115,125,209
	db 172,161,79,63,45,242,104,98,200,82,195,145,144,144,9,167
	db 52,140,89,142,29,152,98,132,58,152,251,86,231,38,178,49
	db 128,2,222,0,7,55,132,1,242,96,24,187,72,4,22,17
	db 194,72,119,15,35,89,108,113,102,49,146,194,108,139,17,179
	db 196,205,160,197,20,245,94,228,168,162,182,208,220,97,233,99
	db 41,53,79,33,52,200,246,79,194,86,151,164,193,164,154,38
	db 225,90,9,219,26,152,38,206,109,228,237,144,99,125,115,171
	db 137,79,190,215,128,104,156,49,160,119,148,34,181,103,78,176
	db 32,74,18,68,240,132,33,20,176,232,67,52,112,176,72,58
	db 118,241,46,44,20,180,234,227,53,22,105,203,176,210,1,136
	db 143,114,78,62,41,69,72,19,35,13,8,40,54,140,245,95
	db 133,72,227,60,121,227,129,134,40,149,63,193,158,19,46,105
	db 156,148,12,86,51,97,81,142,24,200,133,60,51,232,139,56
	db 107,196,77,97,241,115,83,189,187,194,211,150,163,112,208,144
	db 198,66,166,176,140,248,192,36,38,88,9,14,0,92,34,178
	db 166,12,139,201,98,56,183,104,136,196,44,51,25,139,12,214
	db 164,224,0,146,56,6,40,210,1,134,87,12,5,89,192,1
	db 25,80,2,52,168,0,23,92,132,7,7,60,105,24,131,148
	db 118,82,203,3,104,142,165,202,185,41,165,85,50,190,73,102
	db 6,227,107,137,108,91,194,48,214,54,154,19,70,18,152,205
	db 103,122,35,41,195,200,164,113,131,29,19,150,93,242,141,142
	db 35,226,29,30,216,218,168,93,216,168,72,113,193,113,148,120
	db 133,69,30,140,73,137,29,148,113,4,25,28,91,186,37,28
	db 213,129,72,40,242,65,18,252,16,172,87,71,25,87,64,2
	db 17,144,0,0,134,12,1,217,192,8,164,168,4,60,28,0
	db 135,154,128,98,167,101,1,19,168,2,53,24,16,4,141,81
	db 172,69,72,177,119,60,201,29,137,177,102,161,4,238,38,25
	db 201,27,83,139,20,70,49,137,53,179,35,205,96,170,90,92
	db 98,132,205,160,107,19,93,156,108,234,7,81,39,209,201,142
	db 152,97,201,106,71,70,15,76,39,104,147,21,45,198,138,68
	db 51,163,18,8,161,92,37,50,3,88,207,154,86,51,105,23
	db 16,179,97,98,60,170,193,11,204,172,51,241,124,12,173,80
	db 193,0,72,112,0,35,160,16,15,53,0,65,98,96,24,170
	db 144,8,36,50,16,16,152,23,6,236,93,155,86,49,42,77
	db 163,184,216,33,2,174,197,239,202,217,93,218,27,140,195,45
	db 53,36,139,13,85,130,76,85,44,148,133,76,150,116,227,135
	db 92,41,25,159,10,218,93,210,183,22,242,48,146,103,138,75
	db 224,219,113,86,80,177,70,66,96,178,24,113,84,71,28,35
	db 81,134,43,22,97,167,100,156,154,6,7,26,235,145,134,69
	db 162,113,44,28,156,149,187,101,17,149,193,199,77,140,0,130
	db 119,0,2,177,32,8,120,120,2,50,40,1,143,24,0,36
	db 114,160,17,42,216,192,99,174,1,20,169,0,4,70,20,195
	db 27,83,108,15,65,240,109,13,198,168,166,33,100,112,225,222
	db 139,201,147,148,58,196,96,237,19,181,54,224,76,67,24,109
	db 86,34,59,81,56,139,37,149,45,145,59,138,234,68,89,23
	db 12,26,69,162,201,29,236,187,167,45,55,204,36,103,101,15
	db 38,146,50,74,192,224,192,66,50,0,144,136,120,192,98,20
	db 119,9,10,17,20,50,44,148,140,130,193,67,38,248,96,197
	db 64,162,66,22,152,144,158,70,3,33,55,129,9,80,238,66
	db 221,28,16,183,148,130,0,13,32,128,29,10,16,8,71,128
	db 3,81,162,0,249,56,6,18,40,0,24,232,132,6,90,0
	db 1,82,176,0,104,122,8,97,19,42,197,33,92,173,118,164
	db 241,32,172,16,136,244,74,162,217,43,154,161,137,198,38,18
	db 86,135,132,69,165,85,27,73,107,70,138,42,212,152,166,196
	db 150,153,112,207,37,149,56,17,158,11,100,84,72,73,197,10
	db 94,76,33,101,160
; ================= ПЕРЕМЕННЫЕ =================
VARPG equ (BSS >> 8)
VSPG equ VARPG+1
VRPG equ VARPG+2
VSORT equ VSPG*256+96
LVSTATE equ VSPG*256+112
ndoor equ LVSTATE+0
kills equ LVSTATE+1
ktot equ LVSTATE+2
golds equ LVSTATE+3
gtot equ LVSTATE+4
DRST equ LVSTATE+5
DROPN equ LVSTATE+21
DRX equ LVSTATE+37
DRY equ LVSTATE+53
DRLCK equ LVSTATE+69
DRAB equ LVSTATE+85
AREAV equ LVSTATE+101
LVSEND equ LVSTATE+117
tick equ VRPG*256+240+0
oldt equ VRPG*256+240+1
dt equ VRPG*256+240+2
dt1 equ VRPG*256+240+3
dt2 equ VRPG*256+240+4
frc equ VRPG*256+240+5
ray equ VRPG*256+240+6
col equ VRPG*256+240+7
tu equ VRPG*256+240+8
nvis equ VRPG*256+240+9
tf equ VRPG*256+240+10
OBJ equ (VRPG+1)*256
px equ OBJ+240+0
py equ OBJ+240+2
pang equ OBJ+240+4
ca_ap equ OBJ+240+6
ca_cp equ OBJ+240+8
ca_tmp equ OBJ+240+10
dcell equ OBJ+240+11
wtouch equ OBJ+240+12
wsw equ OBJ+240+13
gunon equ OBJ+240+14
flash equ OBJ+240+15
wt equ OBJ+256+0
wu equ OBJ+256+1
wm equ OBJ+256+2
wkx equ OBJ+256+3
wkn equ OBJ+256+4
sfr equ OBJ+256+5
ul equ OBJ+256+7
ur equ OBJ+256+8
sdcol equ OBJ+256+9
vsin equ OBJ+256+10
ssin equ OBJ+256+11
vcos equ OBJ+256+12
scos equ OBJ+256+13
pj_o equ OBJ+256+14
sgx equ OBJ+256+16
sgy equ OBJ+256+17
sgtx equ OBJ+256+18
adx equ OBJ+256+19
psh equ OBJ+256+21
pax equ OBJ+256+22
pay equ OBJ+256+23
pidx equ OBJ+256+24
pk equ OBJ+256+25
pkv equ OBJ+256+26
ppx equ OBJ+256+27
px0 equ OBJ+256+28
pslot equ OBJ+256+30
pfr equ OBJ+256+31
pdu equ OBJ+256+32
psg equ OBJ+256+34
pvr equ OBJ+256+35
palp equ OBJ+256+36
palf equ OBJ+256+38
palsel equ OBJ+256+39
rnds equ OBJ+256+40
score equ OBJ+256+41
osc equ OBJ+256+43
hp equ OBJ+256+45
ohp equ OBJ+256+46
ammo equ OBJ+256+47
oam equ OBJ+256+48
key equ OBJ+256+49
level equ OBJ+256+50
lvend equ OBJ+256+51
klat equ OBJ+256+52
k0 equ OBJ+256+53
k1 equ OBJ+256+54
k7 equ OBJ+256+55
km equ OBJ+256+56
turnt equ OBJ+256+57
gunt equ OBJ+256+58
noise equ OBJ+256+59
nx equ OBJ+256+60
sgn equ OBJ+256+62
hurt equ OBJ+256+63
gain equ OBJ+256+64
ob_p equ OBJ+256+65
o_type equ OBJ+256+67
o_x equ OBJ+256+68
o_y equ OBJ+256+70
o_st equ OBJ+256+72
o_tm equ OBJ+256+73
o_hp equ OBJ+256+74
o_fr equ OBJ+256+75
o_dir equ OBJ+256+76
o_dx equ OBJ+256+77
o_dy equ OBJ+256+79
o_sx equ OBJ+256+81
o_sy equ OBJ+256+82
o_ds equ OBJ+256+83
o_sp equ OBJ+256+84
o_bl equ OBJ+256+85
lsx equ OBJ+256+86
lsy equ OBJ+256+88
lsn equ OBJ+256+90
is_sp equ OBJ+256+91
sndp equ OBJ+256+93
sndd equ OBJ+256+95
sndv equ OBJ+256+96
sndpr equ OBJ+256+98
nseed equ OBJ+256+99
musb equ OBJ+256+100
musp equ OBJ+256+102
musd equ OBJ+256+104
prcol equ OBJ+256+105
prz equ OBJ+256+106
prt equ OBJ+256+107
bx equ OBJ+256+109
by equ OBJ+256+110
gidx equ OBJ+256+111
gkv equ OBJ+256+112
gptr equ OBJ+256+113
gcnt equ OBJ+256+115
gv equ OBJ+256+116
grun equ OBJ+256+117
still equ OBJ+256+118
moved equ OBJ+256+119
colp equ OBJ+256+120
ch3 equ OBJ+256+122
oldsum equ OBJ+256+123
oldfl equ OBJ+256+124
sp3 equ OBJ+256+125
lvp equ OBJ+256+126
lvp0 equ OBJ+256+128
lvb equ OBJ+256+130
lvn equ OBJ+256+131
rsty equ OBJ+256+132
rarea equ OBJ+256+133
lvsco equ OBJ+256+134
k45 equ OBJ+256+136
BSSEND equ OBJ+256+137
rowbuf equ BSSEND
MEMEND equ rowbuf+2652
ISTACK equ 0BF00h+36
STACK equ 0BF00h+110
