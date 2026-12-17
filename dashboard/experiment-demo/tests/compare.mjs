// Compares two recorded sessions, field by field. Only clock readings (and the measured screen refresh rate) are set aside.
const CLOCK=new Set(['rt','vsync_rate','time_elapsed','viewing_time','interval_id','ms_since_data_checkpoint_ind','time_elapsed_at_last_data_save','time_elapsed_at_last_session_restart_info_save']);
const eq=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
const strip=v=>Array.isArray(v)?v.map(strip):v&&typeof v==='object'?Object.fromEntries(Object.entries(v).filter(([k])=>!CLOCK.has(k)).map(([k,x])=>[k,strip(x)])):v;
export function compareData(A,B){
  const diffs={};let fields=0;
  if(A.length!==B.length)diffs['(number of trials)']=[[A.length,B.length]];
  for(let i=0;i<Math.min(A.length,B.length);i++){const a=strip(A[i]),b=strip(B[i]);
    const ka=Object.keys(A[i]),kb=Object.keys(B[i]); if(!eq(ka,kb))(diffs['(field names or order)']??=[]).push([i,ka.filter(k=>!kb.includes(k)),kb.filter(k=>!ka.includes(k))]);
    for(const k of new Set([...Object.keys(a),...Object.keys(b)])){fields++; if(!eq(a[k],b[k]))(diffs[`${A[i].trial_name||A[i].trial_type}.${k}`]??=[]).push([i,a[k],b[k]])}}
  return {trials:A.length,fields,diffs};
}
export function compareGeom(A,B,tol=0.5){
  const out={};let n=0; const m=new Map(B.map(g=>[g.i,g]));
  for(const g of A){const h=m.get(g.i);if(!h)continue;for(const k of Object.keys(g)){if(['i','n'].includes(k))continue;n++;
    const size=v=>k==='coins'?[v[0],...v[1].slice(2),...v[2].slice(2)]:v?.slice(2); const pos=v=>k==='coins'?[v[1][0]-v[2][0],v[1][1]-v[2][1]]:[];
    const a=[...size(g[k]),...pos(g[k])],b=h[k]?[...size(h[k]),...pos(h[k])]:null;
    if(!b||a.some((x,i)=>Math.abs(x-b[i])>tol))(out[`${g.n} ${k}`]??=[]).push([g.i,a,b])}}
  return {measured:n,diffs:out};
}
export const csvHeader=c=>c.slice(0,c.indexOf('\n')).trim();
