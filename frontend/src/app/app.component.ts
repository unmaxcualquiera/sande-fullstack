import { Component, ElementRef, HostListener, inject, OnInit, signal, ViewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { BuscadorComponent } from './buscador.component';
import { CatalogoService, Producto, Seleccion } from './catalogo.service';
import { IconoComponent } from './icono.component';

interface Fila extends Producto { destino: Seleccion; clave: string; }

@Component({
  selector:'app-root',
  imports:[FormsModule,BuscadorComponent,IconoComponent],
  templateUrl:'./app.component.html'
})
export class AppComponent implements OnInit {
  private readonly api = inject(CatalogoService);
  @ViewChild('confirmar') confirmar!: ElementRef<HTMLDialogElement>;
  proveedor: Seleccion = {texto:'D-OTERO D',opcion:{id:10983,texto:'D-OTERO D',detalle:''}};
  // El contrato de consulta filtra por nombre. El ID de ENERPAC cambia entre catálogos.
  marca = 'ENERPAC';
  private marcaInvalida = false;
  readonly tipos = ['G','P','R','S'];
  readonly situaciones = ['#','A','C','D','I'];
  readonly tiposElegidos = new Set(this.tipos);
  readonly situacionesElegidas = new Set(this.situaciones);
  minimo: number|null = 0;
  readonly filas = signal<Fila[]>([]);
  readonly total = signal(0);
  readonly consultado = signal(false);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly aviso = signal('');
  readonly error = signal('');
  descartar = false;

  get pendientes() { return this.filas().filter(f => !!f.destino.opcion?.principal); }
  get hayEdicion() { return this.filas().some(f => !!f.destino.texto); }
  get ocupado() { return this.cargando() || this.guardando(); }
  get filtroInvalido() {
    return !this.proveedor.opcion || this.marcaInvalida ||
      this.minimo===null || this.minimo<0 || this.minimo>2147483647 || !Number.isInteger(this.minimo) ||
      !this.tiposElegidos.size || !this.situacionesElegidas.size;
  }
  get impedimento() {
    if (this.filas().some(f => f.destino.texto && !f.destino.opcion))
      return 'Selecciona un código de la lista o borra el texto pendiente.';
    const ids = new Set(this.pendientes.map(f => f.idProducto));
    if (ids.size !== this.pendientes.length)
      return 'Un mismo producto aparece en más de una fila seleccionada. Revisa su proveedor principal.';
    if (this.pendientes.some(f => ids.has(f.destino.opcion!.id)))
      return 'Un código de destino también figura como origen. Revisa las asignaciones.';
    return '';
  }

  ngOnInit() { void this.consultar(); }

  @HostListener('window:beforeunload',['$event'])
  salir(event:BeforeUnloadEvent) {
    if (this.hayEdicion) event.preventDefault();
  }
  cambiarProveedor(valor:Seleccion) {
    this.proveedor=valor;
    this.cambiarMarca({texto:''});
  }
  cambiarMarca(valor:Seleccion) {
    this.marca=valor.texto;
    this.marcaInvalida=!!valor.texto && !valor.opcion;
    this.invalidar();
  }
  alternar(lista:Set<string>, valor:string) {
    if (lista.has(valor)) lista.delete(valor); else lista.add(valor);
    this.invalidar();
  }
  invalidar() {
    this.filas.set([]);
    this.total.set(0);
    this.consultado.set(false);
    this.aviso.set('');
    this.error.set('');
  }
  editar(fila:Fila, seleccion:Seleccion) {
    fila.destino=seleccion;
    this.aviso.set('');
    this.error.set('');
  }
  async consultar(trasGuardar=false) {
    if (this.ocupado || this.filtroInvalido || this.hayEdicion) return;
    this.cargando.set(true);
    this.error.set('');
    if (!trasGuardar) this.aviso.set('');
    try {
      const resultado=await firstValueFrom(this.api.consultar({
        idEntidad:this.proveedor.opcion!.id,marca:this.marca,minClientes:this.minimo!,
        tipos:[...this.tiposElegidos].join(','),situaciones:[...this.situacionesElegidas].join(',')
      }));
      this.filas.set(resultado.items.map((x,i) => ({
        ...x, destino:{texto:''}, clave:[x.idProducto,x.idEntidad,i].join('/')
      })));
      this.total.set(resultado.total);
      this.consultado.set(true);
    } catch(e) {
      this.error.set(trasGuardar ? 'El guardado se confirmó. Pulsa Consultar para actualizar la lista.' :
        this.mensaje(e,'No se pudo consultar. Comprueba que la API esté disponible.'));
    } finally { this.cargando.set(false); }
  }
  revisar(descartar=false) {
    if (this.ocupado || !this.hayEdicion || (!descartar && this.impedimento)) return;
    this.descartar=descartar;
    this.confirmar.nativeElement.showModal();
  }
  async aplicar() {
    this.confirmar.nativeElement.close();
    if (this.descartar) {
      this.filas().forEach(f => f.destino={texto:''});
      this.error.set('');
      this.aviso.set('');
      return;
    }
    if (this.ocupado || !this.pendientes.length || this.impedimento) return;
    const cambios=this.pendientes.map(f => ({
      idProductoOrigen:f.idProducto,idEntidadOrigen:f.idEntidad,idProductoDestino:f.destino.opcion!.id
    }));
    this.guardando.set(true);
    this.error.set('');
    try {
      const r=await firstValueFrom(this.api.guardar(cambios));
      this.invalidar();
      this.aviso.set(r.procesadas===1?'Se unificó 1 producto.':'Se unificaron '+r.procesadas+' productos.');
    } catch(e) {
      this.error.set(this.mensaje(e,'No se recibió confirmación. Consulta el estado del lote antes de volver a guardar.'));
      return;
    } finally { this.guardando.set(false); }
    await this.consultar(true);
  }
  private mensaje(e:unknown, defecto:string) {
    return e instanceof HttpErrorResponse && e.error?.detail ? e.error.detail : defecto;
  }
}
