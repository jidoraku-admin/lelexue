const { open, boot, nodes } = require('./lib.js');
(async () => {
  const { browser, page } = await open(1905, 840);
  const ext = [];
  page.on('request', r => { const u=r.url(); if(!u.startsWith('http://localhost')) ext.push(u.slice(0,160)); });
  await boot(page);
  const click = async (re) => { const n=(await nodes(page)).find(x=>x.clickable&&re.test(x.label)); if(!n) {console.log('no',re);return false;} await page.mouse.click(n.x+n.w/2,n.y+n.h/2); await page.waitForTimeout(2500); return true; };
  await click(/^英语/); await click(/继续学习/);
  console.log('before letters', ext.length);
  await click(/字母与阅读/);
  await page.waitForTimeout(3000);
  console.log([...new Set(ext)]);
  await browser.close();
})();
