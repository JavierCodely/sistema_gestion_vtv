
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "alertas": {
                  Row: {
                    "certificado_id": number | null,"creado_en": string,"id": number,"leida": boolean,"leida_en": string | null,"leida_por": string | null,"mensaje": string,"tipo": Database["public"]['Enums']["tipo_alerta"],"venta_id": number | null
                  }
                  ComputedFields: never
                  Insert: {
                    "certificado_id"?: number | null,"creado_en"?: string,"id"?: never,"leida"?: boolean,"leida_en"?: string | null,"leida_por"?: string | null,"mensaje": string,"tipo": Database["public"]['Enums']["tipo_alerta"],"venta_id"?: number | null
                  }
                  Update: {
                    "certificado_id"?: number | null,"creado_en"?: string,"id"?: never,"leida"?: boolean,"leida_en"?: string | null,"leida_por"?: string | null,"mensaje"?: string,"tipo"?: Database["public"]['Enums']["tipo_alerta"],"venta_id"?: number | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "alertas_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_leida_por_fkey"
      columns: ["leida_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"caja_efectivo": {
                  Row: {
                    "actualizado_en": string,"id": number,"saldo": number
                  }
                  ComputedFields: never
                  Insert: {
                    "actualizado_en"?: string,"id"?: number,"saldo"?: number
                  }
                  Update: {
                    "actualizado_en"?: string,"id"?: number,"saldo"?: number
                  }
                  Relationships: [
                    
                  ]
                },"cajas": {
                  Row: {
                    "activa": boolean,"creado_en": string,"id": number,"nombre": string
                  }
                  ComputedFields: never
                  Insert: {
                    "activa"?: boolean,"creado_en"?: string,"id"?: never,"nombre": string
                  }
                  Update: {
                    "activa"?: boolean,"creado_en"?: string,"id"?: never,"nombre"?: string
                  }
                  Relationships: [
                    
                  ]
                },"categorias_gasto": {
                  Row: {
                    "activa": boolean,"creado_en": string,"habilitada_caja": boolean,"id": number,"nombre": string,"padre_id": number | null,"sistema": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "activa"?: boolean,"creado_en"?: string,"habilitada_caja"?: boolean,"id"?: never,"nombre": string,"padre_id"?: number | null,"sistema"?: string | null
                  }
                  Update: {
                    "activa"?: boolean,"creado_en"?: string,"habilitada_caja"?: boolean,"id"?: never,"nombre"?: string,"padre_id"?: number | null,"sistema"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "categorias_gasto_padre_id_fkey"
      columns: ["padre_id"]
isOneToOne: false
      referencedRelation: "categorias_gasto"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "categorias_gasto_padre_id_fkey"
      columns: ["padre_id"]
isOneToOne: false
      referencedRelation: "v_gastos_por_categoria"
      referencedColumns: ["categoria_id"]
    },{
      foreignKeyName: "categorias_gasto_padre_id_fkey"
      columns: ["padre_id"]
isOneToOne: false
      referencedRelation: "v_gastos_por_categoria"
      referencedColumns: ["rubro_id"]
    }
                  ]
                },"categorias_servicio": {
                  Row: {
                    "activa": boolean,"creado_en": string,"id": number,"nombre": string
                  }
                  ComputedFields: never
                  Insert: {
                    "activa"?: boolean,"creado_en"?: string,"id"?: never,"nombre": string
                  }
                  Update: {
                    "activa"?: boolean,"creado_en"?: string,"id"?: never,"nombre"?: string
                  }
                  Relationships: [
                    
                  ]
                },"certificado_destinos": {
                  Row: {
                    "activo": boolean,"categoria_id": number | null,"certificado_id": number,"condicional": boolean,"id": number,"servicio_id": number | null
                  }
                  ComputedFields: never
                  Insert: {
                    "activo": boolean,"categoria_id"?: number | null,"certificado_id": number,"condicional"?: boolean,"id"?: never,"servicio_id"?: number | null
                  }
                  Update: {
                    "activo"?: boolean,"categoria_id"?: number | null,"certificado_id"?: number,"condicional"?: boolean,"id"?: never,"servicio_id"?: number | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "certificado_destinos_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "categorias_servicio"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "certificado_destinos_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "certificado_destinos_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "certificado_destinos_servicio_id_fkey"
      columns: ["servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    }
                  ]
                },"certificados": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"condicional": boolean,"costo_promedio": number,"costo_unidad": number | null,"creado_en": string,"dias_vuelta": number | null,"hojas_por_unidad": number,"id": number,"nombre": string,"stock_hojas": number,"stock_minimo": number,"todos_servicios": boolean,"unidad_compra": Database["public"]['Enums']["unidad_compra"]
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"condicional"?: boolean,"costo_promedio"?: number,"costo_unidad"?: number | null,"creado_en"?: string,"dias_vuelta"?: number | null,"hojas_por_unidad": number,"id"?: never,"nombre": string,"stock_hojas"?: number,"stock_minimo"?: number,"todos_servicios"?: boolean,"unidad_compra"?: Database["public"]['Enums']["unidad_compra"]
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"condicional"?: boolean,"costo_promedio"?: number,"costo_unidad"?: number | null,"creado_en"?: string,"dias_vuelta"?: number | null,"hojas_por_unidad"?: number,"id"?: never,"nombre"?: string,"stock_hojas"?: number,"stock_minimo"?: number,"todos_servicios"?: boolean,"unidad_compra"?: Database["public"]['Enums']["unidad_compra"]
                  }
                  Relationships: [
                    
                  ]
                },"compras_certificado": {
                  Row: {
                    "anulada": boolean,"anulada_en": string | null,"anulada_motivo": string | null,"anulada_por": string | null,"certificado_id": number,"costo_hoja": number,"costo_total": number,"costo_unidad": number,"creado_en": string,"fuente": Database["public"]['Enums']["fuente_fondos"],"gasto_id": number,"hojas": number,"id": number,"proveedor": string | null,"reemplazada_por": number | null,"unidades": number,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "anulada"?: boolean,"anulada_en"?: string | null,"anulada_motivo"?: string | null,"anulada_por"?: string | null,"certificado_id": number,"costo_hoja": number,"costo_total": number,"costo_unidad": number,"creado_en"?: string,"fuente": Database["public"]['Enums']["fuente_fondos"],"gasto_id": number,"hojas": number,"id"?: never,"proveedor"?: string | null,"reemplazada_por"?: number | null,"unidades": number,"usuario_id": string
                  }
                  Update: {
                    "anulada"?: boolean,"anulada_en"?: string | null,"anulada_motivo"?: string | null,"anulada_por"?: string | null,"certificado_id"?: number,"costo_hoja"?: number,"costo_total"?: number,"costo_unidad"?: number,"creado_en"?: string,"fuente"?: Database["public"]['Enums']["fuente_fondos"],"gasto_id"?: number,"hojas"?: number,"id"?: never,"proveedor"?: string | null,"reemplazada_por"?: number | null,"unidades"?: number,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "compras_certificado_anulada_por_fkey"
      columns: ["anulada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_gasto_id_fkey"
      columns: ["gasto_id"]
isOneToOne: false
      referencedRelation: "gastos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_reemplazada_por_fkey"
      columns: ["reemplazada_por"]
isOneToOne: false
      referencedRelation: "compras_certificado"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_reemplazada_por_fkey"
      columns: ["reemplazada_por"]
isOneToOne: false
      referencedRelation: "v_compras_certificado"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"cuentas_fondos": {
                  Row: {
                    "cuenta": Database["public"]['Enums']["cuenta_fondos"]
                  }
                  ComputedFields: never
                  Insert: {
                    "cuenta": Database["public"]['Enums']["cuenta_fondos"]
                  }
                  Update: {
                    "cuenta"?: Database["public"]['Enums']["cuenta_fondos"]
                  }
                  Relationships: [
                    
                  ]
                },"descuento_servicios": {
                  Row: {
                    "descuento_id": number,"servicio_id": number
                  }
                  ComputedFields: never
                  Insert: {
                    "descuento_id": number,"servicio_id": number
                  }
                  Update: {
                    "descuento_id"?: number,"servicio_id"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "descuento_servicios_descuento_id_fkey"
      columns: ["descuento_id"]
isOneToOne: false
      referencedRelation: "descuentos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "descuento_servicios_servicio_id_fkey"
      columns: ["servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    }
                  ]
                },"descuentos": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"creado_en": string,"id": number,"nombre": string,"tipo": Database["public"]['Enums']["tipo_descuento"],"valor": number
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"creado_en"?: string,"id"?: never,"nombre": string,"tipo": Database["public"]['Enums']["tipo_descuento"],"valor": number
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"creado_en"?: string,"id"?: never,"nombre"?: string,"tipo"?: Database["public"]['Enums']["tipo_descuento"],"valor"?: number
                  }
                  Relationships: [
                    
                  ]
                },"empresas": {
                  Row: {
                    "activa": boolean,"actualizado_en": string,"creada_por": string | null,"creado_en": string,"cuit": string,"email": string | null,"id": number,"nota": string | null,"razon_social": string,"telefono": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "activa"?: boolean,"actualizado_en"?: string,"creada_por"?: string | null,"creado_en"?: string,"cuit": string,"email"?: string | null,"id"?: never,"nota"?: string | null,"razon_social": string,"telefono"?: string | null
                  }
                  Update: {
                    "activa"?: boolean,"actualizado_en"?: string,"creada_por"?: string | null,"creado_en"?: string,"cuit"?: string,"email"?: string | null,"id"?: never,"nota"?: string | null,"razon_social"?: string,"telefono"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "empresas_creada_por_fkey"
      columns: ["creada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturacion_auditoria": {
                  Row: {
                    "accion": string,"ambiente": string,"creado_en": string,"id": number,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "accion": string,"ambiente": string,"creado_en"?: string,"id"?: never,"usuario_id": string
                  }
                  Update: {
                    "accion"?: string,"ambiente"?: string,"creado_en"?: string,"id"?: never,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturacion_auditoria_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturacion_clientes": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"actualizado_por": string | null,"condicion_iva_id": number,"creado_en": string,"doc_nro": number,"doc_tipo": number,"domicilio": string | null,"email": string | null,"id": number,"nombre": string
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"actualizado_por"?: string | null,"condicion_iva_id": number,"creado_en"?: string,"doc_nro": number,"doc_tipo": number,"domicilio"?: string | null,"email"?: string | null,"id"?: never,"nombre": string
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"actualizado_por"?: string | null,"condicion_iva_id"?: number,"creado_en"?: string,"doc_nro"?: number,"doc_tipo"?: number,"domicilio"?: string | null,"email"?: string | null,"id"?: never,"nombre"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturacion_clientes_actualizado_por_fkey"
      columns: ["actualizado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturacion_configuracion": {
                  Row: {
                    "actualizado_en": string,"actualizado_por": string | null,"agente_url": string | null,"ambiente": string,"condicion_iva": string,"cuit": string | null,"domicilio": string | null,"id": boolean,"iibb": string | null,"impresora_modo": string,"impresora_nombre": string | null,"inicio_actividades": string | null,"logo": string | null,"papel_mm": number,"punto_venta": number | null,"razon_social": string | null,"tope_identificacion": number,"_facturacion_config_faltan": (string)[] | null
                  }
                  ComputedFields: "_facturacion_config_faltan"
                  Insert: {
                    "actualizado_en"?: string,"actualizado_por"?: string | null,"agente_url"?: string | null,"ambiente"?: string,"condicion_iva"?: string,"cuit"?: string | null,"domicilio"?: string | null,"id"?: boolean,"iibb"?: string | null,"impresora_modo"?: string,"impresora_nombre"?: string | null,"inicio_actividades"?: string | null,"logo"?: string | null,"papel_mm"?: number,"punto_venta"?: number | null,"razon_social"?: string | null,"tope_identificacion"?: number
                  }
                  Update: {
                    "actualizado_en"?: string,"actualizado_por"?: string | null,"agente_url"?: string | null,"ambiente"?: string,"condicion_iva"?: string,"cuit"?: string | null,"domicilio"?: string | null,"id"?: boolean,"iibb"?: string | null,"impresora_modo"?: string,"impresora_nombre"?: string | null,"inicio_actividades"?: string | null,"logo"?: string | null,"papel_mm"?: number,"punto_venta"?: number | null,"razon_social"?: string | null,"tope_identificacion"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturacion_configuracion_actualizado_por_fkey"
      columns: ["actualizado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturacion_emisiones": {
                  Row: {
                    "actualizado_en": string,"actualizado_por": string | null,"ambiente": string,"asociada_id": number | null,"cae": string | null,"cae_vto": string | null,"cbte_tipo": number,"cliente_id": number | null,"condicion_iva_id": number,"creado_en": string,"cuit_emisor": string,"doc_nro": number,"doc_tipo": number,"emisor_condicion_iva": string | null,"emisor_domicilio": string | null,"emisor_iibb": string | null,"emisor_inicio_actividades": string | null,"emisor_razon_social": string | null,"enviando_desde": string | null,"errores": NonNullable<Json>,"estado": string,"fecha": string | null,"fecha_serv_desde": string,"fecha_serv_hasta": string,"id": number,"intentos": number,"iva": number,"mensaje": string | null,"neto": number,"numero": number | null,"numero_registrado_en": string | null,"observaciones": NonNullable<Json>,"prueba": boolean,"pto_vta": number,"receptor_domicilio": string | null,"receptor_nombre": string | null,"tipo": string,"total": number,"usuario_id": string,"venta_ids": (number)[]
                  }
                  ComputedFields: never
                  Insert: {
                    "actualizado_en"?: string,"actualizado_por"?: string | null,"ambiente": string,"asociada_id"?: number | null,"cae"?: string | null,"cae_vto"?: string | null,"cbte_tipo": number,"cliente_id"?: number | null,"condicion_iva_id": number,"creado_en"?: string,"cuit_emisor": string,"doc_nro": number,"doc_tipo": number,"emisor_condicion_iva"?: string | null,"emisor_domicilio"?: string | null,"emisor_iibb"?: string | null,"emisor_inicio_actividades"?: string | null,"emisor_razon_social"?: string | null,"enviando_desde"?: string | null,"errores"?: NonNullable<Json>,"estado"?: string,"fecha"?: string | null,"fecha_serv_desde": string,"fecha_serv_hasta": string,"id"?: never,"intentos"?: number,"iva": number,"mensaje"?: string | null,"neto": number,"numero"?: number | null,"numero_registrado_en"?: string | null,"observaciones"?: NonNullable<Json>,"prueba"?: boolean,"pto_vta": number,"receptor_domicilio"?: string | null,"receptor_nombre"?: string | null,"tipo": string,"total": number,"usuario_id": string,"venta_ids"?: (number)[]
                  }
                  Update: {
                    "actualizado_en"?: string,"actualizado_por"?: string | null,"ambiente"?: string,"asociada_id"?: number | null,"cae"?: string | null,"cae_vto"?: string | null,"cbte_tipo"?: number,"cliente_id"?: number | null,"condicion_iva_id"?: number,"creado_en"?: string,"cuit_emisor"?: string,"doc_nro"?: number,"doc_tipo"?: number,"emisor_condicion_iva"?: string | null,"emisor_domicilio"?: string | null,"emisor_iibb"?: string | null,"emisor_inicio_actividades"?: string | null,"emisor_razon_social"?: string | null,"enviando_desde"?: string | null,"errores"?: NonNullable<Json>,"estado"?: string,"fecha"?: string | null,"fecha_serv_desde"?: string,"fecha_serv_hasta"?: string,"id"?: never,"intentos"?: number,"iva"?: number,"mensaje"?: string | null,"neto"?: number,"numero"?: number | null,"numero_registrado_en"?: string | null,"observaciones"?: NonNullable<Json>,"prueba"?: boolean,"pto_vta"?: number,"receptor_domicilio"?: string | null,"receptor_nombre"?: string | null,"tipo"?: string,"total"?: number,"usuario_id"?: string,"venta_ids"?: (number)[]
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturacion_emisiones_actualizado_por_fkey"
      columns: ["actualizado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturacion_emisiones_asociada_id_fkey"
      columns: ["asociada_id"]
isOneToOne: false
      referencedRelation: "facturacion_emisiones"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturacion_emisiones_cliente_id_fkey"
      columns: ["cliente_id"]
isOneToOne: false
      referencedRelation: "facturacion_clientes"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturacion_emisiones_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturacion_tutorial": {
                  Row: {
                    "actualizado_en": string,"hechos": NonNullable<Json>,"paso": number,"terminado": boolean,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "actualizado_en"?: string,"hechos"?: NonNullable<Json>,"paso"?: number,"terminado"?: boolean,"usuario_id": string
                  }
                  Update: {
                    "actualizado_en"?: string,"hechos"?: NonNullable<Json>,"paso"?: number,"terminado"?: boolean,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturacion_tutorial_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: true
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"facturas_a": {
                  Row: {
                    "archivo_path": string | null,"comprobante_path": string | null,"creada_en": string,"creada_por": string,"depositada_en": string | null,"depositada_por": string | null,"deposito_nota": string | null,"emision_ambiente": string | null,"emision_cae": string | null,"emision_id": number | null,"empresa_id": number,"fecha": string,"id": number,"nota": string | null,"numero": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "archivo_path"?: string | null,"comprobante_path"?: string | null,"creada_en"?: string,"creada_por": string,"depositada_en"?: string | null,"depositada_por"?: string | null,"deposito_nota"?: string | null,"emision_ambiente"?: string | null,"emision_cae"?: string | null,"emision_id"?: number | null,"empresa_id": number,"fecha": string,"id"?: never,"nota"?: string | null,"numero"?: string | null
                  }
                  Update: {
                    "archivo_path"?: string | null,"comprobante_path"?: string | null,"creada_en"?: string,"creada_por"?: string,"depositada_en"?: string | null,"depositada_por"?: string | null,"deposito_nota"?: string | null,"emision_ambiente"?: string | null,"emision_cae"?: string | null,"emision_id"?: number | null,"empresa_id"?: number,"fecha"?: string,"id"?: never,"nota"?: string | null,"numero"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "facturas_a_creada_por_fkey"
      columns: ["creada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_depositada_por_fkey"
      columns: ["depositada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_emision_id_fkey"
      columns: ["emision_id"]
isOneToOne: true
      referencedRelation: "facturacion_emisiones"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_empresa_id_fkey"
      columns: ["empresa_id"]
isOneToOne: false
      referencedRelation: "empresas"
      referencedColumns: ["id"]
    }
                  ]
                },"gastos": {
                  Row: {
                    "anulado": boolean,"anulado_en": string | null,"anulado_motivo": string | null,"anulado_por": string | null,"anulado_tras_cierre": boolean,"caja_id": number | null,"categoria_id": number,"corrige_a": number | null,"creado_en": string,"fuente": Database["public"]['Enums']["fuente_fondos"],"id": number,"monto": number,"nota": string,"reemplazado_por": number | null,"turno_id": number | null,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "anulado"?: boolean,"anulado_en"?: string | null,"anulado_motivo"?: string | null,"anulado_por"?: string | null,"anulado_tras_cierre"?: boolean,"caja_id"?: number | null,"categoria_id": number,"corrige_a"?: number | null,"creado_en"?: string,"fuente": Database["public"]['Enums']["fuente_fondos"],"id"?: never,"monto": number,"nota": string,"reemplazado_por"?: number | null,"turno_id"?: number | null,"usuario_id": string
                  }
                  Update: {
                    "anulado"?: boolean,"anulado_en"?: string | null,"anulado_motivo"?: string | null,"anulado_por"?: string | null,"anulado_tras_cierre"?: boolean,"caja_id"?: number | null,"categoria_id"?: number,"corrige_a"?: number | null,"creado_en"?: string,"fuente"?: Database["public"]['Enums']["fuente_fondos"],"id"?: never,"monto"?: number,"nota"?: string,"reemplazado_por"?: number | null,"turno_id"?: number | null,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "gastos_anulado_por_fkey"
      columns: ["anulado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "categorias_gasto"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "v_gastos_por_categoria"
      referencedColumns: ["categoria_id"]
    },{
      foreignKeyName: "gastos_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "v_gastos_por_categoria"
      referencedColumns: ["rubro_id"]
    },{
      foreignKeyName: "gastos_corrige_a_fkey"
      columns: ["corrige_a"]
isOneToOne: true
      referencedRelation: "gastos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_reemplazado_por_fkey"
      columns: ["reemplazado_por"]
isOneToOne: false
      referencedRelation: "gastos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "gastos_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"impuesto_servicios": {
                  Row: {
                    "impuesto_id": number,"servicio_id": number
                  }
                  ComputedFields: never
                  Insert: {
                    "impuesto_id": number,"servicio_id": number
                  }
                  Update: {
                    "impuesto_id"?: number,"servicio_id"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "impuesto_servicios_impuesto_id_fkey"
      columns: ["impuesto_id"]
isOneToOne: false
      referencedRelation: "impuestos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "impuesto_servicios_servicio_id_fkey"
      columns: ["servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    }
                  ]
                },"impuestos": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"creado_en": string,"id": number,"medios": (Database["public"]['Enums']["medio_pago"])[],"nombre": string,"tipo": Database["public"]['Enums']["tipo_impuesto"],"todos_servicios": boolean,"valor": number
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"creado_en"?: string,"id"?: never,"medios"?: (Database["public"]['Enums']["medio_pago"])[],"nombre": string,"tipo": Database["public"]['Enums']["tipo_impuesto"],"todos_servicios"?: boolean,"valor": number
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"creado_en"?: string,"id"?: never,"medios"?: (Database["public"]['Enums']["medio_pago"])[],"nombre"?: string,"tipo"?: Database["public"]['Enums']["tipo_impuesto"],"todos_servicios"?: boolean,"valor"?: number
                  }
                  Relationships: [
                    
                  ]
                },"movimientos_certificado": {
                  Row: {
                    "certificado_id": number,"compra_id": number | null,"costo_promedio_resultante": number,"costo_total": number,"costo_unitario": number,"creado_en": string,"hojas": number,"id": number,"nota": string | null,"stock_resultante": number,"tipo": Database["public"]['Enums']["tipo_mov_certificado"],"usuario_id": string | null,"venta_id": number | null
                  }
                  ComputedFields: never
                  Insert: {
                    "certificado_id": number,"compra_id"?: number | null,"costo_promedio_resultante": number,"costo_total": number,"costo_unitario": number,"creado_en"?: string,"hojas": number,"id"?: never,"nota"?: string | null,"stock_resultante": number,"tipo": Database["public"]['Enums']["tipo_mov_certificado"],"usuario_id"?: string | null,"venta_id"?: number | null
                  }
                  Update: {
                    "certificado_id"?: number,"compra_id"?: number | null,"costo_promedio_resultante"?: number,"costo_total"?: number,"costo_unitario"?: number,"creado_en"?: string,"hojas"?: number,"id"?: never,"nota"?: string | null,"stock_resultante"?: number,"tipo"?: Database["public"]['Enums']["tipo_mov_certificado"],"usuario_id"?: string | null,"venta_id"?: number | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "movimientos_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_compra_fk"
      columns: ["compra_id"]
isOneToOne: false
      referencedRelation: "compras_certificado"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_compra_fk"
      columns: ["compra_id"]
isOneToOne: false
      referencedRelation: "v_compras_certificado"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_certificado_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"movimientos_efectivo": {
                  Row: {
                    "creado_en": string,"gasto_id": number | null,"id": number,"monto": number,"nota": string | null,"saldo_resultante": number,"socio_id": number | null,"tipo": Database["public"]['Enums']["tipo_mov_efectivo"],"traspaso_id": number | null,"turno_id": number | null,"usuario_id": string | null,"venta_id": number | null
                  }
                  ComputedFields: never
                  Insert: {
                    "creado_en"?: string,"gasto_id"?: number | null,"id"?: never,"monto": number,"nota"?: string | null,"saldo_resultante": number,"socio_id"?: number | null,"tipo": Database["public"]['Enums']["tipo_mov_efectivo"],"traspaso_id"?: number | null,"turno_id"?: number | null,"usuario_id"?: string | null,"venta_id"?: number | null
                  }
                  Update: {
                    "creado_en"?: string,"gasto_id"?: number | null,"id"?: never,"monto"?: number,"nota"?: string | null,"saldo_resultante"?: number,"socio_id"?: number | null,"tipo"?: Database["public"]['Enums']["tipo_mov_efectivo"],"traspaso_id"?: number | null,"turno_id"?: number | null,"usuario_id"?: string | null,"venta_id"?: number | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "movimientos_efectivo_gasto_fk"
      columns: ["gasto_id"]
isOneToOne: false
      referencedRelation: "gastos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_socio_id_fkey"
      columns: ["socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_traspaso_id_fkey"
      columns: ["traspaso_id"]
isOneToOne: false
      referencedRelation: "traspasos_fondos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"movimientos_fondos": {
                  Row: {
                    "creado_en": string,"cuenta": Database["public"]['Enums']["cuenta_fondos"],"id": number,"monto": number,"nota": string,"socio_id": number | null,"tipo": Database["public"]['Enums']["tipo_mov_fondos"],"traspaso_id": number | null,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "creado_en"?: string,"cuenta": Database["public"]['Enums']["cuenta_fondos"],"id"?: never,"monto": number,"nota": string,"socio_id"?: number | null,"tipo": Database["public"]['Enums']["tipo_mov_fondos"],"traspaso_id"?: number | null,"usuario_id": string
                  }
                  Update: {
                    "creado_en"?: string,"cuenta"?: Database["public"]['Enums']["cuenta_fondos"],"id"?: never,"monto"?: number,"nota"?: string,"socio_id"?: number | null,"tipo"?: Database["public"]['Enums']["tipo_mov_fondos"],"traspaso_id"?: number | null,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "movimientos_fondos_socio_id_fkey"
      columns: ["socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_fondos_traspaso_id_fkey"
      columns: ["traspaso_id"]
isOneToOne: false
      referencedRelation: "traspasos_fondos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_fondos_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"perfiles": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"apellido": string | null,"creado_en": string,"email": string | null,"id": string,"nombre": string,"nombre_completo": string,"puede_facturar": boolean,"rol": Database["public"]['Enums']["rol_usuario"]
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"apellido"?: string | null,"creado_en"?: string,"email"?: string | null,"id": string,"nombre": string,"nombre_completo"?: never,"puede_facturar"?: boolean,"rol"?: Database["public"]['Enums']["rol_usuario"]
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"apellido"?: string | null,"creado_en"?: string,"email"?: string | null,"id"?: string,"nombre"?: string,"nombre_completo"?: never,"puede_facturar"?: boolean,"rol"?: Database["public"]['Enums']["rol_usuario"]
                  }
                  Relationships: [
                    
                  ]
                },"servicios": {
                  Row: {
                    "activo": boolean,"actualizado_en": string,"categoria_id": number,"creado_en": string,"id": number,"nombre": string,"precio": number,"requiere_certificado": boolean
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"actualizado_en"?: string,"categoria_id": number,"creado_en"?: string,"id"?: never,"nombre": string,"precio": number,"requiere_certificado"?: boolean
                  }
                  Update: {
                    "activo"?: boolean,"actualizado_en"?: string,"categoria_id"?: number,"creado_en"?: string,"id"?: never,"nombre"?: string,"precio"?: number,"requiere_certificado"?: boolean
                  }
                  Relationships: [
                    {
      foreignKeyName: "servicios_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "categorias_servicio"
      referencedColumns: ["id"]
    }
                  ]
                },"socios": {
                  Row: {
                    "activo": boolean,"creado_en": string,"id": number,"nombre": string,"saldo_efectivo": number
                  }
                  ComputedFields: never
                  Insert: {
                    "activo"?: boolean,"creado_en"?: string,"id"?: never,"nombre": string,"saldo_efectivo"?: number
                  }
                  Update: {
                    "activo"?: boolean,"creado_en"?: string,"id"?: never,"nombre"?: string,"saldo_efectivo"?: number
                  }
                  Relationships: [
                    
                  ]
                },"traspasos_fondos": {
                  Row: {
                    "creado_en": string,"cuenta": Database["public"]['Enums']["cuenta_fondos"],"desde_socio_id": number | null,"hacia_socio_id": number | null,"id": number,"monto": number,"nota": string,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "creado_en"?: string,"cuenta": Database["public"]['Enums']["cuenta_fondos"],"desde_socio_id"?: number | null,"hacia_socio_id"?: number | null,"id"?: never,"monto": number,"nota": string,"usuario_id": string
                  }
                  Update: {
                    "creado_en"?: string,"cuenta"?: Database["public"]['Enums']["cuenta_fondos"],"desde_socio_id"?: number | null,"hacia_socio_id"?: number | null,"id"?: never,"monto"?: number,"nota"?: string,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "traspasos_fondos_desde_socio_id_fkey"
      columns: ["desde_socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "traspasos_fondos_hacia_socio_id_fkey"
      columns: ["hacia_socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "traspasos_fondos_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"turnos": {
                  Row: {
                    "abierto_en": string,"abierto_por": string | null,"caja_id": number,"cantidad_ventas": number | null,"cerrado_en": string | null,"cerrado_por": string | null,"diferencia_cierre": number | null,"diferencia_qr": number | null,"efectivo_cierre": number | null,"efectivo_contado": number | null,"efectivo_esperado": number | null,"efectivo_inicial": number | null,"id": number,"observaciones": string | null,"qr_contado": number | null,"socio_id": number | null,"total_efectivo": number | null,"total_gastos": number | null,"total_qr": number | null,"total_transferencia": number | null,"total_transferencia_pendiente": number | null,"usuario_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "abierto_en"?: string,"abierto_por"?: string | null,"caja_id": number,"cantidad_ventas"?: number | null,"cerrado_en"?: string | null,"cerrado_por"?: string | null,"diferencia_cierre"?: never,"diferencia_qr"?: never,"efectivo_cierre"?: number | null,"efectivo_contado"?: number | null,"efectivo_esperado"?: number | null,"efectivo_inicial"?: number | null,"id"?: never,"observaciones"?: string | null,"qr_contado"?: number | null,"socio_id"?: number | null,"total_efectivo"?: number | null,"total_gastos"?: number | null,"total_qr"?: number | null,"total_transferencia"?: number | null,"total_transferencia_pendiente"?: number | null,"usuario_id"?: string | null
                  }
                  Update: {
                    "abierto_en"?: string,"abierto_por"?: string | null,"caja_id"?: number,"cantidad_ventas"?: number | null,"cerrado_en"?: string | null,"cerrado_por"?: string | null,"diferencia_cierre"?: never,"diferencia_qr"?: never,"efectivo_cierre"?: number | null,"efectivo_contado"?: number | null,"efectivo_esperado"?: number | null,"efectivo_inicial"?: number | null,"id"?: never,"observaciones"?: string | null,"qr_contado"?: number | null,"socio_id"?: number | null,"total_efectivo"?: number | null,"total_gastos"?: number | null,"total_qr"?: number | null,"total_transferencia"?: number | null,"total_transferencia_pendiente"?: number | null,"usuario_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "turnos_abierto_por_fkey"
      columns: ["abierto_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_cerrado_por_fkey"
      columns: ["cerrado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_socio_id_fkey"
      columns: ["socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"venta_impuestos": {
                  Row: {
                    "base": number,"impuesto_id": number,"impuesto_nombre": string,"medio": Database["public"]['Enums']["medio_pago"],"monto": number,"tipo": Database["public"]['Enums']["tipo_impuesto"],"valor": number,"venta_id": number
                  }
                  ComputedFields: never
                  Insert: {
                    "base": number,"impuesto_id": number,"impuesto_nombre": string,"medio": Database["public"]['Enums']["medio_pago"],"monto": number,"tipo": Database["public"]['Enums']["tipo_impuesto"],"valor": number,"venta_id": number
                  }
                  Update: {
                    "base"?: number,"impuesto_id"?: number,"impuesto_nombre"?: string,"medio"?: Database["public"]['Enums']["medio_pago"],"monto"?: number,"tipo"?: Database["public"]['Enums']["tipo_impuesto"],"valor"?: number,"venta_id"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "venta_impuestos_impuesto_id_fkey"
      columns: ["impuesto_id"]
isOneToOne: false
      referencedRelation: "impuestos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venta_impuestos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venta_impuestos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venta_impuestos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"venta_pagos": {
                  Row: {
                    "medio": Database["public"]['Enums']["medio_pago"],"monto": number,"venta_id": number
                  }
                  ComputedFields: never
                  Insert: {
                    "medio": Database["public"]['Enums']["medio_pago"],"monto": number,"venta_id": number
                  }
                  Update: {
                    "medio"?: Database["public"]['Enums']["medio_pago"],"monto"?: number,"venta_id"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "venta_pagos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venta_pagos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venta_pagos_venta_id_fkey"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"ventas": {
                  Row: {
                    "anulada": boolean,"anulada_en": string | null,"anulada_motivo": string | null,"anulada_por": string | null,"anulada_tras_cierre": boolean,"caja_id": number,"cargada_en": string | null,"categoria_id": number,"certificado_id": number | null,"cliente_transferencia": Database["public"]['Enums']["cliente_transferencia"] | null,"cobrada_en": string | null,"cobrada_por": string | null,"cobro_factura_a_id": number | null,"condicional_saldo": number | null,"condicional_servicio_id": number | null,"condicional_vence": string | null,"condicional_vencida_de": number | null,"costo_certificado": number,"creado_en": string,"descuento_id": number | null,"descuento_nombre": string | null,"descuento_tipo": Database["public"]['Enums']["tipo_descuento"] | null,"descuento_valor": number | null,"empresa_id": number | null,"factura_a_id": number | null,"factura_cae": string | null,"factura_cae_vto": string | null,"factura_cliente_id": number | null,"factura_emision_id": number | null,"factura_fecha": string | null,"factura_iva": number | null,"factura_neto": number | null,"factura_numero": number | null,"factura_pto_vta": number | null,"factura_tipo": number | null,"facturado_at": string | null,"id": number,"medio_pago": Database["public"]['Enums']["medio_pago"] | null,"monto_descuento": number,"nc_at": string | null,"nc_cae": string | null,"nc_cae_vto": string | null,"nc_emision_id": number | null,"nc_fecha": string | null,"nc_iva": number | null,"nc_neto": number | null,"nc_numero": number | null,"nc_pto_vta": number | null,"nc_tipo": number | null,"patente": string | null,"precio": number,"precio_lista": number,"servicio_id": number,"servicio_nombre": string,"sin_stock": boolean,"turno_id": number | null,"usuario_id": string,"vuelta_de": number | null,"vuelta_fuera_de_plazo": boolean
                  }
                  ComputedFields: never
                  Insert: {
                    "anulada"?: boolean,"anulada_en"?: string | null,"anulada_motivo"?: string | null,"anulada_por"?: string | null,"anulada_tras_cierre"?: boolean,"caja_id": number,"cargada_en"?: string | null,"categoria_id": number,"certificado_id"?: number | null,"cliente_transferencia"?: Database["public"]['Enums']["cliente_transferencia"] | null,"cobrada_en"?: string | null,"cobrada_por"?: string | null,"cobro_factura_a_id"?: number | null,"condicional_saldo"?: number | null,"condicional_servicio_id"?: number | null,"condicional_vence"?: string | null,"condicional_vencida_de"?: number | null,"costo_certificado"?: number,"creado_en"?: string,"descuento_id"?: number | null,"descuento_nombre"?: string | null,"descuento_tipo"?: Database["public"]['Enums']["tipo_descuento"] | null,"descuento_valor"?: number | null,"empresa_id"?: number | null,"factura_a_id"?: number | null,"factura_cae"?: string | null,"factura_cae_vto"?: string | null,"factura_cliente_id"?: number | null,"factura_emision_id"?: number | null,"factura_fecha"?: string | null,"factura_iva"?: number | null,"factura_neto"?: number | null,"factura_numero"?: number | null,"factura_pto_vta"?: number | null,"factura_tipo"?: number | null,"facturado_at"?: string | null,"id"?: never,"medio_pago"?: Database["public"]['Enums']["medio_pago"] | null,"monto_descuento"?: number,"nc_at"?: string | null,"nc_cae"?: string | null,"nc_cae_vto"?: string | null,"nc_emision_id"?: number | null,"nc_fecha"?: string | null,"nc_iva"?: number | null,"nc_neto"?: number | null,"nc_numero"?: number | null,"nc_pto_vta"?: number | null,"nc_tipo"?: number | null,"patente"?: string | null,"precio": number,"precio_lista": number,"servicio_id": number,"servicio_nombre": string,"sin_stock"?: boolean,"turno_id"?: number | null,"usuario_id": string,"vuelta_de"?: number | null,"vuelta_fuera_de_plazo"?: boolean
                  }
                  Update: {
                    "anulada"?: boolean,"anulada_en"?: string | null,"anulada_motivo"?: string | null,"anulada_por"?: string | null,"anulada_tras_cierre"?: boolean,"caja_id"?: number,"cargada_en"?: string | null,"categoria_id"?: number,"certificado_id"?: number | null,"cliente_transferencia"?: Database["public"]['Enums']["cliente_transferencia"] | null,"cobrada_en"?: string | null,"cobrada_por"?: string | null,"cobro_factura_a_id"?: number | null,"condicional_saldo"?: number | null,"condicional_servicio_id"?: number | null,"condicional_vence"?: string | null,"condicional_vencida_de"?: number | null,"costo_certificado"?: number,"creado_en"?: string,"descuento_id"?: number | null,"descuento_nombre"?: string | null,"descuento_tipo"?: Database["public"]['Enums']["tipo_descuento"] | null,"descuento_valor"?: number | null,"empresa_id"?: number | null,"factura_a_id"?: number | null,"factura_cae"?: string | null,"factura_cae_vto"?: string | null,"factura_cliente_id"?: number | null,"factura_emision_id"?: number | null,"factura_fecha"?: string | null,"factura_iva"?: number | null,"factura_neto"?: number | null,"factura_numero"?: number | null,"factura_pto_vta"?: number | null,"factura_tipo"?: number | null,"facturado_at"?: string | null,"id"?: never,"medio_pago"?: Database["public"]['Enums']["medio_pago"] | null,"monto_descuento"?: number,"nc_at"?: string | null,"nc_cae"?: string | null,"nc_cae_vto"?: string | null,"nc_emision_id"?: number | null,"nc_fecha"?: string | null,"nc_iva"?: number | null,"nc_neto"?: number | null,"nc_numero"?: number | null,"nc_pto_vta"?: number | null,"nc_tipo"?: number | null,"patente"?: string | null,"precio"?: number,"precio_lista"?: number,"servicio_id"?: number,"servicio_nombre"?: string,"sin_stock"?: boolean,"turno_id"?: number | null,"usuario_id"?: string,"vuelta_de"?: number | null,"vuelta_fuera_de_plazo"?: boolean
                  }
                  Relationships: [
                    {
      foreignKeyName: "ventas_anulada_por_fkey"
      columns: ["anulada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_categoria_id_fkey"
      columns: ["categoria_id"]
isOneToOne: false
      referencedRelation: "categorias_servicio"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobrada_por_fkey"
      columns: ["cobrada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobro_factura_a_id_fkey"
      columns: ["cobro_factura_a_id"]
isOneToOne: false
      referencedRelation: "facturas_a"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobro_factura_a_id_fkey"
      columns: ["cobro_factura_a_id"]
isOneToOne: false
      referencedRelation: "v_facturas_a"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_condicional_servicio_id_fkey"
      columns: ["condicional_servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_condicional_vencida_de_fkey"
      columns: ["condicional_vencida_de"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_condicional_vencida_de_fkey"
      columns: ["condicional_vencida_de"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_condicional_vencida_de_fkey"
      columns: ["condicional_vencida_de"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_descuento_id_fkey"
      columns: ["descuento_id"]
isOneToOne: false
      referencedRelation: "descuentos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_empresa_id_fkey"
      columns: ["empresa_id"]
isOneToOne: false
      referencedRelation: "empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_factura_a"
      columns: ["factura_a_id","empresa_id"]
isOneToOne: false
      referencedRelation: "facturas_a"
      referencedColumns: ["id","empresa_id"]
    },{
      foreignKeyName: "ventas_factura_a"
      columns: ["factura_a_id","empresa_id"]
isOneToOne: false
      referencedRelation: "v_facturas_a"
      referencedColumns: ["id","empresa_id"]
    },{
      foreignKeyName: "ventas_factura_cliente_id_fkey"
      columns: ["factura_cliente_id"]
isOneToOne: false
      referencedRelation: "facturacion_clientes"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_factura_emision_id_fkey"
      columns: ["factura_emision_id"]
isOneToOne: false
      referencedRelation: "facturacion_emisiones"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_nc_emision_id_fkey"
      columns: ["nc_emision_id"]
isOneToOne: false
      referencedRelation: "facturacion_emisiones"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_servicio_id_fkey"
      columns: ["servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_vuelta_de_fkey"
      columns: ["vuelta_de"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_vuelta_de_fkey"
      columns: ["vuelta_de"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_vuelta_de_fkey"
      columns: ["vuelta_de"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Views: {
            "v_compras_certificado": {
                  Row: {
                    "anulada": boolean,"anulada_en": string | null,"anulada_motivo": string | null,"anulada_por": string | null,"certificado": string,"certificado_id": number,"costo_total": number,"costo_unidad": number,"creado_en": string,"editable": boolean | null,"fuente": Database["public"]['Enums']["fuente_fondos"],"hojas": number,"hojas_por_unidad": number | null,"id": number,"proveedor": string | null,"reemplazada_por": number | null,"unidad_compra": Database["public"]['Enums']["unidad_compra"],"unidades": number,"usuario": string
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "compras_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_certificado_id_fkey"
      columns: ["certificado_id"]
isOneToOne: false
      referencedRelation: "v_stock_certificados"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_reemplazada_por_fkey"
      columns: ["reemplazada_por"]
isOneToOne: false
      referencedRelation: "compras_certificado"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "compras_certificado_reemplazada_por_fkey"
      columns: ["reemplazada_por"]
isOneToOne: false
      referencedRelation: "v_compras_certificado"
      referencedColumns: ["id"]
    }
                  ]
                },"v_facturas_a": {
                  Row: {
                    "archivo_path": string | null,"cantidad_anuladas": number | null,"cantidad_pendientes": number | null,"cantidad_ventas": number | null,"cobrado": number | null,"comprobante_path": string | null,"creada_en": string,"creada_por": string,"creada_por_nombre": string | null,"depositada": boolean | null,"depositada_en": string | null,"depositada_por": string | null,"depositada_por_nombre": string | null,"deposito_nota": string | null,"emision_ambiente": string | null,"emision_cae": string | null,"emision_id": number | null,"empresa_cuit": string,"empresa_id": number,"empresa_razon_social": string,"estado": string | null,"fecha": string,"id": number,"nota": string | null,"numero": string | null,"pendiente": number | null,"total": number | null
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "facturas_a_creada_por_fkey"
      columns: ["creada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_depositada_por_fkey"
      columns: ["depositada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_emision_id_fkey"
      columns: ["emision_id"]
isOneToOne: true
      referencedRelation: "facturacion_emisiones"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "facturas_a_empresa_id_fkey"
      columns: ["empresa_id"]
isOneToOne: false
      referencedRelation: "empresas"
      referencedColumns: ["id"]
    }
                  ]
                },"v_gastos_por_categoria": {
                  Row: {
                    "cantidad": number | null,"categoria": string,"categoria_id": number,"fecha": string | null,"fuente": Database["public"]['Enums']["fuente_fondos"],"rubro": string,"rubro_id": number,"total": number | null
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"v_movimientos_caja": {
                  Row: {
                    "anulada": boolean | null,"caja_id": number | null,"caja_nombre": string | null,"categoria_gasto_id": number | null,"cliente_transferencia": string | null,"cobrada_en": string | null,"concepto": string | null,"corrige_a": number | null,"descuento_nombre": string | null,"detalle": string | null,"empresa_id": number | null,"empresa_razon_social": string | null,"fecha": string | null,"fecha_local": string | null,"id": number | null,"medio": string | null,"monto": number | null,"monto_descuento": number | null,"motivo_anulacion": string | null,"nota": string | null,"pagos": Json | null,"patente": string | null,"precio_lista": number | null,"reemplazado_por": number | null,"servicio_id": number | null,"sin_stock": boolean | null,"socio_id": number | null,"socio_nombre": string | null,"tipo": string | null,"turno_id": number | null,"usuario_id": string | null,"usuario_nombre": string | null
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"v_movimientos_efectivo": {
                  Row: {
                    "creado_en": string,"gasto_id": number | null,"id": number,"monto": number,"nota": string | null,"saldo_resultante": number,"socio_id": number | null,"socio_nombre": string | null,"tipo": Database["public"]['Enums']["tipo_mov_efectivo"],"traspaso_id": number | null,"turno_id": number | null,"usuario_id": string | null,"usuario_nombre": string | null,"venta_id": number | null
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "movimientos_efectivo_gasto_fk"
      columns: ["gasto_id"]
isOneToOne: false
      referencedRelation: "gastos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_socio_id_fkey"
      columns: ["socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_traspaso_id_fkey"
      columns: ["traspaso_id"]
isOneToOne: false
      referencedRelation: "traspasos_fondos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "v_ventas_mixtas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "movimientos_efectivo_venta_fk"
      columns: ["venta_id"]
isOneToOne: false
      referencedRelation: "ventas"
      referencedColumns: ["id"]
    }
                  ]
                },"v_movimientos_fondos": {
                  Row: {
                    "caja_id": number | null,"caja_nombre": string | null,"clave": string | null,"compra_id": number | null,"cuenta": Database["public"]['Enums']["cuenta_fondos"] | null,"descripcion": string | null,"empresa_id": number | null,"factura_a_id": number | null,"fecha": string | null,"fecha_local": string | null,"gasto_id": number | null,"monto": number | null,"movimiento_id": number | null,"nota": string | null,"origen": string | null,"pago_mixto": boolean | null,"sentido": string | null,"socio_id": number | null,"socio_nombre": string | null,"tipo": string | null,"traspaso_id": number | null,"turno_id": number | null,"usuario_id": string | null,"usuario_nombre": string | null,"venta_id": number | null,"venta_pasada": boolean | null
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"v_stock_certificados": {
                  Row: {
                    "activo": boolean,"aplica_a": string | null,"categoria_ids": (number)[] | null,"condicional": boolean,"dias_vuelta": number | null,"hojas_por_unidad": number,"id": number,"nombre": string,"semaforo": string | null,"servicio_ids": (number)[] | null,"stock_hojas": number,"stock_minimo": number,"todos_servicios": boolean,"unidad_compra": Database["public"]['Enums']["unidad_compra"]
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"v_turnos": {
                  Row: {
                    "abierto": boolean | null,"abierto_en": string,"abierto_por": string | null,"abierto_por_nombre": string | null,"atendido_por": (string)[] | null,"caja_id": number,"caja_nombre": string,"cantidad_ventas": number | null,"cerrado_en": string | null,"cerrado_por": string | null,"cerrado_por_nombre": string | null,"diferencia_cierre": number | null,"diferencia_qr": number | null,"efectivo_cierre": number | null,"efectivo_contado": number | null,"efectivo_en_caja": number | null,"efectivo_esperado": number | null,"efectivo_inicial": number | null,"fecha_apertura": string | null,"gastos_efectivo": number | null,"gastos_total": number | null,"id": number,"neto": number | null,"observaciones": string | null,"qr_contado": number | null,"socio_id": number | null,"socio_nombre": string | null,"total_efectivo": number | null,"total_gastos": number | null,"total_qr": number | null,"total_transferencia": number | null,"total_transferencia_pendiente": number | null,"ventas_cantidad": number | null,"ventas_efectivo": number | null,"ventas_qr": number | null,"ventas_total": number | null,"ventas_transferencia": number | null,"ventas_transferencia_pendiente": number | null
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "turnos_abierto_por_fkey"
      columns: ["abierto_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_cerrado_por_fkey"
      columns: ["cerrado_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "turnos_socio_id_fkey"
      columns: ["socio_id"]
isOneToOne: false
      referencedRelation: "socios"
      referencedColumns: ["id"]
    }
                  ]
                },"v_turnos_abiertos": {
                  Row: {
                    "abierto_en": string | null,"caja_id": number | null,"caja_nombre": string | null,"id": number | null
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                },"v_ventas_empresas": {
                  Row: {
                    "anulada": boolean,"anulada_en": string | null,"caja_id": number,"caja_nombre": string | null,"categoria_nombre": string | null,"certificado_nombre": string | null,"cobrada_al_vender": boolean | null,"cobrada_en": string | null,"cobrada_por": string | null,"cobrada_por_nombre": string | null,"cobro_factura_a_id": number | null,"condicional": boolean | null,"creado_en": string,"dias_sin_cobrar": number | null,"empresa_cuit": string,"empresa_id": number | null,"empresa_razon_social": string,"factura_a_id": number | null,"factura_numero": string | null,"fecha_local": string | null,"id": number,"patente": string | null,"pendiente": boolean | null,"precio": number,"servicio_id": number,"servicio_nombre": string,"turno_id": number | null,"usuario_id": string,"usuario_nombre": string | null,"vencida": boolean | null
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "ventas_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobrada_por_fkey"
      columns: ["cobrada_por"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobro_factura_a_id_fkey"
      columns: ["cobro_factura_a_id"]
isOneToOne: false
      referencedRelation: "facturas_a"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_cobro_factura_a_id_fkey"
      columns: ["cobro_factura_a_id"]
isOneToOne: false
      referencedRelation: "v_facturas_a"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_empresa_id_fkey"
      columns: ["empresa_id"]
isOneToOne: false
      referencedRelation: "empresas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_factura_a"
      columns: ["factura_a_id","empresa_id"]
isOneToOne: false
      referencedRelation: "facturas_a"
      referencedColumns: ["id","empresa_id"]
    },{
      foreignKeyName: "ventas_factura_a"
      columns: ["factura_a_id","empresa_id"]
isOneToOne: false
      referencedRelation: "v_facturas_a"
      referencedColumns: ["id","empresa_id"]
    },{
      foreignKeyName: "ventas_servicio_id_fkey"
      columns: ["servicio_id"]
isOneToOne: false
      referencedRelation: "servicios"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                },"v_ventas_mixtas": {
                  Row: {
                    "anulada": boolean,"anulada_en": string | null,"anulada_motivo": string | null,"caja_id": number,"caja_nombre": string | null,"creado_en": string,"fecha_local": string | null,"id": number,"pago_efectivo": number | null,"pago_qr": number | null,"pagos": Json | null,"patente": string | null,"precio": number,"servicio_nombre": string,"turno_id": number | null,"usuario_id": string,"usuario_nombre": string | null
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "ventas_caja_id_fkey"
      columns: ["caja_id"]
isOneToOne: false
      referencedRelation: "cajas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_turno_id_fkey"
      columns: ["turno_id"]
isOneToOne: false
      referencedRelation: "v_turnos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "ventas_usuario_id_fkey"
      columns: ["usuario_id"]
isOneToOne: false
      referencedRelation: "perfiles"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Functions: {
            "_archivo_factura_a":
{ Args: { "p_empresa_id": number,"p_es_comprobante": boolean,"p_factura_id": number,"p_path": string }; Returns: string
                           },
"_calcular_impuestos_venta":
{ Args: { "p_venta_id": number }; Returns: undefined
                           },
"_certificado_para":
{ Args: { "p_condicional": boolean,"p_servicio_id": number }; Returns: number
                           },
"_efectivo_en_caja":
{ Args: { "p_turno_id": number }; Returns: number
                           },
"_exigir_admin":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"_exigir_usuario":
{ Args: Record<PropertyKey, never>; Returns: Database["public"]['Enums']["rol_usuario"]
                           },
"_factura_a_para_cambiar":
{ Args: { "p_factura_id": number,"p_sin_depositar": boolean }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"_facturacion_auditar":
{ Args: { "p_accion": string,"p_ambiente": string,"p_usuario_id": string }; Returns: {
              "accion": string,
"ambiente": string,
"creado_en": string,
"id": number,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "facturacion_auditoria"
        isOneToOne: true
        isSetofReturn: false
      } },
"_facturacion_autorizar":
{ Args: { "p_cae": string,"p_cae_vto": string,"p_fecha": string,"p_id": number,"p_numero": number,"p_observaciones"?: Json }; Returns: Json
                           },
"_facturacion_cambiar_ambiente":
{ Args: { "p_ambiente": string,"p_confirmacion": string,"p_usuario_id": string }; Returns: Json
                           },
"_facturacion_clase":
{ Args: { "p_cbte_tipo": number }; Returns: string
                           },
"_facturacion_clientes":
{ Args: { "p_buscar"?: string,"p_cursor"?: number,"p_limite"?: number }; Returns: {
              "activo": boolean,
"actualizado_en": string,
"actualizado_por": string | null,
"condicion_iva_id": number,
"creado_en": string,
"doc_nro": number,
"doc_tipo": number,
"domicilio": string | null,
"email": string | null,
"id": number,
"nombre": string
            }[]
                          SetofOptions: {
        from: "*"
        to: "facturacion_clientes"
        isOneToOne: false
        isSetofReturn: true
      } },
"_facturacion_condicion_nombre":
{ Args: { "p_id": number }; Returns: string
                           },
"_facturacion_config":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"_facturacion_config_faltan":
{ Args: { "p": Omit<Database["public"]['Tables']["facturacion_configuracion"]['Row'], Database["public"]['Tables']["facturacion_configuracion"]['ComputedFields']> }; Returns: (string)[]
                           },
"_facturacion_config_lista":
{ Args: Record<PropertyKey, never>; Returns: {
              "actualizado_en": string,
"actualizado_por": string | null,
"agente_url": string | null,
"ambiente": string,
"condicion_iva": string,
"cuit": string | null,
"domicilio": string | null,
"id": boolean,
"iibb": string | null,
"impresora_modo": string,
"impresora_nombre": string | null,
"inicio_actividades": string | null,
"logo": string | null,
"papel_mm": number,
"punto_venta": number | null,
"razon_social": string | null,
"tope_identificacion": number
            }
                          SetofOptions: {
        from: "*"
        to: "facturacion_configuracion"
        isOneToOne: true
        isSetofReturn: false
      } },
"_facturacion_cuit_texto":
{ Args: { "p_cuit": string }; Returns: string
                           },
"_facturacion_descartar_numero":
{ Args: { "p_id": number }; Returns: Json
                           },
"_facturacion_emision":
{ Args: { "p_id": number }; Returns: Json
                           },
"_facturacion_emisiones":
{ Args: { "p_cursor"?: number,"p_estado"?: string,"p_limite"?: number }; Returns: {
              "actualizado_en": string,"ambiente": string,"asociada_id": number,"cae": string,"cae_vto": string,"cantidad_ventas": number,"cbte_tipo": number,"clase": string,"cliente_id": number,"creado_en": string,"cuit_emisor": string,"doc_nro": number,"doc_tipo": number,"enviando_desde": string,"estado": string,"fecha": string,"id": number,"intentos": number,"iva": number,"mensaje": string,"neto": number,"numero": number,"numero_registrado_en": string,"numero_texto": string,"prueba": boolean,"pto_vta": number,"receptor_nombre": string,"tipo": string,"total": number,"usuario_id": string,"usuario_nombre": string,"venta_ids": (number)[]
            }[]
                           },
"_facturacion_empresas":
{ Args: { "p_buscar"?: string,"p_empresa_id"?: number }; Returns: {
              "activa": boolean,"cliente_id": number,"cuit": string,"facturas": Json,"facturas_cantidad": number,"id": number,"pendientes_cantidad": number,"pendientes_total": number,"razon_social": string,"sin_facturar_cantidad": number,"sin_facturar_total": number,"ultima_venta": string
            }[]
                           },
"_facturacion_en_curso_de_venta":
{ Args: { "p_excepto": number,"p_tipo": string,"p_venta_id": number }; Returns: number
                           },
"_facturacion_entero":
{ Args: { "p_mensaje": string,"p_valor": string }; Returns: number
                           },
"_facturacion_enviando":
{ Args: { "p_id": number }; Returns: {
              "actualizado_en": string,
"actualizado_por": string | null,
"ambiente": string,
"asociada_id": number | null,
"cae": string | null,
"cae_vto": string | null,
"cbte_tipo": number,
"cliente_id": number | null,
"condicion_iva_id": number,
"creado_en": string,
"cuit_emisor": string,
"doc_nro": number,
"doc_tipo": number,
"emisor_condicion_iva": string | null,
"emisor_domicilio": string | null,
"emisor_iibb": string | null,
"emisor_inicio_actividades": string | null,
"emisor_razon_social": string | null,
"enviando_desde": string | null,
"errores": NonNullable<Json>,
"estado": string,
"fecha": string | null,
"fecha_serv_desde": string,
"fecha_serv_hasta": string,
"id": number,
"intentos": number,
"iva": number,
"mensaje": string | null,
"neto": number,
"numero": number | null,
"numero_registrado_en": string | null,
"observaciones": NonNullable<Json>,
"prueba": boolean,
"pto_vta": number,
"receptor_domicilio": string | null,
"receptor_nombre": string | null,
"tipo": string,
"total": number,
"usuario_id": string,
"venta_ids": (number)[]
            }
                          SetofOptions: {
        from: "*"
        to: "facturacion_emisiones"
        isOneToOne: true
        isSetofReturn: false
      } },
"_facturacion_estado_base":
{ Args: Record<PropertyKey, never>; Returns: {
              "ambiente": string,"configuracion_completa": boolean,"emisiones_en_curso": number,"faltan": (string)[],"nc_pendientes": number,"total_sin_facturar": number,"ventas_sin_facturar": number
            }[]
                           },
"_facturacion_exigir_admin":
{ Args: { "p_usuario_id": string }; Returns: undefined
                           },
"_facturacion_factura_a_de_emision":
{ Args: { "p_emision_id": number }; Returns: number
                           },
"_facturacion_fecha":
{ Args: { "p_mensaje": string,"p_valor": string }; Returns: string
                           },
"_facturacion_guardar_cliente":
{ Args: { "p_datos": Json,"p_id": number,"p_usuario_id": string }; Returns: {
              "activo": boolean,
"actualizado_en": string,
"actualizado_por": string | null,
"condicion_iva_id": number,
"creado_en": string,
"doc_nro": number,
"doc_tipo": number,
"domicilio": string | null,
"email": string | null,
"id": number,
"nombre": string
            }
                          SetofOptions: {
        from: "*"
        to: "facturacion_clientes"
        isOneToOne: true
        isSetofReturn: false
      } },
"_facturacion_guardar_config":
{ Args: { "p_datos": Json,"p_usuario_id": string }; Returns: Json
                           },
"_facturacion_numero_texto":
{ Args: { "p_numero": number,"p_pto_vta": number }; Returns: string
                           },
"_facturacion_preparar":
{ Args: { "p_clase": string,"p_cliente_id": number,"p_usuario_id": string,"p_venta_ids": (number)[] }; Returns: Json
                           },
"_facturacion_preparar_nc":
{ Args: { "p_usuario_id": string,"p_venta_id": number }; Returns: Json
                           },
"_facturacion_preparar_prueba":
{ Args: { "p_clase": string,"p_cliente": Json,"p_usuario_id": string }; Returns: Json
                           },
"_facturacion_rechazar":
{ Args: { "p_errores": Json,"p_id": number,"p_mensaje": string,"p_observaciones": Json }; Returns: Json
                           },
"_facturacion_registrar_numero":
{ Args: { "p_fecha": string,"p_id": number,"p_numero": number }; Returns: Json
                           },
"_facturacion_sin_respuesta":
{ Args: { "p_id": number,"p_mensaje": string }; Returns: Json
                           },
"_facturacion_texto":
{ Args: { "p_valor": string }; Returns: string
                           },
"_facturacion_tomar":
{ Args: { "p_emision_id": number,"p_usuario_id": string }; Returns: Json
                           },
"_facturacion_total_seleccion":
{ Args: { "p_venta_ids": (number)[] }; Returns: {
              "cantidad": number,"iva": number,"neto": number,"no_facturables": (number)[],"total": number
            }[]
                           },
"_facturacion_tutorial_guardar":
{ Args: { "p_hechos": Json,"p_paso": number,"p_terminado": boolean,"p_usuario_id": string }; Returns: {
              "actualizado_en": string,"hechos": Json,"paso": number,"terminado": boolean
            }[]
                           },
"_facturacion_tutorial_leer":
{ Args: { "p_usuario_id": string }; Returns: {
              "actualizado_en": string,"hechos": Json,"paso": number,"terminado": boolean
            }[]
                           },
"_facturacion_usuario":
{ Args: { "p_usuario_id": string }; Returns: {
              "activo": boolean,"email": string,"id": string,"nombre_completo": string,"puede_facturar": boolean,"rol": Database["public"]['Enums']["rol_usuario"]
            }[]
                           },
"_facturacion_vendedores":
{ Args: Record<PropertyKey, never>; Returns: {
              "id": string,"nombre": string
            }[]
                           },
"_facturacion_ventas":
{ Args: { "p_cursor"?: number,"p_desde"?: string,"p_empresa_id"?: number,"p_estado": string,"p_hasta"?: string,"p_limite"?: number,"p_vendedor"?: string }; Returns: {
              "anulada": boolean,"anulada_en": string,"anulada_motivo": string,"caja_id": number,"caja_nombre": string,"cliente_transferencia": string,"creado_en": string,"emision_en_curso_estado": string,"emision_en_curso_id": number,"empresa_cliente_id": number,"empresa_cuit": string,"empresa_id": number,"empresa_razon_social": string,"factura_a_depositada": boolean,"factura_a_id": number,"factura_a_numero": string,"factura_cae": string,"factura_cae_vto": string,"factura_clase": string,"factura_cliente_id": number,"factura_emision_id": number,"factura_fecha": string,"factura_iva": number,"factura_neto": number,"factura_numero": number,"factura_numero_texto": string,"factura_pto_vta": number,"factura_tipo": number,"facturado_at": string,"fecha": string,"id": number,"medio": string,"nc_at": string,"nc_cae": string,"nc_cae_vto": string,"nc_emision_id": number,"nc_fecha": string,"nc_iva": number,"nc_neto": number,"nc_numero": number,"nc_numero_texto": string,"nc_pto_vta": number,"nc_tipo": number,"patente": string,"precio": number,"servicio_nombre": string,"usuario_id": string,"vendedor": string
            }[]
                           },
"_fecha_factura_a":
{ Args: { "p_fecha": string }; Returns: string
                           },
"_inicio_dia_local":
{ Args: { "p_dia": string }; Returns: string
                           },
"_insertar_gasto":
{ Args: { "p_categoria_id": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_monto": number,"p_nota": string,"p_turno_id"?: number }; Returns: {
              "anulado": boolean,
"anulado_en": string | null,
"anulado_motivo": string | null,
"anulado_por": string | null,
"anulado_tras_cierre": boolean,
"caja_id": number | null,
"categoria_id": number,
"corrige_a": number | null,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"id": number,
"monto": number,
"nota": string,
"reemplazado_por": number | null,
"turno_id": number | null,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "gastos"
        isOneToOne: true
        isSetofReturn: false
      } },
"_monto_descuento":
{ Args: { "p_precio": number,"p_tipo": Database["public"]['Enums']["tipo_descuento"],"p_valor": number }; Returns: number
                           },
"_mover_efectivo":
{ Args: { "p_gasto_id"?: number,"p_monto": number,"p_nota"?: string,"p_tipo": Database["public"]['Enums']["tipo_mov_efectivo"],"p_turno_id"?: number,"p_venta_id"?: number }; Returns: number
                           },
"_mover_efectivo_en":
{ Args: { "p_gasto_id"?: number,"p_monto": number,"p_nota"?: string,"p_socio_id": number,"p_tipo": Database["public"]['Enums']["tipo_mov_efectivo"],"p_traspaso_id"?: number,"p_turno_id"?: number,"p_venta_id"?: number }; Returns: number
                           },
"_normalizar_patente":
{ Args: { "p_patente": string }; Returns: string
                           },
"_pesos":
{ Args: { "p_monto": number }; Returns: string
                           },
"_registrar_compra":
{ Args: { "p_cert": Omit<Database["public"]['Tables']["certificados"]['Row'], Database["public"]['Tables']["certificados"]['ComputedFields']>,"p_costo_unidad": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_hojas_por_unidad": number,"p_proveedor": string,"p_unidades": number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"certificado_id": number,
"costo_hoja": number,
"costo_total": number,
"costo_unidad": number,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"gasto_id": number,
"hojas": number,
"id": number,
"proveedor": string | null,
"reemplazada_por": number | null,
"unidades": number,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "compras_certificado"
        isOneToOne: true
        isSetofReturn: false
      } },
"_texto_busqueda":
{ Args: { "p_texto": string }; Returns: string
                           },
"_texto_libre":
{ Args: { "p_maximo": number,"p_nombre": string,"p_saltos_de_linea": boolean,"p_texto": string }; Returns: string
                           },
"_texto_obligatorio":
{ Args: { "p_mensaje": string,"p_valor": string }; Returns: string
                           },
"_turno_para_trabajar":
{ Args: { "p_para_actualizar": boolean,"p_turno_id": number }; Returns: {
              "abierto_en": string,
"abierto_por": string | null,
"caja_id": number,
"cantidad_ventas": number | null,
"cerrado_en": string | null,
"cerrado_por": string | null,
"diferencia_cierre": number | null,
"diferencia_qr": number | null,
"efectivo_cierre": number | null,
"efectivo_contado": number | null,
"efectivo_esperado": number | null,
"efectivo_inicial": number | null,
"id": number,
"observaciones": string | null,
"qr_contado": number | null,
"socio_id": number | null,
"total_efectivo": number | null,
"total_gastos": number | null,
"total_qr": number | null,
"total_transferencia": number | null,
"total_transferencia_pendiente": number | null,
"usuario_id": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "turnos"
        isOneToOne: true
        isSetofReturn: false
      } },
"_validar_destinos_certificado":
{ Args: { "p_categoria_ids": (number)[],"p_certificado_id": number,"p_condicional": boolean,"p_servicio_ids": (number)[],"p_todos": boolean }; Returns: undefined
                           },
"_validar_monto":
{ Args: { "p_campo": string,"p_monto": number }; Returns: undefined
                           },
"_validar_pagos_mixtos":
{ Args: { "p_pagos": Json }; Returns: Json
                           },
"_validar_rango_estadisticas":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: undefined
                           },
"_validar_rango_reporte":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: undefined
                           },
"_ventas_para_factura_a":
{ Args: { "p_empresa_id": number,"p_factura_id": number,"p_venta_ids": (number)[] }; Returns: (number)[]
                           },
"_verificar_pagos_venta":
{ Args: { "p_venta_id": number }; Returns: undefined
                           },
"abrir_turno":
{ Args: { "p_caja_id": number,"p_efectivo_inicial": number,"p_socio_id": number }; Returns: {
              "abierto_en": string,
"abierto_por": string | null,
"caja_id": number,
"cantidad_ventas": number | null,
"cerrado_en": string | null,
"cerrado_por": string | null,
"diferencia_cierre": number | null,
"diferencia_qr": number | null,
"efectivo_cierre": number | null,
"efectivo_contado": number | null,
"efectivo_esperado": number | null,
"efectivo_inicial": number | null,
"id": number,
"observaciones": string | null,
"qr_contado": number | null,
"socio_id": number | null,
"total_efectivo": number | null,
"total_gastos": number | null,
"total_qr": number | null,
"total_transferencia": number | null,
"total_transferencia_pendiente": number | null,
"usuario_id": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "turnos"
        isOneToOne: true
        isSetofReturn: false
      } },
"actualizar_factura_a":
{ Args: { "p_factura_id": number,"p_fecha": string,"p_nota"?: string,"p_numero"?: string }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"adjuntar_archivo_factura_a":
{ Args: { "p_archivo_path": string,"p_factura_id": number }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"adjuntar_comprobante_factura_a":
{ Args: { "p_comprobante_path": string,"p_factura_id": number }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"ajustar_stock_certificado":
{ Args: { "p_certificado_id": number,"p_hojas": number,"p_nota": string }; Returns: {
              "certificado_id": number,
"compra_id": number | null,
"costo_promedio_resultante": number,
"costo_total": number,
"costo_unitario": number,
"creado_en": string,
"hojas": number,
"id": number,
"nota": string | null,
"stock_resultante": number,
"tipo": Database["public"]['Enums']["tipo_mov_certificado"],
"usuario_id": string | null,
"venta_id": number | null
            }
                          SetofOptions: {
        from: "*"
        to: "movimientos_certificado"
        isOneToOne: true
        isSetofReturn: false
      } },
"anular_gasto":
{ Args: { "p_gasto_id": number,"p_motivo": string }; Returns: {
              "anulado": boolean,
"anulado_en": string | null,
"anulado_motivo": string | null,
"anulado_por": string | null,
"anulado_tras_cierre": boolean,
"caja_id": number | null,
"categoria_id": number,
"corrige_a": number | null,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"id": number,
"monto": number,
"nota": string,
"reemplazado_por": number | null,
"turno_id": number | null,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "gastos"
        isOneToOne: true
        isSetofReturn: false
      } },
"anular_venta":
{ Args: { "p_motivo": string,"p_venta_id": number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"anulada_tras_cierre": boolean,
"caja_id": number,
"cargada_en": string | null,
"categoria_id": number,
"certificado_id": number | null,
"cliente_transferencia": Database["public"]['Enums']["cliente_transferencia"] | null,
"cobrada_en": string | null,
"cobrada_por": string | null,
"cobro_factura_a_id": number | null,
"condicional_saldo": number | null,
"condicional_servicio_id": number | null,
"condicional_vence": string | null,
"condicional_vencida_de": number | null,
"costo_certificado": number,
"creado_en": string,
"descuento_id": number | null,
"descuento_nombre": string | null,
"descuento_tipo": Database["public"]['Enums']["tipo_descuento"] | null,
"descuento_valor": number | null,
"empresa_id": number | null,
"factura_a_id": number | null,
"factura_cae": string | null,
"factura_cae_vto": string | null,
"factura_cliente_id": number | null,
"factura_emision_id": number | null,
"factura_fecha": string | null,
"factura_iva": number | null,
"factura_neto": number | null,
"factura_numero": number | null,
"factura_pto_vta": number | null,
"factura_tipo": number | null,
"facturado_at": string | null,
"id": number,
"medio_pago": Database["public"]['Enums']["medio_pago"] | null,
"monto_descuento": number,
"nc_at": string | null,
"nc_cae": string | null,
"nc_cae_vto": string | null,
"nc_emision_id": number | null,
"nc_fecha": string | null,
"nc_iva": number | null,
"nc_neto": number | null,
"nc_numero": number | null,
"nc_pto_vta": number | null,
"nc_tipo": number | null,
"patente": string | null,
"precio": number,
"precio_lista": number,
"servicio_id": number,
"servicio_nombre": string,
"sin_stock": boolean,
"turno_id": number | null,
"usuario_id": string,
"vuelta_de": number | null,
"vuelta_fuera_de_plazo": boolean
            }
                          SetofOptions: {
        from: "*"
        to: "ventas"
        isOneToOne: true
        isSetofReturn: false
      } },
"archivos_facturas_a_sin_uso":
{ Args: Record<PropertyKey, never>; Returns: {
              "path": string,"subido_en": string
            }[]
                           },
"buscar_empresas":
{ Args: { "p_texto": string }; Returns: {
              "cuit": string,"id": number,"razon_social": string
            }[]
                           },
"cajas_para_turno":
{ Args: Record<PropertyKey, never>; Returns: {
              "abierto_en": string,"id": number,"nombre": string,"ocupada": boolean,"turno_id": number
            }[]
                           },
"cantidad_ventas_empresa_vencidas":
{ Args: Record<PropertyKey, never>; Returns: number
                           },
"cerrar_turno":
{ Args: { "p_efectivo_contado": number,"p_observaciones"?: string,"p_qr_contado": number,"p_turno_id": number }; Returns: {
              "abierto_en": string,
"abierto_por": string | null,
"caja_id": number,
"cantidad_ventas": number | null,
"cerrado_en": string | null,
"cerrado_por": string | null,
"diferencia_cierre": number | null,
"diferencia_qr": number | null,
"efectivo_cierre": number | null,
"efectivo_contado": number | null,
"efectivo_esperado": number | null,
"efectivo_inicial": number | null,
"id": number,
"observaciones": string | null,
"qr_contado": number | null,
"socio_id": number | null,
"total_efectivo": number | null,
"total_gastos": number | null,
"total_qr": number | null,
"total_transferencia": number | null,
"total_transferencia_pendiente": number | null,
"usuario_id": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "turnos"
        isOneToOne: true
        isSetofReturn: false
      } },
"certificado_condicional_para_servicio":
{ Args: { "p_servicio_id": number }; Returns: number
                           },
"certificado_para_servicio":
{ Args: { "p_servicio_id": number }; Returns: number
                           },
"certificados_servicios_de_turno":
{ Args: { "p_turno_id": number }; Returns: {
              "agrupacion": string,"anuladas": number,"cantidad": number,"categoria_nombre": string,"condicional": boolean,"efectivo_cantidad": number,"efectivo_total": number,"id": number,"nombre": string,"precio": number,"qr_cantidad": number,"qr_total": number,"transferencia_cantidad": number,"transferencia_pendiente_cantidad": number,"transferencia_pendiente_total": number,"transferencia_total": number
            }[]
                           },
"comparacion_anual":
{ Args: { "p_anio": number }; Returns: {
              "mes": number,"total": number,"total_anterior": number,"vehiculos": number,"vehiculos_anterior": number,"ventas": number,"ventas_anterior": number
            }[]
                           },
"condicionales_de_patente":
{ Args: { "p_patente": string }; Returns: {
              "condicional_nombre": string,"fecha": string,"pagado": number,"saldo": number,"servicio_id": number,"servicio_nombre": string,"vence": string,"venta_id": number,"vigente": boolean
            }[]
                           },
"corregir_compra_certificado":
{ Args: { "p_compra_id": number,"p_costo_unidad": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_motivo": string,"p_proveedor": string,"p_unidades": number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"certificado_id": number,
"costo_hoja": number,
"costo_total": number,
"costo_unidad": number,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"gasto_id": number,
"hojas": number,
"id": number,
"proveedor": string | null,
"reemplazada_por": number | null,
"unidades": number,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "compras_certificado"
        isOneToOne: true
        isSetofReturn: false
      } },
"corregir_gasto":
{ Args: { "p_categoria_id": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_gasto_id": number,"p_monto": number,"p_motivo": string,"p_nota": string }; Returns: {
              "anulado": boolean,
"anulado_en": string | null,
"anulado_motivo": string | null,
"anulado_por": string | null,
"anulado_tras_cierre": boolean,
"caja_id": number | null,
"categoria_id": number,
"corrige_a": number | null,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"id": number,
"monto": number,
"nota": string,
"reemplazado_por": number | null,
"turno_id": number | null,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "gastos"
        isOneToOne: true
        isSetofReturn: false
      } },
"crear_empresa":
{ Args: { "p_cuit": string,"p_razon_social": string }; Returns: {
              "cuit": string,"id": number,"razon_social": string
            }[]
                           },
"crear_factura_a":
{ Args: { "p_archivo_path"?: string,"p_empresa_id": number,"p_fecha": string,"p_nota"?: string,"p_numero"?: string,"p_venta_ids": (number)[] }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"cuit_valido":
{ Args: { "p_cuit": string }; Returns: boolean
                           },
"descuentos_para_servicio":
{ Args: { "p_servicio_id": number }; Returns: {
              "id": number,"monto_descuento": number,"nombre": string,"precio_final": number,"precio_lista": number,"tipo": Database["public"]['Enums']["tipo_descuento"],"valor": number
            }[]
                           },
"detalle_movimiento_fondos":
{ Args: { "p_clave": string }; Returns: Json
                           },
"efectivo_en_caja_de_turno":
{ Args: { "p_turno_id": number }; Returns: number
                           },
"efectivo_inicial_de_turno":
{ Args: { "p_turno_id": number }; Returns: number
                           },
"eliminar_categoria_gasto":
{ Args: { "p_categoria_id": number }; Returns: {
              "activa": boolean,
"creado_en": string,
"habilitada_caja": boolean,
"id": number,
"nombre": string,
"padre_id": number | null,
"sistema": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "categorias_gasto"
        isOneToOne: true
        isSetofReturn: false
      } },
"eliminar_factura_a":
{ Args: { "p_factura_id": number }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"empresa_de_patente":
{ Args: { "p_patente": string }; Returns: {
              "cuit": string,"id": number,"razon_social": string
            }[]
                           },
"es_admin":
{ Args: Record<PropertyKey, never>; Returns: boolean
                           },
"estadisticas_categorias":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: {
              "categoria_id": number,"nombre": string,"total": number,"vehiculos": number,"ventas": number
            }[]
                           },
"estadisticas_condicionales":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: {
              "al_50": number,"cobradas_de_nuevo": number,"condicionales": number,"vencidas_sin_volver": number,"vigentes_sin_volver": number,"volvieron_en_plazo": number,"volvieron_fuera_plazo": number
            }[]
                           },
"estadisticas_horarios":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: {
              "agrupacion": string,"cantidad": number,"total": number,"valor": number
            }[]
                           },
"estadisticas_vehiculos":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: {
              "anuladas_cantidad": number,"anuladas_total": number,"ticket_promedio": number,"vehiculos": number,"vehiculos_nuevos": number,"vehiculos_que_vuelven": number,"vehiculos_repetidos": number,"ventas_cantidad": number,"ventas_sin_patente": number,"ventas_total": number
            }[]
                           },
"facturacion_en_homologacion":
{ Args: Record<PropertyKey, never>; Returns: boolean
                           },
"fecha_local":
{ Args: { "ts": string }; Returns: string
                           },
"fijar_destinos_certificado":
{ Args: { "p_categoria_ids": (number)[],"p_certificado_id": number,"p_servicio_ids": (number)[],"p_todos": boolean }; Returns: undefined
                           },
"fijar_servicios_descuento":
{ Args: { "p_descuento_id": number,"p_servicio_ids": (number)[] }; Returns: {
              "activo": boolean,
"actualizado_en": string,
"creado_en": string,
"id": number,
"nombre": string,
"tipo": Database["public"]['Enums']["tipo_descuento"],
"valor": number
            }
                          SetofOptions: {
        from: "*"
        to: "descuentos"
        isOneToOne: true
        isSetofReturn: false
      } },
"fijar_servicios_impuesto":
{ Args: { "p_impuesto_id": number,"p_servicio_ids": (number)[],"p_todos": boolean }; Returns: {
              "activo": boolean,
"actualizado_en": string,
"creado_en": string,
"id": number,
"medios": (Database["public"]['Enums']["medio_pago"])[],
"nombre": string,
"tipo": Database["public"]['Enums']["tipo_impuesto"],
"todos_servicios": boolean,
"valor": number
            }
                          SetofOptions: {
        from: "*"
        to: "impuestos"
        isOneToOne: true
        isSetofReturn: false
      } },
"fijar_ventas_factura_a":
{ Args: { "p_factura_id": number,"p_venta_ids": (number)[] }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"marcar_alertas_leidas":
{ Args: { "p_ids"?: (number)[] }; Returns: number
                           },
"marcar_factura_a_depositada":
{ Args: { "p_comprobante_path"?: string,"p_factura_id": number,"p_nota"?: string }; Returns: {
              "archivo_path": string | null,
"comprobante_path": string | null,
"creada_en": string,
"creada_por": string,
"depositada_en": string | null,
"depositada_por": string | null,
"deposito_nota": string | null,
"emision_ambiente": string | null,
"emision_cae": string | null,
"emision_id": number | null,
"empresa_id": number,
"fecha": string,
"id": number,
"nota": string | null,
"numero": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "facturas_a"
        isOneToOne: true
        isSetofReturn: false
      } },
"movimiento_efectivo":
{ Args: { "p_monto": number,"p_nota": string,"p_tipo": Database["public"]['Enums']["tipo_mov_efectivo"] }; Returns: {
              "creado_en": string,
"gasto_id": number | null,
"id": number,
"monto": number,
"nota": string | null,
"saldo_resultante": number,
"socio_id": number | null,
"tipo": Database["public"]['Enums']["tipo_mov_efectivo"],
"traspaso_id": number | null,
"turno_id": number | null,
"usuario_id": string | null,
"venta_id": number | null
            }
                          SetofOptions: {
        from: "*"
        to: "movimientos_efectivo"
        isOneToOne: true
        isSetofReturn: false
      } },
"movimiento_fondos":
{ Args: { "p_cuenta": Database["public"]['Enums']["cuenta_fondos"],"p_monto": number,"p_nota": string,"p_socio_id"?: number,"p_tipo": Database["public"]['Enums']["tipo_mov_fondos"] }; Returns: {
              "caja_id": number | null,
"caja_nombre": string | null,
"clave": string | null,
"compra_id": number | null,
"cuenta": Database["public"]['Enums']["cuenta_fondos"] | null,
"descripcion": string | null,
"empresa_id": number | null,
"factura_a_id": number | null,
"fecha": string | null,
"fecha_local": string | null,
"gasto_id": number | null,
"monto": number | null,
"movimiento_id": number | null,
"nota": string | null,
"origen": string | null,
"pago_mixto": boolean | null,
"sentido": string | null,
"socio_id": number | null,
"socio_nombre": string | null,
"tipo": string | null,
"traspaso_id": number | null,
"turno_id": number | null,
"usuario_id": string | null,
"usuario_nombre": string | null,
"venta_id": number | null,
"venta_pasada": boolean | null
            }
                          SetofOptions: {
        from: "*"
        to: "v_movimientos_fondos"
        isOneToOne: true
        isSetofReturn: false
      } },
"nombre_empresa":
{ Args: { "p_empresa_id": number }; Returns: string
                           },
"nombre_usuario":
{ Args: { "p_usuario_id": string }; Returns: string
                           },
"registrar_compra_certificado":
{ Args: { "p_certificado_id": number,"p_costo_unidad": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_proveedor"?: string,"p_unidades": number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"certificado_id": number,
"costo_hoja": number,
"costo_total": number,
"costo_unidad": number,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"gasto_id": number,
"hojas": number,
"id": number,
"proveedor": string | null,
"reemplazada_por": number | null,
"unidades": number,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "compras_certificado"
        isOneToOne: true
        isSetofReturn: false
      } },
"registrar_gasto":
{ Args: { "p_categoria_id": number,"p_fuente": Database["public"]['Enums']["fuente_fondos"],"p_monto": number,"p_nota": string,"p_turno_id"?: number }; Returns: {
              "anulado": boolean,
"anulado_en": string | null,
"anulado_motivo": string | null,
"anulado_por": string | null,
"anulado_tras_cierre": boolean,
"caja_id": number | null,
"categoria_id": number,
"corrige_a": number | null,
"creado_en": string,
"fuente": Database["public"]['Enums']["fuente_fondos"],
"id": number,
"monto": number,
"nota": string,
"reemplazado_por": number | null,
"turno_id": number | null,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "gastos"
        isOneToOne: true
        isSetofReturn: false
      } },
"registrar_venta":
{ Args: { "p_cliente_transferencia"?: Database["public"]['Enums']["cliente_transferencia"],"p_condicional"?: boolean,"p_condicional_mitad"?: boolean,"p_descuento_id"?: number,"p_empresa_id"?: number,"p_medio_pago"?: Database["public"]['Enums']["medio_pago"],"p_pagos"?: Json,"p_patente"?: string,"p_precio_esperado"?: number,"p_servicio_id": number,"p_transferencia_pagada"?: boolean,"p_turno_id": number,"p_vuelta_vencida"?: number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"anulada_tras_cierre": boolean,
"caja_id": number,
"cargada_en": string | null,
"categoria_id": number,
"certificado_id": number | null,
"cliente_transferencia": Database["public"]['Enums']["cliente_transferencia"] | null,
"cobrada_en": string | null,
"cobrada_por": string | null,
"cobro_factura_a_id": number | null,
"condicional_saldo": number | null,
"condicional_servicio_id": number | null,
"condicional_vence": string | null,
"condicional_vencida_de": number | null,
"costo_certificado": number,
"creado_en": string,
"descuento_id": number | null,
"descuento_nombre": string | null,
"descuento_tipo": Database["public"]['Enums']["tipo_descuento"] | null,
"descuento_valor": number | null,
"empresa_id": number | null,
"factura_a_id": number | null,
"factura_cae": string | null,
"factura_cae_vto": string | null,
"factura_cliente_id": number | null,
"factura_emision_id": number | null,
"factura_fecha": string | null,
"factura_iva": number | null,
"factura_neto": number | null,
"factura_numero": number | null,
"factura_pto_vta": number | null,
"factura_tipo": number | null,
"facturado_at": string | null,
"id": number,
"medio_pago": Database["public"]['Enums']["medio_pago"] | null,
"monto_descuento": number,
"nc_at": string | null,
"nc_cae": string | null,
"nc_cae_vto": string | null,
"nc_emision_id": number | null,
"nc_fecha": string | null,
"nc_iva": number | null,
"nc_neto": number | null,
"nc_numero": number | null,
"nc_pto_vta": number | null,
"nc_tipo": number | null,
"patente": string | null,
"precio": number,
"precio_lista": number,
"servicio_id": number,
"servicio_nombre": string,
"sin_stock": boolean,
"turno_id": number | null,
"usuario_id": string,
"vuelta_de": number | null,
"vuelta_fuera_de_plazo": boolean
            }
                          SetofOptions: {
        from: "*"
        to: "ventas"
        isOneToOne: true
        isSetofReturn: false
      } },
"registrar_venta_pasada":
{ Args: { "p_caja_id": number,"p_fecha": string,"p_hora": string,"p_medio_pago": Database["public"]['Enums']["medio_pago"],"p_patente"?: string,"p_precio": number,"p_servicio_id": number }; Returns: {
              "anulada": boolean,
"anulada_en": string | null,
"anulada_motivo": string | null,
"anulada_por": string | null,
"anulada_tras_cierre": boolean,
"caja_id": number,
"cargada_en": string | null,
"categoria_id": number,
"certificado_id": number | null,
"cliente_transferencia": Database["public"]['Enums']["cliente_transferencia"] | null,
"cobrada_en": string | null,
"cobrada_por": string | null,
"cobro_factura_a_id": number | null,
"condicional_saldo": number | null,
"condicional_servicio_id": number | null,
"condicional_vence": string | null,
"condicional_vencida_de": number | null,
"costo_certificado": number,
"creado_en": string,
"descuento_id": number | null,
"descuento_nombre": string | null,
"descuento_tipo": Database["public"]['Enums']["tipo_descuento"] | null,
"descuento_valor": number | null,
"empresa_id": number | null,
"factura_a_id": number | null,
"factura_cae": string | null,
"factura_cae_vto": string | null,
"factura_cliente_id": number | null,
"factura_emision_id": number | null,
"factura_fecha": string | null,
"factura_iva": number | null,
"factura_neto": number | null,
"factura_numero": number | null,
"factura_pto_vta": number | null,
"factura_tipo": number | null,
"facturado_at": string | null,
"id": number,
"medio_pago": Database["public"]['Enums']["medio_pago"] | null,
"monto_descuento": number,
"nc_at": string | null,
"nc_cae": string | null,
"nc_cae_vto": string | null,
"nc_emision_id": number | null,
"nc_fecha": string | null,
"nc_iva": number | null,
"nc_neto": number | null,
"nc_numero": number | null,
"nc_pto_vta": number | null,
"nc_tipo": number | null,
"patente": string | null,
"precio": number,
"precio_lista": number,
"servicio_id": number,
"servicio_nombre": string,
"sin_stock": boolean,
"turno_id": number | null,
"usuario_id": string,
"vuelta_de": number | null,
"vuelta_fuera_de_plazo": boolean
            }
                          SetofOptions: {
        from: "*"
        to: "ventas"
        isOneToOne: true
        isSetofReturn: false
      } },
"resumen_dashboard":
{ Args: { "p_desde"?: string,"p_hasta"?: string,"p_turno_id"?: number }; Returns: {
              "agrupacion": string,"cantidad": number,"id": number,"nombre": string,"total": number,"total_descontado": number
            }[]
                           },
"resumen_descuentos":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "agrupacion": string,"cantidad_ventas": number,"id": number,"nombre": string,"total_descontado": number
            }[]
                           },
"resumen_diario":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "cantidad_ventas": number,"costo_certificados": number,"fecha": string,"flujo_neto": number,"margen_bruto": number,"total_efectivo": number,"total_gastos": number,"total_qr": number,"total_transferencia": number,"total_transferencia_pendiente": number,"total_ventas": number,"ventas_sin_stock": number
            }[]
                           },
"resumen_empresas":
{ Args: Record<PropertyKey, never>; Returns: {
              "activa": boolean,"cobradas_cantidad": number,"cobradas_total": number,"cuit": string,"empresa_id": number,"pendientes_cantidad": number,"pendientes_total": number,"razon_social": string,"sin_factura_cantidad": number,"ultima_venta": string,"vencidas_cantidad": number
            }[]
                           },
"resumen_fondos":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "cantidad_movimientos": number,"cuenta": Database["public"]['Enums']["cuenta_fondos"],"egresos": number,"ingresos": number,"neto": number,"saldo": number,"socio_activo": boolean,"socio_id": number,"socio_nombre": string
            }[]
                           },
"resumen_gastos":
{ Args: { "p_desde"?: string,"p_hasta"?: string,"p_turno_id"?: number }; Returns: {
              "agrupacion": string,"cantidad": number,"id": number,"nombre": string,"total": number
            }[]
                           },
"resumen_gastos_socios":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "cantidad": number,"socio_id": number,"socio_nombre": string,"total": number,"total_efectivo": number,"total_transferencia": number
            }[]
                           },
"resumen_impuestos":
{ Args: { "p_desde"?: string,"p_hasta"?: string,"p_turno_id"?: number }; Returns: {
              "agrupacion": string,"cantidad_ventas": number,"id": number,"nombre": string,"total": number,"total_efectivo": number,"total_qr": number,"total_transferencia": number
            }[]
                           },
"resumen_turnos":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "cantidad_turnos": number,"gastos_total": number,"neto": number,"turnos_abiertos": number,"ventas_cantidad": number,"ventas_efectivo": number,"ventas_qr": number,"ventas_total": number,"ventas_transferencia": number,"ventas_transferencia_pendiente": number
            }[]
                           },
"resumen_ventas_de_turno":
{ Args: { "p_turno_id": number }; Returns: {
              "anuladas_cantidad": number,"anuladas_total": number,"realizadas_cantidad": number,"realizadas_total": number
            }[]
                           },
"resumen_ventas_mixtas":
{ Args: { "p_desde"?: string,"p_hasta"?: string }; Returns: {
              "cantidad_ventas": number,"incluido_en_cuentas": boolean,"total": number,"total_efectivo": number,"total_qr": number
            }[]
                           },
"rol_actual":
{ Args: Record<PropertyKey, never>; Returns: Database["public"]['Enums']["rol_usuario"]
                           },
"stock_certificados_valorizado":
{ Args: Record<PropertyKey, never>; Returns: {
              "activo": boolean,"aplica_a": string,"categoria_ids": (number)[],"condicional": boolean,"costo_promedio": number,"costo_unidad": number,"dias_vuelta": number,"hojas_por_unidad": number,"id": number,"nombre": string,"semaforo": string,"servicio_ids": (number)[],"stock_hojas": number,"stock_minimo": number,"todos_servicios": boolean,"unidad_compra": Database["public"]['Enums']["unidad_compra"],"valor_stock": number
            }[]
                           },
"transferencias_de_turno":
{ Args: { "p_turno_id": number }; Returns: {
              "cliente": Database["public"]['Enums']["cliente_transferencia"],"cobradas_cantidad": number,"cobradas_total": number,"empresa_id": number,"empresa_razon_social": string,"pendientes_cantidad": number,"pendientes_total": number
            }[]
                           },
"traspaso_fondos":
{ Args: { "p_cuenta": Database["public"]['Enums']["cuenta_fondos"],"p_desde_socio_id"?: number,"p_hacia_socio_id"?: number,"p_monto": number,"p_nota": string }; Returns: {
              "creado_en": string,
"cuenta": Database["public"]['Enums']["cuenta_fondos"],
"desde_socio_id": number | null,
"hacia_socio_id": number | null,
"id": number,
"monto": number,
"nota": string,
"usuario_id": string
            }
                          SetofOptions: {
        from: "*"
        to: "traspasos_fondos"
        isOneToOne: true
        isSetofReturn: false
      } },
"turno_abierto":
{ Args: { "p_turno_id": number }; Returns: boolean
                           },
"turnos_abiertos":
{ Args: Record<PropertyKey, never>; Returns: {
              "abierto_en": string,"caja_id": number,"caja_nombre": string,"id": number
            }[]
                           },
"ventas_anteriores_de_patente":
{ Args: { "p_patente": string }; Returns: {
              "certificado_nombre": string,"condicional": boolean,"fecha": string,"servicio_nombre": string,"venta_id": number,"vuelta": boolean
            }[]
                           },
"ventas_empresa_vencidas":
{ Args: Record<PropertyKey, never>; Returns: {
              "creado_en": string,"dias": number,"empresa_id": number,"empresa_razon_social": string,"factura_a_id": number,"fecha": string,"patente": string,"precio": number,"servicio_nombre": string,"venta_id": number
            }[]
                           },
"ventas_por_dia":
{ Args: { "p_desde": string,"p_hasta": string }; Returns: {
              "cantidad": number,"fecha": string,"total": number
            }[]
                           },
"ventas_por_patente":
{ Args: { "p_patente": string }; Returns: {
              "anulada": boolean,"caja_nombre": string,"categoria_nombre": string,"certificado_nombre": string,"cliente_transferencia": string,"cobrada_en": string,"condicional_saldo": number,"condicional_servicio": string,"condicional_vence": string,"creado_en": string,"empresa_razon_social": string,"id": number,"medio": string,"patente": string,"precio": number,"servicio_nombre": string,"sin_stock": boolean,"usuario_nombre": string,"venta_pasada": boolean,"vuelta_de": number,"vuelta_venta_id": number
            }[]
                           },
"ventas_transferencia_de_turno":
{ Args: { "p_turno_id": number }; Returns: {
              "anulada": boolean,"anulada_en": string,"cliente": Database["public"]['Enums']["cliente_transferencia"],"cobrada_en": string,"cobrada_por": string,"cobrada_por_nombre": string,"creado_en": string,"empresa_id": number,"empresa_razon_social": string,"factura_a_id": number,"factura_depositada": boolean,"factura_numero": string,"id": number,"patente": string,"pendiente": boolean,"precio": number,"servicio_nombre": string,"usuario_id": string,"usuario_nombre": string
            }[]
                           }
          }
          Enums: {
            "cliente_transferencia": "consumidor_final"|"empresa","cuenta_fondos": "efectivo"|"transferencia","fuente_fondos": "efectivo"|"transferencia","medio_pago": "efectivo"|"qr"|"transferencia","rol_usuario": "admin"|"cajero","tipo_alerta": "venta_sin_stock"|"stock_bajo","tipo_descuento": "porcentaje"|"monto_fijo","tipo_impuesto": "porcentaje"|"monto_fijo","tipo_mov_certificado": "compra"|"venta"|"ajuste"|"anulacion_compra"|"revaluacion","tipo_mov_efectivo": "fondo_inicial"|"ingreso"|"retiro"|"venta"|"anulacion_venta"|"gasto"|"anulacion_gasto"|"apertura_turno"|"cierre_turno"|"faltante_cierre"|"sobrante_cierre","tipo_mov_fondos": "fondo_inicial"|"ingreso"|"retiro","unidad_compra": "caja"|"libreta"|"unidad"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "cliente_transferencia": ["consumidor_final", "empresa"],"cuenta_fondos": ["efectivo", "transferencia"],"fuente_fondos": ["efectivo", "transferencia"],"medio_pago": ["efectivo", "qr", "transferencia"],"rol_usuario": ["admin", "cajero"],"tipo_alerta": ["venta_sin_stock", "stock_bajo"],"tipo_descuento": ["porcentaje", "monto_fijo"],"tipo_impuesto": ["porcentaje", "monto_fijo"],"tipo_mov_certificado": ["compra", "venta", "ajuste", "anulacion_compra", "revaluacion"],"tipo_mov_efectivo": ["fondo_inicial", "ingreso", "retiro", "venta", "anulacion_venta", "gasto", "anulacion_gasto", "apertura_turno", "cierre_turno", "faltante_cierre", "sobrante_cierre"],"tipo_mov_fondos": ["fondo_inicial", "ingreso", "retiro"],"unidad_compra": ["caja", "libreta", "unidad"]
          }
        }
} as const
