# Dimensión 3 · Base de conocimiento propia conectada

## Documentos
Son 8 fragmentos escritos a partir de los 4 documentos de la base de conocimiento del Caso D. Los temas coinciden con los que propone la guía: tipos de reclamo, áreas responsables y alcance de la respuesta.

| Código | Documento de origen | Contenido |
|---|---|---|
| KB-01 | 01 Tipos de reclamos | Las 7 categorías de reclamo |
| KB-02 | 01 Tipos de reclamos | Reglas de clasificación |
| KB-03 | 02 Áreas responsables | Asignación de área |
| KB-04 | 02 Áreas responsables | Qué puede y qué no puede hacer el agente |
| KB-05 | 03 Protocolo de derivación | Datos mínimos y cuándo una derivación queda registrada |
| KB-06 | 03 Protocolo de derivación | Situaciones especiales (folio sin proveedor, varios asuntos, hilo abierto, falla del ERP) |
| KB-07 | 04 Alcance y respuestas | Lo que el agente puede comunicar |
| KB-08 | 04 Alcance y respuestas | Decisiones humanas y prohibiciones |

El texto completo de cada fragmento está en el nodo `Documentos KB (Caso D)` del workflow de carga.

## Cómo se generaron los vectores
`Claudia_Barahona_CargaBaseConocimiento.json` toma cada fragmento y sigue estos pasos:
1. Llama de verdad a `POST https://generativelanguage.googleapis.com/v1beta/models/gemini-embedding-001:embedContent`, la API de Gemini, con `taskType: RETRIEVAL_DOCUMENT` y el título del fragmento. La clave propia está guardada en una credencial Header Auth de n8n y no aparece en el JSON.
2. Comprueba que la respuesta traiga 3072 valores, la dimensión por defecto de `gemini-embedding-001`.
3. Guarda el fragmento con su vector y el nombre del modelo en `kb_reclamos_calbuco`, en el pgvector del laboratorio (base `lab_rag`).

Ningún vector se escribió a mano. Los correos se convierten en vector con el mismo modelo, pero con `taskType: RETRIEVAL_QUERY`. Así los dos lados de la comparación salen del mismo espacio vectorial.

**Historia:** la primera carga del 13-12-2026 (madrugada) se hizo con el simulador del laboratorio (`gemini-embedding-lab`). Después se cambió a la API real y se recargaron los 8 vectores; la carga reemplaza las filas por código (`ON CONFLICT`). Mezclar vectores de los dos modelos no tendría sentido, porque no son comparables entre sí.

Archivos:
- `Claudia_Barahona_kb_vectorial.sql`: `CREATE EXTENSION vector` y `CREATE TABLE kb_reclamos_calbuco (... embedding vector(3072))`.
- `Claudia_Barahona_consulta_similitud.sql`: la consulta que usa el agente, más un control.
- `evidencias/01_creacion_tabla_pgvector.png`: creación real de la extensión y la tabla.
- `evidencias/02_carga_kb_8_vectores.jpg` y `02_carga_kb_salida.txt`: primera carga, con el simulador.
- `evidencias/03_carga_kb_gemini_real_salida.txt`: carga actual, ejecución 271 del 13-12-2026. Tiene 8 filas (KB-01 a KB-08) de 3072 dimensiones, todas con `modelo = gemini-embedding-001`.

## Conexión con el agente
En el workflow integrado, el recorrido es:
1. `3. Embedding del correo` genera el vector del asunto y el cuerpo.
2. `4. Buscar en base de conocimiento` ejecuta `ORDER BY embedding <=> $1::vector LIMIT 3` (distancia coseno).
3. `5. Preparar contexto RAG` arma el texto con los 3 fragmentos y sus distancias.
4. Ese texto entra en el prompt del agente, en el bloque "Politicas recuperadas de la base de conocimiento".

La respuesta del webhook trae los fragmentos usados y la distancia mínima en `evidencia.kb_recuperados` y `evidencia.distancia_min`.

## Mecanismo verificado frente a pertinencia del resultado
- **Mecanismo [Comprobado]:** la consulta de similitud corre, devuelve 3 filas ordenadas por distancia y su texto llega dentro del prompt que recibe el modelo. La evidencia está en el panel de ejecución y en `evidencia.kb_recuperados` de cada respuesta.
  - Control de consistencia: si se busca con el vector de un fragmento ya guardado, ese mismo fragmento vuelve primero con distancia 0. Es la segunda consulta de `Claudia_Barahona_consulta_similitud.sql`.
- **Pertinencia con el simulador [Comprobado que no se puede demostrar]:** el simulador genera vectores deterministas a partir de un hash del texto, no de su significado. En la primera batería, todas las distancias mínimas quedaron entre 0,967 y 0,997, cerca de 1,0, que indica que no hay relación. El orden de los fragmentos no reflejaba el tema del correo.
- **Pertinencia con embeddings reales [Comprobado, con alcance limitado]:** en la batería con `gemini-embedding-001` (`2_agente-herramienta/evidencias/00_resumen_pruebas.md`) se observó lo siguiente:
  - Los 10 correos que son reclamos quedan a una distancia mínima de entre 0,306 y 0,356. La publicidad queda a 0,394. El modelo sí distingue un correo del dominio de uno ajeno.
  - Los reclamos de dinero (F2 diferencia de importe y X2 nota de crédito) recuperan en segundo lugar KB-02, "Reglas de clasificación". Las consultas de estado recuperan categorías (KB-01) y asignación de áreas (KB-03). Cuando el ERP falla (E2) aparece KB-07, "Lo que el agente puede comunicar".
  - **Límite:** KB-01, "Categorías de reclamo", sale primero en casi todos los reclamos, porque es el fragmento más general. Las diferencias entre fragmentos son de pocas centésimas, y la muestra es pequeña: 8 fragmentos y 12 correos. Con estos datos se demuestra que la búsqueda trae contexto del tema correcto. No se demuestra que siempre elija el fragmento más específico. Fragmentos más cortos y temáticos, o más documentos, ayudarían.
- **Umbral de confianza:** con distancias reales, el umbral se calibró en 0,38, entre el reclamo más lejano (0,356) y la publicidad (0,394). Ver `4_derivacion-humano`.
