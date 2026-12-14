# Bitácora de construcción · Proyecto final · Grupo Uno

Formato de las unidades 1 y 2: qué pasó, cómo se diagnosticó y qué se decidió.

## 13-12-2026 · Persistencia, logs y ruta de error

### 1. Las pruebas llegaban al workflow equivocado
- **Qué pasó:** se enviaron F1, F1 y X1 al webhook, pero `reclamos` y `registro_logs` quedaron vacías.
- **Diagnóstico:** en *Executions* las tres ejecuciones eran de `Claudia_Barahona_AgenteAvance2`. Ese workflow seguía publicado con la misma ruta (`/webhook/calbuco-reclamos`) y la versión final todavía no estaba importada.
- **Decisión:** se despublicó el agente del Avance 2 y se publicó `Grupo_Uno_AgenteFinal`. Dos workflows activos no pueden compartir la ruta de un webhook.

### 2. Límite de tokens de Groq (falla transitoria real)
- **Qué pasó:** el segundo y el tercer correo terminaron en error.
- **Diagnóstico:** el nodo *Groq Chat Model* respondió `429 · Rate limit reached for model openai/gpt-oss-120b … tokens per minute (TPM): Limit 8000`. Cada correo usa entre 2.200 y 2.900 tokens, así que tres correos seguidos superan el límite del plan gratuito. El propio mensaje pide esperar entre 2 y 9 segundos.
- **Decisión:** es una **falla transitoria**. El nodo `6. AI Agent reclamos` reintenta 3 veces con 5 segundos de espera (máximo que permite n8n por intento), y las pruebas se envían con 20 a 25 segundos de separación. Si se agotan los reintentos, el Error Workflow la registra como «falla transitoria». Mejora para el roadmap: plan de pago de Groq o un modelo con más cuota.

### 3. El Error Workflow no se ejecutaba
- **Qué pasó:** el *Stop and Error* de X1 detuvo el flujo con el mensaje correcto, pero no apareció ninguna fila de falla en `registro_logs`.
- **Diagnóstico:** la configuración estaba bien (`errorWorkflow` asignado), pero `Grupo_Uno_ErrorWorkflow` no estaba publicado. El de la práctica 6.9, que sí funcionaba, estaba publicado. En n8n 2.x el Error Workflow corre en su versión publicada.
- **Decisión:** se publicó el Error Workflow. Prueba con `MSG-X1-B`: fila `falla de decisión del negocio` con el mismo `caso_id` del caso.

### 4. Mensaje de la regla de negocio contradictorio
- **Qué pasó:** X1 (consulta de estado por $1.850.000) se derivó a Cuentas por Pagar, pero el *Stop and Error* decía «requiere aprobación de Finanzas».
- **Decisión:** el mensaje quedó neutral («requiere la revisión de una persona del área responsable»). El área la decide la categoría; el monto solo obliga a la revisión humana.

## Resultado comprobado (ejecuciones 294, 301, 303, 310)
| Caso | Respuesta | `reclamos` | `registro_logs` |
|---|---|---|---|
| F1 | 200 · Derivado a Cuentas por Pagar | fila creada | 6 pasos en orden |
| F1 repetido | 409 · Duplicado | sin fila nueva | validación de duplicado |
| X1-B ($1.850.000) | 200 · Pendiente de revisión humana | fila creada | pasos + falla de decisión del negocio |

Las filas de estas pruebas se borran antes de ejecutar el registro oficial de pruebas.

## 13-12-2026 (noche) · Sincronización del JSON con n8n

### 5. El JSON local no tenía la entrada por Gmail
- **Qué pasó:** el archivo `Grupo_Uno_AgenteFinal.json` tenía 41 nodos y ninguno de Gmail, aunque en n8n el agente ya recibía y respondía correos.
- **Diagnóstico:** los nodos de Gmail se agregaron en el editor de n8n después de exportar. El workflow publicado (`q3HOshrrOfqgnjEx`) tenía 47 nodos.
- **Decisión:** se exportó de nuevo desde n8n. Entran 6 nodos: `Gmail Trigger (reclamos)`, `G0. Gmail → formato del webhook`, `1F. IF Entró por webhook`, `13A. IF Entró por Gmail`, `13C. IF Hay respuesta para el proveedor` y `13G. Responder por Gmail (mismo hilo)`. También cambian los parámetros de 7 nodos existentes (webhook, parámetros, duplicado, datos mínimos, monto y la nota). Las credenciales quedan solo por nombre (`Gmail Calbuco (prueba)`), sin ID ni claves; se revisó que el archivo no contenga claves. El `errorWorkflow` sigue asignado. La versión anterior quedó en `Avance 3/respaldos/`, fuera de la carpeta de entrega.

## 13-12-2026 (noche) · Seguridad y registro oficial de pruebas

### 6. El webhook aceptaba llamadas de cualquiera
- **Qué pasó:** el webhook `/webhook/calbuco-reclamos-final` no pedía autenticación, y `MODO_PRUEBAS` seguía en `true`.
- **Decisión:** el webhook exige la cabecera `X-Webhook-Token` (credencial *Token webhook Calbuco*, tipo Header Auth; el valor está solo en n8n y en el `.env`, que no se sube). `MODO_PRUEBAS` quedó en `false`. Prueba PS-01: sin token y con token incorrecto, respuesta 403 y ninguna ejecución.

### 7. Registro oficial de pruebas
- **Qué se hizo:** se escribieron los resultados esperados en `pruebas/Grupo_Uno_bateria_final.json` antes de ejecutar, y se corrieron 5 funcionales (PF-01 a PF-05, con PF-04 como caso límite y PF-05 como duplicado), 3 de error de las tres categorías (PE-01 de datos, PE-02 transitoria, PE-03 de decisión del negocio) y una de seguridad (PS-01), con 25 segundos entre pruebas.
- **Resultado:** 9 de 9 coinciden (ejecuciones 405 a 446 del agente y 453 del Error Workflow). Cada prueba usó un `message_id` y un `thread_id` nuevos (sufijo `-202612132222`), así no se mezclaron con las filas de pruebas anteriores. El registro está en Google Sheets.

## 14-12-2026 · Diseño alineado con lo construido

### 8. El TO-BE y la arquitectura no coincidían con el agente final
- **Qué pasó:** el TO-BE del Avance 2 nombraba los subworkflows SF-01 a SF-03 y su justificación decía que Gmail estaba «diseñado, aún no construido». El diagrama de arquitectura (Graphviz) mostraba el flujo en una sola columna y era difícil de leer.
- **Decisión:** el TO-BE final reemplaza SF-01 a SF-03 por lo que de verdad usa el agente (RegistroLog, Error Workflow, tabla `reclamos` con UPSERT y respuesta por Gmail en el mismo hilo), y la justificación trata Gmail como construido, con la prueba PG-01 pendiente. La arquitectura se rehízo en draw.io (`diagrama/arquitectura_logica.drawio`) con el flujo en zigzag y los servicios sobre el paso que los usa.
- **Matriz de priorización:** se revisaron los supuestos. Los cálculos cuadran (31,2 horas al mes, payback de 4,6 meses, ROI de 158,4 %); se corrigió la tabla de sensibilidad, que daba `#VALUE!` por números guardados como texto, el riesgo legal quedó en 4/5 en todas las hojas, se agregó Gemini como transferencia internacional de datos y se quitó Google Sheets, que el agente no usa.

