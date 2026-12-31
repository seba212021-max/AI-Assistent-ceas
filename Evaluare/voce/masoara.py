"""Procentul de cuvinte greșite al unui model whisper.cpp pe înregistrări FLEURS în română.
Utilizare: masoara.py <model> <câte înregistrări> <fire>; VOCE=<folder cu w/b/bin/whisper-cli, m/<model>.bin, a/dev.tsv, a/x/dev/*.wav>
"""
import resource,csv,glob,os,re,subprocess,sys,time,unicodedata
V=os.environ['VOCE']; m=sys.argv[1]; n=int(sys.argv[2]); fire=sys.argv[3]
pl=lambda s:re.findall(r'[a-z0-9]+',''.join(c for c in unicodedata.normalize('NFD',s.lower()) if not unicodedata.combining(c)))
L=[l.rstrip('\n').split('\t') for l in open(V+'/a/dev.tsv',encoding='utf8')]; vaz=set(); q=[]
for l in L:
    f=f'{V}/a/x/dev/{l[1]}'
    if l[0] in vaz or not os.path.exists(f) or len(l[2].split())>18: continue
    vaz.add(l[0]); q.append((f,l[2]))
q=q[:n]
os.makedirs(f'{V}/r/{m}',exist_ok=True)
for f,_ in q:
    d=f'{V}/r/{m}/{os.path.basename(f)}'
    if not os.path.exists(d): os.symlink(f,d)
q=[(f'{V}/r/{m}/{os.path.basename(f)}',r) for f,r in q]
def dist(a,b):
    d=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        p,d[0]=d[0],i
        for j,y in enumerate(b,1): p,d[j]=d[j],min(d[j]+1,d[j-1]+1,p+(x!=y))
    return d[-1]
t=time.time(); o=subprocess.run([V+'/w/b/bin/whisper-cli','-m',f'{V}/m/{m}.bin','-l','ro','-t',fire,'-nt','-np','-bs','1','-bo','1','-otxt']+[x for f,_ in q for x in ('-f',f)],capture_output=True,text=True)
dt=time.time()-t; rss=resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss//1024
e=c=0; sec=0
for f,r in q:
    h=open(f+'.txt',encoding='utf8').read().strip(); sec+=os.path.getsize(f)/32000
    a,b=pl(r),pl(h); e+=dist(a,b); c+=len(a)
print(f'{m}: {len(q)} înregistrări, {sec:.0f} s audio, cuvinte greșite {100*e/c:.0f}%, timp {dt/sec:.2f} s pe secundă de audio, memorie maximă {rss} MB')
for f,r in q[:3]: print('   ',r,'=>',open(f+'.txt').read().strip())
