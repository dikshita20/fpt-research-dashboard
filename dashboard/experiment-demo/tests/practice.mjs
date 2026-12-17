// Does every task on tasks.html from start to results with the scripted participant.
// Usage: node tests/practice.mjs [task id]   (env SHOTS=<folder> saves pictures)
import {fileURLToPath} from 'node:url'; import path from 'node:path';
import {browser,sleep} from './cdp.mjs'; import {serve} from './serve.mjs'; import {participant} from './run_session.mjs';
import {GROUPS,task_url} from '../js/ui/task-list.js';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),server=await serve(root),base=`http://127.0.0.1:${server.port}/`,SHOTS=process.env.SHOTS;
let pass=0,fail=0;const ok=(name,good,detail='')=>{good?pass++:fail++;console.log(`${good?'PASS':'FAIL'}  ${name}${detail?'  ['+detail+']':''}`)};
const ROWS={cognitive_reflection:7,number_series:9,raven_matrix:42,graph_literacy:13,time_series:16,bayesian_update_easy:40,bayesian_update_hard:40,coherence_forecasting:11,impossible_question:30,conditional_forecasting:24,denominator_neglect_version_A:48,denominator_neglect_version_B:48,leapfrog:200,framing_choices:7,framing_ratings:7,admc_rp:20,admc_dr:10};
const shot=async(p,n)=>{if(SHOTS)await p.shot(`${SHOTS}/${n}.png`)};
const one=async task=>{
  const br=await browser();try{
    const p=await br.page();await p.inject('window.__cfgIn={seed:5,speed:10}');await p.inject(participant);
    await p.go(base+'tasks.html');await p.until(`document.querySelector('#start-${task.id}')`);await p.eval(`document.querySelector('#start-${task.id}').click()`);await p.until(`document.querySelector('#practice-bar')||location.pathname.endsWith('results.html')`,15000);
    let cover='',seen=false;const t0=Date.now();
    while(Date.now()-t0<300000){let s;try{s=await p.eval(`location.pathname.endsWith('results.html')?'end':window.__t?.waiting?'wait':''`)}catch{}if(s==='end'){seen=true;break}if(s==='wait')await p.eval('__t.resume()');
      const c=await p.eval(`(()=>{const b=document.querySelector('#practice-bar')?.getBoundingClientRect();if(!b)return '';const e=[...document.querySelectorAll('#jspsych-content :is(button,input,img,canvas,p,label,td)')].find(e=>{const r=document.createRange();r.selectNodeContents(e);return (e.matches('button,input,img,canvas')?[e.getBoundingClientRect()]:[...r.getClientRects()]).some(r=>r.width&&r.left<b.right&&r.right>b.left&&r.top<b.bottom&&r.bottom>b.top)});return e?e.outerHTML.slice(0,80):''})()`).catch(()=>'');if(c)cover=c;await sleep(100)}
    ok(`${task.id}: reaches the results page`,seen);if(!seen)return;
    await p.until(`document.querySelector('.headline,h1')`);const text=await p.eval('document.body.innerText'),rows=await p.eval(`document.querySelectorAll('tbody tr').length`),value=await p.eval(`document.querySelector('.score')?.innerText.replace(/\\s+/g,' ')||''`);
    ok(`${task.id}: shows a result and all ${ROWS[task.id]} answers`,value.length>3&&rows===ROWS[task.id],`${value}; ${rows} rows`);
    const broken=await p.eval(`[...document.images].filter(i=>i.loading!=='lazy'&&!i.naturalWidth).length`);
    ok(`${task.id}: no errors, blanks or missing files`,!p.errors.length&&!p.failed.length&&!broken&&!/undefined|NaN|\[object|null/.test(text),[...p.errors,...p.failed.map(String)].join(' ').slice(0,200)||(text.match(/.{30}(undefined|NaN|\[object|null).{10}/s)||[''])[0]);
    ok(`${task.id}: the practice links cover nothing`,!cover,cover);
    const trials=await p.eval(`[...new Set(JSON.parse(sessionStorage.getItem('fpt-practice')).csv.match(/feedback_[^",]+/g))].length`).catch(()=>-1);ok(`${task.id}: only this task ran, and the download has data`,trials===(task.run?.length||1),`${trials}`);
    await shot(p,task.id);await p.close();
  }catch(e){ok(`${task.id}: ran to the end`,false,String(e).slice(0,200))}finally{await br.close()}};
const only=process.argv[2],queue=GROUPS.flatMap(g=>g.tasks).filter(t=>!only||t.id===only);
await Promise.all([1,2,3].map(async()=>{while(queue.length)await one(queue.shift())}));
if(!only){const br=await browser();
  let p=await br.page();await p.go(base+'results.html');await p.until(`document.querySelector('h1')`);ok('results page without answers says so',(await p.eval('document.body.innerText')).includes('No results to show'));
  await p.go(base+'tasks.html');await p.until(`document.querySelectorAll('.tasks li').length===17`);ok('chooser lists 17 tasks and 2 unavailable ones',await p.eval(`document.querySelectorAll('#unavailable li').length===2&&document.querySelector('#too-small').hidden`));await shot(p,'_tasks');
  await p.go(base+task_url(GROUPS[0].tasks[0]));await p.until(`document.querySelector('#practice-bar')&&document.querySelector('#jspsych-content input')`);await p.eval(`document.querySelectorAll('#jspsych-content input')[0].click()`);await p.click('#practice-bar button');await p.until(`location.pathname.endsWith('results.html')&&document.querySelector('h1')`);ok('"Finish now" before any saved answer explains itself',(await p.eval('document.body.innerText')).includes('before answering'));await p.close();
  p=await br.page({width:390,height:844,mobile:true});await p.go(base+'tasks.html');await p.until(`document.querySelector('.tasks')`);await p.click('#start-number_series');await sleep(500);ok('small window: start is held back with a reason, and nothing scrolls sideways',await p.eval(`location.pathname.endsWith('tasks.html')&&!document.querySelector('#too-small').hidden&&document.documentElement.scrollWidth<=innerWidth`));await shot(p,'_phone');await p.close();
  p=await br.page();await p.go(base+'index.html');await p.until(`document.querySelector('#jspsych-instructions-next')`);ok('the participant version has no practice links and loads no practice code',await p.eval(`!document.querySelector('#practice-bar')&&!performance.getEntriesByType('resource').some(r=>/practice|scoring|results/.test(r.name))`));await br.close()}
console.log(`\n${pass} of ${pass+fail} checks passed`);process.exit(fail?1:0);
