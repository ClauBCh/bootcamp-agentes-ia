# Bootcamp Agentes IA y Automatización · Claudia Barahona

Entregas del **Bootcamp de Agentes IA y Automatización de Tareas** (Skillnest / Banco de Chile, 2026), trabajadas con el Grupo Uno (Andrea Vásquez, Claudia Barahona, Makarena Ampuero y Wilson Navarrete).

El proyecto integrador automatiza la **gestión de reclamos de proveedores de Distribuidora Calbuco** (Caso D): un agente en n8n recibe cada reclamo por correo, busca las políticas del caso, lo clasifica con IA, verifica al proveedor en el ERP y decide si lo asigna solo o lo deriva a una persona. Las decisiones que afectan importes o la resolución del reclamo siempre quedan en manos de una persona.

![Arquitectura lógica del agente de reclamos](avance-3/diagrama/arquitectura_logica.png)

## Empieza aquí

| Si quieres… | Ve a |
|---|---|
| Ver el proyecto final y cómo instalarlo | [`avance-3/README.md`](avance-3) |
| Ver el proceso TO-BE, la matriz y el ROI | [`avance-3/diseno/`](avance-3/diseno) (o el [PDF con todo junto](avance-3/diseno/Grupo_Uno_Diseno_y_evaluacion_completo.pdf)) |
| Entender qué se corrigió y por qué | [Bitácora de construcción](avance-3/Grupo_Uno_bitacora_construccion.md) |

## Resultados

| 31,2 h | 4,6 meses | 9 de 9 | 11 |
|:---:|:---:|:---:|:---:|
| liberadas al mes (estimado, escenario 80/20) | de payback · ROI de 158,4 % a 12 meses | pruebas que coinciden con el resultado esperado | reglas que derivan el caso a una persona |

## Entregas

| Entrega | Contenido | Estado |
|---|---|---|
| [**Avance 1**](avance-1) | AS-IS y TO-BE, matriz de priorización con ROI, arquitectura lógica, comparación Make vs n8n y workflow de Calbuco con evidencias | ✅ Entregado · corregido el 13-dic |
| [**Avance 2**](avance-2) | Agente integrado en n8n: embeddings reales (Gemini) y búsqueda en pgvector, AI Agent con Groq y herramienta al ERP, derivación a persona con 11 reglas y subworkflows SF-01 a SF-03; registro de iteraciones de prompts y pruebas | ✅ Terminado |
| [**Proyecto final**](avance-3) | Agente final con entrada por Gmail y webhook con token, persistencia en `reclamos`, registro de cada paso en `registro_logs` y Error Workflow con tres categorías de falla; TO-BE, arquitectura y matriz alineados con lo construido, documentación técnica y registro de pruebas | 🟡 En curso · entrega y demo el 20-dic |

**Herramientas:** n8n · Docker · Gmail (OAuth 2.0) · Groq y Google Gemini (IA) · PostgreSQL + pgvector · Postman · ngrok · draw.io (BPMN)

---

**Claudia Barahona Chang** · [Portafolio](https://claubch.github.io/portafolio/) · [LinkedIn](https://www.linkedin.com/in/claudia-barahona-chang-29076a26)
