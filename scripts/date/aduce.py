"""Aduce un fișier mare pe bucăți (3 conexiuni), în ordine, la ieșirea standard."""
import sys,time,urllib.request,concurrent.futures as cf
u,tot=sys.argv[1],int(sys.argv[2]); B=32<<20
def adu(i):
    a=i*B; b=min(tot,a+B)-1
    for k in range(60):
        try:
            r=urllib.request.Request(u,headers={'Range':f'bytes={a}-{b}','User-Agent':'asistent-offline-build/1.0'})
            d=urllib.request.urlopen(r,timeout=120).read()
            if len(d)==b-a+1: return d
        except Exception as e: print(i,k,e,file=sys.stderr,flush=True)
        time.sleep(min(60,2+k*3))
    raise SystemExit('nu merge bucata %d'%i)
n=(tot+B-1)//B; coada=[]; t=time.time()
with cf.ThreadPoolExecutor(3) as ex:
    urm=0
    while urm<n or coada:
        while urm<n and len(coada)<6: coada.append((urm,ex.submit(adu,urm))); urm+=1
        i,f=coada.pop(0); sys.stdout.buffer.write(f.result())
        if i%16==0: print(f"{i}/{n} {(i+1)*B/1e9:.1f} GB {time.time()-t:.0f}s",file=sys.stderr,flush=True)
