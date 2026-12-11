/* Development-only exact-viewport Chrome captures. No runtime dependency. */
const fs = require('fs');
const path = require('path');
const os = require('os');
const { spawn } = require('child_process');
const { pathToFileURL } = require('url');
const root = path.resolve(__dirname, '../../..');
const browser = process.env.SYNTAXTILES_CHROME || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'syntaxtiles-cdp-'));
const output = path.join(root, 'docs/visual_evidence/stitch_browser');
fs.mkdirSync(output, { recursive: true });
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
let proc;

async function main() {
  proc = spawn(browser, ['--headless=new', '--disable-gpu', '--no-first-run', '--remote-debugging-port=0',
    '--remote-allow-origins=*', `--user-data-dir=${profile}`, 'about:blank'], { windowsHide: true, stdio: 'ignore' });
  const portFile = path.join(profile, 'DevToolsActivePort');
  for (let i = 0; i < 200 && !fs.existsSync(portFile); i++) await sleep(100);
  if (!fs.existsSync(portFile)) throw Error('Chrome DevTools port did not start');
  const [port] = fs.readFileSync(portFile, 'utf8').trim().split('\n');
  const version = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json();
  const ws = new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
  let id = 0;
  const pending = new Map();
  ws.onmessage = e => {
    const msg = JSON.parse(e.data);
    if (msg.id && pending.has(msg.id)) {
      const p = pending.get(msg.id); pending.delete(msg.id);
      msg.error ? p.reject(Error(JSON.stringify(msg.error))) : p.resolve(msg.result);
    }
  };
  function send(method, params = {}, sessionId) {
    const n = ++id;
    return new Promise((resolve, reject) => {
      pending.set(n, {resolve, reject});
      ws.send(JSON.stringify({id:n, method, params, ...(sessionId ? {sessionId} : {})}));
      setTimeout(() => { if (pending.has(n)) { pending.delete(n); reject(Error(`Timeout: ${method}`)); } }, 30000).unref();
    });
  }
  const files = fs.readdirSync(path.join(root, 'Design/stitch/html')).sort();
  const log = [];
  for (const name of files) {
    const file = path.join(root, 'Design/stitch/html', name, 'code.html');
    if (!fs.existsSync(file)) continue;
    const {targetId} = await send('Target.createTarget', {url:'about:blank'});
    const {sessionId} = await send('Target.attachToTarget', {targetId, flatten:true});
    await send('Page.enable', {}, sessionId);
    await send('Runtime.enable', {}, sessionId);
    await send('Emulation.setDeviceMetricsOverride', {width:390, height:884, deviceScaleFactor:1, mobile:false}, sessionId);
    await send('Page.navigate', {url:pathToFileURL(file).href}, sessionId);
    for (let i=0; i<100; i++) {
      await sleep(150);
      const ready = await send('Runtime.evaluate', {expression:'document.readyState', returnByValue:true}, sessionId);
      if (ready.result.value === 'complete') break;
    }
    await sleep(800);
    const metrics = await send('Runtime.evaluate', {returnByValue:true, expression:`(() => ({
      viewport:[innerWidth,innerHeight], body:[document.body.scrollWidth,document.body.scrollHeight],
      title:document.title, fonts:document.fonts.status,
      brokenImages:[...document.images].filter(i=>!i.complete || !i.naturalWidth).map(i=>({alt:i.alt,src:i.currentSrc.slice(0,180)})),
      elements:[...document.querySelectorAll('h1,h2,button')].slice(0,30).map(e=>{let r=e.getBoundingClientRect(),s=getComputedStyle(e);return {text:e.innerText.slice(0,100),x:r.x,y:r.y,width:r.width,height:r.height,font:s.fontFamily,fontSize:s.fontSize,lineHeight:s.lineHeight,color:s.color}})
    }))()`}, sessionId);
    const screenshot = await send('Page.captureScreenshot', {format:'png', captureBeyondViewport:false}, sessionId);
    fs.writeFileSync(path.join(output, `${name}-390x884.png`), Buffer.from(screenshot.data, 'base64'));
    if (name === 'gameplay_interaction_overlays') {
      for (const state of ['pause','resume','exit','time','unlock','badge','reset']) {
        await send('Runtime.evaluate', {expression:`document.getElementById('ov-${state}').click()`}, sessionId);
        await sleep(150);
        const image = await send('Page.captureScreenshot', {format:'png', captureBeyondViewport:false}, sessionId);
        fs.writeFileSync(path.join(output, `overlay-${state}-390x884.png`), Buffer.from(image.data, 'base64'));
      }
    }
    log.push({name, html:path.relative(root,file), ...metrics.result.value});
    await send('Target.closeTarget', {targetId});
    console.log(`${name}: ${metrics.result.value.brokenImages.length} broken image(s)`);
  }
  fs.writeFileSync(path.join(output,'capture_metrics.json'), JSON.stringify(log, null, 2));
  ws.close();
  console.log(`Captured ${log.length} designs at 390x884 CSS pixels`);
}
main().catch(e => { console.error(e); process.exitCode = 1; }).finally(() => { if(proc) proc.kill(); });
