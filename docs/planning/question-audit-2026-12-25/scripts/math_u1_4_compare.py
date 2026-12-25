# 比较类题全量重算：u2「在○里填>、<、=」；u3 长度/质量单位比较「X ○ Y」
import json,glob,re,os
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
def ev(s): return eval(s.replace('×','*').replace('÷','/').replace('−','-'))
mm={'毫米':1,'厘米':10,'分米':100,'米':1000,'千米':1000000}
def length(t):
    tot=0
    for n,u in re.findall(r'(\d+)\s*(千米|毫米|厘米|分米|米)',t): tot+=int(n)*mm[u]
    return tot
n=0
for f in sorted(glob.glob(D+'*unit0[23]-items.json')+glob.glob(D+'*unit0[23]-apply-items.json')):
    for it in json.load(open(f))['items']:
        st=it['stem']['text']; ans=it['options'][it['answer']['index']]['text']
        m=re.search(r'填 >、<、=：(.+?)\s*○\s*(.+)$',st)
        if m:
            a,b=ev(m.group(1)),ev(m.group(2)); sym='>' if a>b else '<' if a<b else '='
            n+=1
            if ans.strip()!=sym: print('BAD',it['id'],st,ans,sym)
            continue
        m=re.match(r'(.+?)\s*○\s*(.+?)，○',st)
        if m and '千米' in st+'' or (m and re.search('米',st)):
            a,b=length(m.group(1)),length(m.group(2)); sym='>' if a>b else '<' if a<b else '='
            n+=1
            if ans.strip()!=sym: print('BAD',it['id'],st,ans,sym)
print('比较题重算',n)
