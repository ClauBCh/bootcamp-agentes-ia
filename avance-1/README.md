# Avance 1: Claudia Barahona

**Bootcamp Agentes IA · Skillnest / Banco de Chile · Proyecto integrador Calbuco, Caso D (Reclamos)**

Grupo 1: Andrea Vásquez, Claudia Barahona, Makarena Ampuero y Wilson Navarrete

> **Versión corregida (13-dic-2026).** Tras la retroalimentación del Avance 1 se corrigieron el TO-BE, la matriz y la arquitectura. Resumen de cambios:
> - **TO-BE rehecho** ([PDF](1_analisis/TO-BE_Calbuco_corregido.pdf) · [draw.io editable](1_analisis/TO-BE_Calbuco_corregido.drawio) · [especificación](1_analisis/TO-BE_Especificacion_Corregida.md)): filtro temprano «fuera de alcance» antes de usar el ERP o la IA, ciclo de solicitud de antecedentes en el mismo hilo, separación de asuntos, rutas de falla con SF-01, persistencia en PostgreSQL (SF-03) en vez de «BD», y cierre siempre manual por una persona autorizada.
> - **Motor de IA:** Groq (`llama-3.3-70b-versatile`) con RAG en PostgreSQL + pgvector; los montos no informados quedan en `null`, nunca en 0.
> - **Matriz y ROI:** todas las cifras se calculan con fórmulas (antes había números guardados como texto que daban `#VALUE!`), el riesgo legal quedó en 4/5 en todas las pestañas y se agregó un análisis de sensibilidad según el aprovechamiento real de las horas liberadas.
> - **Arquitectura:** subworkflows SF-01 (errores HTTP), SF-02 (notificaciones) y SF-03 (persistencia), con su contrato de entrada y salida ([detalle](2_arquitectura/Arquitectura_Logica_Corregida.md)).
> - **Make vs n8n:** nota de privacidad sobre el envío de texto a Groq ([detalle](3_comparacion/Make_vs_n8n_Corregido.md)).

## Mi proceso

Automatizar la recepción, clasificación y derivación de los reclamos de proveedores que llegan por correo al área de Adquisiciones de Distribuidora Calbuco, para que cada reclamo quede registrado y con un área responsable sin esperar un día hábil de gestión manual.

## Contenido de la entrega

| Carpeta | Archivo | Qué contiene |
|---|---|---|
| `1_analisis/` | [`AS-IS_Calbuco.png`](1_analisis/AS-IS_Calbuco.png) · [`TO-BE_Calbuco_corregido.pdf`](1_analisis/TO-BE_Calbuco_corregido.pdf) (+ `.png` y `.drawio`) | Mapas BPMN del proceso actual y del automatizado |
| `1_analisis/` | [`Matriz_Claudia_Barahona.xlsx`](1_analisis/Matriz_Claudia_Barahona.xlsx) | Matriz de priorización, cálculo de ROI y payback, decisión y riesgos |
| `2_arquitectura/` | [`Arquitectura_logica_Calbuco.pdf`](2_arquitectura/Arquitectura_logica_Calbuco.pdf) | Diagrama de arquitectura lógica y su descripción |
| `3_comparacion/` | [`Make_vs_n8n.md`](3_comparacion/Make_vs_n8n.md) (también en `.docx`) | Comparación Make y n8n con recomendación |
| `4_workflow/` | [`Claudia_Barahona_WorkflowCalbuco.json`](4_workflow/Claudia_Barahona_WorkflowCalbuco.json) + 11 capturas | Workflow de Calbuco (sin claves) y evidencias de prueba |

### 1. Análisis AS-IS y TO-BE

El **AS-IS** muestra el proceso manual actual: la analista lee cada correo, busca antecedentes en la planilla y reenvía el reclamo. Toma 12 minutos por reclamo (180 al mes, 36 horas) y hasta 1 día hábil para asignar responsable.

El **TO-BE** muestra el flujo automatizado en n8n: un motor de IA (Groq + RAG) extrae y estructura los datos, se filtran primero los correos que no son reclamos y se piden al proveedor los antecedentes que falten; luego se consulta el ERP y PostgreSQL para responder automáticamente el estado de los casos existentes o registrar y enrutar los casos nuevos hacia Cuentas por Pagar (estado y registro de documentos) o Finanzas (diferencias de importe), según el tipo de reclamo. Adquisiciones se mantiene como área receptora y responsable de gestionar la información incompleta o ambigua. La intervención humana (HITL) queda acotada a datos incompletos, excepciones de consulta y la resolución del reclamo en el área correspondiente.

| AS-IS | TO-BE |
|---|---|
| ![AS-IS Calbuco](1_analisis/AS-IS_Calbuco.png) | ![TO-BE Calbuco](1_analisis/TO-BE_Calbuco_corregido.png) |

### 2. Matriz de priorización

Archivo: [`Matriz_Claudia_Barahona.xlsx`](1_analisis/Matriz_Claudia_Barahona.xlsx) · [hoja compartida del grupo en Google Sheets](https://docs.google.com/spreadsheets/d/14O4HzLVtn80Br4fFfA2hsBn-JlOJh1hY/edit?gid=177734308#gid=177734308)

| Criterio | Puntaje (1 a 5) |
|---|---|
| Factibilidad técnica | 3 |
| Impacto operativo | 3 |
| Retorno de la inversión | 4 |
| Plazo de recuperación | 3 |
| **Total (sin riesgo)** | **13 / 20** |
| Riesgo del proceso (fuera de la suma) | 4 |

**Cálculo (escenario 80/20, cifras estimadas a partir del caso):**

- Ahorro mensual neto: **$204.600**
- Inversión estimada: **$950.000**
- Payback: 950.000 ÷ 204.600 = **4,6 meses**
- ROI a 12 meses: (204.600 × 12 − 950.000) ÷ 950.000 = **158,4 %**

Se compararon tres oportunidades: A – Reclamos (13/20, riesgo 4), B – Validación de facturas y OC (12/20, riesgo 4) y C – Consultas de estado de pedidos (12/20, riesgo 2). Se eligió **A** por su mayor puntaje, mejor ROI a 12 meses y menor plazo de recuperación.

**Sensibilidad según el aprovechamiento de las horas liberadas** (las horas valorizadas no equivalen a una rebaja directa de remuneraciones):

| Escenario | Horas aprovechadas/mes | Beneficio neto mensual | Payback | ROI 12 meses |
|---|---|---|---|---|
| Conservador (50 %) | 15,6 | $79.800 | 11,9 meses | 0,8 % |
| Intermedio (70 %) | 21,84 | $129.720 | 7,3 meses | 63,9 % |
| Optimista / base (100 %) | 31,2 | $204.600 | 4,6 meses | 158,4 % |

**Riesgo 4:** el proceso trata datos de proveedores y diferencias de importe, por lo que las decisiones sobre ajustes de importes, la aceptación o el rechazo del reclamo y su resolución quedan siempre a cargo de una persona del área responsable.

### 3. Arquitectura lógica

Archivo: [`Arquitectura_logica_Calbuco.pdf`](2_arquitectura/Arquitectura_logica_Calbuco.pdf)

Decisiones principales:

- **Disparador:** correo nuevo en Gmail (trigger de n8n).
- **Motor de IA (Groq)** con temperatura 0 y base de conocimiento en PostgreSQL + pgvector: extrae metadatos y adjuntos en JSON, con alerta a TI si falla la extracción.
- **Doble filtro previo:** validación de datos (los incompletos van a revisión manual HITL) y verificación de pertinencia (si no es un reclamo, se notifica y se cierra).
- **Consulta al ERP** (herramienta `consultar_erp`, solo lectura) y a PostgreSQL para saber si el caso ya existe.
- **Rutas de falla HTTP:** 401 → alerta de credencial a TI; 404 → sin coincidencia en el ERP; 429 y 500 → reintentos controlados cuando corresponda y escalamiento ante fallas persistentes.
- **Tras un 200 OK:** los casos existentes reciben respuesta automática de estado; los nuevos se enrutan por tipo de reclamo al Departamento de Cuentas por Pagar (estado y registro de documentos) o al Departamento de Finanzas (diferencias de importe) y se registran en PostgreSQL mediante el subworkflow SF-03 (fuente única oficial).
- **Trazabilidad** hasta el registro de la resolución y la notificación final al proveedor, con reintentos y alertas si falla el registro o el envío.

![Arquitectura lógica Calbuco](2_arquitectura/Arquitectura_logica_Calbuco-1.png)

### 4. Comparación Make y n8n

Archivo: [`Make_vs_n8n.md`](3_comparacion/Make_vs_n8n.md)

**Recomendación:** n8n autoalojado en Docker, suponiendo que Calbuco cuenta con alguien de TI que mantenga el servidor (actualizaciones, respaldos y credenciales). Si no fuera así, convendría n8n Cloud.

### 5. Workflow de Calbuco

Archivo: [`Claudia_Barahona_WorkflowCalbuco.json`](4_workflow/Claudia_Barahona_WorkflowCalbuco.json), revisado para que no contenga claves (sin `lab-key`).

Evidencias en [`4_workflow/`](4_workflow):

- **01–02:** ejecución de la colección en Postman, **10 de 10 pruebas aprobadas** y 0 errores.
- **03–07:** respuesta de cada documento de prueba:
  - OC-9102 → Aprobado
  - Factura 4521 → Pendiente
  - Documento corrupto → Contingencia ("Datos incompletos o proveedor no vigente")
  - Caso borde 500.000 → Aprobado (500.000 no supera el umbral)
  - Proveedor con límite de solicitudes (429) → Contingencia ("No se pudo consultar al proveedor")
- **08:** prueba del reintento. Cada envío con el proveedor P-500 suma 3 consultas GET en el registro de la API (4 → 7 → 10), lo que confirma que Retry On Fail funciona.
- **09–11:** workflow publicado en n8n y ejecuciones por la ruta normal y por la ruta de falla de consulta.

**Reflexión sobre los reintentos:** los errores 429 y 500 pueden ser transitorios, por lo que se recomienda aplicar reintentos controlados. Si el error 429 corresponde a una cuota agotada o el error 500 persiste, se debe registrar la incidencia y derivarla a revisión técnica. El error 401 requiere verificar y corregir las credenciales, mientras que el error 404 requiere revisar los antecedentes consultados. Reintentar sin corregir estas causas genera solicitudes innecesarias.

## Cómo probar el workflow

1. En la carpeta `laboratorio-calbuco`, inicia los servicios con `docker compose up -d`, revisa con `docker compose ps` que `api-lab`, `n8n` y `postgres` estén arriba y abre n8n en `http://localhost:5690`.
2. Importa el JSON (**Workflows → Import from File**), crea una credencial **Header Auth** con la clave del laboratorio (la credencial no viaja en el JSON), asígnala al nodo "Consultar proveedor" y publica el workflow.
3. En Postman, importa la colección `laboratorio-calbuco.postman_collection.json` y ejecútala con el Runner (o envía cada documento al webhook `/webhook/calbuco-documento`). Deben aprobarse las 10 pruebas.

## Adaptación a mi proyecto

El workflow de Calbuco sigue el patrón recibir, consultar, decidir y responder, que reutilizaremos en el proyecto de reclamos. El webhook será reemplazado por un disparador de Gmail, y un motor de IA extraerá, clasificará y estructurará los datos en JSON. Se mantendrán la validación de datos, con un filtro adicional para derivar los correos que no son reclamos, y la consulta externa mediante la API del ERP y la base de datos; la regla de aprobación por monto se reemplaza por reglas de clasificación y derivación según el tipo de reclamo. Los errores 401 se derivarán a TI, los 404 a revisión de antecedentes y los 429/500 tendrán reintentos controlados cuando corresponda y escalamiento si persisten. Los casos existentes recibirán su estado automáticamente, y los nuevos se registrarán y derivarán a Cuentas por Pagar (estado y registro de documentos) o Finanzas (diferencias de importe). Adquisiciones mantendrá la responsabilidad de gestionar la información incompleta o ambigua. Las decisiones sobre ajustes de importes, la aceptación o el rechazo de los reclamos y su resolución definitiva quedarán siempre en manos de una persona.

## Qué no pude completar

Nada.
