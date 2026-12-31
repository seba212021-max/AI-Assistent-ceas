// Păstrează din Wikidata doar proprietățile cerute, pentru paginile din Wikipedia română, și etichetele de care e nevoie.
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>
#include <string>
using namespace std;
int main(int c,char**v){ vector<bool> pag(200000000),cod(200000000); 
 FILE*f=fopen(v[1],"r"); long p,q; while(fscanf(f,"%ld\t%ld",&p,&q)==2) if(q<200000000) pag[q]=true; fclose(f);
 f=fopen(v[2],"r"); while(fscanf(f,"%ld",&q)==1) if(q<200000000) cod[q]=true; fclose(f);
 FILE*o=fopen(v[3],"w"); static char io[1<<22]; setvbuf(o,io,_IOFBF,sizeof io);
 const char*pre="<http://www.wikidata.org/entity/Q"; size_t np=strlen(pre); const char*dir="> <http://www.wikidata.org/prop/direct/P",*lab="> <http://www.w3.org/2000/01/rdf-schema#label> \""; size_t nd=strlen(dir),nl=strlen(lab);
 const int P[]={569,570,19,20,571,577,50,86,170,61,57,36,1082,2044,1120}; char*l=nullptr; size_t m=0; ssize_t n; long tot=0,scr=0;
 while((n=getline(&l,&m,stdin))>0){ ++tot; if((size_t)n<np||strncmp(l,pre,np)) continue; char*e; long s=strtol(l+np,&e,10); if(s>=200000000) continue;
  if(pag[s]&&!strncmp(e,dir,nd)){ long pr=strtol(e+nd,&e,10); bool ok=false; for(int x:P) ok|=x==pr; if(!ok) continue; fprintf(o,"%ld\tP%ld\t%s",s,pr,e+2); ++scr; }
  else if(!strncmp(e,lab,nl)){ char*t=l+n-1; while(t>l&&(*t=='\n'||*t=='.'||*t==' ')) --t; bool ro=t[-2]=='@'&&t[-1]=='r'&&t[0]=='o', en=t[-2]=='@'&&t[-1]=='e'&&t[0]=='n'; if(ro||(en&&cod[s])){ fprintf(o,"%ld\tL%s\t%s",s,ro?"ro":"en",e+nl-1); ++scr; } }
 } fclose(o); fprintf(stderr,"linii %ld scrise %ld\n",tot,scr); return tot<1000000; }
