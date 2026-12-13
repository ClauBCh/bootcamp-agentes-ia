# Evidencia · Subworkflows SF-01, SF-02 y SF-03 conectados al agente

Ejecuciones reales del workflow `Grupo_Uno_AgenteAvance2` en n8n local, 13-12-2026, llamadas al webhook `POST /webhook/calbuco-reclamos` con los correos F2 y E2 de la batería (`Grupo_Uno_bateria_pruebas.json`). Las tres llamadas a subworkflows aparecen en los nodos ejecutados de cada ejecución.

## F2 · Diferencia de importe (ejecución 325)

**Nodos ejecutados:** Webhook → 0 → 1 → 2 → 3 → 4 → 5 → 6. AI Agent (Groq + `consultar_proveedor_erp`) → 7 → **7B. SF-01** → 7C → 8 → 9 → 10 → 11A → 12 → **12B. SF-03** → **12C. SF-02** → 12D → 13.

**Resultado:** Pendiente de revisión humana · Finanzas · «Regla de negocio: diferencia de importe (decide Finanzas)». ERP: P-101 vigente (Ferretería Andes).

```json
"subworkflows": {
  "sf01_errores_http": { "codigo_http": 200, "accion": "continuar", "estado_resultante": "ok",
                         "motivo_registrado": "ERP · maestro de proveedores: respuesta 200", "categoria_falla": "sin falla" },
  "sf03_persistencia": { "reclamo_id": "MSG-F2", "operacion": "creado", "timestamp": "2026-12-13T19:09:39.332Z" },
  "sf02_notificacion": { "enviado": false, "modo": "simulado", "tipo_alerta": "derivacion_area", "thread_id": "THR-REC-02",
                         "message_id": "SIM-1797188979454", "timestamp": "2026-12-13T19:09:39.454Z",
                         "vista_previa": { "para": "facturacion@p101.cl", "asunto": "Re: Diferencia en factura F-911 · caso MSG-F2",
                                           "cuerpo": "Su solicitud fue registrada y derivada al área responsable para su revisión. Esta confirmación no implica que el reclamo haya sido aprobado o resuelto.\n\nAdquisiciones · Distribuidora Calbuco" } }
}
```

## E2 · ERP con falla interna (ejecución 329)

**Nodos ejecutados:** los mismos 23 nodos que F2. Desde la segunda revisión, entre 7 y 7B se agregan **7R → 7S. Reintento directo al ERP → 7T** (ejecuciones 380 y 396): la consulta se repite 2 veces con 2 segundos de espera antes de pasar a SF-01, que recibe `intento = 3` como dato real.

**Resultado:** el ERP respondió `HTTP 500 · Falla interna simulada` para P-500. SF-01 lo clasificó como **falla transitoria** que agotó sus intentos y decidió **escalar a TI**; esa decisión activó la derivación a una persona (condición nueva del nodo 10). SF-03 guardó el caso y SF-02 preparó la alerta para TI.

```json
"motivo_derivacion": "SF-01 (falla transitoria): ERP · maestro de proveedores: 500 tras 3 intentos; se escala a TI y el caso va a revisión humana",
"subworkflows": {
  "sf01_errores_http": { "codigo_http": 500, "accion": "escalar_ti", "estado_resultante": "Contingencia",
                         "motivo_registrado": "ERP · maestro de proveedores: 500 tras 3 intentos; se escala a TI y el caso va a revisión humana",
                         "categoria_falla": "falla transitoria" },
  "sf03_persistencia": { "reclamo_id": "MSG-E2", "operacion": "creado", "timestamp": "2026-12-13T19:10:08.970Z" },
  "sf02_notificacion": { "enviado": false, "modo": "simulado", "tipo_alerta": "alerta_ti", "thread_id": "THR-E2",
                         "message_id": "SIM-1797189009017", "timestamp": "2026-12-13T19:10:09.017Z",
                         "vista_previa": { "para": "ti@calbuco.cl", "asunto": "[Alerta TI] Estado de factura F-920 · caso MSG-E2",
                                           "cuerpo": "SF-01: ERP · maestro de proveedores: 500 tras 3 intentos; se escala a TI y el caso va a revisión humana\n\nAlerta automática · Gestión de reclamos Calbuco" } }
}
```

## Comprobación de SF-03 en la base de datos (prueba previa con datos de ejemplo)
El UPSERT se probó en una base PostgreSQL de prueba: la primera llamada **crea** la fila, la segunda con el mismo `caso_id` la **actualiza** (`creado = false`) y, si una persona ya cerró el caso (`estado = 'Cerrado'`), la llamada **no lo sobrescribe** (`sin_cambios`).
