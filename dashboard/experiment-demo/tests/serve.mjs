// Small local web server (this computer only). Usage: node serve.mjs <folder> <port>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
const TYPES={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.mjs':'text/javascript; charset=utf-8','.css':'text/css; charset=utf-8','.png':'image/png','.gif':'image/gif','.jpg':'image/jpeg','.jpeg':'image/jpeg','.svg':'image/svg+xml','.woff2':'font/woff2','.md':'text/markdown; charset=utf-8','.json':'application/json'};
export function serve(root,port=0){
  root=path.resolve(root);
  const log=[];
  const s=http.createServer((q,r)=>{
    let p=decodeURIComponent(new URL(q.url,'http://x').pathname); if(p.endsWith('/'))p+='index.html';
    const f=path.join(root,p);
    if(!f.startsWith(root+path.sep)){r.writeHead(403).end();return}
    fs.readFile(f,(e,b)=>{ log.push([e?404:200,p]);
      if(e){r.writeHead(404).end('Not found');return}
      r.writeHead(200,{'Content-Type':TYPES[path.extname(f).toLowerCase()]||'application/octet-stream','Cache-Control':'no-cache'}).end(b)})});
  return new Promise(ok=>s.listen(port,'127.0.0.1',()=>ok({port:s.address().port,log,close:()=>s.close()})));
}
if(process.argv[1]&&import.meta.url.endsWith(path.basename(process.argv[1]))){
  const s=await serve(process.argv[2]||'.',+(process.argv[3]||3850)); console.log(`Serving on http://127.0.0.1:${s.port}/ (Ctrl+C to stop)`);
}
