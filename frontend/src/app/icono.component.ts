import { Component, Input } from '@angular/core';

const trazos = {
  buscar: 'M20.5 20.5 16 16 M18 10.5a7.5 7.5 0 1 1-15 0 7.5 7.5 0 1 1 15 0',
  guardar: 'M4 3h12l5 5v12a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1 M8 3v6h8V3 M7 21v-8h10v8',
  abajo: 'm6 9 6 6 6-6',
  cerrar: 'M6 6l12 12M18 6 6 18',
  bien: 'm5 12 4 4L19 6',
  lista: 'm3 6 1.5 1.5L7 5m3 1h11M3 12l1.5 1.5L7 11m3 1h11M3 18l1.5 1.5L7 17m3 1h11',
  flecha: 'M3 12h17m-6-6 6 6-6 6',
  caja: 'M3 7l9-5 9 5v10l-9 5-9-5ZM3 7l9 5 9-5M12 12v10M7.5 4.5l9 5',
  servidor: 'M4 6a8 3 0 1 0 16 0 8 3 0 1 0-16 0m0 0v12a8 3 0 0 0 16 0V6M4 12a8 3 0 0 0 16 0',
  aviso: 'M12 8v5m0 3v.2M22 12a10 10 0 1 0-20 0 10 10 0 1 0 20 0'
};

@Component({
  selector:'app-icono',
  template:'<svg aria-hidden="true" width="100%" height="100%" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round"><path [attr.d]="trazos[nombre]"/></svg>'
})
export class IconoComponent {
  @Input({required:true}) nombre!: keyof typeof trazos;
  readonly trazos = trazos;
}
