import { createRequire } from 'node:module';
import { join } from 'node:path';
import assert from 'node:assert/strict';

export async function probarPantalla(url) {
  const {chromium}=createRequire(import.meta.url)('playwright');
  const browser=await chromium.launch({channel:'chrome',headless:true});
  const errores=[];
  try {
    const page=await browser.newPage({viewport:{width:1536,height:912},locale:'es-CL'});
    const captura=async nombre=>{
      if (process.env.SANDE_CAPTURAS) await page.screenshot({path:join(process.env.SANDE_CAPTURAS,nombre+'.png'),fullPage:true});
    };
    page.setDefaultTimeout(5500);
    page.on('pageerror',err=>errores.push(err.message));
    page.on('console',msg=>{if(msg.type()==='error') errores.push(msg.text());});
    await page.goto(url);
    const filas=page.locator('tbody tr');
    const esperar=async n=>page.waitForFunction(n=>document.querySelectorAll('tbody tr').length===n,n);
    const boton=nombre=>page.getByRole('button',{name:nombre,exact:true});
    const campo=nombre=>page.getByRole('combobox',{name:nombre,exact:true});
    await esperar(6);
    assert.equal(await filas.first().locator('.stock').innerText(),'4');
    assert.equal(await page.locator('tbody input').count(),6);
    assert.equal(await page.locator('thead .codigo .total').innerText(),'6');
    assert.deepEqual(await page.locator('thead th').allInnerTexts(),[
      'SECCIÓN','CATEGORÍA','6\nCÓDIGO','CODE','PRODUCTO','MARCA','CLIENTES',
      'TIPO','SITUACIÓN','FUI','STOCK','CÓDIGO N','DESTINO'
    ]);
    assert.equal(await filas.first().locator('.origen').evaluate(e=>getComputedStyle(e).color),'rgb(18, 98, 170)');
    await captura('inicio');
    await page.setViewportSize({width:390,height:844});
    await captura('movil');
    assert.ok(await page.evaluate(()=>document.body.scrollWidth<=innerWidth));
    await page.setViewportSize({width:1366,height:820});
    await campo('Proveedor').fill('OTERO');
    await page.getByRole('option',{name:/D-OTERO D/}).click();
    await campo('Marca').fill('ENER');
    await page.getByRole('option',{name:'ENERPAC'}).click();
    await page.getByRole('spinbutton').fill('8');
    await boton('Consultar').click();
    await esperar(2);
    await page.getByRole('spinbutton').fill('0');
    await boton('Consultar').click();
    await esperar(6);
    const destino=campo('Código N de RC506-O');
    await destino.fill('FALTA');
    await page.getByText('Sin coincidencias',{exact:true}).waitFor();
    assert.ok(await page.getByRole('button',{name:/^Guardar/}).isDisabled());
    await destino.fill('RC506');
    await page.getByRole('option',{name:/^RC506\b/}).first().waitFor();
    await captura('autocompletar');
    await destino.press('Enter');
    assert.equal(await destino.inputValue(),'RC506');
    await filas.first().locator('.destino').getByText('RC-506',{exact:true}).waitFor();
    await page.setViewportSize({width:1536,height:912});
    await page.waitForTimeout(170);
    await captura('seleccion');
    await page.getByRole('button',{name:/^Guardar/}).click();
    await boton('Cancelar').click();
    assert.equal(await filas.count(),6);
    await page.getByRole('button',{name:/^Guardar/}).click();
    await captura('confirmar');
    await boton('Confirmar y guardar').click();
    await esperar(5);
    await page.getByText('Se unificó 1 producto.').waitFor();
    assert.equal(await destino.count(),0);
    assert.equal(await page.locator('h2 span').first().innerText(),'5');
    await captura('guardado');
    assert.deepEqual(errores,[]);
    console.log('OK  Angular en Chrome. Filtros, lista, teclado, cancelación, guardado y contador 6 → 5.');
  } finally { await browser.close(); }
}

// Después del caso individual y las pruebas de API quedan RC104-O y GSB13-O.
export async function probarLote(url) {
  const { chromium }=createRequire(import.meta.url)('playwright');
  const browser=await chromium.launch({channel:'chrome',headless:true});
  try {
    const page=await browser.newPage({viewport:{width:1536,height:900},locale:'es-CL'});
    page.setDefaultTimeout(7000);
    const peticiones=[];
    page.on('request',r=>{
      if (r.method()==='POST' && r.url().endsWith('/api/productos/unificar'))
        peticiones.push(r.postDataJSON());
    });
    const boton=name=>page.getByRole('button',{name,exact:true});
    await page.goto(url);
    await page.getByRole('combobox',{name:'Código N de RC104-O'}).waitFor();
    await boton('Borrar Marca').click();
    await page.keyboard.press('Escape');
    await boton('Consultar').click();
    await page.getByRole('heading',{name:'Productos 2'}).waitFor();
    for (const [codigo,proveedor] of [['RC104','ENERPAC'],['GSB13','BOSCH']]) {
      await page.getByRole('combobox',{name:'Código N de '+codigo+'-O',exact:true}).fill(codigo);
      await page.getByRole('option',{name:new RegExp('^'+codigo+'\\s*'+proveedor)}).click();
    }
    await boton('Guardar 2').click();
    await boton('Confirmar y guardar').click();
    await page.getByText('Se unificaron 2 productos.',{exact:true}).waitFor();
    await page.getByText('No hay productos para estos filtros.',{exact:true}).waitFor();
    assert.equal(await page.locator('.resumen h2 span').innerText(),'0');
    assert.deepEqual(peticiones,[{unificaciones:[
      {idProductoOrigen:675217,idEntidadOrigen:10983,idProductoDestino:2147},
      {idProductoOrigen:675218,idEntidadOrigen:10983,idProductoDestino:2148}
    ]}]);
  } finally { await browser.close(); }
}
