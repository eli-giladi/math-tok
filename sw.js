const shell='mathtok-ui-1',movies='mathtok-movies-v1';
const files=['./','./index.html','app.css','app.js','icons.js','app.webmanifest','icon180.png','icon192.png','icon512.png','assets/Rubik.ttf','assets/mark.png','Media/lessons.json',...Array.from({length:20},(_,i)=>'Media/'+(i+1)+'.jpg')];
self.addEventListener('install',e=>e.waitUntil((async()=>{const c=await caches.open(shell);await c.addAll(files);await self.skipWaiting()})()));
self.addEventListener('activate',e=>e.waitUntil((async()=>{for(const key of await caches.keys())if(key.startsWith('mathtok-ui-')&&key!==shell)await caches.delete(key);await self.clients.claim()})()));
async function movie(req){
 const full=await (await caches.open(movies)).match(req.url);
 if(!full)return fetch(req);
 const range=req.headers.get('Range');if(!range)return full;
 const m=/^bytes=(\d*)-(\d*)$/.exec(range);
 const blob=await full.blob(),n=blob.size;
 const start=m?.[1]?+m[1]:Math.max(0,n-Number(m?.[2])),end=m?.[1]&&m[2]?Math.min(+m[2],n-1):n-1;
 if(!m||start>=n||end<start)return new Response(null,{status:416,headers:{'Content-Range':'bytes */'+n}});
 return new Response(blob.slice(start,end+1),{status:206,headers:{'Accept-Ranges':'bytes','Content-Length':String(end-start+1),'Content-Type':'video/mp4','Content-Range':'bytes '+start+'-'+end+'/'+n}})
}
self.addEventListener('fetch',e=>{
 const req=e.request;
 if(req.method!=='GET'||!req.url.startsWith(self.registration.scope))return;
 e.respondWith((async()=>{
  if(new URL(req.url).pathname.endsWith('.mp4'))return movie(req);
  const c=await caches.open(shell);
  const hit=await c.match(req.mode==='navigate'?'./':req,{ignoreSearch:true});
  return hit||fetch(req)
 })())
});
