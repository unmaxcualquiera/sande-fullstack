import { execFileSync, spawn } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { once } from 'node:events';
import { setTimeout as pausa } from 'node:timers/promises';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { iniciarWeb } from '../frontend/servidor.mjs';

const raiz=fileURLToPath(new URL('../',import.meta.url));
const servidor=process.env.SANDE_SERVIDOR || '.\\SQLEXPRESS03';
assert.match(servidor,/^\.\\[a-zA-Z0-9_]+$/);
const bd='SandePrueba_'+randomUUID().replaceAll('-','');
const api='http://127.0.0.1:15080';
const webUrl='http://127.0.0.1:14200';
const sql=(base,...args)=>execFileSync('sqlcmd',['-S',servidor,'-E','-C','-I','-b','-f','65001',
  '-d',base,'-h','-1','-W',...args],{encoding:'utf8',windowsHide:true}).trim();
const q=consulta=>sql(bd,'-Q','SET NOCOUNT ON; '+consulta);
const consultar=(ruta,estado=200)=>peticion(ruta,undefined,estado);
async function peticion(ruta,body,estado){
  const r=await fetch(api+'/api/'+ruta,body && {method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const t=await r.text();
  assert.equal(r.status,estado,ruta+' '+r.status+' '+t);
  return JSON.parse(t);
}
const enviar=(filas,estado=200)=>peticion('productos/unificar',{unificaciones:filas},estado);
const fila=(idProductoOrigen,idProductoDestino,idEntidadOrigen=10983)=>({idProductoOrigen,idEntidadOrigen,idProductoDestino});
const base='productos/consulta?idEntidad=10983&marca=ENERPAC';
const ejemplo=fila(675212,2142);
const stock=(id,e,t2,t7,l3)=>assert.equal(q('SELECT COUNT(*) FROM dbo.tfc_vista_maestro_productos_stock WHERE id_producto='+id+
  ' AND stocke='+e+' AND stockt2='+t2+' AND stockt7='+t7+' AND stockl3='+l3),'1');
let creada=false, proceso, web;
try {
  assert.equal(await fetch(api).catch(()=>null),null,'El puerto 15080 debe estar libre.');
  sql('master','-Q','CREATE DATABASE ['+bd+']');
  creada=true;
  for (const archivo of ['01_modelo','02_unificar','03_datos'])
    sql(bd,'-i',raiz+'database/'+archivo+'.sql');
  const directorio=existsSync(raiz+'backend/Sande.Api/bin/Release/net10.0/Sande.Api.dll')
    ? raiz+'backend/Sande.Api/bin/Release/net10.0' : raiz+'demo/api';
  proceso=spawn('dotnet',['Sande.Api.dll','--urls',api],{cwd:directorio,windowsHide:true,
    stdio:['ignore','ignore','inherit'],env:{...process.env,
      ConnectionStrings__Sande:'Server='+servidor+';Database='+bd+';Integrated Security=True;Encrypt=True;TrustServerCertificate=True'}});
  for(let i=0;i<60;i++){
    if (proceso.exitCode!==null) throw Error('La API terminó antes de estar disponible.');
    if ((await fetch(api+'/openapi/v1.json').catch(()=>null))?.ok) break;
    await pausa(250);
  }
  assert.equal((await consultar('proveedores')).length,4);
  assert.equal((await consultar('proveedores?q=OTERO'))[0].idEntidad,10983);
  assert.deepEqual((await consultar('marcas?idEntidad=10983')).map(x=>x.marca),['BOSCH','ENERPAC']);
  const inicial=await consultar(base);
  assert.equal(inicial.total,6);
  assert.equal(inicial.items[0].stockTotal,4);
  assert.equal(inicial.items[0].nClientes,1);
  assert.equal(inicial.items[0].codigoN,null);
  assert.equal((await consultar(base+'&situaciones=%23')).items[0].codigo,'GA45-O');
  assert.equal((await consultar(base+'&tipos=P,G&situaciones=A,C&minClientes=8')).total,2);
  await consultar(base+'&tipos=X',400);
  await consultar(base+'&minClientes=-1',400);
  const opciones=await consultar('productos/principales/buscar?q=RC506&excluirId=675212');
  assert.equal(opciones[0].idProducto,2142);
  assert.ok(!opciones.some(x=>[675212,2149,675221].includes(x.idProducto)));
  console.log('OK  Selectores, consulta, filtros combinados, #, exclusión y destino activo.');
  for(const lote of [[],[null],[ejemplo,ejemplo],[fila(675212,675212)],[fila(675212,675213),fila(675213,2143)]])
    await enviar(lote,400);
  for(const invalida of [fila(675213,2149),fila(675213,999999),fila(675213,2143,12001),fila(675213,675221)])
    await enviar([ejemplo,invalida],409);
  assert.equal((await consultar(base)).total,6);
  stock(675212,3,1,0,0);
  console.log('OK  Rechazo de lotes vacíos, repetidos, encadenados, con proveedor erróneo o destino inválido.');
  // Provocar un fallo real al final de la transacción, después de modificar los vínculos.
  q('ALTER TABLE dbo.tfc_vista_maestro_productos_stock ADD CONSTRAINT SoloPrueba CHECK (id_producto<>2142 OR stocke=0)');
  await enviar([ejemplo,fila(675213,2143)],503);
  assert.equal(q('SELECT COUNT(*) FROM dbo.TFC_Productos_Agrupados_RGB'),'1');
  assert.equal(q('SELECT COUNT(*) FROM dbo.TFC_Productos_Agrupados_Finales_RGB WHERE id_producto_madre=675212'),'1');
  assert.equal(q('SELECT COUNT(*) FROM dbo.tfc_productos_rgb WHERE id_prioridad=2'),'0');
  assert.equal(q('SELECT COUNT(*) FROM dbo.tfc_vista_maestro_productos_stock WHERE id_producto=2143'),'0');
  stock(675212,3,1,0,0);
  q('ALTER TABLE dbo.tfc_vista_maestro_productos_stock DROP CONSTRAINT SoloPrueba');
  console.log('OK  Fallo inducido al mover stock. Se revirtieron ambas agrupaciones, proveedor y existencias.');
  if(process.argv.includes('--ui')){
    web=await iniciarWeb(14200,15080);
    await (await import('./pantalla.mjs')).probarPantalla(webUrl);
  } else {
    assert.equal((await enviar([ejemplo])).procesadas,1);
  }
  await enviar([ejemplo],409);
  assert.equal((await consultar(base)).total,5);
  stock(675212,0,0,0,0);
  stock(2142,3,1,2,0);
  assert.equal(q("SELECT COUNT(*) FROM dbo.tfc_productos_rgb WHERE id_entidad=10983 AND precio=125000 AND id_prioridad=2 AND codigo_prod_p='RC-506' AND id_producto_a=2142 AND id_producto_s=2142"),'1');
  assert.equal(q('SELECT COUNT(*) FROM dbo.TFC_Productos_Agrupados_Finales_RGB WHERE id_producto_madre=2142 AND id_producto IN(675212,675221)'),'2');
  console.log('OK  RC506-O → RC506, seis unidades, precio conservado, hijo previo reasignado, sin doble traspaso.');
  assert.equal((await enviar([fila(675213,2143),fila(675214,2143),fila(675216,2146)])).procesadas,3);
  stock(2143,1,2,3,4);
  assert.equal(q('SELECT COUNT(*) FROM dbo.tfc_vista_maestro_productos_stock WHERE id_producto=2146'),'0');
  console.log('OK  Destino compartido sin fila de stock y origen sin existencias.');
  const simultanea=()=>fetch(api+'/api/productos/unificar',{method:'POST',
    headers:{'Content-Type':'application/json'},body:JSON.stringify({unificaciones:[fila(675215,2145)]})}).then(r=>r.status);
  assert.deepEqual((await Promise.all([simultanea(),simultanea()])).sort(),[200,409]);
  stock(2145,8,3,0,3);
  console.log('OK  Dos envíos simultáneos. Un 200, un 409 y un solo movimiento.');
} finally {
  web?.close();
  web?.closeAllConnections();
  if(proceso?.pid && proceso.exitCode===null) {
    const fin=once(proceso,'exit');
    proceso.kill();
    await fin;
  }
  if(creada && /^SandePrueba_[0-9a-f]{32}$/.test(bd)) {
    sql('master','-Q','DROP DATABASE ['+bd+']');
    console.log('OK  Se retiró la base temporal creada por esta prueba.');
  }
}
