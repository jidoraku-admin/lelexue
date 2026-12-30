const {start,BASE}=require('./chinese_lib');
const OUT=process.env.RECHECK_OUT||'/tmp/recheck-out';require('fs').mkdirSync(OUT,{recursive:true});
const fs=require('fs');
(async()=>{
 const [,,W,H,unit,lessons,tag]=process.argv; const [l0,l1]=lessons.split('-').map(Number);
 const s=await start(+W,+H,tag); const w=ms=>s.page.waitForTimeout(ms);
 const out=[];
 for(let L=l0;L<=l1;L++){
  const rec={lesson:L,screens:0,sound:[],bad:[],note:[]};
  try{
   await s.page.goto(BASE+'/'); await w(6500);
   await s.page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click()); await w(1000);
   await s.click('语文'); await s.click('知道了'); await w(600);
   await s.click(unit+'单元 '+unit+'单元'); await w(700);
   if(!await s.click('第 '+L+' 课')){rec.note.push('找不到课行');out.push(rec);fs.writeFileSync(`${OUT}/${tag}_flow.json`,JSON.stringify(out,null,1));continue;} await w(800);
   // 手机宽度下「学」行与「知识卡册」是一个合并节点，点中心会点到知识卡册：按精确文字（不含换行）的节点点击。
   const exact=async lab=>s.page.evaluate(lab=>{const e=[...document.querySelectorAll('flt-semantics')].find(e=>{const t=(e.getAttribute('aria-label')||e.innerText||'').trim();return t.startsWith(lab)&&!t.includes('\n')&&e.getBoundingClientRect().width>0});if(!e)return null;const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]},lab);
   await s.page.mouse.move(+W/2,+H/2);await s.page.mouse.wheel(0,-3000);await w(600);await s.page.mouse.wheel(0,600);await w(700);
   let q=await exact('第一步 学')||await exact('学（已学');
   if(!q){rec.note.push('找不到学入口');out.push(rec);fs.writeFileSync(`${OUT}/${tag}_flow.json`,JSON.stringify(out,null,1));continue;}
   await w(800);q=await exact('第一步 学')||await exact('学（已学');await s.page.mouse.click(q[0],q[1]);await w(2500);
   for(let i=0;i<20;i++){
     rec.screens++;
     const ns=await s.nodes();
     for(const n of ns) if(n.click&&(n.x<-1||n.x+n.w>+W+1)) rec.bad.push('横向出屏:'+n.t.slice(0,12));
     const f0=s.log.http404.length;
     await s.media();
     for(const lab of ['朗读','听读音']){ 
       const present=ns.some(n=>n.t.startsWith(lab)&&n.click);
       if(present){ const ok=await s.click(lab); await w(500); const m=await s.media(); rec.sound.push({lab,screen:i,clicked:ok,plays:m.length,good:m.filter(x=>x.ok||(x.src||'').startsWith('data:')).length,rej:m.filter(x=>x.rej).length}); }
     }
     if(s.log.http404.length>f0) rec.bad.push('404:'+s.log.http404.slice(f0).join(','));
     const nx=await exact('下一屏'); if(!nx) break; await s.page.mouse.click(nx[0],nx[1]); await w(900);
   }
   await s.shot('L'+L+'_last');
  }catch(e){rec.note.push('异常:'+String(e).slice(0,60));}
  out.push(rec); fs.writeFileSync(`${OUT}/${tag}_flow.json`,JSON.stringify(out,null,1));
 }
 await s.b.close();
})();
