# Proyecto final · Grupo Uno · Agente de reclamos de proveedores (Calbuco, Caso D)

Andrea Vásquez, Claudia Barahona, Makarena Ampuero y Wilson Navarrete · Bootcamp Construcción de agentes IA y automatización de tareas (Skillnest / Banco de Chile) · Diciembre de 2026.

Documentación técnica en cinco secciones: descripción, diagrama, instalación, uso y limitaciones. La misma documentación está en Google Docs, junto con el registro de pruebas y el backlog en Google Sheets, en la carpeta «Grupo Uno · Proyecto final (Calbuco)» del Drive del grupo.

## 1. Descripción

Adquisiciones de Distribuidora Calbuco recibe cerca de 180 reclamos de proveedores al mes por correo. Hoy una analista lee cada uno, busca antecedentes en planillas y lo reenvía: unos 12 minutos por reclamo y hasta un día hábil para asignar un responsable.

La solución es un agente en n8n que recibe el reclamo (por Gmail o por un webhook protegido con token), descarta duplicados y correos ilegibles, busca las políticas del caso en una base de conocimiento vectorial (pgvector), y le pide a un modelo de lenguaje (Groq, `openai/gpt-oss-120b`, temperatura 0) que clasifique el reclamo y verifique al proveedor en el ERP. Con eso decide: asigna el caso al área responsable o lo deriva a una persona cuando la decisión es sensible (diferencias de importe, ajustes, varios asuntos, montos sobre el umbral, baja confianza de la búsqueda o ERP con error). Cada caso queda guardado en `reclamos`, cada paso en `registro_logs`, y el proveedor recibe respuesta por el mismo canal. Las fallas las clasifica un Error Workflow en tres categorías: transitoria, de datos y de decisión del negocio.

Sirve a Adquisiciones (recibe los casos clasificados), a Cuentas por Pagar y Finanzas (reciben los que les corresponden) y a los proveedores (reciben un número de caso y una respuesta inmediata).

### Requerimientos

| ID | Requerimiento | Criterio de aceptación | Cómo se verificó |
|---|---|---|---|
| RF-01 | Recibir reclamos por Gmail y por un webhook para pruebas e integraciones | Un correo al buzón de reclamos o un POST con token inicia el flujo | Gmail Trigger y webhook publicados; PF-01 |
| RF-02 | No procesar dos veces el mismo correo | El mismo `message_id` responde 409 y no crea otra fila | PF-05 |
| RF-03 | No enviar a la IA correos vacíos o con adjunto ilegible | Queda «Pendiente de antecedentes» sin llamar al modelo | PE-01 |
| RF-04 | Clasificar el reclamo con las políticas del caso (RAG) | La respuesta trae categoría, área y los fragmentos usados con su distancia | PF-01 a PF-04 |
| RF-05 | Verificar al proveedor en el ERP sin inventar datos | Si el ERP falla, el caso pasa a una persona y el estado no se inventa | PE-02 |
| RF-06 | Derivar a una persona las decisiones sensibles | Diferencia de importe, ajustes, varios asuntos, monto sobre el umbral, baja confianza o ERP con error van a revisión humana | PF-02, PF-03, PE-02, PE-03 |
| RF-07 | Guardar cada caso y su trazabilidad | Fila en `reclamos` y pasos en `registro_logs` con el mismo `caso_id` | PF-01 |
| RF-08 | Responder al proveedor por el mismo canal | JSON al webhook o respuesta por Gmail en el mismo hilo | PF-01; PG-01 |
| RNF-01 | Seguridad | El webhook exige token en cabecera; ninguna clave en archivos ni en el repositorio | PS-01 |
| RNF-02 | Confiabilidad | Reintentos ante fallas transitorias (Gemini y Groq) y Error Workflow que clasifica la falla | PE-03 |
| RNF-03 | Disponibilidad para la demo | Accesible desde una URL pública fija por túnel HTTPS | Túnel ngrok con dominio de desarrollo |

## 2. Diagrama

![Arquitectura lógica construida](diagrama/arquitectura_logica.png)

Archivos: [`diagrama/arquitectura_logica.png`](diagrama/arquitectura_logica.png), [`diagrama/arquitectura_logica.pdf`](diagrama/arquitectura_logica.pdf) (con la explicación) y la fuente editable [`diagrama/arquitectura_logica.drawio`](diagrama/arquitectura_logica.drawio) (draw.io). Refleja lo construido en el sprint, no el diseño planeado, y se lee en zigzag: a la izquierda los dos disparadores (Gmail y webhook con token detrás del túnel); al centro las validaciones antes de la IA, el RAG con pgvector, el agente con herramienta al ERP, las once reglas de derivación, la persistencia, la respuesta por el mismo canal y la regla de monto que detiene el flujo; arriba los servicios externos, cada uno sobre el paso que lo usa; abajo los dos workflows de apoyo (registro de pasos y Error Workflow), las tablas y la revisión humana.

El diseño del proceso y la evaluación económica, alineados con lo construido, están en [`diseno/`](diseno): el TO-BE final en BPMN ([`Grupo_Uno_TO-BE_final.png`](diseno/Grupo_Uno_TO-BE_final.png), editable en [`.drawio`](diseno/Grupo_Uno_TO-BE_final.drawio)) con su [justificación](diseno/Grupo_Uno_TO-BE_justificacion_final.pdf), la matriz de priorización con ROI ([`.xlsx`](diseno/Matriz_Priorizacion_Calbuco_final.xlsx) y [`.pdf`](diseno/Grupo_Uno_Matriz_Priorizacion_final.pdf)) y un [PDF con todo junto](diseno/Grupo_Uno_Diseno_y_evaluacion_completo.pdf).

| Servicio | Qué intercambia | Autenticación (credencial en n8n) |
|---|---|---|
| Gmail | Correos entrantes y respuestas en el mismo hilo | OAuth 2.0 (`Gmail Calbuco (prueba)`) |
| Webhook del agente | Reclamo en JSON | Token en cabecera `X-Webhook-Token` (`Token webhook Calbuco`) |
| API de Gemini | Texto del correo → vector de 3072 dimensiones | API Key (`Gemini real (AI Studio)`) |
| Groq | Correo y contexto → clasificación en JSON | API Key (`Groq account`) |
| ERP del laboratorio (`api-lab`) | Código de proveedor → nombre y estado | `X-API-Key` (`Lab API Key (X-API-Key)`) |
| PostgreSQL + pgvector (`lab_rag`) | Base de conocimiento, casos y registro | Usuario y contraseña (`Postgres pgvector (lab_rag)`) |

## 3. Instalación

Requisitos: Docker Desktop, una cuenta de ngrok (gratuita) y las claves propias de Groq y de Google AI Studio. Todos los comandos se ejecutan en la Terminal, en el orden indicado.

**3.1. Ir a la carpeta del laboratorio y completar el `.env`**
```bash
cd ~/Documents/"Curso IA bco Chile"/laboratorio-calbuco
cp -n .env.example .env
```
Edita `.env` y deja estas variables (los valores reales nunca se suben al repositorio):
```
POSTGRES_PASSWORD=<contraseña de la base de n8n>
URL_PUBLICA=https://<tu-dominio>.ngrok-free.app
WEBHOOK_TOKEN=<token largo y aleatorio, por ejemplo: openssl rand -hex 16>
```

**3.2. Levantar los contenedores con pgvector y la URL pública**
```bash
PGV="Clase 22/11.9 - Conexión del agente a la base de conocimiento y derivación a humano/compose.pgvector.yaml"
docker compose -f compose.yaml -f "$PGV" -f compose.tunel.yaml up -d
docker compose -f compose.yaml -f "$PGV" -f compose.tunel.yaml ps
```
Deben aparecer `postgres`, `n8n`, `api-lab` y `pgvector` en estado `Up`. `compose.tunel.yaml` pasa `URL_PUBLICA` a n8n como `WEBHOOK_URL`.

**3.3. Crear las tablas**
```bash
docker compose -f compose.yaml -f "$PGV" exec -T pgvector psql -U lab -d lab_rag < "Avance 3/Grupo_Uno_ProyectoFinal/schema.sql"
```
Crea `kb_reclamos_calbuco`, `reclamos` y `registro_logs`.

**3.4. Crear las credenciales en n8n** (http://localhost:5690 → Credentials → Create), con estos nombres exactos:

| Nombre | Tipo | Datos |
|---|---|---|
| `Postgres pgvector (lab_rag)` | Postgres | Host `pgvector` · Port `5432` · Database `lab_rag` · User `lab` · Password: `PGVECTOR_PASSWORD` del compose de pgvector · SSL `disable` |
| `Gemini real (AI Studio)` | Header Auth | Name `x-goog-api-key` · Value: tu clave de Google AI Studio |
| `Groq account` | Groq | Tu clave de Groq |
| `Lab API Key (X-API-Key)` | Header Auth | Name `X-API-Key` · Value: `API_KEY` del servicio `api-lab` en `compose.yaml` |
| `Token webhook Calbuco` | Header Auth | Name `X-Webhook-Token` · Value: el `WEBHOOK_TOKEN` del `.env` |
| `Gmail Calbuco (prueba)` | Gmail OAuth2 | Client ID y Client Secret de tu proyecto de Google Cloud; luego **Sign in with Google** con la cuenta del buzón |

**3.5. Cargar la base de conocimiento.** Import from File → `base-conocimiento/Grupo_Uno_CargaBaseConocimiento.json` → asigna las credenciales en `Generar embedding`, `Guardar en kb_reclamos_calbuco` y `Verificar carga` → **Execute workflow**. `Verificar carga` debe mostrar 8 filas (KB-01 a KB-08) con 3072 dimensiones.

**3.6. Importar y publicar los workflows, en este orden**
1. `Grupo_Uno_RegistroLog.json` → credencial Postgres en `Insertar en registro_logs` → **Publish**. Copia su ID (la parte de la URL después de `/workflow/`).
2. `Grupo_Uno_ErrorWorkflow.json` → credencial Postgres en `Registrar falla en registro_logs` → **Publish**.
3. `Grupo_Uno_AgenteFinal.json` → en `0. Parámetros` pega el ID del paso 1 en `LOG_WF_ID` → asigna las credenciales de la tabla 3.4 en sus nodos (webhook, embedding, búsqueda, Groq, herramienta ERP, duplicado, guardado y los dos nodos de Gmail) → **Settings → Error Workflow = Grupo_Uno_ErrorWorkflow** → **Publish**.

**3.7. Iniciar el túnel** (en otra ventana de la Terminal, y dejarla abierta)
```bash
ngrok config add-authtoken <tu authtoken de ngrok>
ngrok http --url=<tu-dominio>.ngrok-free.app 5690
```

**3.8. Comprobar desde fuera**
```bash
source .env
curl -s -o /dev/null -w '%{http_code}\n' -X POST "$URL_PUBLICA/webhook/calbuco-reclamos-final" -H 'Content-Type: application/json' -d '{}'
```
Debe responder `403` (falta el token). La prueba completa está en la sección 4.

## 4. Uso

**Por correo.** Un proveedor escribe a la casilla de reclamos (en el laboratorio, `claudiachangbarahona+calbuco@gmail.com`). El Gmail Trigger revisa el buzón cada minuto, procesa el correo y responde en el mismo hilo con el número de caso.

**Por webhook** (pruebas, Postman u otros sistemas):
```bash
source .env
curl -X POST "$URL_PUBLICA/webhook/calbuco-reclamos-final" \
  -H 'Content-Type: application/json' -H "X-Webhook-Token: $WEBHOOK_TOKEN" \
  -d '{"message_id":"DEMO-01","thread_id":"THR-DEMO-01","from":"facturacion@p102.cl","asunto":"Diferencia en F-911","cuerpo":"Somos Suministros Técnicos P-102 Ltda. El total de la factura F-911 por $773.500 no coincide con lo registrado. Les pedimos revisar el importe."}'
```
Resultado: `estado` «Pendiente de revisión humana», `area_responsable` «Finanzas», `motivo_derivacion` «Regla de negocio: diferencia de importe (decide Finanzas)», con la evidencia (fragmentos de la base de conocimiento, consulta al ERP) en el campo `evidencia`. El caso queda en `reclamos` y sus pasos en `registro_logs`:
```bash
docker compose -f compose.yaml -f "$PGV" exec -T pgvector psql -U lab -d lab_rag \
  -c "SELECT caso_id, paso, dato_clave, creado_en FROM registro_logs WHERE caso_id = 'DEMO-01' ORDER BY id;"
```
Cada `message_id` se procesa una sola vez: repetirlo responde 409. Para otra prueba usa un `message_id` y un `thread_id` nuevos.

**Falla provocada para la demo.** Un reclamo con un monto sobre $1.000.000 (por ejemplo «factura F-930 por $1.850.000») recibe respuesta, y luego el nodo `15. Detener por regla de negocio` detiene el flujo: el Error Workflow registra «falla de decisión del negocio» con el mismo `caso_id` en `registro_logs`.

**Pruebas.** El registro oficial (cinco funcionales con un caso límite, tres de error de las tres categorías y una de seguridad, con el resultado esperado escrito antes) está en Google Sheets; los casos están en [`pruebas/Grupo_Uno_bateria_final.json`](pruebas/Grupo_Uno_bateria_final.json).

## 5. Limitaciones

- **Simulador del laboratorio.** El ERP es el `api-lab` del curso y consulta el maestro de **proveedores**, no las facturas: el agente verifica la identidad y el estado del proveedor, pero no el estado de cada factura. La prueba de error transitoria usa el proveedor P-500, que el simulador responde con un error 500.
- **Límite de Groq.** El plan gratuito permite 8.000 tokens por minuto y cada correo usa entre 2.200 y 4.800. Hay reintentos (3, cada 5 segundos), pero varios correos seguidos pueden agotar el límite; en las pruebas se separan por 25 segundos.
- **Pertinencia del RAG comprobada en parte.** Con embeddings reales los reclamos se separan de un correo ajeno (umbral 0,38), pero la base tiene solo 8 fragmentos y el fragmento general KB-01 sale primero en casi todos los casos. El umbral se calibró con 12 correos.
- **Gmail en modo de prueba.** La credencial OAuth vence cada 7 días mientras la app de Google Cloud esté en modo de prueba, y hay que reconectarla antes de la demo.
- **Memoria por hilo en memoria de n8n.** La memoria del agente (últimos 5 mensajes por hilo) se pierde si se reinicia el contenedor de n8n.
- **Clasificación de errores del ERP por texto.** El agente detecta el error del ERP leyendo el texto de la respuesta de la herramienta, no un código HTTP estructurado. Funciona con el simulador, pero es una mejora pendiente.
- **Túnel en el equipo de la participante.** La URL pública existe solo mientras el equipo, Docker y ngrok estén encendidos.
- Componentes pendientes del backlog a la fecha de esta versión: ver el backlog en Google Sheets.
