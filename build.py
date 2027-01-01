import gen,levels,asm,subprocess,sys
from gen import P,db,msg,out,CH
COLS=24
P('; ================= ДАННЫЕ (создано gen.py) =================')
P(f'SPACE equ {CH[" "]}')
P(f'NLEV equ {len(levels.LEV)}')
# палитра ВВЗЗЗККК (B2 G3 R3)
c=lambda r,g,b:r|g<<3|b<<6
ceil,floor=c(1,2,1),c(3,3,1)
st=[c(1,1,1),c(3,3,2),c(5,6,3)];wd=[c(2,1,0),c(5,2,0),c(7,6,1)]
ceil=c(2,2,1);floor=c(3,2,1)
def pal(ce,fl):return [ce]+st+[fl]+st+[ce]+wd+[fl]+wd
db('pal0',pal(ceil,floor));db('pal1',pal(c(5,0,0),c(6,1,0)),'ранение');db('pal2',pal(c(3,4,1),c(4,5,1)),'находка')
A,desc=gen.textures()
def tdesc():
    # индекс: номер*16 + тень*8 + вариант*4 ; для тени битпланы поменяны местами
    P('t_desc:\t; стр.плана0, мл., стр.плана1, мл.')
    P('\tdb '+','.join(['0']*16))
    for d in desc:
        P('\tdb '+','.join(map(str,d)));P('\tdb '+','.join(map(str,d[2:4]+d[0:2]+d[6:8]+d[4:6])))
gen.scalers();ROWB=gen.rowtables();gen.sprites();gen.gun();gen.font()
def line(col,row,color,s):return f'\tdb {col},{row},{color},{msg(s)}'
def tab(n,ls):
    P(n+':');[P(line(*l)) for l in ls];P('\tdb 255')
def cen(s):return (32-len(s))//2
tab('ttxt',[(cen('-06-'),59,11,'-06-'),(1,44,3,'СТРЕЛКИ - ИДТИ И ПОВОРАЧИВАТЬ'),(1,34,3,'СС - ШАГ ВБОК   АР2 - ВЫХОД'),(1,24,3,'ПРОБЕЛ, УС - ОГОНЬ  ВК - ДВЕРЬ'),(cen('НАЖМИ ПРОБЕЛ'),14,11,'НАЖМИ ПРОБЕЛ'),(0,3,3,'АВТОР: КАМЫШАНОВ ПАВЕЛ, 2027(С)')])
tab('thud',[(3,92,3,'ЖИЗНЬ'),(3,80,3,'%')][:1]+[(3,62,3,'ПАТРОНЫ'),(3,35,3,''),(3,20,3,'ЭТАЖ'),(1,35,3,'СЧЕТ'),(23,96,3,'КАРТА')])
tab('tkey',[(13,20,11,'КЛЮЧ')])
tab('txdead',[(cen('ВЫ ПОГИБЛИ'),80,11,'ВЫ ПОГИБЛИ'),(8,35,3,''),(cen('ПРОБЕЛ - СНОВА'),14,3,'ПРОБЕЛ - СНОВА'),(1,35,3,'СЧЕТ')])
tab('txlev',[(cen('ЭТАЖ ПРОЙДЕН!'),84,11,'ЭТАЖ ПРОЙДЕН!'),(8,64,3,'ВРАГИ'),(23,64,3,'/'),(8,52,3,'КЛАДЫ'),(23,52,3,'/'),(1,35,3,'СЧЕТ'),(1,20,3,'ПРОБЕЛ - ЛИФТ ВНИЗ')][:6]+[(cen('ПРОБЕЛ - ДАЛЬШЕ'),8,3,'ПРОБЕЛ - ДАЛЬШЕ')])
tab('txwin',[(cen('ВЫ НА СВОБОДЕ!'),94,11,'ВЫ НА СВОБОДЕ!'),(cen('КАЗЕМАТ ПОЗАДИ'),80,3,'КАЗЕМАТ ПОЗАДИ'),(8,64,3,'ВРАГИ'),(23,64,3,'/'),(8,52,3,'КЛАДЫ'),(23,52,3,'/'),(1,35,3,'СЧЕТ')])
P('logot:\tdb '+msg('КАЗЕМАТ'))
# звуки: (длит, делитель) ; шум: ('n',длит,маска)
def snd(n,s):
    o=[]
    for x in s:
        if x[0]=='n':o+=[x[1],0,128|x[2]]
        else:
            d=int(1500000/x[1]);o+=[x[0],d&255,d>>8]
    db(n,o+[0])
snd('snd_gun',[('n',2,3),('n',3,7),('n',4,15),('n',4,31)])
snd('snd_eg',[('n',2,7),('n',3,15),('n',4,31)])
snd('snd_no',[(3,180),(1,90),(4,140)])
snd('snd_door',[(2,70+5*i) for i in range(12)])
snd('snd_pain',[(2,500),(2,420),(3,330)])
snd('snd_kill',[(2,600),(2,500),(2,400),(3,300),(3,220),(4,150),('n',3,31)])
snd('snd_hurt',[(2,240),('n',2,15),(3,160)])
snd('snd_al',[(3,660),(3,880),(5,660)])
snd('snd_am',[(2,900),(2,1200)])
snd('snd_med',[(3,660),(3,880),(4,1320)])
snd('snd_gold',[(2,1320),(2,1760),(2,2200),(4,2640)])
snd('snd_key',[(3,1000),(3,1500),(3,1000),(5,2000)])
snd('snd_win',[(6,523),(6,659),(6,784),(14,1047)])
snd('snd_die',[(6,400),(6,350),(6,300),(8,240),(20,120)])
# музыка заставки: ля минор, собственная тема
N={};fr=[]
def nt(s):
    if s=='-':return 0
    if s not in N:
        o=int(s[-1]);i=['c','c#','d','d#','e','f','f#','g','g#','a','a#','b'].index(s[:-1])
        N[s]=len(fr)+1;fr.append(round(1500000/(440*2**((o-4)+(i-9)/12))))
    return N[s]
mel="a4 - a4 b4 c5 - b4 a4 | e4 - e4 g#4 b4 - a4 g#4 | a4 - c5 e5 d5 - c5 b4 | c5 b4 a4 g#4 a4 - - - | f4 - a4 c5 f5 - e5 d5 | e4 - g4 c5 e5 - d5 c5 | d5 c5 b4 a4 g#4 - e4 - | a4 - e4 - a3 - - -"
bas="a2 e3 a2 e3|e2 b2 e2 b2|a2 e3 a2 e3|e2 b2 a2 e3|f2 c3 f2 c3|c3 g2 c3 g2|e2 b2 e2 b2|a2 e2 a2 -"
o=[]
for mb,bb in zip(mel.split('|'),bas.split('|')):
    bb=bb.split()
    for i,n in enumerate(mb.split()):o+=[9,nt(n),nt(bb[i//2])]
db('mus0',o+[0]);P('notes:\tdw '+','.join(map(str,fr)))
LVD=levels.emit(P)
for t,c in(('tqy',(11,3)),('tqn',(3,11))):
    tab(t,[(20,6,c[0],'>ДА' if t=='tqy' else ' ДА'),(25,6,c[1],'>НЕТ' if t=='tqn' else ' НЕТ')])
tab('tq',[(3,6,3,'ВЫЙТИ В МЕНЮ?')]);tab('tqc',[(3,6,3,' '*26)])
# выровненные блоки
P('\torg ($+255)/256*256')
P('fst:\t'+'\n'.join(['\tmov m,a\n\tinr l']*64)+'\n\tret')
tdesc()
gen.small_tables(COLS)
P('\torg ($+255)/256*256')
P('orblk:\t'+'\n'.join(['\tmov a,m\n\tora b\n\tmov m,a\n\tinr l']*31)+'\n\tret')
P('anblk:\t'+'\n'.join(['\tmov a,m\n\tana b\n\tmov m,a\n\tinr l']*31)+'\n\tret')
P('\torg ($+255)/256*256')
gen.page_tables()
P('rega:\t; карта 32x32 с шагом 256 и текстуры в тех же страницах')
P('MAPPG equ rega/256')
for i in range(48):db('',A[i])
P('BSS equ $')
P(open('init.asm').read())
P('INITEND equ $')
db('lvdata',LVD,'чертежи этажей, битовый поток')
P('''; ================= ПЕРЕМЕННЫЕ =================
VARPG equ BSS/256
VSPG equ VARPG+1
VRPG equ VARPG+2
VSORT equ VSPG*256+96
LVSTATE equ VSPG*256+112''')
off='LVSTATE';n=0
def var(name,sz=1):
    global n
    P(f'{name} equ {off}+{n}');n+=sz
for v,s in [('ndoor',1),('kills',1),('ktot',1),('golds',1),('gtot',1),('DRST',16),('DROPN',16),('DRX',16),('DRY',16),('DRLCK',16),('DRAB',16),('AREAV',16)]:var(v,s)
P(f'LVSEND equ LVSTATE+{n}');assert n<=144
off='VRPG*256+240';n=0
for v in 'tick oldt dt dt1 dt2 frc ray col tu nvis'.split():var(v)
var('tf',2);assert n<=16
P('OBJ equ (VRPG+1)*256')
off='OBJ+240';n=0
for v,s in [('px',2),('py',2),('pang',2),('ca_ap',2),('ca_cp',2),('ca_tmp',1),('dcell',1),('wtouch',1),('wsw',1),('gunon',1),('flash',1)]:var(v,s)
assert n<=16
off='OBJ+256';n=0
for v,s in [('wt',1),('wu',1),('wm',1),('wkx',1),('wkn',1),('sfr',2),('ul',1),('ur',1),('sdcol',1),
 ('vsin',1),('ssin',1),('vcos',1),('scos',1),('pj_o',2),('sgx',1),('sgy',1),('sgtx',1),('adx',2),('psh',1),('pax',1),('pay',1),('pidx',1),('pk',1),('pkv',1),('ppx',1),('px0',2),('pslot',1),('pfr',1),('pdu',2),('psg',1),('pvr',1),
 ('palp',2),('palf',1),('palsel',1),('rnds',1),('score',2),('osc',2),('hp',1),('ohp',1),('ammo',1),('oam',1),('key',1),('level',1),('lvend',1),('klat',1),('k0',1),('k1',1),('k7',1),('km',1),
 ('turnt',1),('gunt',1),('noise',1),('nx',2),('sgn',1),('hurt',1),('gain',1),('ob_p',2),
 ('o_type',1),('o_x',2),('o_y',2),('o_st',1),('o_tm',1),('o_hp',1),('o_fr',1),('o_dir',1),
 ('o_dx',2),('o_dy',2),('o_sx',1),('o_sy',1),('o_ds',1),('o_sp',1),('o_bl',1),('lsx',2),('lsy',2),('lsn',1),
 ('is_sp',2),('sndp',2),('sndd',1),('sndv',2),('sndpr',1),('nseed',1),('musb',2),('musp',2),('musd',1),('prcol',1),('prz',1),('prt',2),('bx',1),('by',1),('gidx',1),('gkv',1),('gptr',2),('gcnt',1),('gv',1),('grun',1),('still',1),('moved',1),('colp',2),('ch3',1),('oldsum',1),('oldfl',1),('sp3',1),('lvp',2),('lvp0',2),('lvb',1),('lvn',1),('rsty',1),('rarea',1),('lvsco',2),('k45',1)]:var(v,s)
P(f'BSSEND equ OBJ+256+{n}')
P('rowbuf equ BSSEND\nMEMEND equ rowbuf+%d'%ROWB)
P('ISTACK equ 0BF00h+36\nSTACK equ 0BF00h+110')
src=open('game.asm').read()+'\n'+open('engine.asm').read()+'\n'+'\n'.join(out)+'\n'
import re
src=src.replace('($+255)/256*256','($+255) & 0FF00h').replace('t_desc-t_desc/256*256','t_desc & 0FFh')
src=re.sub(r'\b([A-Za-z_]\w*)/256\b(?!\*)',r'(\1 >> 8)',src)
assert not re.search(r'^[^;\n]*[A-Za-z_]\w*/256',src,re.M)
open('kazemat.asm','w').write(src)
lo,b,sym=asm.assemble(src,'kazemat.asm')
import json;json.dump(sym,open('sym.json','w'))
assert lo==0x100;assert sym['initend']<=sym['obj']-16
open('kazemat.com','wb').write(b);open('kazemat.rom','wb').write(b)
print('размер',len(b),'конец файла %04x'%(0x100+len(b)),'BSS до %04x'%sym['memend'],'свободно',0x8000-sym['memend'])
assert sym['memend']<=0x8000
for k in 'castall drawall ttxt t_tab blk0 blkend fr_stand gun0 font t_lvl fst t_dlo rega'.split():pass
