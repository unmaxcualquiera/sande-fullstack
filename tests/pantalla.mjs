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
