# Arquitectura Lógica Corregida — Distribuidora Calbuco (Caso D)

## 1. Workflow Principal (Orquestación y Reglas de Negocio)
Las decisiones centrales permanecen visibles en el flujo maestro:
1. **`Trigger`**: `Gmail Trigger` / `Webhook` (protegido por token).
2. **`Pre-procesamiento`**: Normalización de campos (`null` para montos ausentes) y filtro de pertinencia (*Fuera de alcance*).
3. **`Recuperación (RAG)`**: Embedding de consulta → búsqueda por similitud en **`PostgreSQL + pgvector`** (tabla `kb_documentos`).
4. **`Gate 1 (IF Confianza RAG)`**: Evalúa distancia vectorial contra umbral calibrado (`Si falla` → invoca `SF-02` para revisión humana).
5. **`Núcleo Inteligente (AI Agent)`**: Conectado a **Groq (`llama-3.3-70b-versatile`)** + **Tool `consultar_erp` (solo lectura)** para validar proveedor y folio.
6. **`Gate 2 (Switch Reglas de Negocio)`**:
   - **Rama 1:** Ajuste económico / Diferencia de importe → `Finanzas` (`HITL obligatorio`, `resolucion_automatica: false`).
   - **Rama 2:** Consulta de estado / Registro → `Cuentas por Pagar`.
   - **Rama 3:** Datos incompletos / Ambiguo → `Adquisiciones`.
7. **`Cierre de Orquestación`**: Invoca **`SF-03`** (guarda en PostgreSQL) e invoca **`SF-02`** (notifica al área y al proveedor).

---

## 2. Subworkflows Reutilizables (Módulos Desacoplados)

### `SF-01`: Manejo de Errores HTTP y Contingencias
- **Contrato de Entrada:** `reclamo_id`, `servicio`, `codigo_http`, `intento`, `mensaje_error`.
- **Contrato de Salida:** `accion` (`reintentar` | `solicitar_datos` | `escalar_ti`), `estado_resultante`, `motivo_registrado`.
- **Justificación:** Evita duplicar lógica de recuperación en cada nodo HTTP y asegura que solo los errores transitorios (`429`, `500/502/503`, `Timeout`) se reintenten hasta 3 veces, mientras que `401/403` alertan inmediatamente a TI y `404` de proveedor/factura solicitan antecedentes.

### `SF-02`: Notificaciones y Escalamiento
- **Contrato de Entrada:** `destinatario`, `tipo_alerta` (`solicitud_datos` | `derivacion_area` | `alerta_ti`), `asunto`, `cuerpo`, `thread_id`.
- **Contrato de Salida:** `enviado` (boolean), `message_id`, `timestamp`.
- **Justificación:** Centraliza la comunicación vía Gmail manteniendo el hilo (`thread_id`) con el proveedor y estandarizando las alertas internas.

### `SF-03`: Persistencia y Trazabilidad en PostgreSQL
- **Contrato de Entrada:** `correo_id`, `thread_id`, `asunto_id`, `proveedor_id`, `folio`, `categoria`, `monto` (`null` si no existe), `estado`, `area_responsable`, `motivo_derivacion`.
- **Contrato de Salida:** `reclamo_id`, `operacion` (`creado` | `actualizado`), `timestamp`.
- **Justificación:** Establece a **PostgreSQL** como única fuente de verdad (eliminando ambigüedad con Google Sheets) y aplica `UPSERT` idempotente para evitar duplicados ante reintentos o recepción repetida de correos.
