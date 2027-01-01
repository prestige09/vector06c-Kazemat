"""Генератор таблиц, текстур, спрайтов и уровней -> data (asm-текст)."""
import math,random
FOC=148.0; CY=176; VT=64
out=[]
def P(s=''):out.append(s)
def db(name,b,cm=''):
    P(f'{name}:'+(f'\t; {cm}' if cm else '') if name else '')
    b=list(b)
    for i in range(0,len(b),16):P('\tdb '+','.join(str(x&255) for x in b[i:i+16]))
# ---------- высоты
KS=[max(2,i) for i in range(65)]
k=65.0
while k<255:
    k=min(255,k*1.07);KS.append(round(k))
def kidx(kr):
    if kr<=64.5:return max(2,round(kr))
    return min(range(64,len(KS)),key=lambda i:abs(KS[i]-kr))
NK=len(KS)
def page_tables():
    P('; ---- таблицы, выровненные на страницу ----')
    d=[min(0x6400,round(256/math.sin((a+.5)*math.pi/512))) for a in range(256)]
    db('t_dlo',[x&255 for x in d],'256/sin, мл.'); db('t_dhi',[x>>8 for x in d],'256/sin, ст.')
    db('t_sin',[min(255,round(256*math.sin((a+.5)*math.pi/512))) for a in range(256)],'sin четверти')
    db('t_sqh',[(n*n>>2)>>8 for n in range(512)],'n*n/4, старший байт (умножение по квадратам)')
    B=20
    lg=lambda x:math.log2(max(x,1e-9))
    f=lambda v:max(0,min(255-0,round(v)))
    db('t_la',[f((lg(max(d,32))-5)*64+B) for d in range(256)],'log2 дальности <1')
    db('t_lb',[f((lg(max(d+.5,64))-6)*64+B) for d in range(256)],'log2 дальности 1..4')
    db('t_lc',[f((lg(max(d+.5,16))-4)*64+B) for d in range(256)],'log2 дальности >4')
    kk=lambda d:kidx(FOC/2/d)
    db('t_ha',[kk(2**((v-B)/64+5)/256) for v in range(256)],'-> индекс высоты')
    db('t_hb',[kk(2**((v-B)/64+8)/256) for v in range(256)])
    db('t_hc',[kk(2**((v-B)/64+10)/256) for v in range(256)])
def small_tables(cols):
    def off(x):return math.atan(x/FOC)
    a=[off(8*i+2-4*cols) for i in range(cols+1)]
    P('t_ang:');P('\tdw '+','.join(str(round(x*512/math.pi)&0xffff) for x in a))
    db('t_cof',[round(-64*math.log2(math.cos(x))) for x in a],'поправка "рыбьего глаза" в логарифмах')
    db('t_kv',[min(k,64) for k in KS],'видимая полувысота'); db('t_kr',[min(k,255) for k in KS],'полная полувысота')
    P('t_du:\t; шаг текстуры спрайта на 4 пикселя, 8.8');
    P('\tdw '+','.join(str(round(8192/k)) for k in KS))
def scalers():
    """«Скомпилированные масштабаторы»: шитый код, RET выбирает следующий блок."""
    P('blk0:')
    names=[]
    for n in range(1,17):
        P(f'br{n}:\tldax d\n\tinr e');P('\tmov m,a\n\tinr l\n'*n+'\tret');names.append(f'br{n}')
    for s in range(2,9):
        P(f'bs{s}:\tldax d\n'+'\tinr e\n'*s+'\tmov m,a\n\tinr l\n\tret');names.append(f'bs{s}')
    P('bexit:\tlxi sp,0\nbexj:\tjmp 0\nblkend:');names.append('bexit')
    P('blktab:\tdw '+','.join(names[::-1]))
CHUNK=70   # строки 70..109 заняты этажами
def rowsize(k):
    """Точная копия арифметики genrows: сколько байт займёт таблица."""
    kv=min(k,64);st=round(8192/k)>>1;acc=(st>>1)+(min(k,255)-kv)*st;vs=set()
    for r in range(2*kv):vs.add(min(31,acc>>8));acc+=st
    return 4+2*(len(vs)+1)
def rowtables():
    """Таблицы масштабаторов строит genrows при старте. Большая их часть живёт
    в плане A000 под табло: там бит 2 цвета не виден (палитра продублирована)."""
    todo=sorted(range(2,NK),key=lambda i:-rowsize(KS[i]))
    bins=[[0xa000+c*256,CHUNK] for c in range(31)];addr={};rest=0;out_=[]
    for i in todo:
        z=rowsize(KS[i]);f=[b for b in bins if b[1]>=z]
        if f:
            b=min(f,key=lambda b:b[1]);addr[i]=str(b[0]);b[0]+=z;b[1]-=z
        else:addr[i]=f'rowbuf+{rest}';rest+=z
    addr[0]=addr[1]=addr[2]
    P('t_tab:\tdw '+','.join(addr[i] for i in range(NK)))
    P(f'NK equ {NK}');print('в плане A000:',sum(rowsize(KS[i]) for i in todo)-rest,'в ОЗУ:',rest)
    return rest
# ---------- текстуры 16x32 (u,v; v снизу вверх), значения 1..3, дробные = дизеринг
def nib(c,v):
    a=int(c);f=c-a
    p=[a]*4 if f==0 else [a+((x+v)&1) for x in range(4)]
    return sum((p[x]&1)<<(3-x) for x in range(4)),sum((p[x]>>1&1)<<(3-x) for x in range(4))
def tex_stone(seed=1):
    r=random.Random(seed);t=[[2]*32 for _ in range(16)]
    for row in range(4):
        o=[0,5,2,7][row];tone={}
        w=[(0,8),(8,16)] if row%2 else [(0,9),(9,16)]
        for a,b in w:
            c=r.choice([2,2,2.5])
            for u in range(a,b):
                for v in range(row*8,row*8+8):
                    uu=(u+o)&15
                    x=c
                    if v==row*8:x=1
                    elif u==a:x=1
                    elif v==row*8+7:x=3
                    elif v==row*8+1:x=1.5
                    elif r.random()<.10:x=r.choice([1.5,2.5])
                    t[uu][v]=x
    return t
def tex_cell():
    t=tex_stone(5)
    for u in range(3,13):
        for v in range(9,25):
            t[u][v]=1
            if u in(3,12) or v in(9,24):t[u][v]=3
            elif u in(5,7,10,8)[:]and u!=8:t[u][v]=2.5
    return t
def tex_wood():
    r=random.Random(3);t=[[2]*32 for _ in range(16)]
    for u in range(16):
        for v in range(32):
            c=2
            if u%8==0:c=1
            elif u%8==1:c=2.5
            elif r.random()<.13:c=1.5
            if v in(0,1,2):c=1.5 if v<2 else 1
            if v==3:c=2.5
            if v in(30,31):c=1.5
            if v==29:c=1
            if v==28:c=2.5
            t[u][v]=c
    return t
def tex_banner():
    t=tex_wood()
    pat=["111111111111","122222222221","122233332221","122322223221","123221122321","123211112321","123221122321","122322223221","122233332221","122222222221","122222222221","122323232321","122222222221","112222222211",".1122222211.","...112211...",".....11....."]
    for y,l in enumerate(pat):
        for x,ch in enumerate(l):
            if ch!='.':t[x+2][26-y]=int(ch)
    return t
def tex_door():
    t=[[2]*32 for _ in range(16)]
    for u in range(16):
        for v in range(32):
            c=2
            if u in(0,15):c=1
            elif u in(1,):c=3
            elif v in(0,31):c=1
            elif v in(10,21):c=1
            elif v in(9,20,30):c=3
            elif u==14:c=1.5
            if u in(11,12) and 13<=v<=17:c=1 if v in(13,17) else 3
            if u in(3,12) and v in(4,26):c=1
            if 4<=u<=9 and 23<=v<=27:c=1.5
            t[u][v]=c
    return t
def tex_exit():
    t=[[2]*32 for _ in range(16)]
    for u in range(16):
        for v in range(32):
            c=1.5
            if u in(0,15) or v in(0,31):c=1
            elif v in(1,30) :c=2
            t[u][v]=c
    arrow=["....33....","...3333...","..333333..",".33333333.","3333333333","...3333...","...3333...","...3333...","...3333...","...3333..."]
    for y,l in enumerate(arrow):
        for x,ch in enumerate(l):
            if ch=='3':t[x+3][27-y]=3
    for u in range(4,12):
        for v in range(5,14):t[u][v]=1 if u in(4,11) or v in(5,13) else 2
    for u in (7,8):
        for v in range(8,12):t[u][v]=3
    return t
def slots(t,vr):
    p0=[];p1=[]
    for u in range(16):
        a=[];b=[]
        for v in range(32):
            l=nib(t[u][v],v);r=nib(t[(u+vr)&15][v],v)
            a.append(l[0]<<4|r[0]);b.append(l[1]<<4|r[1])
        p0.append(a);p1.append(b)
    return p0,p1
# коды: 1 камень 2 решётка 3 дерево 4 штандарт 5 дверь 6 выход
TEX=[('stone',tex_stone(),2),('cell',tex_cell(),2),('wood',tex_wood(),2),('banner',tex_banner(),1),('door',tex_door(),2),('exit',tex_exit(),2)]
def textures():
    """Область A: 32 страницы, байты 0..31 каждой - строка карты; остальное - столбцы текстур."""
    A=[bytearray(256) for _ in range(48)]
    free=[(h,s) for h in(0,16) for s in range(1,8)]+[(32,s) for s in range(8)]
    desc=[]
    for name,t,nv in TEX:
        row=[]
        for vr in ([1,0] if nv==2 else [1]):
            for pl in slots(t,vr):
                h,s=free.pop(0)
                for u in range(16):A[h+u][s*32:s*32+32]=bytes(pl[u])
                row+=[f'rega/256+{h}',s*32]
        if nv==1:row+=row
        desc.append(row)
    return A,desc
# ---------- спрайты: столбцы-«посты» (граница v, цвет)
G_HEAD="""
......1222......
......2222......
......1111......
......3333......
......1331......
......3333......
......3113......
.......33.......
""".split()
STAND=G_HEAD+"""
.....222222.....
....22233222....
...2222222222...
...2212112122...
...2212222122...
...2212222122...
...2211111122...
...3222222223...
...3.111111.3...
.....222222.....
.....222222.....
.....222222.....
.....221122.....
.....221122.....
.....22..22.....
.....11..11.....
.....11..11.....
.....11..11.....
....111..111....
""".split()
WALK=G_HEAD+"""
.....222222.....
....22233222....
...2222222222...
...2212112122...
...2212222122...
...2212222122...
...2211111122...
...3222222223...
...3.111111.3...
.....222222.....
.....222222.....
.....2222222....
....22211222....
....222...22....
....22....11....
...111....11....
...11....111....
...11...........
..111...........
""".split()
SHOOT=G_HEAD+"""
.....222222.....
....22233222....
...2222222222...
...2222222222...
...2221331222...
....22133122....
.....213312.....
.....113311.....
.....111111.....
.....221122.....
.....222222.....
.....222222.....
.....221122.....
.....221122.....
.....22..22.....
.....11..11.....
.....11..11.....
.....11..11.....
....111..111....
""".split()
DIE="""
.......2222.....
......222222....
......111111....
.......3333.....
......11313.....
.......3333.....
.......113......
.....222222.....
...22223222222..
..222222222.222.
.332.122122..33.
.....1221222....
.....111111.....
.....2222222....
....22222222....
....222.2222....
...222...222....
...111...111....
..1111...1111...
""".split()
DEAD="""
......22........
..11.2222.222...
.1112222222213..
.111222111222333
.111122122221333
""".split()
AMMO="""
....11111111....
....13131313....
....12121212....
....11111111....
....12222221....
....11111111....
""".split()
MED="""
.....111111.....
....13333331....
....13311331....
....13111131....
....13311331....
....13333331....
....11111111....
""".split()
GOLD="""
....33333333....
....23333332....
....22333322....
.....223322.....
......2332......
.......33.......
.......23.......
......2332......
.....223332.....
""".split()
KEY="""
....3333........
...33113333333..
...33113333333..
....3333..33.3..
..........33.3..
""".split()
LAMP="""
.......11.......
.......11.......
.......11.......
......1111......
....11222211....
...1333333331...
...1333333331...
....33333333....
""".split()
BOSS=[l.replace('2','x').replace('1','2').replace('x','1') for l in STAND]
FR=[('stand',STAND,0),('walk',WALK,0),('shoot',SHOOT,0),('die',DIE,0),('dead',DEAD,0),('ammo',AMMO,0),('med',MED,0),('gold',GOLD,0),('key',KEY,0),('lamp',LAMP,24)]
def sprites():
    cols={};P('t_fr:\tdw '+','.join('fr_'+f[0] for f in FR));body=[]
    for name,rows,base in FR:
        for l in rows:assert len(l)==16,(name,l)
        assert len(rows)+base<=32,(name,len(rows))
        ptr=[]
        for u in range(16):
            col=[0]*base+[0 if l[u]=='.' else int(l[u]) for l in rows[::-1]];col+=[0]*(32-len(col))
            s=[];v=0
            while v<32:
                e=v
                while e<32 and col[e]==col[v]:e+=1
                s.append((e,col[v]));v=e
            if s[-1][1]==0:s.pop()
            key=tuple(s)
            if key not in cols:
                cols[key]=f'spc{len(cols)}'
                body.append(f'{cols[key]}:\tdb '+','.join(f'{a},{b}' for a,b in key)+(',' if key else '')+'255')
            ptr.append(cols[key])
        P(f'fr_{name}:\tdw '+','.join(ptr))
    out.extend(body)
# ---------- пистолет 32x40, компилируется в код
def gun():
    W,H=32,40
    g=[['.']*W for _ in range(H)]
    def rect(x0,y0,x1,y1,c):
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                if 0<=x<W and 0<=y<H:g[y][x]=c
    # ствол-затвор (a,b,c = сталь 1,2,3; 1,2,3 = рука)
    for y in range(0,26):
        w=3+y//6
        for x in range(16-w,16+w):
            q=(x-(16-w))/(2*w-1)
            c='c' if q<.22 else 'b' if q<.7 else 'a'
            if y in(0,1):c='a'
            if x in(16-w,15+w):c='a'
            g[y][x]=c
    rect(15,0,16,3,'a');rect(15,0,15,1,'c')
    rect(13,18,18,18,'a');rect(12,20,19,20,'a');rect(12,22,19,22,'a');rect(12,24,19,24,'a')
    # кисть
    for y in range(22,40):
        l=8-(y-22)//4;r=23+(y-22)//4
        for x in range(l,r+1):
            if y<26 and 9<x<22 and g[y][x]!='.':continue
            c='3'
            if x in(l,r):c='1'
            elif x>r-4:c='2'
            if y in(27,31,35) and x<17:c='2'
            if y==22:c='1'
            g[y][x]=c
    for y in range(24,40):
        for x in range(17,20):
            if x==17:g[y][x]='1'
    P('; пистолет: скомпилированный спрайт, по столбцам')
    for c in range(4):
        P(f'gun{c}:')
        for pl,base in((0,0xe0),(1,0xc0),(3,0x80)):
            P(f'\tmvi h,{base}+GUNC+{c}')
            last=None
            for y in range(H-1,-1,-1):
                m=d=0
                for b in range(8):
                    ch=g[y][c*8+b]
                    if ch=='.':m|=128>>b;continue
                    v=int(ch) if ch.isdigit() else ord(ch)-96
                    bit=(v>>pl&1) if pl<2 else ch.isdigit()
                    if bit:d|=128>>b
                if m==255:continue
                l=CY-VT+(H-1-y)
                if last is None or l!=last+1:P(f'\tmvi l,{l}')
                else:P('\tinr l')
                last=l
                if m==0:P(f'\tmvi m,{d}')
                else:
                    P(f'\tmov a,m\n\tani {m}'+(f'\n\tori {d}' if d else '')+'\n\tmov m,a')
        P('\tret')
    # вспышка 16x16 над стволом: маска+цвет 3 (дерево) => все плоскости 1
    f=[]
    for c in(1,2):
        col=[]
        for y in range(13,-1,-1):
            b=0
            for i in range(8):
                x=(c-1)*8+i-7.5;yy=y-8
                r=math.hypot(x*.9,yy);a=math.atan2(yy,x)
                if r<4+2.5*math.cos(a*6+1):b|=128>>i
            col.append(b)
        f+=col
    db('flashd',f)
# ---------- шрифт 5x7
FONT={
'0':"01110 10001 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 00100 01110",'2':"01110 10001 00001 00110 01000 10000 11111",
'3':"11110 00001 00001 01110 00001 00001 11110",'4':"00010 00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 00001 10001 01110",
'6':"00110 01000 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000 01000",'8':"01110 10001 10001 01110 10001 10001 01110",
'9':"01110 10001 10001 01111 00001 00010 01100",
'А':"01110 10001 10001 11111 10001 10001 10001",'Б':"11111 10000 10000 11110 10001 10001 11110",'В':"11110 10001 10001 11110 10001 10001 11110",
'Г':"11111 10000 10000 10000 10000 10000 10000",'Д':"00110 01010 01010 01010 01010 11111 10001",'Е':"11111 10000 10000 11110 10000 10000 11111",
'Ж':"10101 10101 01110 00100 01110 10101 10101",'З':"01110 10001 00001 00110 00001 10001 01110",'И':"10001 10001 10011 10101 11001 10001 10001",
'Й':"10101 10001 10011 10101 11001 10001 10001",'К':"10001 10010 10100 11000 10100 10010 10001",'Л':"00111 01001 01001 01001 01001 01001 10001",
'М':"10001 11011 10101 10101 10001 10001 10001",'Н':"10001 10001 10001 11111 10001 10001 10001",'О':"01110 10001 10001 10001 10001 10001 01110",
'П':"11111 10001 10001 10001 10001 10001 10001",'Р':"11110 10001 10001 11110 10000 10000 10000",'С':"01110 10001 10000 10000 10000 10001 01110",
'Т':"11111 00100 00100 00100 00100 00100 00100",'У':"10001 10001 10001 01111 00001 10001 01110",'Ф':"00100 01110 10101 10101 01110 00100 00100",
'Х':"10001 01010 00100 00100 00100 01010 10001",'Ц':"10010 10010 10010 10010 10010 11111 00001",'Ч':"10001 10001 10001 01111 00001 00001 00001",
'Ш':"10101 10101 10101 10101 10101 10101 11111",'Щ':"10101 10101 10101 10101 10101 11111 00001",'Ъ':"11000 01000 01000 01110 01001 01001 01110",
'Ы':"10001 10001 10001 11001 10101 10101 11001",'Ь':"10000 10000 10000 11110 10001 10001 11110",'Э':"01110 10001 00001 00111 00001 10001 01110",
'Ю':"10010 10101 10101 11101 10101 10101 10010",'Я':"01111 10001 10001 01111 00101 01001 10001",
'-':"00000 00000 00000 01110 00000 00000 00000",'.':"00000 00000 00000 00000 00000 01100 01100",',':"00000 00000 00000 00000 01100 00100 01000",
'!':"00100 00100 00100 00100 00100 00000 00100",':':"00000 01100 01100 00000 01100 01100 00000",'%':"11001 11010 00010 00100 01000 01011 10011",
'/':"00001 00010 00010 00100 01000 01000 10000",'(':"00010 00100 01000 01000 01000 00100 00010",')':"01000 00100 00010 00010 00010 00100 01000",'?':"01110 10001 00001 00010 00100 00000 00100",'>':"01000 01100 01110 01111 01110 01100 01000",' ':"00000 "*7,'+':"00000 00100 00100 11111 00100 00100 00000"}
CH={c:i for i,c in enumerate(FONT)}
def font():
    b=[]
    for c in FONT:b+=[int(r,2)<<2 for r in FONT[c].split()][::-1]
    db('font',b,'7 байт на знак, снизу вверх')
def msg(s):return ','.join([str(CH[c]) for c in s]+['255'])
