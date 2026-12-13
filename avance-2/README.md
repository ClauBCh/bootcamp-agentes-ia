# Avance 2: Grupo Uno

## Mi agente
Clasifica los correos de reclamo que los proveedores envían a Adquisiciones de Calbuco (Caso D). Verifica al proveedor en el ERP, consulta las políticas del caso en una base vectorial y propone el área responsable. Las decisiones financieras, de identificación dudosa o de varios asuntos se derivan a una persona.

**Modelo:** Groq `openai/gpt-oss-120b`, temperatura 0. **Embeddings:** `gemini-embedding-001` de la API de Gemini, con clave propia (3072 dimensiones). La primera versión usó el simulador del laboratorio. **Base vectorial:** pgvector.
**Resultado de las pruebas:** 12 de 12 con el resultado esperado, ejecutadas el 13-12-2026 con embeddings reales sobre la versión final, con los subworkflows SF-01, SF-02 y SF-03 conectados. SF-02 y SF-03 se ejecutan en las 12 pruebas; SF-01 en 11, porque E1 (entrada ilegible) no llega a consultar el ERP. E2 y F1 se volvieron a ejecutar tras la segunda revisión, con el reintento real del ERP. Las 12 respuestas completas y el resumen están en `2_agente-herramienta/evidencias/`.

## Contenido de la entrega
1. **Registro de iteraciones**: `1_registro-iteraciones/Grupo_Uno_registro-iteraciones.md`. La versión más reciente es la **V3**, que combina descomposición de tareas y few-shot con contexto RAG. V1 y V2 se ejecutaron de nuevo el 13-12-2026 con los mismos correos de prueba, y su efecto quedó comprobado con evidencia en `1_registro-iteraciones/evidencias/`. El efecto de los embeddings reales sobre la búsqueda también quedó comprobado (ver `3_base-conocimiento`).
2. **Agente con herramienta**: `Grupo_Uno_AgenteAvance2.json`, en la raíz. La herramienta `consultar_proveedor_erp` invoca `GET /api/v1/proveedores/{codigo}` del ERP simulado del laboratorio (`api-lab`), con la credencial `Lab API Key (X-API-Key)`. Las evidencias están en `2_agente-herramienta/evidencias/`.
3. **Base de conocimiento**: 8 fragmentos escritos a partir de los 4 documentos del Caso D (tipos de reclamos, áreas responsables, protocolo de derivación y alcance de respuestas). Sus vectores son reales, de 3072 dimensiones, generados con `gemini-embedding-001` (API de Gemini). Se guardan en `kb_reclamos_calbuco` (pgvector). Archivos: `3_base-conocimiento/` (SQL de la tabla, consulta de similitud y workflow de carga). Pregunta de ejemplo probada: REC-02, "El total de la factura F-911 no coincide con lo que ustedes registraron".
4. **Derivación a humano**: el nodo `10. IF Derivar a persona` tiene 11 condiciones con combinador OR. Incluye reglas de negocio (monto > $1.000.000, diferencia de importe, ajuste o compensación, varios asuntos, respuesta anterior, proveedor suspendido) y reglas de confianza (distancia de búsqueda sobre el umbral, proveedor inexistente, ERP sin respuesta, salida del modelo no válida y la acción de SF-01 distinta de «continuar»). Protege la decisión de aprobar ajustes o compensaciones, que es de Finanzas. Archivos: `4_derivacion-humano/`.

5. **Diseño refinado** (`5_diseno/`): justificación del TO-BE con su diagrama BPMN (`Grupo_Uno_TO-BE_justificacion.pdf`, editable en `Grupo_Uno_TO-BE_corregido.drawio`) y arquitectura lógica corregida del workflow construido, con sus servicios y su autenticación (`Grupo_Uno_Arquitectura_logica_corregida.pdf`).
6. **Subworkflows** (`6_subworkflows/`): los tres módulos reutilizables definidos en la arquitectura del Avance 1, construidos con su contrato de entrada y salida y llamados desde el agente con *Execute Workflow*:
   - `Grupo_Uno_SF01_ErroresHTTP.json` · **SF-01, manejo de errores HTTP.** Recibe `reclamo_id, servicio, codigo_http, intento, mensaje_error` y devuelve `accion, estado_resultante, motivo_registrado`. Solo 429/5xx/timeout se reintentan, hasta 3 intentos reales: si la consulta del agente falla por una de esas causas, el nodo `7S. Reintento directo al ERP` repite la consulta 2 veces más, con 2 segundos de espera, y SF-01 recibe el número real de intentos (`erp_intentos`); 401/403 alertan a TI; 404 pide antecedentes; 400 va a revisión manual.
   - `Grupo_Uno_SF02_Notificaciones.json` · **SF-02, notificaciones y escalamiento.** Recibe `destinatario, tipo_alerta, asunto, cuerpo, thread_id` y devuelve `enviado, message_id, timestamp`. En este avance arma y valida el mensaje en **modo simulado** (no lo envía).
   - `Grupo_Uno_SF03_Persistencia.json` · **SF-03, persistencia y trazabilidad.** Guarda el caso en la tabla `reclamos` de PostgreSQL con un UPSERT idempotente por id del correo (`Grupo_Uno_tabla_reclamos.sql`) y devuelve `reclamo_id, operacion, timestamp`. Un caso cerrado por una persona no se sobrescribe.

### Correcciones tras la revisión del grupo (13-12-2026)
- Si el modelo devuelve un JSON inválido, el caso ya no se confunde con «faltan datos»: pasa a la derivación humana con el motivo «Salida del modelo no válida».
- Un adjunto ilegible detiene la entrada antes de la IA aunque el correo tenga texto.
- El umbral de distancia solo puede cambiarse desde la petición con `MODO_PRUEBAS = true` (nodo `0. Parámetros`); en producción va en `false`.
- Se comprueba que el código de proveedor que devuelve el ERP sea el mismo del correo; si no coincide, o si el ERP responde sin código, el caso va a revisión humana por identificación dudosa.
- El script de pruebas espera 25 segundos entre correos (límite de tokens de Groq).

### Ajustes finales para la revisión (13-12-2026)
- **La batería se puede repetir.** El script agrega a cada `thread_id` la hora de la corrida, así la memoria por hilo parte vacía en cada ejecución (F1 y F5 siguen compartiendo hilo). La prueba rápida del nodo `Caso de prueba (REC-01)` también usa un hilo nuevo cada vez.
- **El script ya no sobrescribe las evidencias.** Cada corrida se guarda en `2_agente-herramienta/evidencias/corrida_<fecha-hora>/` y genera su propio resumen, que marca automáticamente cada prueba como aprobada o no según la `verificacion` escrita en la batería. El resumen original de la entrega (`00_resumen_pruebas.md`) y las 12 respuestas se conservan sin cambios. Antes del cambio se comprobó el criterio automático contra esas 12 respuestas: marca las 12 como aprobadas, igual que el resumen original.
- **Reintento ante el límite de Groq.** El nodo `6. AI Agent reclamos` reintenta hasta 5 veces, con 5 segundos de espera, si Groq responde 429 (*rate limit*, 8.000 tokens por minuto en el plan gratuito).
- **Entrada por Gmail preparada, no activa.** Se agregó el nodo `Gmail Trigger (proyecto final)`, desactivado y sin credencial, con una nota que explica que se activa en la entrega final.

### Segunda revisión (13-12-2026)
- **Reintentos reales del ERP.** Antes, SF-01 recibía `intento = 3` fijo y el motivo decía «500 tras 3 intentos» sin que la consulta se repitiera. Ahora, ante una falla transitoria (`7R. IF ¿Falla transitoria del ERP?`), el nodo `7S. Reintento directo al ERP` reintenta 2 veces con 2 segundos de espera y `7T. Resultado del reintento` entrega a SF-01 el número real de intentos. En las ejecuciones 380 y 396 (E2) el nodo 7S tardó 2.122 y 2.164 ms, lo que corresponde a sus dos intentos con la espera entre ellos; si el ERP responde en el reintento, el caso sigue su curso normal.
- **Validación estricta del proveedor.** Si el ERP responde, debe devolver el mismo código del correo; una respuesta sin código ya no se da por buena.
- **Precisión sobre las pruebas.** SF-01 se ejecuta en 11 de las 12 pruebas: E1 no consulta el ERP.

## Workflow integrado
`Grupo_Uno_AgenteAvance2.json` conecta en un solo flujo, de punta a punta:
1. Webhook `POST /webhook/calbuco-reclamos`. Al lado hay un nodo **Gmail Trigger desactivado** y sin credencial, que marca dónde entrará el correo real en el proyecto final; en este avance no se ejecuta.
2. Validación de entrada.
3. Embedding del correo.
4. Búsqueda de similitud en `kb_reclamos_calbuco`.
5. AI Agent (Groq, memoria por hilo y herramienta `consultar_proveedor_erp`).
6. Validación de la salida y, si el ERP tuvo una falla transitoria, reintento directo (2 intentos más, con espera).
7. **SF-01**: clasificación de la respuesta del ERP (su acción es una condición más de la derivación).
8. IF de pertinencia, datos mínimos y derivación a persona.
9. **SF-03**: registro del caso en `reclamos`.
10. **SF-02**: notificación al proveedor, al área o a TI (simulada).
11. Respuesta JSON con la evidencia de cada paso y de cada subworkflow.

### Credenciales que hay que crear antes de importar
| Nombre | Tipo | Datos |
|---|---|---|
| `Groq account` | Groq API | Clave propia de Groq (no está en el JSON) |
| `Postgres pgvector (lab_rag)` | Postgres | host `pgvector`, puerto `5432`, base `lab_rag`, usuario `lab`, contraseña de `PGVECTOR_PASSWORD` |
| `Gemini real (AI Studio)` | Header Auth | nombre `x-goog-api-key`, valor: clave propia de Google AI Studio (no está en el JSON) |
| `Lab API Key (X-API-Key)` | Header Auth | nombre `X-API-Key`, valor: clave de `api-lab` del laboratorio |

El JSON no contiene claves; solo los nombres de las credenciales. Los ID de los tres subworkflows se pegan una vez en el nodo `0. Parámetros` (`SF01_ID`, `SF02_ID`, `SF03_ID`). Para la puesta en marcha paso a paso, ver `INSTALACION.md`.

## Qué no pude completar
- La herramienta consulta el **maestro de proveedores** y no la factura. El laboratorio no tiene una ruta para buscar los folios F-910 a F-913 del caso; la guía de la actividad permite usar una ruta del laboratorio que tenga sentido para el caso, y aquí verifica la identidad y el estado del proveedor que reclama. En la entrega final se reemplaza por una consulta de documentos.
- La **pertinencia** de la búsqueda quedó comprobada solo en parte. Con embeddings reales, los reclamos se separan de un correo ajeno y recuperan fragmentos del tema correcto. Pero el fragmento general KB-01 sale primero en casi todos, y la muestra es pequeña: 8 fragmentos y 12 correos (ver `3_base-conocimiento/Grupo_Uno_base-conocimiento.md`).
- El **envío real de correos** por Gmail: SF-02 ya arma, valida y devuelve el mensaje, pero en este avance no lo envía (modo simulado), porque los correos de prueba usan dominios ficticios. La entrada sigue siendo el webhook. El disparador por Gmail ya está ubicado en el workflow como nodo **desactivado** (`Gmail Trigger (proyecto final)`), sin credencial ni claves, y se activa en el proyecto final junto con el adaptador que responde en el mismo hilo. No forma parte de lo evaluado en este avance.
