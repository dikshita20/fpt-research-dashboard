// Screenshots of every different screen. Usage: node screens.mjs <folder> <out> <form> <width> <height> [extra query]
import fs from 'node:fs'; import {browser} from './cdp.mjs'; import {serve} from './serve.mjs'; import {session} from './run_session.mjs';
const [root,out,form='223301',w=1366,h=768,extra='']=process.argv.slice(2); fs.mkdirSync(out,{recursive:true});
const s=await serve(root),br=await browser(); let n=0; const index=[];
const r=await session(br,`http://127.0.0.1:${s.port}/`,{query:`?experiment=frm,${form}${extra}`,size:[+w,+h],cfg:{seed:5,speed:8,visit:true,timeoutRate:0,skipRate:.1},onScreen:async(p,k)=>{await new Promise(r=>setTimeout(r,k.includes('CURRENT DRAW')?900:250));const f=`${String(++n).padStart(3,'0')}.png`;await p.shot(`${out}/${f}`);index.push(f+' '+k)}});
fs.writeFileSync(`${out}/index.txt`,index.join('\n')); console.log(n,'screens; stuck:',r.stuck,'errors:',r.errors,r.failed,r.errs); await br.close(); process.exit();
