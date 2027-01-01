"""Strică automat întrebările publice la care aplicația răspunde corect. Nu adaugă nimic în aplicație."""
import json,random,sys,re
sys.path.insert(0,'tests'); import noteaza
sam,n=int(sys.argv[1]),int(sys.argv[2]); rnd=random.Random(sam)
V={'a':'sqz','b':'vn','c':'xv','d':'sf','e':'wr','f':'dg','g':'fh','h':'gj','i':'uo','j':'hk','k':'jl','l':'k','m':'n','n':'bm','o':'ip','p':'o','r':'et','s':'ad','t':'ry','u':'yi','v':'cb','w':'e','x':'zc','y':'tu','z':'x'}
def strica(w):
    i=rnd.randrange(1,len(w)) ; k=rnd.choice('llssdvvm')
    if k=='l': return w[:i]+w[i+1:]
    if k=='s' and i<len(w)-1: return w[:i]+w[i+1]+w[i]+w[i+2:]
    if k=='d': return w[:i]+w[i]+w[i:]
    if k=='v' and w[i].lower() in V: return w[:i]+rnd.choice(V[w[i].lower()])+w[i+1:]
    return w[:i]+w[i+1:]
D=str.maketrans('ăâîșțĂÂÎȘȚşţ','aaistAAISTst')
def q(s,k):
    s=s.translate(D); P=[m for m in re.finditer(r'[A-Za-z]+',s) if len(m[0])>=4 and not m[0].isupper() and not (m.start() and s[m.start()-1].isdigit())]
    if not P: return s
    for m in sorted(rnd.sample(P,min(k,len(P))),key=lambda m:-m.start()): s=s[:m.start()]+strica(m[0])+s[m.end():]
    return s
toate={x['id']:x for f in ('generate','noi','lucru','variante') for x in json.load(open(f'tests/{f}.json'))}
R=[]; 
for f in ('generate','noi','lucru','variante'):
    for l in open(f'Evaluare/teste/{f}.jsonl'):
        x=json.loads(l); t,k=noteaza.nota(x)
        if '#1' in x['id'] and k==2 and t['grup']!='N' and not t['raspuns_asteptat'].startswith('-') and '//' not in t['raspuns_asteptat']: R.append((x['id'][:-2],x['intrebare']))
rnd.shuffle(R); R=R[:n]
for i,s in R: print(json.dumps({'id':i,'replici':[q(s,1 if len(s)<45 else 2)]},ensure_ascii=False))
