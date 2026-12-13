# Comparación Técnica: Make vs. n8n (Versión Corregida con Groq)

## Recomendación: n8n Autoalojado en Docker

### Justificación técnica y operativa
1. **Control de ejecución y subworkflows:** Permite encapsular módulos reutilizables (`SF-01`, `SF-02`, `SF-03`) y manejar expresiones complejas para normalización de datos (`null` vs `0`) sin límites de operaciones por escenario.
2. **Integración nativa con PostgreSQL + `pgvector` y Groq:** Facilita el uso de nodos de `AI Agent`, herramientas personalizadas (`Tool consultar_erp`) y consultas vectoriales en la misma infraestructura Docker.
3. **Costo predecible:** Al procesar 180 reclamos/mes con múltiples pasos de validación, RAG y logging, el autoalojamiento evita el escalamiento de costos por operación de Make.

### Aclaración sobre Privacidad y Seguridad de Datos (Corrección Avance 1)
- **Infraestructura local:** La orquestación de flujos (n8n) y la base de datos de reclamos y vectores (PostgreSQL) residen en infraestructura controlada por Distribuidora Calbuco (asumiendo soporte de TI).
- **Uso de LLM externo (Groq):** Al conectar el `AI Agent` a la API externa de **Groq**, los fragmentos de texto necesarios para clasificar el reclamo salen hacia los servidores de Groq. Por ello, el workflow implementa **minimización de datos** (no se envían adjuntos completos ni credenciales) y reglas contra *prompt injection*.
- **Alternativa sin TI interno:** Si Calbuco no dispusiera de personal de TI para mantener Docker, se optaría por **n8n Cloud**, asumiendo que tanto la ejecución como el almacenamiento temporal pasan a infraestructura en la nube del proveedor.
