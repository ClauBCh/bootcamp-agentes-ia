# Dimensión 2 · Agente con herramienta externa

## Qué hace el agente
El nodo `6. AI Agent reclamos` (Groq `openai/gpt-oss-120b`, temperatura 0) lee el correo de un proveedor y propone una clasificación según el Caso D. Para hacerlo usa tres apoyos:
- las políticas recuperadas de la base de conocimiento,
- una memoria por hilo de correo (`Memoria por hilo`, clave `thread_id`, ventana de 5), que sirve para la Funcional 5,
- la herramienta `consultar_proveedor_erp`.

## La herramienta
| Campo | Valor |
|---|---|
| Nodo | `consultar_proveedor_erp` (HTTP Request Tool, conectado al puerto *Tool* del agente) |
| Servicio | Maestro de proveedores del ERP simulado del laboratorio (`api-lab`) |
| Petición | `GET http://api-lab:8080/api/v1/proveedores/{codigo}` |
| Autenticación | Credencial *Header Auth* `Lab API Key (X-API-Key)`. La clave no queda en el JSON. |
| Entrada que decide el modelo | `codigo`: el código P-XXX que el proveedor escribió en el correo |
| Respuestas posibles | `200` con razón social y estado (`vigente` o `suspendido`), `404` si el proveedor no existe, `500` si el ERP falla (P-500) |

**Por qué esta herramienta y no otra.** El Caso D pide registrar al proveedor "verificado" y no asociar un proveedor solo por el folio (documento 03). Esta consulta da la referencia verificable que el caso exige antes de derivar. El laboratorio no tiene una ruta para buscar las facturas F-910 a F-913 del caso, así que la verificación se hace sobre el proveedor, tal como permite la guía de diagnóstico de la actividad 11.10. Esto queda declarado en el README.

**Adaptación respecto del ejemplo de clase.** No se reutiliza la pregunta del ejemplo (proveedor suspendido para órdenes de compra). Aquí la consulta responde una pregunta propia del Caso D: ¿el proveedor que reclama existe y está vigente? El resultado alimenta tres reglas de derivación:
- proveedor suspendido,
- código inexistente (identificación dudosa),
- ERP caído, que corresponde a la situación "Error 2" del caso.

## Evidencia de ejecución
- `evidencias/F1.json`: respuesta del webhook. El bloque `evidencia.herramienta` muestra la llamada real con `codigo: "P-101"` y la observación del ERP (`"estado": "vigente"`).
- `evidencias/E2.json`: la herramienta recibe un error 500 del ERP (`"Falla interna simulada"`), queda `erp_ok: false` y el caso pasa a una persona sin inventar el estado.
- `evidencias/captura_panel_herramienta_X4.jpg`: panel real de n8n del nodo `consultar_proveedor_erp` (ejecución X4), con la entrada `codigo` y la respuesta del ERP ("Ferretería Andes", "vigente").
- `evidencias/00_resumen_pruebas.md`: las 12 pruebas reales. La herramienta se llamó en 9 de ellas; en las 3 restantes no había código de proveedor o el correo no llegó a la IA.

El prompt final no contiene el marcador `[[TOOL:...]]`.
