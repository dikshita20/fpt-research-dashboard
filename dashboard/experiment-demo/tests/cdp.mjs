// Minimal Chrome DevTools client; needs only Node 22+ and Chrome or Edge.
import {spawn} from 'node:child_process'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const BIN=[process.env.CHROME_PATH,'C:/Program Files/Google/Chrome/Application/chrome.exe','C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','/usr/bin/google-chrome','/usr/bin/chromium','/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'].find(p=>p&&fs.existsSync(p));
export const sleep=ms=>new Promise(r=>setTimeout(r,ms));
export async function browser(){
  if(!BIN) throw new Error('Chrome not found; set CHROME_PATH');
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'fpt-test-'));
  const proc=spawn(BIN,['--headless=new','--remote-debugging-port=0',`--user-data-dir=${dir}`,'--no-first-run','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows','--hide-scrollbars','--force-device-scale-factor=1','about:blank'],{stdio:['ignore','ignore','pipe']});
  const url=await new Promise((ok,no)=>{let b='';proc.stderr.on('data',d=>{b+=d;const m=b.match(/ws:\/\/\S+/);if(m)ok(m[0])});setTimeout(()=>no(new Error('Chrome did not start: '+b)),20000)});
  const ws=new WebSocket(url); await new Promise(r=>ws.onopen=r);
  let id=0;const wait=new Map(),subs=new Map();
  ws.onmessage=e=>{const m=JSON.parse(e.data); if(m.id){const w=wait.get(m.id);wait.delete(m.id); m.error?w[1](new Error(m.error.message)):w[0](m.result)} else (subs.get(m.sessionId)||[]).forEach(f=>f(m.method,m.params))};
  const send=(method,params={},sessionId)=>new Promise((a,b)=>{const i=++id;wait.set(i,[a,b]);ws.send(JSON.stringify({id:i,method,params,sessionId}))});
  return {
    async page({width=1366,height=768,mobile=false,dsf=1}={}){
      const {browserContextId}=await send('Target.createBrowserContext');
      const {targetId}=await send('Target.createTarget',{url:'about:blank',browserContextId});
      const {sessionId}=await send('Target.attachToTarget',{targetId,flatten:true});
      const p={console:[],errors:[],failed:[],dialogs:[],downloads:[]}; const reqs=new Map();
      const S=(m,a)=>send(m,a,sessionId); p.send=S;
      subs.set(sessionId,[(m,a)=>{
        if(m==='Runtime.consoleAPICalled'){p.console.push([a.type,a.args.map(x=>x.value??x.description??x.type).join(' ')])}
        if(m==='Runtime.exceptionThrown')p.errors.push(a.exceptionDetails.exception?.description||a.exceptionDetails.text);
        if(m==='Network.requestWillBeSent')reqs.set(a.requestId,a.request.url);
        if(m==='Network.responseReceived'&&a.response.status>=400)p.failed.push([a.response.status,a.response.url]);
        if(m==='Network.loadingFailed'&&!a.canceled)p.failed.push([a.errorText,reqs.get(a.requestId)]);
        if(m==='Page.javascriptDialogOpening'){p.dialogs.push(a.message);S('Page.handleJavaScriptDialog',{accept:true})}
        if(m==='Page.downloadWillBegin')p.downloads.push(a.suggestedFilename);
      }]);
      p.requests=reqs;
      for(const d of ['Page','Runtime','Network','Accessibility'])await S(d+'.enable');
      p.size=(w,h,mob=false)=>S('Emulation.setDeviceMetricsOverride',{width:w,height:h,deviceScaleFactor:dsf,mobile:mob});
      await p.size(width,height,mobile);
      p.inject=src=>S('Page.addScriptToEvaluateOnNewDocument',{source:src});
      p.go=async u=>{await S('Page.navigate',{url:u});await sleep(300)};
      p.eval=async(x,gesture=false)=>{const r=await S('Runtime.evaluate',{expression:x,awaitPromise:true,returnByValue:true,userGesture:gesture}); if(r.exceptionDetails)throw new Error(r.exceptionDetails.exception?.description||r.exceptionDetails.text); return r.result.value};
      p.until=async(x,ms=15000,every=50)=>{const t=Date.now();for(;;){let v;try{v=await p.eval(x)}catch{} if(v)return v; if(Date.now()-t>ms)throw new Error('Timed out waiting for: '+x.slice(0,120)); await sleep(every)}};
      p.shot=async(f,full=false)=>{const o={format:'png',captureBeyondViewport:false};const r=await S('Page.captureScreenshot',o);fs.writeFileSync(f,Buffer.from(r.data,'base64'))};
      p.key=async(key,code=key,text)=>{const vk={Tab:9,Enter:13,' ':32,ArrowLeft:37,ArrowRight:39,Escape:27}[key];for(const type of [text?'keyDown':'rawKeyDown','keyUp'])await S('Input.dispatchKeyEvent',{type,key,code,windowsVirtualKeyCode:vk,nativeVirtualKeyCode:vk,...(text&&type==='keyDown'?{text}:{})})};
      p.click=async sel=>{const r=await p.eval(`(()=>{const e=document.querySelector(${JSON.stringify(sel)});e.scrollIntoView({block:'center'});const b=e.getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2]})()`);for(const type of ['mousePressed','mouseReleased'])await S('Input.dispatchMouseEvent',{type,x:r[0],y:r[1],button:'left',clickCount:1})};
      p.close=()=>send('Target.closeTarget',{targetId}).catch(()=>{});
      return p;
    },
    async close(){try{await send('Browser.close')}catch{} await sleep(500); try{fs.rmSync(dir,{recursive:true,force:true})}catch{}}
  };
}
