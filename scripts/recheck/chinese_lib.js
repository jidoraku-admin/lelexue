const { chromium } = require('playwright');
const BASE = (process.env.BASE_URL || 'http://localhost:8099').replace(/\/$/, '');
const CANVASKIT = process.env.CANVASKIT_DIR || 'apps/hub/build/web/canvaskit/';
const OUT = process.env.RECHECK_OUT || '/tmp/recheck-out';
require('fs').mkdirSync(OUT, { recursive: true });
exports.BASE = BASE;
exports.start = async (w=390,h=844,tag='x') => {
  const b = await chromium.launch({args:['--no-sandbox','--autoplay-policy=no-user-gesture-required']});
  const ctx = await b.newContext({viewport:{width:w,height:h}});
  const page = await ctx.newPage();
  const log={fail:[],media:[],console:[],http404:[]};
  await page.addInitScript(()=>{
    window.__media=[];
    if (window.speechSynthesis) { const sp = speechSynthesis.speak.bind(speechSynthesis); speechSynthesis.speak = u => { window.__media.push({ src: 'tts:' + (u && u.text || '').slice(0, 16), t: Date.now(), ok: 1 }); return sp(u); }; }
    const op=HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play=function(){ const r={src:this.currentSrc||this.src,t:Date.now()}; window.__media.push(r);
      this.addEventListener('error',()=>{r.err=(this.error&&this.error.code)||1},{once:true});
      this.addEventListener('playing',()=>{r.ok=1},{once:true});
      try{ const p=op.apply(this,arguments); if(p&&p.catch) p.catch(e=>{r.rej=String(e)}); return p;}catch(e){r.rej=String(e)} };
  });
  page.on('response',r=>{ if(r.status()>=400) log.http404.push(r.status()+' '+r.url().replace(BASE,'')); });
  page.on('requestfailed',r=>log.fail.push(r.url().replace(BASE,'')+' '+(r.failure()&&r.failure().errorText)));
  page.on('console',m=>{ if(m.type()==='error') log.console.push(m.text().slice(0,200)); });
  await page.route(/gstatic\.com\/flutter-canvaskit\/[^/]+\/(.*)/, r => {
    const m = r.request().url().match(/flutter-canvaskit\/[^/]+\/(.*)/);
    const f=CANVASKIT+m[1];
    r.fulfill({path:f, contentType: f.endsWith('.wasm')?'application/wasm':'application/javascript'});
  });
  await page.goto(BASE+'/');
  await page.waitForTimeout(8000);
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForTimeout(1500);
  const W=w,H=h;
  const nodes = async () => page.evaluate(([W,H])=>[...document.querySelectorAll('flt-semantics')].map(e=>{const r=e.getBoundingClientRect();const t=(e.getAttribute('aria-label')||e.innerText||'').trim();const role=e.getAttribute('role')||'';return {t:t.slice(0,60),role,x:Math.round(r.x),y:Math.round(r.y),w:Math.round(r.width),h:Math.round(r.height),click:e.hasAttribute('flt-tappable')||role==='button'||role==='tab'||role==='link'||role==='checkbox'||role==='radio'}}).filter(n=>n.w>0&&n.h>0&&n.t),[W,H]);
  const click = async (sub, nth=0) => {
    const pick = (sub,nth)=>page.evaluate(([sub,nth])=>{
      const els=[...document.querySelectorAll('flt-semantics')].filter(e=>{const t=(e.getAttribute('aria-label')||e.innerText||'');return t.includes(sub)&&e.getBoundingClientRect().width>0});
      els.sort((a,b)=>a.getBoundingClientRect().width*a.getBoundingClientRect().height-b.getBoundingClientRect().width*b.getBoundingClientRect().height);
      const e=els[nth]; if(!e) return null; const r=e.getBoundingClientRect(); return [r.x+r.width/2,r.y+r.height/2,r.height];
    },[sub,nth]);
    const ok=r=>r&&r[1]>110&&r[1]<H-50;
    let r = await pick(sub,nth);
    for(let i=0;i<40&&!ok(r);i++){
      await page.mouse.move(W/2,H*0.6);
      if(r && r[1]>=H-50) await page.mouse.wheel(0,Math.min(400,r[1]-H/2+20));
      else if(r && r[1]<=110) await page.mouse.wheel(0,-Math.min(400,H/2-r[1]+20));
      else await page.mouse.wheel(0,350);
      await page.waitForTimeout(450); r=await pick(sub,nth);
    }
    if(!ok(r)) { await page.mouse.wheel(0,-9999); await page.waitForTimeout(300); return false;}
    await page.waitForTimeout(300);
    r = await pick(sub,nth);
    await page.mouse.click(r[0],r[1]); await page.waitForTimeout(1500); return true;
  };
  const texts = async () => page.evaluate(()=>[...new Set([...document.querySelectorAll('flt-semantics')].map(e=>(e.getAttribute('aria-label')||e.innerText||'').trim()).filter(x=>x&&x.length<120))]);
  const media = async()=>page.evaluate(()=>window.__media.splice(0));
  const shot = async(n)=>page.screenshot({path:`${OUT}/${tag}_${n}.png`});
  return {b,page,click,texts,nodes,media,shot,log};
};
exports.collect = async (s, steps=12)=>{
  const seen=new Map();
  for(let i=0;i<steps;i++){
    const ns=await s.nodes();
    for(const n of ns) if(n.click && !seen.has(n.t)) seen.set(n.t,n);
    await s.page.mouse.move(s.page.viewportSize().width/2, 500); await s.page.mouse.wheel(0,500); await s.page.waitForTimeout(400);
  }
  await s.page.mouse.wheel(0,-9999);
  return [...seen.values()];
};
