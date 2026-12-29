import { ChangeDetectorRef, Component, DestroyRef, ElementRef, EventEmitter, inject, Input, Output, signal, ViewChild } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { catchError, EMPTY, of, Subject, switchMap, timer } from 'rxjs';
import { Buscador, CatalogoService, Opcion, Seleccion } from './catalogo.service';
import { IconoComponent } from './icono.component';

let consecutivo = 0;
@Component({
  selector:'app-buscador',
  imports:[IconoComponent],
  template:`
    <div class="buscador" [class.celda]="modo==='principal'" [class.validado]="valido" [class.invalido]="invalido">
      @if (modo==='principal') {<app-icono [nombre]="valido?'bien':'buscar'"/>}
      <input #campo [value]="texto" [disabled]="bloqueado" [placeholder]="pista" [attr.aria-label]="etiqueta"
        autocomplete="off" role="combobox" aria-autocomplete="list" [attr.aria-expanded]="abierto()"
        [attr.aria-controls]="abierto()?uid:null" [attr.aria-invalid]="invalido"
        [attr.aria-activedescendant]="abierto() && opciones().length?uid+'-'+indice:null"
        (input)="editar(campo.value)" (focus)="foco()" (click)="reabrir()" (keydown)="tecla($event)" (blur)="cerrar()">
      @if (texto && !bloqueado) {
        <button type="button" class="quitar" [attr.aria-label]="'Borrar '+etiqueta" (mousedown)="$event.preventDefault()" (click)="borrar()">
          <app-icono nombre="cerrar"/>
        </button>
      } @else if (modo!=='principal') { <app-icono class="chevron" nombre="abajo"/> }
    </div>
    @if (abierto()) {
      <div role="listbox" class="opciones" [id]="uid" [attr.aria-label]="etiqueta" [style.top.px]="arriba"
        [style.left.px]="izquierda" [style.width.px]="ancho" [style.max-height.px]="alto"
        [style.transform]="invertir?'translateY(-100%)':null" (mousedown)="$event.preventDefault()">
        @for (op of opciones(); track op.id; let i=$index) {
          <button tabindex="-1" type="button" [id]="uid+'-'+i" role="option" [attr.aria-selected]="indice===i"
            (mouseenter)="indice=i" (click)="elegir(op)">
            <strong>{{op.texto}}</strong>@if(op.detalle){<small>{{op.detalle}}</small>}
          </button>
        } @empty { <span role="status">{{estado()}}</span> }
      </div>
    }
  `
})
export class BuscadorComponent {
  @Input({required:true}) modo!: Buscador;
  @Input({required:true}) etiqueta!: string;
  @Input() texto = '';
  @Input() contexto = 0;
  @Input() pista = 'Buscar';
  @Input() valido = false;
  @Input() invalido = false;
  @Input() bloqueado = false;
  @Output() seleccion = new EventEmitter<Seleccion>();
  @ViewChild('campo',{static:true}) campo!: ElementRef<HTMLInputElement>;

  private readonly api = inject(CatalogoService);
  private readonly cambios = inject(ChangeDetectorRef);
  private readonly alMover = () => {
    if (this.abierto()) {
      this.posicionar();
      this.cambios.markForCheck();
    }
  };
  private readonly consultas = new Subject<string|null>();
  readonly uid = 'coincidencias-'+(++consecutivo);
  readonly opciones = signal<Opcion[]>([]);
  readonly estado = signal('');
  readonly abierto = signal(false);
  indice = 0;
  arriba = 0;
  izquierda = 0;
  ancho = 0;
  alto = 0;
  invertir = false;

  constructor() {
    this.consultas.pipe(switchMap(q => q === null ? EMPTY : timer(180).pipe(
      switchMap(() => this.api.buscar(this.modo,q,this.contexto)),
      catchError(() => of(null))
    )),takeUntilDestroyed()).subscribe(xs => {
      this.estado.set(xs===null ? 'No se pudo consultar. Vuelve a intentarlo.' : 'Sin coincidencias');
      this.opciones.set(xs ?? []);
      this.indice = 0;
    });
    inject(DestroyRef).onDestroy(() => this.cerrar());
  }

  posicionar() {
    const rect = this.campo.nativeElement.getBoundingClientRect();
    this.ancho = Math.min(Math.max(rect.width,this.modo==='principal'?330:245), window.innerWidth-24);
    this.izquierda = Math.max(12,Math.min(rect.left,window.innerWidth-this.ancho-12));
    this.invertir = window.innerHeight-rect.bottom<235 && rect.top>window.innerHeight-rect.bottom;
    this.arriba = this.invertir ? rect.top-6 : rect.bottom+6;
    this.alto = Math.min(265, (this.invertir?rect.top:window.innerHeight-rect.bottom)-14);
  }
  foco() {
    this.campo.nativeElement.select();
    this.reabrir();
  }
  reabrir() {
    if (!this.abierto()) this.buscar(this.modo==='principal'?this.texto:'');
  }
  buscar(texto:string) {
    if (this.modo==='principal' && !texto.trim()) { this.cerrar(); return; }
    this.posicionar();
    this.estado.set('Buscando…');
    this.opciones.set([]);
    this.abierto.set(true);
    document.addEventListener('scroll',this.alMover,true);
    window.addEventListener('resize',this.alMover);
    requestAnimationFrame(this.alMover);
    this.consultas.next(texto.trim());
  }
  editar(texto:string) {
    this.seleccion.emit({texto});
    this.buscar(texto);
  }
  borrar() {
    this.seleccion.emit({texto:''});
    this.campo.nativeElement.focus();
    this.buscar('');
  }
  elegir(opcion:Opcion) {
    this.seleccion.emit({texto:opcion.texto,opcion});
    this.cerrar();
    this.campo.nativeElement.blur();
  }
  cerrar() {
    document.removeEventListener('scroll',this.alMover,true);
    window.removeEventListener('resize',this.alMover);
    this.abierto.set(false);
    this.consultas.next(null);
  }
  tecla(event:KeyboardEvent) {
    if (event.key==='Escape') { this.cerrar(); return; }
    if (!['ArrowDown','ArrowUp','Enter'].includes(event.key)) return;
    event.preventDefault();
    if (!this.abierto()) { this.reabrir(); return; }
    const n=this.opciones().length;
    if (!n) return;
    if (event.key==='Enter') { this.elegir(this.opciones()[this.indice]); return; }
    this.indice=(this.indice+(event.key==='ArrowDown'?1:-1)+n)%n;
    document.getElementById(this.uid+'-'+this.indice)?.scrollIntoView({block:'nearest'});
  }
}
