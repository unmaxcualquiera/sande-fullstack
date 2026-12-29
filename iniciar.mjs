import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { setTimeout as pausa } from 'node:timers/promises';
import { iniciarWeb } from './frontend/servidor.mjs';

const api = fileURLToPath(new URL('./demo/api/',import.meta.url));
const url = 'http://127.0.0.1:5080';
let backend, web;
function cerrar() {
  web?.close();
  web?.closeAllConnections();
  if (backend?.pid && backend.exitCode===null) backend.kill();
}
process.on('SIGINT',cerrar);
process.on('SIGTERM',cerrar);
process.on('exit',cerrar);
try {
  if (!existsSync(api+'Sande.Api.dll')) throw Error('Falta la versión compilada. Sigue las instrucciones de README.md.');
  if (await fetch(url,{signal:AbortSignal.timeout(600)}).catch(()=>null))
    throw Error('El puerto 5080 está ocupado. Cierra la otra API antes de iniciar la demo.');
  backend=spawn('dotnet',['Sande.Api.dll'],{cwd:api,windowsHide:true,stdio:'inherit'});
  backend.on('error',()=>console.error('Comprueba la instalación del runtime ASP.NET Core 10.'));
  backend.on('exit',()=>web?.close());
  for(let i=0;i<50;i++){
    if(backend.exitCode!==null || !backend.pid) throw Error('No se pudo iniciar la API.');
    const respuesta=await fetch(url+'/api/proveedores?q=otero',{signal:AbortSignal.timeout(7000)}).catch(()=>null);
    if(respuesta && !respuesta.ok) throw Error('Comprueba SQL Express y la base SandeDemo. Consulta README.md.');
    if(respuesta?.ok) break;
    if(i===49) throw Error('La API no responde en el puerto 5080.');
    await pausa(250);
  }
  web=await iniciarWeb(4200,5080);
  console.log('\nSande está listo. Abre http://127.0.0.1:4200 en tu navegador.\nPulsa Ctrl+C para detener Angular y la API.\n');
} catch(e) {
  cerrar();
  console.error(e.message);
  process.exitCode=1;
}
