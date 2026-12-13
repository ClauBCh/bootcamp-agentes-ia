# Avance 2: Grupo Uno

## Mi agente
Clasifica los correos de reclamo que los proveedores envían a Adquisiciones de Calbuco (Caso D). Verifica al proveedor en el ERP, consulta las políticas del caso en una base vectorial y propone el área responsable. Las decisiones financieras, de identificación dudosa o de varios asuntos se derivan a una persona.

**Modelo:** Groq `openai/gpt-oss-120b`, temperatura 0. **Embeddings:** `gemini-embedding-001` de la API de Gemini, con clave propia (3072 dimensiones). La primera versión usó el simulador del laboratorio. **Base vectorial:** pgvector.
**Resultado de las pruebas:** 12 de 12 con el resultado esperado, ejecutadas el 13-12-2026 con embeddings reales (`2_agente-herramienta/evidencias/00_resumen_pruebas.md`).

## Contenido de la entrega
1. **Registro de iteraciones**: `1_registro-iteraciones/Grupo_Uno_registro-iteraciones.md`. La versión más reciente es la **V3**, que combina descomposición de tareas y few-shot con contexto RAG. V1 y V2 se ejecutaron de nuevo el 13-12-2026 con los mismos correos de prueba, y su efecto quedó comprobado con evidencia en `1_registro-iteraciones/evidencias/`. El efecto de los embeddings reales sobre la búsqueda también quedó comprobado (ver `3_base-conocimiento`).
2. **Agente con herramienta**: `Grupo_Uno_AgenteAvance2.json`, en la raíz. La herramienta `consultar_proveedor_erp` invoca `GET /api/v1/proveedores/{codigo}` del ERP simulado del laboratorio (`api-lab`), con la credencial `Lab API Key (X-API-Key)`. Las evidencias están en `2_agente-herramienta/evidencias/`.
3. **Base de conocimiento**: 8 fragmentos escritos a partir de los 4 documentos del Caso D (tipos de reclamos, áreas responsables, protocolo de derivación y alcance de respuestas). Sus vectores son reales, de 3072 dimensiones, generados con `gemini-embedding-001` (API de Gemini). Se guardan en `kb_reclamos_calbuco` (pgvector). Archivos: `3_base-conocimiento/` (SQL de la tabla, consulta de similitud y workflow de carga). Pregunta de ejemplo probada: REC-02, "El total de la factura F-911 no coincide con lo que ustedes registraron".
4. **Derivación a humano**: el nodo `10. IF Derivar a persona` tiene 10 condiciones con combinador OR. Incluye reglas de negocio (monto > $1.000.000, diferencia de importe, ajuste o compensación, varios asuntos, respuesta anterior, proveedor suspendido) y reglas de confianza (distancia de búsqueda sobre el umbral, proveedor inexistente, ERP sin respuesta, salida del modelo no válida). Protege la decisión de aprobar ajustes o compensaciones, que es de Finanzas. Archivos: `4_derivacion-humano/`.

5. **Diseño refinado** (`5_diseno/`): justificación del TO-BE con su diagrama BPMN (`Grupo_Uno_TO-BE_justificacion.pdf`, editable en `Grupo_Uno_TO-BE_corregido.drawio`) y arquitectura lógica corregida del workflow construido, con sus servicios y su autenticación (`Grupo_Uno_Arquitectura_logica_corregida.pdf`).

## Workflow integrado
`Grupo_Uno_AgenteAvance2.json` conecta en un solo flujo, de punta a punta:
1. Webhook `POST /webhook/calbuco-reclamos`.
2. Validación de entrada.
3. Embedding del correo.
4. Búsqueda de similitud en `kb_reclamos_calbuco`.
5. AI Agent (Groq, memoria por hilo y herramienta `consultar_proveedor_erp`).
6. Validación de la salida.
7. IF de pertinencia, datos mínimos y derivación a persona.
8. Respuesta JSON con la evidencia de cada paso.

### Credenciales que hay que crear antes de importar
| Nombre | Tipo | Datos |
|---|---|---|
| `Groq account` | Groq API | Clave propia de Groq (no está en el JSON) |
| `Postgres pgvector (lab_rag)` | Postgres | host `pgvector`, puerto `5432`, base `lab_rag`, usuario `lab`, contraseña de `PGVECTOR_PASSWORD` |
| `Gemini real (AI Studio)` | Header Auth | nombre `x-goog-api-key`, valor: clave propia de Google AI Studio (no está en el JSON) |
| `Lab API Key (X-API-Key)` | Header Auth | nombre `X-API-Key`, valor: clave de `api-lab` del laboratorio |

El JSON no contiene claves; solo los nombres de las credenciales. Para la puesta en marcha paso a paso, ver `INSTALACION.md`.

## Qué no pude completar
- La herramienta consulta el **maestro de proveedores** y no la factura. El laboratorio no tiene una ruta para buscar los folios F-910 a F-913 del caso; la guía de la actividad permite usar una ruta del laboratorio que tenga sentido para el caso, y aquí verifica la identidad y el estado del proveedor que reclama. En la entrega final se reemplaza por una consulta de documentos.
- La **pertinencia** de la búsqueda quedó comprobada solo en parte. Con embeddings reales, los reclamos se separan de un correo ajeno y recuperan fragmentos del tema correcto. Pero el fragmento general KB-01 sale primero en casi todos, y la muestra es pequeña: 8 fragmentos y 12 correos (ver `3_base-conocimiento/Grupo_Uno_base-conocimiento.md`).
- El envío de correos (Gmail) y la persistencia del reclamo en PostgreSQL quedan para el proyecto final. En este avance, el resultado se entrega como respuesta JSON del webhook.
