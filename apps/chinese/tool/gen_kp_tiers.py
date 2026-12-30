"""生成语文 kp-tiers（分层、分组、不考标记）：docs/data/chinese-g3a-kp-tiers.json 与
apps/chinese/assets/tongbian/g3a/kp-tiers.json（逐字节一致），并写覆盖说明 docs/planning/mastery-audit/chinese-kp-tiers.md。

规则（协调者 12-30 决定，中事）：
- 课后点中答案能客观判断的（理解、词句、概括、预测、词语、诗意）考，同课同技能且 ≤3 个并成一组，按组考；
- 古诗课后点（朗读、背诵、默写）：朗读、背诵不考，默写考（补字、选字、补句、排句，出题线程按此形式出）；
- 「找/画出语句」类：找的一步答案明确的考，答案开放的不考；
- 朗读、背诵、开放表达（说、交流、讲、谈、选做）、习作与仿写、口语交际不考，只在学/练里出现，列入 untested 并写原因；
- 不考的点同时列入了解（只在学、练里出现，不要求练习题数）；
- 同课「词句」「概括」同属读懂课文，并成一组；
- 了解类（阅读链接、资料袋、选做、查资料、快乐读书吧）列入 aware。
- 单元级：习作、口语交际、例文任务不考；快乐读书吧与书目为了解；古诗要考（注释说诗意、判断季节），背诵部分不考。
- 字词、考试点（zh.g3a.uNN.lNN.pinyin/word/sentence/extend/element）全部要考，不在此文件分组（字词按字词组另做，见 CH-231）。
编码不动：serviceId 取自 chinese-g3a-kp-idmap.json。
用法：python3 -I apps/chinese/tool/gen_kp_tiers.py（仓库根目录）
"""
import json, pathlib, shutil
repo = pathlib.Path(__file__).resolve().parent.parent.parent.parent
import os
os.chdir(repo)
import json
d=json.load(open('docs/data/chinese-g3a-lesson-kp-map.json',encoding='utf-8'))
L=d['lessons']
def lkey(k): return (1,int(k[1:])) if not k.isdigit() else (0,int(k))
# 手工判定：(课, 序号) -> (类型, 技能组, 原因)
# 类型 T=考；N=不考；A=了解（可与 N 并存）
R={}
def s(l,i,t,sk=None,why=''): R[(str(l),i)]=(t,sk,why)
# 第1课
s(1,1,'N',why='朗读');s(1,2,'T','词句');s(1,3,'N',why='开放表达');s(1,4,'N',why='开放表达');s(1,5,'T','词语')
s(2,1,'N',why='朗读');s(2,2,'T','词句');s(2,3,'N',why='仿写');s(2,4,'AN',why='资料袋')
s(3,1,'T','概括');s(3,2,'T','词句')
s(4,1,'T','默写');s(4,2,'T','诗意');s(4,3,'T','诗意')
s(5,1,'N',why='朗读抄写');s(5,2,'T','词句');s(5,3,'T','词语');s(5,4,'AN',why='选做写话');s(5,5,'AN',why='阅读链接')
s(6,1,'N',why='朗读背诵');s(6,2,'T','概括');s(6,3,'N',why='仿写');s(6,4,'T','词句');s(6,5,'AN',why='阅读链接（产品暂无要点卡）')
s(7,1,'N',why='朗读+开放交流')
s(8,1,'T','预测');s(8,2,'T','预测');s(8,3,'N',why='开放表达')
s(9,1,'T','预测');s(9,2,'T','预测');s(9,3,'T','预测')
s(10,1,'T','预测');s(10,2,'N',why='开放表达');s(10,3,'N',why='开放表达（读给同学听）')
s(11,1,'N',why='朗读');s(11,2,'T','概括');s(11,3,'N',why='开放表达');s(11,4,'AN',why='选做读整本书')
s(12,1,'N',why='朗读');s(12,2,'T','概括');s(12,3,'N',why='开放表达（画图讲故事）')
s(13,1,'T','概括');s(13,2,'N',why='开放表达')
s(14,1,'T','概括');s(14,2,'T','词句')
s(15,1,'N',why='朗读+想象');s(15,2,'T','概括');s(15,3,'N',why='开放表达')
s(16,1,'T','概括');s(16,2,'N',why='开放表达');s(16,3,'N',why='习作（小练笔）')
s(17,1,'T','概括');s(17,2,'T','概括');s(17,3,'N',why='抄写+交流')
s(18,1,'T','概括');s(18,2,'T','词句');s(18,3,'N',why='开放表达');s(18,4,'AN',why='选做')
s(19,1,'T','概括')
s(20,1,'T','默写');s(20,2,'T','诗意')
s(21,1,'N',why='朗读背诵');s(21,2,'T','概括');s(21,3,'T','词语');s(21,4,'AN',why='阅读链接');s(21,5,'AN',why='选做写话')
s(22,1,'N',why='朗读');s(22,2,'T','概括');s(22,3,'T','词句');s(22,4,'N',why='开放表达')
s(23,1,'N',why='朗读（读准停顿）');s(23,2,'N',why='背诵');s(23,3,'N',why='开放表达（讲故事）');s(23,4,'T','词句')
s(24,1,'T','概括');s(24,2,'T','词句');s(24,3,'N',why='开放表达')
s(25,1,'T','概括');s(25,2,'T','词句');s(25,3,'T','词句')
s(26,1,'T','概括');s(26,2,'AN',why='查资料介绍')
for g in (3,4,7,8): s('g%d'%g,1,'T','识字') if False else None

idm={e['mapId']:e['serviceId'] for e in json.load(open('docs/data/chinese-g3a-kp-idmap.json',encoding='utf-8'))['map']}
aware=set();untested={};groups={};rows=[]
bylesson={}
for k in sorted(L,key=lkey):
    tag=('l%02d'%int(k)) if k.isdigit() else ('g%02d'%int(k[1:]))
    for i,a in enumerate(L[k]['afterClassItems'],1):
        t,sk,why=R[(k,i)]
        mid='zh.g3a.u%02d.%s.ac%d'%(L[k]['unit'],tag,i); sid=idm[mid]
        if 'A' in t: aware.add(sid)
        if 'N' in t: untested[sid]=why; aware.add(sid)
        if t=='T': bylesson.setdefault((tag,{'词句':'读懂课文','概括':'读懂课文'}.get(sk,sk)),[]).append(sid)
        rows.append((k,i,a['textbook'],'考' if t=='T' else '不考'+('、了解' if 'A' in t else '') if 'N' in t else '考',sk,why,sid))
for (tag,sk),mem in sorted(bylesson.items()):
    if len(mem)>=2:
        assert len(mem)<=3
        groups['zh.g3a.%s.%s'%(tag,sk)]={'members':mem}
UNIT={'composition':('N','习作'),'speak':('N','口语交际'),'sample':('N','例文任务（开放交流）'),'reading':('A',''),'booklist':('A',''),'poem':('T','')}
urows=[]
for mid,sid in idm.items():
    if '.unit.' in mid:
        kind=mid.split('.')[-1]; t,why=UNIT[kind]
        if t=='N': untested[sid]=why; aware.add(sid)
        if t=='A': aware.add(sid)
        urows.append((mid,kind,t,why,sid))
note='语文三上分层与掌握分组（协调者 12-30 决定）：aware＝了解类；untested＝不考（朗读、背诵、开放表达、习作、口语交际，只在学/练里出现，原因见 untestedReason）；groups＝课后点按同课同技能并组，每组 ≤3 点，按组考。编码不动。由 apps/chinese/tool/gen_kp_tiers.py 生成。'
out={'idSpace':'service','note':note,'subject':'chinese','edition':'g3a','aware':sorted(aware),'untested':sorted(untested),'untestedReason':dict(sorted(untested.items())),'groups':groups}
text=json.dumps(out,ensure_ascii=False,indent=1)+'\n'
pathlib.Path('docs/data/chinese-g3a-kp-tiers.json').write_text(text,encoding='utf-8')
pathlib.Path('apps/chinese/assets/tongbian/g3a/kp-tiers.json').write_text(text,encoding='utf-8')
md=['# 语文三上 课后点分层与不考标记（kp-tiers，2026-12-30）','','文件：`docs/data/chinese-g3a-kp-tiers.json`（运行时副本 `apps/chinese/assets/tongbian/g3a/kp-tiers.json`，生成器 `apps/chinese/tool/gen_kp_tiers.py`）。规则见生成器开头。出题线程按下表：**考**的出题，**不考**的不出考试题（只在学、练里），**了解**的只要求见过。','']
nT=sum(1 for r in rows if r[3]=='考');nN=sum(1 for r in rows if r[3].startswith('不考'))
md+=['## 汇总','',f'- 课后点 {len(rows)} 个：考 {nT}，不考 {nN}（其中了解 {sum(1 for r in rows if "了解" in r[3])}）；并成 {len(groups)} 组（每组 2–3 点，按组考）。','- 单元级 17 项：习作/口语交际/例文任务不考，快乐读书吧与书目了解，古诗要考。','','## 课后点逐条','','| 课 | 序 | 教材要求 | 判定 | 技能/组 | 不考原因 | serviceId |','|---|---|---|---|---|---|---|']
for k,i,tb,j,sk,why,sid in rows:
    g=''
    for gn,v in groups.items():
        if sid in v['members']: g=gn.split('.')[-1]+'组'
    md.append(f'| {k} | {i} | {tb} | {j} | {g or (sk or "")} | {why} | {sid} |')
md+=['','## 单元级','','| mapId | 类 | 判定 | 原因 | serviceId |','|---|---|---|---|---|']
for mid,kind,t,why,sid in urows:
    md.append(f"| {mid} | {kind} | {dict(T='考',N='不考',A='了解')[t]} | {why} | {sid} |")
pathlib.Path('docs/planning/mastery-audit/chinese-kp-tiers.md').write_text('\n'.join(md)+'\n',encoding='utf-8')
print('ac',len(rows),'考',nT,'不考',nN,'groups',len(groups),'aware',len(aware),'untested',len(untested))
