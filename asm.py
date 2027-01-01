#!/usr/bin/env python3
"""Минимальный двухпроходный ассемблер КР580 (синтаксис Intel, подмножество pretty-8080-assembler)."""
import re,sys
R={c:i for i,c in enumerate('bcdehlma')}
RP={'b':0,'d':1,'h':2,'sp':3,'psw':3}
OP0=dict(nop=0,rlc=7,rrc=15,ral=23,rar=31,daa=0x27,cma=0x2f,stc=0x37,cmc=0x3f,hlt=0x76,rnz=0xc0,rz=0xc8,ret=0xc9,rnc=0xd0,rc=0xd8,rpo=0xe0,xthl=0xe3,rpe=0xe8,pchl=0xe9,xchg=0xeb,rp=0xf0,di=0xf3,rm=0xf8,sphl=0xf9,ei=0xfb)
ALU={n:0x80+8*i for i,n in enumerate('add adc sub sbb ana xra ora cmp'.split())}
IMM={n:0xc6+8*i for i,n in enumerate('adi aci sui sbi ani xri ori cpi'.split())}; IMM.update(out=0xd3); IMM['in']=0xdb
W=dict(shld=0x22,lhld=0x2a,sta=0x32,lda=0x3a,jmp=0xc3,call=0xcd)
for i,c in enumerate('nz z nc c po pe p m'.split()): W['j'+c]=0xc2+8*i; W['c'+c]=0xc4+8*i
RPO=dict(dad=9,inx=3,dcx=11,ldax=10,stax=2,push=0xc5,pop=0xc1)
class Err(Exception):pass
def expr(s,sym,pc,final):
    s=s.strip()
    s=re.sub(r"'(.)'",lambda m:str(ord(m[1])),s)
    s=re.sub(r'\b([0-9][0-9a-fA-F]*)[hH]\b',lambda m:str(int(m[1],16)),s)
    s=s.replace('$',str(pc))
    def f(m):
        n=m[0].lower()
        if n in sym:return '(%d)'%sym[n]
        if final:raise Err('нет метки '+n)
        return '256'
    s=re.sub(r'[A-Za-z_][A-Za-z_0-9]*',f,s)
    return eval(s.replace('/','//'))
def assemble(text,name='src'):
    lines=text.split('\n');sym={}
    for final in(False,True):
        pc=0;mem={}
        for ln,l in enumerate(lines,1):
            try:
                l=re.sub(r"(;.*)$",'',l) if "';'" not in l else l
                m=re.match(r'^\s*([A-Za-z_]\w*):(.*)$',l)
                if m:
                    n=m[1].lower()
                    if not final and n in sym:raise Err('повтор метки '+n)
                    sym[n]=pc;l=m[2]
                t=l.strip()
                if not t:continue
                p=t.split(None,1);op=p[0].lower();a=p[1] if len(p)>1 else ''
                m=re.match(r'^(\w+)\s+equ\s+(.*)$',t,re.I)
                if m:
                    if not final and m[1].lower() in sym:raise Err('повтор '+m[1])
                    sym[m[1].lower()]=expr(m[2],sym,pc,final);continue
                args=[x.strip() for x in a.split(',')] if a else []
                E=lambda s:expr(s,sym,pc,final)
                def reg(x):
                    if x.lower() not in R:raise Err('регистр '+x)
                    return R[x.lower()]
                if op=='org':pc=E(a);continue
                if op=='ds':
                    n=E(a)
                    pc+=n;continue
                if op=='db':o=[E(x)&255 for x in args]
                elif op=='dw':o=[b for x in args for b in(E(x)&255,E(x)>>8&255)]
                elif op in OP0:o=[OP0[op]]
                elif op in ALU:o=[ALU[op]|reg(a)]
                elif op in IMM:
                    v=E(a)
                    if final and not -128<=v<=255:raise Err('байт вне диапазона %d'%v)
                    o=[IMM[op],v&255]
                elif op in W:v=E(a);o=[W[op],v&255,v>>8&255]
                elif op in RPO:o=[RPO[op]|RP[a.lower()]<<4]
                elif op=='lxi':v=E(args[1]);o=[1|RP[args[0].lower()]<<4,v&255,v>>8&255]
                elif op=='mvi':
                    v=E(args[1])
                    if final and not -128<=v<=255:raise Err('байт вне диапазона %d'%v)
                    o=[6|reg(args[0])<<3,v&255]
                elif op=='mov':o=[0x40|reg(args[0])<<3|reg(args[1])]
                elif op=='inr':o=[4|reg(a)<<3]
                elif op=='dcr':o=[5|reg(a)<<3]
                elif op=='rst':o=[0xc7|E(a)<<3]
                else:raise Err('мнемоника '+op)
                for b in o:
                    if final and pc in mem:raise Err('наложение кода %04x'%pc)
                    mem[pc]=b;pc+=1
            except Exception as e:
                raise SystemExit(f'{name}:{ln}: {e}: {l}')
    lo,hi=min(mem),max(mem)
    return lo,bytes(mem.get(i,0) for i in range(lo,hi+1)),sym
