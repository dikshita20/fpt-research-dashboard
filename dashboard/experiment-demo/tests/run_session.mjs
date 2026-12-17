// Runs one complete session and returns everything it recorded.
import {fileURLToPath} from 'node:url'; import fs from 'node:fs'; import path from 'node:path'; import {sleep} from './cdp.mjs';
const here=path.dirname(fileURLToPath(import.meta.url));
export const participant=fs.readFileSync(path.join(here,'scripted_participant.js'),'utf8');
export async function session(br,base,{query='',cfg={},size=[1366,768],maxMs=1200000,onScreen,before,label=''}={}){
  const p=await br.page({width:size[0],height:size[1]});
  await p.inject(`window.__cfgIn=${JSON.stringify(cfg)};`+(before||'')); await p.inject(participant);
  await p.go(base+query);
  const t0=Date.now(); let last=-1,lastChange=Date.now(),stuck=null;
  for(;;){
    let s; try{s=await p.eval(`(()=>{const t=window.__t;if(!t?.jp)return {};let g=-1;try{g=t.jp.getProgress().current_trial_global}catch{};return {g,done:t.done,w:t.waiting,f:t.needGesture}})()`)}catch{s={}}
    if(s.f){await p.eval(`__t.needGesture=false;document.querySelector('#jspsych-fullscreen-btn').click()`,true)}
    if(s.w){ if(onScreen)await onScreen(p,s.w); await p.eval('__t.resume()'); lastChange=Date.now(); continue}
    if(s.done)break;
    if(s.g!==last){last=s.g;lastChange=Date.now()}
    if(Date.now()-lastChange>90000){stuck=await p.eval(`__t.key()`).catch(()=>'?');break}
    if(Date.now()-t0>maxMs){stuck='time limit';break}
    await sleep(120);
  }
  const out=await p.eval(`({data:__t.jp.data.get().values(),csv:__t.jp.data.get().csv(),inter:__t.jp.data.getInteractionData().values().map(e=>e.event),geom:__t.geom,calls:__t.calls(),errs:__t.trialErrors})`);
  return {...out,stuck,console:p.console,errors:p.errors,failed:p.failed,dialogs:p.dialogs,requests:[...p.requests.values()],ms:Date.now()-t0,page:p};
}
