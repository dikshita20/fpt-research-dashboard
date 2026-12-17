// Reproduces faults that are already in the original. They are reported, not repaired.
// Usage: node tests/known_bugs.mjs <folder of the original "materials">
import {fileURLToPath} from 'node:url'; import path from 'node:path'; import {browser,sleep} from './cdp.mjs'; import {serve} from './serve.mjs'; import {session,participant} from './run_session.mjs';
const here=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const s=await serve(path.resolve(process.argv[2]||path.join(here,'..','..','materials'))),u=`http://127.0.0.1:${s.port}/`,br=await browser();
const B=['time_series','leapfrog','impossible_question','denominator_neglect_version_A','denominator_neglect_version_B','bayesian_update_easy','bayesian_update_hard','cognitive_reflection','number_series','raven_matrix','admc_rc2','admc_a1','admc_dr'];
const only=(...k)=>'?experiment=sit,true,frm,33ff78'+B.filter(t=>!k.includes(t)).map(t=>`&${t}=show,false`).join('');
const open=async(q,cfg)=>{const p=await br.page();await p.inject(`window.__cfgIn=${JSON.stringify({seed:3,speed:6,...cfg})}`);await p.inject(participant);await p.go(u+q);return p};
let p;
p=await open(only('denominator_neglect_version_B'));
await p.until(`document.querySelectorAll('.coin').length>0`,60000); await p.eval(`__t.waiting='hold'`); await sleep(100);
const a=await p.eval(`document.querySelectorAll('.coin').length`); await p.size(1300,760); await sleep(300); console.log('Lottery task: coins before and after one window resize:',a,await p.eval(`document.querySelectorAll('.coin').length`));
await p.eval(`__t.resume()`); await p.until(`!document.querySelector('#lotteries_container')`,60000); await p.eval(`__t.waiting='hold'`); const e0=p.errors.length; await p.size(1366,768); await sleep(300); console.log('Lottery task: script errors when resizing after the trial:',p.errors.length-e0,(p.errors.at(-1)||'').split('\n')[0]); await p.close();
p=await open(only('number_series')); let r=await session(br,u,{query:only('number_series'),cfg:{seed:3}}); const f=r.data.filter(d=>d.trial_name==='number_series_test_trial'&&/\//.test(Object.values(d.response||{})[0]||'')); console.log('Number series: typed',f.map(d=>Object.values(d.response)[0]),'ns_response saved as',f.map(d=>d.ns_response));
await r.page.eval(`document.querySelector('#exit_button button').click()`); await sleep(500); console.log('Exit button: address attribute =',await r.page.eval(`document.querySelector('#exit_button').getAttribute('href')`),'| still on the last page =',await r.page.eval(`!!document.querySelector('#exit_button')`),'| files downloaded =',r.page.downloads.length);
const forms=new Set(),ids=new Set(); const c=await br.page(); for(let i=0;i<10;i++){await c.inject(`Object.defineProperty(window,'initJsPsych',{configurable:true,get(){return this._i&&(o=>window.__j=this._i(o))},set(v){this._i=v}})`);await c.go(u+'?experiment=sit,true');const x=await c.until(`window.__j&&__j.data.get().count()&&(d=>[d.form,d.subject_id,d.session_id])(__j.data.get().values()[0])`);forms.add(x[0]);ids.add(x[1]);} console.log('Reloading the page 10 times: same participant ID =',ids.size===1,'| forms assigned =',[...forms]);
r=await session(br,u,{query:only('denominator_neglect_version_A').replace('33ff78','33ff78,sim,true'),cfg:{seed:3,drive:false}}); console.log('Built-in simulation: multi-page instructions that waited for the timer to run out:',r.data.filter(d=>d.trial_type==='instructions'&&d.custom_timer_ended_trial).map(d=>d.trial_name).join(', ')||'none');
const pool=n=>{let k=0;for(let j=1;j<=100;j++)if(j<n)k++;return k}; console.log('Boxes and balls: majority balls in the sampling pool for a "60" box =',pool(60),', for a "70" box =',pool(70));
await br.close();process.exit();
