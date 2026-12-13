# Puesta en marcha y pruebas · Avance 2

Los comandos se ejecutan en la Terminal, desde la carpeta del laboratorio:
```bash
cd ~/Documents/"Curso IA bco Chile"/laboratorio-calbuco
```

## 1. Levantar el laboratorio con pgvector
```bash
PGV="Clase 22/11.9 - Conexión del agente a la base de conocimiento y derivación a humano/compose.pgvector.yaml"
docker compose -f compose.yaml -f "$PGV" up -d
docker compose -f compose.yaml -f "$PGV" ps        # postgres, n8n, api-lab y pgvector deben estar "Up"
```

## 2. Crear la tabla vectorial
```bash
docker compose -f compose.yaml -f "$PGV" exec -T pgvector psql -U lab -d lab_rag \
  < "Avance 2/Grupo_Uno_Avance2/3_base-conocimiento/Grupo_Uno_kb_vectorial.sql"
```
Debe responder `CREATE EXTENSION`, `CREATE TABLE` y luego dos consultas vacías (todavía no hay datos).

## 3. Crear las credenciales en n8n (http://localhost:5690 → Credentials → Create)
| Nombre exacto | Tipo | Campos |
|---|---|---|
| `Postgres pgvector (lab_rag)` | Postgres | Host `pgvector` · Database `lab_rag` · User `lab` · Password `lab-pgvector-2026` (o el valor de `PGVECTOR_PASSWORD` en tu `.env`) · Port `5432` · SSL `disable` |
| `Gemini real (AI Studio)` | Header Auth | Name `x-goog-api-key` · Value: tu clave propia de Google AI Studio (aistudio.google.com → API keys → Create API key) |
| `Lab API Key (X-API-Key)` | Header Auth | Name `X-API-Key` · Value `lab-key-2026` |
| `Groq account` | Groq | Ya la tienes creada |

Las claves de Postgres y `X-API-Key` son del simulador del laboratorio. La de Gemini es personal: no se escribe en ningún archivo de la entrega. Todas quedan guardadas en n8n y no se exportan en el JSON.

**Alternativa sin clave de Google:** se puede usar el simulador del laboratorio. Para eso, crea `Gemini Lab (x-goog-api-key)` con el valor `lab-gemini-2026` y apunta los dos nodos de embedding a `http://api-lab:8080/gemini-sim/v1beta/models/gemini-embedding-lab:embedContent`. Como el simulador no representa significado, en ese caso el umbral `UMBRAL_DISTANCIA` debe volver a 1,0.

## 4. Cargar la base de conocimiento
1. En n8n: **Import from File** → `3_base-conocimiento/Grupo_Uno_CargaBaseConocimiento.json`.
2. Abre los nodos `Generar embedding`, `Guardar en kb_reclamos_calbuco` y `Verificar carga`, y selecciona la credencial que corresponde en cada uno.
3. Presiona **Execute workflow**. El nodo `Verificar carga` debe mostrar 8 filas (KB-01 a KB-08) con `dimensiones = 3072` y `modelo = gemini-embedding-001`.
4. **Captura 1:** guarda la salida de `Verificar carga` como `3_base-conocimiento/evidencias/carga_kb.png`.

## 4b. Crear la tabla de reclamos e importar los subworkflows
1. Crear la tabla que usa SF-03:
```bash
docker compose -f compose.yaml -f "$PGV" exec -T pgvector psql -U lab -d lab_rag \
  < "Avance 2/Grupo_Uno_Avance2/6_subworkflows/Grupo_Uno_tabla_reclamos.sql"
```
2. En n8n, **Import from File** de los tres archivos de `6_subworkflows/`: `Grupo_Uno_SF01_ErroresHTTP.json`, `Grupo_Uno_SF02_Notificaciones.json` y `Grupo_Uno_SF03_Persistencia.json`.
3. En SF-03, nodo `UPSERT en reclamos`, selecciona la credencial `Postgres pgvector (lab_rag)`.
4. **Publica los tres** (n8n no deja llamar a un subworkflow sin publicar) y anota el ID de cada uno: es la parte de la URL que va después de `/workflow/`.

## 5. Importar y publicar el agente
1. **Import from File** → `Grupo_Uno_AgenteAvance2.json`.
2. Selecciona la credencial en estos nodos:
   - `3. Embedding del correo` → Gemini real (AI Studio)
   - `4. Buscar en base de conocimiento` → Postgres pgvector
   - `Groq Chat Model` → Groq account
   - `consultar_proveedor_erp` → Lab API Key
   - `7S. Reintento directo al ERP` → Lab API Key (solo se ejecuta si el ERP tuvo una falla transitoria)
   - `Gmail Trigger (proyecto final)` → **no necesita credencial**: está desactivado y no impide publicar el workflow. No lo actives en este avance.
3. En el nodo `0. Parámetros`, pega los ID del paso 4b en `SF01_ID`, `SF02_ID` y `SF03_ID`. Deja `MODO_PRUEBAS = true` solo para correr la batería (X4 cambia el umbral desde la petición); en uso real, ponlo en `false`.
4. Guarda y luego **Publish** (o activa el interruptor *Active*).
5. Prueba rápida: presiona **Execute workflow**. Usa el caso REC-01 que trae el nodo `Caso de prueba`. Si `Prueba manual` no queda conectado al webhook de respuesta, es normal: el resultado se ve en `12. Armar respuesta`.

## 6. Ejecutar la batería de 12 pruebas
```bash
cd "Avance 2/Grupo_Uno_Avance2"
bash 2_agente-herramienta/Grupo_Uno_ejecutar_pruebas.sh
```
Cada corrida queda en una carpeta nueva, `2_agente-herramienta/evidencias/corrida_<fecha-hora>/`, con las 12 respuestas (`<ID>.json`) y su resumen `00_resumen_corrida.md`. El resumen marca cada prueba como aprobada o no comparando la respuesta con la `verificacion` escrita en `Grupo_Uno_bateria_pruebas.json` (estado, área y regla que debía activarse), y al final indica cuántas de las 12 se aprobaron. **Las evidencias originales de la entrega** (`evidencias/<ID>.json` y `evidencias/00_resumen_pruebas.md`) no se modifican. **F5** debe correr después de **F1**, porque usa el mismo hilo; el script ya las ejecuta en ese orden.

**La batería se puede correr las veces que sea necesario.** El agente tiene una memoria por hilo (`Memoria por hilo`, clave `thread_id`, ventana de 5) que vive en n8n. Para que la memoria de una corrida no se sume a la siguiente, el script agrega a cada `thread_id` un sufijo con la hora de la corrida (por ejemplo `THR-REC-01-183015`). Así cada corrida parte con la memoria vacía, y F1 y F5 siguen compartiendo el mismo hilo. La prueba rápida del nodo `Caso de prueba (REC-01)` hace lo mismo.

**Límite de Groq.** El plan gratuito permite 8.000 tokens por minuto. Por eso el script espera 25 segundos entre pruebas y el nodo `6. AI Agent reclamos` tiene *Retry On Fail* (5 intentos, 5 segundos entre intentos): si Groq responde 429 (*rate limit*), n8n reintenta solo.

## 7. Capturas desde n8n → Executions
| Captura | Ejecución | Qué mostrar | Guardar en |
|---|---|---|---|
| 2 | F1 | Nodo `consultar_proveedor_erp`: entrada `P-101` y salida del ERP | `2_agente-herramienta/evidencias/captura_F1_panel_herramienta.png` |
| 3 | F1 | Nodo `4. Buscar en base de conocimiento`: 3 filas con distancia | `3_base-conocimiento/evidencias/consulta_similitud_F1.png` |
| 4 | F1 | Nodo `6. AI Agent reclamos`: el prompt con las "Politicas recuperadas" | `3_base-conocimiento/evidencias/prompt_con_contexto_F1.png` |
| 5 | F2 | Nodo `10. IF Derivar a persona`, rama *true* | `4_derivacion-humano/evidencias/IF_derivacion_F2.png` |
| 6 | X4 | Nodo `10. IF Derivar a persona`, rama *true* por distancia | `4_derivacion-humano/evidencias/IF_umbral_X4.png` |

## 8. Cierre
- Las capturas del punto 7 son opcionales: la evidencia principal ya está en las respuestas JSON de `2_agente-herramienta/evidencias/`.
- No incluyas en la entrega `client_secret_*.json` ni el archivo `.env`.