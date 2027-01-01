"""Уровни: комнаты задаются прямоугольниками, стиль стен берётся от комнаты."""
import random
S,C,W,B,EX=1,2,3,4,6
def build(rooms,doors,objs,start,exit_,pillars=()):
    m=[[1]*32 for _ in range(32)];st=[[0]*32 for _ in range(32)]
    for x0,y0,x1,y1,s in rooms:
        assert 0<x0<=x1<31 and 0<y0<=y1<31,(x0,y0,x1,y1)
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):m[y][x]=0
    for x0,y0,x1,y1,s in rooms:
        for y in range(y0-1,y1+2):
            for x in range(x0-1,x1+2):
                if m[y][x]:
                    base=W if s in'wb' else S
                    if s=='c' and (x+y)%4==0:base=C
                    if s=='b' and (x+y)%4==0:base=B
                    m[y][x]=base
    for x,y,s in pillars:m[y][x]=s
    for x,y,l in doors:
        assert m[y][x]!=0 or True
        h=m[y][x-1] and m[y][x+1];v=m[y-1][x] and m[y+1][x]
        assert bool(h)!=bool(v),('дверь',x,y)
        m[y][x]=9 if l else 8
    x,y=exit_;assert m[y][x] not in(0,8,9);m[y][x]=EX
    for t,x,y in objs:assert m[y][x]==0,('объект',t,x,y)
    assert m[start[1]][start[0]]==0
    assert len(objs)<=24 and len(doors)<=16,(len(objs),len(doors))
    # проходимость: сначала без ключа, потом с ключом
    def flood(key):
        seen={start[:2]};q=[start[:2]];ex=False
        while q:
            a,b=q.pop()
            for d,e in((1,0),(-1,0),(0,1),(0,-1)):
                n=(a+d,b+e);c=m[n[1]][n[0]]
                if c==EX:ex=True
                if n in seen or (c not in(0,8) and not(c==9 and key)):continue
                seen.add(n);q.append(n)
        return seen,ex
    s,ex=flood(False);keys=[o for o in objs if o[0]==6]
    if any(d[2] for d in doors):
        assert keys and (keys[0][1],keys[0][2]) in s,'ключ недоступен';assert not ex,'ключ не нужен'
    s,ex=flood(True);assert ex,'выход недоступен'
    for o in objs:assert (o[1],o[2]) in s,('недоступно',o)
    # области: связные куски при всех закрытых дверях; область старта = 0
    area={};q0=[start[:2]]+[(x,y) for y in range(32) for x in range(32) if m[y][x]==0];n=0
    for p in q0:
        if p in area:continue
        area[p]=n;q=[p]
        while q:
            a,b=q.pop()
            for d,e in((1,0),(-1,0),(0,1),(0,-1)):
                k=(a+d,b+e)
                if m[k[1]][k[0]]==0 and k not in area:area[k]=n;q.append(k)
        n+=1
    assert n<=16,n
    ab=[]
    for y in range(32):
        for x in range(32):
            if m[y][x] in(8,9):
                s=[area[k] for k in((x-1,y),(x+1,y),(x,y-1),(x,y+1)) if k in area]
                assert len(s)==2,(x,y,s);ab.append(s[0]<<4|s[1])
    raw=dict(rooms=[r+(area[r[0],r[1]],) for r in rooms],pillars=pillars,doors=sorted(doors,key=lambda d:(d[1],d[0])),exit=exit_,start=start,objs=objs)
    objs=[(t|area[(x,y)]<<3,x,y) for t,x,y in objs]
    return m,objs,start,ab,raw
G,O,A,M,T,K,L=1,2,3,4,5,6,7
LEV=[]
LEV.append(build(
 [(2,25,6,29,'c'),(8,27,14,27,'s'),(15,22,20,29,'s'),(17,15,17,20,'s'),(10,8,24,13,'b'),(3,8,8,8,'s'),(2,3,6,13,'c'),
  (26,10,28,10,'s'),(27,3,29,17,'s'),(19,2,25,5,'w'),(9,2,17,5,'w'),(22,24,29,28,'w'),(28,19,28,22,'s')],
 [(7,27,0),(17,21,0),(17,14,0),(9,8,0),(25,10,0),(26,4,0),(18,4,1),(21,26,0),(28,18,0),(28,23,0)] ,
 [(L,4,27),(A,3,26),(G,12,27),(L,17,25),(G,19,23),(M,16,29),(L,17,10),(G,12,12),(G,22,9),(T,17,9),(G,4,5),(G,5,11),(K,3,3),(A,6,4),
  (G,28,15),(L,28,8),(T,24,2),(G,22,4),(O,11,3),(T,16,5),(M,28,25),(T,28,27),(G,24,27),(M,3,10)],
 (3,28,0),(8,3),[(13,10,W),(21,10,W),(13,11,W),(21,11,W)]))
LEV.append(build(
 [(14,26,17,29,'s'),(15,20,16,24,'s'),(9,14,22,18,'b'),(2,14,7,17,'w'),(24,14,29,17,'w'),(3,19,3,23,'c'),(2,24,8,29,'c'),(27,19,27,22,'c'),(23,23,29,29,'c'),
  (15,10,16,12,'s'),(10,3,21,8,'s'),(2,3,8,5,'c'),(23,3,29,8,'w'),(4,7,4,12,'s'),(27,10,27,12,'s')],
 [(15,25,0),(15,19,0),(8,16,0),(23,16,0),(3,18,0),(27,18,0),(15,13,0),(15,9,0),(9,4,0),(22,5,1),(4,13,0),(4,6,0)],
 [(L,15,28),(A,17,29),(G,15,21),(G,11,15),(G,20,17),(L,12,16),(L,19,16),(O,5,15),(T,3,17),(G,26,15),(M,29,17),(G,5,26),(T,7,28),(A,2,29),
  (G,25,26),(K,28,28),(M,24,28),(O,13,5),(G,18,6),(L,15,5),(T,3,3),(G,6,4),(O,26,6),(A,20,8)],
 (15,27,192),(30,5),[(12,14,W),(19,14,W),(12,18,W),(19,18,W),(13,4,S),(18,4,S),(13,7,S),(18,7,S)]))
LEV.append(build(
 [(2,14,5,17,'c'),(7,15,12,16,'s'),(13,11,20,20,'b'),(16,4,17,9,'s'),(9,2,24,3,'s'),(2,2,7,7,'w'),(26,2,29,8,'w'),(16,22,17,26,'s'),(9,27,24,29,'c'),
  (2,24,7,29,'w'),(26,23,29,29,'w'),(22,13,29,18,'b'),(3,9,3,12,'s')],
 [(6,15,0),(16,10,0),(8,2,0),(25,3,0),(16,21,0),(8,28,0),(25,28,0),(21,15,1),(3,8,0),(3,13,0)],
 [(A,2,17),(G,10,15),(L,16,12),(L,16,19),(G,14,13),(G,19,18),(O,16,6),(G,11,3),(G,22,2),(T,3,3),(M,6,6),(O,4,5),(G,28,6),(A,29,2),
  (G,12,28),(G,21,28),(O,4,26),(K,3,28),(O,28,26),(M,29,29),(T,27,24),(O,26,14),(O,26,17),(T,24,13)],
 (3,16,0),(30,15),[(15,14,W),(18,14,W),(15,17,W),(18,17,W)]))
# ---------- генератор этажей: сетка комнат, дерево коридоров + петли, запертая дверь перед лифтом
def make(seed,gx,gy,ne,no,stock):
    """ne - охранники, no - офицеры, stock - (аптечки, патроны, клады, лампы)"""
    for att in range(4000):
        R=random.Random(seed*10007+att)
        try:return _make(R,gx,gy,ne,no,stock)
        except AssertionError:pass
    raise SystemExit('не вышло %d'%seed)
def _make(R,gx,gy,ne,no,stock):
    X=[1+round(i*30/gx) for i in range(gx+1)];Y=[1+round(i*30/gy) for i in range(gy+1)]
    room={}
    for j in range(gy):
        for i in range(gx):
            cw=X[i+1]-X[i]-1;ch=Y[j+1]-Y[j]-1
            w=R.randint(max(3,cw-4),cw-1);h=R.randint(max(3,ch-4),ch-1)
            x=X[i]+R.randint(0,cw-w);y=Y[j]+R.randint(0,ch-h)
            room[i,j]=[x,y,x+w-1,y+h-1,R.choice('scwb')]
    cells=list(room);R.shuffle(cells)
    # часть сетки выкидываем, чтобы план не был регулярным
    drop=R.randint(0,1 if gx*gy<9 else 2)
    for c in cells[:drop]:del room[c]
    ns=lambda c:[(c[0]+d,c[1]+e) for d,e in((1,0),(-1,0),(0,1),(0,-1)) if (c[0]+d,c[1]+e) in room]
    start=R.choice([c for c in room if c[0] in(0,gx-1) and c[1] in(0,gy-1)] or list(room))
    par={start:None};st=[start];order=[start]
    while st:
        c=st[-1];o=[n for n in ns(c) if n not in par]
        if not o:st.pop();continue
        n=R.choice(o);par[n]=c;order.append(n);st.append(n)
    assert len(par)==len(room)
    dep=lambda c:0 if par[c] is None else 1+dep(par[c])
    leaves=[c for c in room if c not in par.values() and c!=start];assert len(leaves)>=2
    leaves.sort(key=dep);ex=leaves[-1];key=max([l for l in leaves if l!=ex],key=lambda l:abs(l[0]-ex[0])+abs(l[1]-ex[1])+dep(l))
    assert dep(ex)>=2 and dep(key)>=2
    edges=[(par[c],c) for c in room if par[c]]
    extra=[(a,b) for a in room for b in ns(a) if a<b and (a,b) not in edges and (b,a) not in edges and ex not in(a,b)]
    R.shuffle(extra);edges+=extra[:R.randint(0,2)]
    rooms=[tuple(r) for r in room.values()];doors=[]
    for a,b in edges:
        ra,rb=room[a],room[b];lock=1 if ex in(a,b) else 0
        if a[1]==b[1]:
            if a[0]>b[0]:ra,rb=rb,ra
            lo,hi=max(ra[1],rb[1]),min(ra[3],rb[3]);assert lo<=hi
            y=R.randint(lo,hi);p,q=ra[2]+1,rb[0]-1
            f=lambda u:(u,y);rc=lambda u,v:(u,y,v,y,'s')
        else:
            if a[1]>b[1]:ra,rb=rb,ra
            lo,hi=max(ra[0],rb[0]),min(ra[2],rb[2]);assert lo<=hi
            x=R.randint(lo,hi);p,q=ra[3]+1,rb[1]-1
            f=lambda u:(x,u);rc=lambda u,v:(x,u,x,v,'s')
        n=q-p+1;assert n>=1
        if n==1 or R.random()<.6:
            e=p if R.random()<.5 else q
            doors.append(f(e)+(lock,))
            if n>1:rooms.append(rc(p+1,q) if e==p else rc(p,q-1))
        else:
            doors+= [f(p)+(lock,),f(q)+(lock and 0,)]
            if n>2:rooms.append(rc(p+1,q-1))
            else:assert 0
    assert len(doors)<=15 and len(set(d[:2] for d in doors))==len(doors)
    # колонны в больших залах
    pil=[]
    big=sorted(room.values(),key=lambda r:-(r[2]-r[0])*(r[3]-r[1]))[:3]
    for r in big:
        w,h=r[2]-r[0]+1,r[3]-r[1]+1
        if w>=6 and h>=5:
            dx,dy=(1 if w<8 else 2),1
            for x in(r[0]+dx,r[2]-dx):
                for y in(r[1]+dy,r[3]-dy):pil.append((x,y,W if r[4] in'wb' else S))
    pil=pil[:12]
    used={p[:2] for p in pil}
    for d in doors:
        for a,b in((1,0),(-1,0),(0,1),(0,-1)):used.add((d[0]+a,d[1]+b))
    solid=lambda x,y:not any(r[0]<=x<=r[2] and r[1]<=y<=r[3] for r in rooms)
    r=room[ex];c=[]
    for y in range(r[1],r[3]+1):c+=[(r[0]-1,y,r[0],y),(r[2]+1,y,r[2],y)]
    for x in range(r[0],r[2]+1):c+=[(x,r[1]-1,x,r[1]),(x,r[3]+1,x,r[3])]
    c=[k for k in c if solid(k[0],k[1]) and k[:2] not in[d[:2] for d in doors] and k[2:] not in used and
       sum(not solid(k[0]+a,k[1]+b) for a,b in((1,0),(-1,0),(0,1),(0,-1)))==1]
    assert c;k=R.choice(c);used.add(k[2:]);exit_=k[:2]
    def spot(c):
        q=room[c];l=[(x,y) for x in range(q[0],q[2]+1) for y in range(q[1],q[3]+1) if (x,y) not in used];assert l
        p=R.choice(l);used.add(p);return p
    sx,sy=spot(start);q=room[start]
    ang=max(range(4),key=lambda a:[q[2]-sx,q[3]-sy,sx-q[0],sy-q[1]][a])
    objs=[(K,)+spot(key)]
    rest=[c for c in room if c!=start]
    w=[dep(c)+1 for c in rest]
    foes=[O]*no+[G]*ne
    cnt={c:0 for c in rest}
    for i,t in enumerate(foes):
        c=(ex if i==0 else key if i==1 else R.choices(rest,w)[0]) if t==O else R.choices(rest,w)[0]
        lim=2+(room[c][2]-room[c][0]+1)*(room[c][3]-room[c][1]+1)//12
        while cnt[c]>=lim:c=R.choice(rest)
        cnt[c]+=1;objs.append((t,)+spot(c))
    for t,n in zip((M,A,T,L),stock):
        for i in range(n):
            c=start if t==A and i==0 else R.choice(rest);objs.append((t,)+spot(c))
    return build([tuple(r) for r in rooms],doors,objs,(sx,sy,ang*64),exit_,pil)
H1,H2,H3=LEV
#            seed gx gy охр оф  (аптечки,патроны,клады,лампы)
LEV=[H1,H2,
 make(3,3,3,10,2,(3,3,3,2)),
 make(4,3,3,10,3,(3,3,3,1)),
 H3,
 make(6,4,3,10,5,(3,3,2,0)),
 make(7,3,4,10,6,(3,3,1,0)),
 make(8,4,3,9,8,(3,2,1,0)),
 make(9,3,4,8,9,(3,2,1,0)),
 make(15,4,4,7,11,(3,2,0,0))]
LVROW,LVTOP=70,110
def emit(P):
    out=[];st=[]
    P('; чертежи этажей лежат в плане A000 под табло')
    for i,l in enumerate(LEV):
        r=l[4];b=''
        def w(v,n):
            nonlocal b
            assert 0<=v<1<<n,(i,v,n);b+=format(v,'0%db'%n)
        st.append(len(out));w(len(r['rooms']),5)
        for x0,y0,x1,y1,s,a in r['rooms']:
            w(x0,5);w(y0,5);w(x1-x0,5);w(y1-y0,5);w('scwb'.index(s),2);w(a,4)
        w(len(r['pillars']),4)
        for x,y,s in r['pillars']:w(x,5);w(y,5);w(int(s==S),1)
        w(len(r['doors']),4)
        for x,y,k in r['doors']:w(x,5);w(y,5);w(k,1)
        for p in(r['exit'],r['start']):w(p[0],5);w(p[1],5)
        w(r['start'][2]//64&3,2);w(len(r['objs']),5)
        for t,x,y in r['objs']:w(t,3);w(x,5);w(y,5)
        b+='0'*(-len(b)%8);o=[int(b[j:j+8],2) for j in range(0,len(b),8)];out+=o
    print('этажей',len(LEV),'байт',len(out),'из',31*(LVTOP-LVROW),[b-a for a,b in zip(st,st[1:]+[len(out)])])
    assert len(out)<=31*(LVTOP-LVROW)
    ad=[0xa000+(n//(LVTOP-LVROW))*256+LVROW+n%(LVTOP-LVROW) for n in st]
    P('t_lvl:\tdw '+','.join(map(str,ad)));P(f'LVROW equ {LVROW}\nLVTOP equ {LVTOP}\nLVLEN equ {len(out)}')
    return out
if __name__=='__main__':
    for m,o,s,ab,raw in LEV:
        d={(a,b):'?goamtk*'[t&7] for t,a,b in o}
        for y,r in enumerate(m):print(''.join(d.get((x,y),'P' if (x,y)==s[:2] else '.#CWBdxE'[0:8][c] if c<4 else {4:'B',6:'E',8:'+',9:'X'}[c]) if c==0 else {1:'#',2:'C',3:'W',4:'B',6:'E',8:'+',9:'X'}[c] for x,c in enumerate(r)))
        print()
