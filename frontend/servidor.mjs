// Vista previa local del build Angular. En desarrollo, ng serve usa proxy.conf.json.
import {createServer, request} from 'node:http';
import {readFile, readdir} from 'node:fs/promises';
import {extname} from 'node:path';

export async function iniciarWeb(puerto, puertoApi) {
  const dir=new URL('./dist/sande/browser/',import.meta.url);
  const archivos=new Map();
  const tipos={'.html':'text/html; charset=utf-8','.css':'text/css','.js':'text/javascript'};
  for(const nombre of await readdir(dir)) {
    const tipo=tipos[extname(nombre)];
    if (tipo) archivos.set('/'+nombre,{tipo,contenido:await readFile(new URL(nombre,dir))});
  }
  const web=createServer((req,res)=>{
    if (!['127.0.0.1:'+puerto,'localhost:'+puerto].includes(req.headers.host)) {
      res.writeHead(403).end(); return;
    }
    if (req.url.startsWith('/api/') && ['GET','POST'].includes(req.method)) {
      if(req.method==='POST' && !req.headers['content-type']?.startsWith('application/json')) {
        res.writeHead(415).end(); return;
      }
      const proxy=request({
        host:'127.0.0.1',port:puertoApi,path:req.url,method:req.method,
        headers:{accept:'application/json','content-type':'application/json'}
      },respuesta=>{
        res.writeHead(respuesta.statusCode,{'content-type':respuesta.headers['content-type'] || 'application/json'});
        respuesta.pipe(res);
      });
      proxy.on('error',()=>{ if (!res.headersSent) res.writeHead(502); res.end(); });
      req.pipe(proxy);
      return;
    }
    const ruta=req.url.split('?')[0];
    const recurso=archivos.get(ruta==='/'?'/index.html':ruta);
    if(req.method!=='GET' || !recurso) { res.writeHead(404).end(); return; }
    res.writeHead(200,{'content-type':recurso.tipo,'cache-control':'no-cache'});
    res.end(recurso.contenido);
  });
  return new Promise((resolve,reject)=>{
    web.once('error',reject);
    web.listen(puerto,'127.0.0.1',()=>resolve(web));
  });
}
