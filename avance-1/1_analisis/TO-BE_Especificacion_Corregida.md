# Especificación Diagrama TO-BE Corregido (Caso D - Reclamos de Proveedores)

## Carriles (Swimlanes)
1. **Proveedor (Externo)**
2. **Sistema Automatizado (n8n + Groq + PostgreSQL)**
3. **Adquisiciones (Revisión / Datos incompletos)**
4. **Áreas Resolutivas (Cuentas por Pagar / Finanzas)**

---

## Flujo Paso a Paso (para actualizar diagrama visual)
1. **[Proveedor]** Envía correo de reclamo (o responde en hilo existente) → ingresa al carril **[Sistema Automatizado]**.
2. **[Sistema]** **Recepción y Normalización (`Gmail Trigger` + `Set/Code`)**: Extrae remitente, `thread_id`, texto limpio y normaliza montos vacíos como `null` (nunca `0`).
3. **[Sistema]** **Rombo 1: ¿Es un reclamo válido?**
   - **No:** Envía respuesta de *Fuera de alcance* y termina flujo (sin gastar llamadas a Groq ni al ERP).
   - **Sí:** Continúa.
4. **[Sistema]** **Rombo 2: ¿Contiene datos mínimos (Proveedor + Folio)?**
   - **No (Ciclo reincorporado):** Llama a **`SF-02` (Notificaciones)** → solicita antecedentes al proveedor → el reclamo queda en estado `Pendiente de información` en PostgreSQL → cuando el proveedor responde en el mismo hilo, vuelve al paso 2.
   - **Sí:** Continúa.
5. **[Sistema]** **Separación de asuntos (`Split Out`) + Consulta ERP (`Tool ERP`) + Base de Conocimiento (`RAG`) + `AI Agent (Groq)`**: Verifica existencia de proveedor/factura, recupera reglas y clasifica cada asunto por separado.
6. **[Sistema]** **Rombo 3: ¿Confianza RAG suficiente y sin regla económica restringida?**
   - **No (Baja confianza RAG o solicitud de ajuste/compensación/diferencia de importe):** Marca `requiere_revision_humana = true` y deriva con motivo explícito al carril **[Adquisiciones]** o **[Finanzas]** según corresponda.
   - **Sí (Consulta de estado / registro estándar):** Asigna automáticamente al carril **[Cuentas por Pagar]**.
7. **[Sistema]** **Persistencia (`SF-03`) y Aviso (`SF-02`)**: Guarda reclamo en PostgreSQL en estado `Derivado` (o `Pendiente de revisión humana`) y notifica al responsable y al proveedor.
8. **[Áreas Resolutivas / Adquisiciones]** **Gestión y Cierre Humano**: El analista revisa el caso en su bandeja, ejecuta la acción financiera o administrativa y registra manualmente el cierre (`Estado = Cerrado`).
