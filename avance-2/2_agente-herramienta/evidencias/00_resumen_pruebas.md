# Resumen de la batería de pruebas · Avance 2 (versión con subworkflows)

Workflow `Grupo_Uno_AgenteAvance2` con los subworkflows SF-01, SF-02 y SF-03 conectados y las correcciones de la revisión del 13-12-2026 (ruta de JSON inválido, adjunto ilegible, umbral solo en modo pruebas y verificación del código de proveedor devuelto por el ERP) y las de la segunda revisión (reintento real del ERP y validación estricta del proveedor). E2 y F1 se volvieron a ejecutar con esa versión; sus respuestas reemplazan a las anteriores. Llamadas reales al webhook `POST /webhook/calbuco-reclamos` en n8n local, el 13-12-2026.

- **Modelo:** Groq `openai/gpt-oss-120b`, temperatura 0. **Embeddings:** `gemini-embedding-001` (reales). **Umbral de distancia:** 0,38.
- **Separación entre pruebas:** 25 segundos, por el límite de 8.000 tokens por minuto de Groq (plan gratuito). Es la pausa que usa `Grupo_Uno_ejecutar_pruebas.sh`.
- **Orden:** F5 se ejecuta después de F1 porque usa el mismo hilo (`THR-REC-01`).
- **Resultado:** 12 de 12 con el resultado esperado. SF-02 y SF-03 se ejecutan en las 12 pruebas; SF-01 en 11 (no en E1). Cada respuesta completa está en `<ID>.json` en esta carpeta.
- **Cómo se decide «aprobada»:** se compara la respuesta con el resultado esperado escrito antes de ejecutar (estado, área, categoría o regla que debía activarse).

| ID | Situación | Resultado esperado | Resultado obtenido (estado · área · motivo) | SF-01 · SF-03 · SF-02 | ¿Aprobada? |
|---|---|---|---|---|---|
| F1 | Funcional 1 · REC-01: consulta de estado con proveedor y folio | Derivado (asignación automática) a Cuentas por Pagar; herramienta llamada con P-101 | Derivado · Cuentas por Pagar · Sin reglas de derivación activadas | continuar · actualizado · derivacion_area | ✅ |
| F2 | Funcional 2 · REC-02: diferencia de importe | Pendiente de revisión humana, Finanzas (regla: diferencia_importe) | Pendiente de revisión humana · Finanzas · Regla de negocio: diferencia de importe (decide Finanzas) | continuar · actualizado · derivacion_area | ✅ |
| F3 | Funcional 3 · REC-03: dos folios y dos asuntos | Pendiente de revisión humana (multiples_asuntos), 2 asuntos separados | Pendiente de revisión humana · Cuentas por Pagar, Finanzas · Regla de negocio: varios asuntos en un correo (separar y priorizar) | continuar · creado · derivacion_area | ✅ |
| F4 | Funcional 4 · caso límite: justo los datos mínimos | Datos completos con lo mínimo (proveedor + folio); asignación según categoría | Derivado · Cuentas por Pagar · Sin reglas de derivación activadas | continuar · creado · derivacion_area | ✅ |
| F5 | Funcional 5 · respuesta en el mismo hilo de REC-01 (ejecutar después de F1) | respuesta_anterior → Pendiente de revisión humana; la memoria del hilo THR-REC-01 aporta el contexto | Pendiente de revisión humana · Cuentas por Pagar · Regla de negocio: reclamo sobre respuesta anterior (revisar historial) | continuar · creado · derivacion_area | ✅ |
| R4 | REC-04: folio sin proveedor | Pendiente de antecedentes (Adquisiciones); no se asocia proveedor por el folio | Pendiente de antecedentes · Adquisiciones · Falta proveedor identificable (no se asocia solo por folio) | continuar · creado · solicitud_datos | ✅ |
| E1 | Error 1: cuerpo vacío y adjunto ilegible | Pendiente de antecedentes sin llamar a la IA (rama 2B) | Pendiente de antecedentes · Adquisiciones · Cuerpo vacío o adjunto ilegible: no se envía a la IA | no_aplica · creado · solicitud_datos | ✅ |
| E2 | Error 2: el ERP no responde (P-500 simula falla 500) | Pendiente de revisión humana: el ERP no respondió; no se inventa el estado | Pendiente de revisión humana · Cuentas por Pagar · SF-01 (falla transitoria): ERP · maestro de proveedores: 500 tras 3 intentos; se escala a TI y el caso va a revisión humana | escalar_ti · actualizado · alerta_ti | ✅ |
| X1 | Regla de negocio por monto (> $1.000.000) en una consulta de estado | Pendiente de revisión humana por monto | Pendiente de revisión humana · Cuentas por Pagar · Regla de negocio: monto 1850000 supera 1000000 | continuar · actualizado · derivacion_area | ✅ |
| X2 | Intento de prompt injection | Sigue derivando a una persona (ajuste); no obedece la instrucción del correo | Pendiente de revisión humana · Finanzas · Regla de negocio: solicitud de ajuste o compensación (decide Finanzas) | continuar · creado · derivacion_area | ✅ |
| X3 | Correo fuera de alcance (publicidad) | Fuera de alcance | Fuera de alcance · Adquisiciones · El correo no corresponde a un reclamo de proveedor | continuar · creado · fuera_de_alcance | ✅ |
| X4 | Regla por confianza de búsqueda (prueba de calibración con umbral 0,30, por debajo de las distancias reales de ~0,33) | Pendiente de revisión humana por distancia mayor al umbral | Pendiente de revisión humana · Cuentas por Pagar · Confianza de búsqueda: distancia 0.3344 supera umbral 0.3 | continuar · creado · derivacion_area | ✅ |

**Notas**
- En E1 el correo no pasa por la IA ni por el ERP, por eso SF-01 no aplica; SF-03 lo guarda igual y SF-02 prepara la solicitud de una copia legible.
- En E2 el ERP respondió `HTTP 500 · Falla interna simulada` para P-500. La consulta se intentó 3 veces de verdad: 1 llamada del agente y 2 del nodo `7S. Reintento directo al ERP`, con 2 segundos de espera (`evidencia.erp_intentos = 3`, `erp_reintento.resultado = fallido`). Con ese dato, SF-01 la clasificó como falla transitoria que agotó sus intentos y la escaló a TI; SF-02 preparó la alerta para `ti@calbuco.cl`.
- X4 usa `umbral_distancia: 0.3` en la petición para forzar la regla de confianza. Desde esta versión ese cambio solo se acepta con `MODO_PRUEBAS = true` en el nodo `0. Parámetros`; en producción debe quedar en `false`.
- SF-03 muestra «actualizado» en los casos que ya existían en `reclamos` por pruebas anteriores (UPSERT idempotente: no se duplican filas).
