import { HttpClient } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { map, Observable, of } from 'rxjs';

export interface Proveedor { idEntidad: number; rut: string; abreviacion: string; razonSocial: string; }
export interface Marca { idMarca: number; marca: string; }
export interface Principal { idProducto: number; codigo: string; code: string; proveedor: string; producto: string; }
export interface Producto {
  idProducto: number; idEntidad: number; seccion: string; categoria: string; codigo: string;
  code: string; producto: string; nClientes: number; tipo: string; situacion: string;
  fui: string | null; marca: string; stockTotal: number; codigoN: string | null;
}
export interface Cambio { idProductoOrigen: number; idEntidadOrigen: number; idProductoDestino: number; }
export interface Filtros { idEntidad: number; marca: string; minClientes: number; tipos: string; situaciones: string; }
export type Buscador = 'proveedor' | 'marca' | 'principal';
export interface Opcion { id: number; texto: string; detalle: string; principal?: Principal; }
export interface Seleccion { texto: string; opcion?: Opcion; }

@Injectable({providedIn:'root'})
export class CatalogoService {
  private readonly http = inject(HttpClient);

  buscar(modo: Buscador, q: string, id: number): Observable<Opcion[]> {
    if (modo === 'proveedor') {
      return this.http.get<Proveedor[]>('/api/proveedores', {params: {q}}).pipe(
        map(xs => xs.map(x => ({id: x.idEntidad, texto: x.abreviacion, detalle: x.razonSocial}))));
    }
    if (modo === 'marca') {
      return this.http.get<Marca[]>('/api/marcas', {params: id ? {q, idEntidad:id} : {q}}).pipe(
        map(xs => xs.map(x => ({id:x.idMarca, texto:x.marca, detalle:''}))));
    }
    if (!q) return of([]);
    return this.http.get<Principal[]>('/api/productos/principales/buscar', {params:{q, excluirId:id}}).pipe(
      map(xs => xs.map(x => ({
        id:x.idProducto, texto:x.codigo, detalle:x.proveedor + ' · ' + x.producto, principal:x
      }))));
  }

  consultar(filtros: Filtros) {
    return this.http.get<{total:number;items:Producto[]}>('/api/productos/consulta', {params:{...filtros}});
  }

  guardar(unificaciones: Cambio[]) {
    return this.http.post<{procesadas:number}>('/api/productos/unificar', {unificaciones});
  }
}
