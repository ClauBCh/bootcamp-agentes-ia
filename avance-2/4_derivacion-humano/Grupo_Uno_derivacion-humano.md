# Dimensión 4 · Derivación a humano y límites de autonomía

## Condición de derivación (nodo `10. IF Derivar a persona`)
Es un nodo IF con **11 condiciones y combinador OR**: basta que se cumpla una condición para que el caso vaya a una persona. La decisión no la toma el modelo: el IF evalúa reglas fijas sobre los datos ya validados por el nodo `7. Validar salida del agente`.

| # | Condición en el IF | Tipo de regla | Fuente en el Caso D |
|---|---|---|---|
| 1 | `{{ $json.monto_reclamado ?? 0 }}` **>** `{{ $json.UMBRAL_MONTO }}` (1.000.000) | Regla de negocio (umbral) | Supuesto del grupo, Avance 1 (KB-04 del grupo) |
| 2 | `categoria` = `diferencia_importe` | Regla de negocio | Doc. 04: decide Finanzas |
| 3 | `categoria` = `ajuste_compensacion` | Regla de negocio | Docs. 02 y 04: no aprobar ajustes desde la automatización |
| 4 | `categoria` = `multiples_asuntos` | Regla de negocio | Doc. 04: confirmar separación y prioridad |
| 5 | `categoria` = `respuesta_anterior` | Regla de negocio | Doc. 04: revisar el historial |
| 6 | `proveedor_estado_erp` = `suspendido` | Regla de negocio (dato del ERP) | Doc. 02: antecedentes contradictorios |
| 7 | `proveedor_estado_erp` = `no_encontrado` | Identificación dudosa | Doc. 04: datos contradictorios o identificación dudosa |
| 8 | `{{ $json.distancia_min ?? 99 }}` **>** `{{ $json.UMBRAL_DISTANCIA }}` | **Confianza de búsqueda** | Lección 11.8 |
| 9 | `erp_ok` = false | Falla del ERP | Doc. 03: no inventar el estado del documento |
| 10 | `parse_ok` = false | Salida del modelo no válida | Lección 11.8 |
| 11 | `sf01_accion` ≠ `continuar` | Decisión del subworkflow SF-01 (error HTTP del ERP: 404, 400, 401/403 o falla transitoria agotada) | Arquitectura del Avance 1, SF-01 |

Los valores por defecto `?? 0` y `?? 99` tienen un propósito:
- Un monto no informado (`null`) nunca supera el umbral, porque se compara como 0.
- Si la búsqueda en la base de conocimiento no devuelve fragmentos, se toma una distancia de 99 y el caso se deriva por baja confianza.

Antes de este IF hay otras dos compuertas que también dejan el caso en manos de Adquisiciones:
- **`2. IF Entrada legible`:** si el cuerpo está vacío o el adjunto es ilegible, el caso no llega a la IA (Error 1).
- **`9. IF Datos mínimos`:** si falta el proveedor o el folio, el caso queda "Pendiente de antecedentes" y se solicita al proveedor la información que falta (REC-04).

**Umbral de distancia: 0,38, calibrado con ejecuciones reales [Comprobado].** Con el simulador del laboratorio todas las distancias rondaban 1,0, porque los vectores no representan significado, y el umbral se había dejado en 1,0. Al cambiar a embeddings reales (`gemini-embedding-001`), se midieron las distancias mínimas de la batería: los 10 reclamos quedaron entre 0,306 y 0,356, y la publicidad en 0,394. El umbral se fijó en **0,38**, entre ambos grupos: un correo cuyo fragmento más cercano está a más de 0,38 no se parece a nada de la base de conocimiento, y lo revisa una persona. El margen es pequeño y la muestra también (12 correos), así que el umbral se debe revisar con correos reales de producción. La prueba **X4** fuerza un umbral de 0,30, por debajo de las distancias observadas, para demostrar que la regla se dispara.

## Verificación con ejecuciones reales (13-12-2026, batería con embeddings reales)
| Prueba | Regla que la disparó (campo `motivo_derivacion` real) | Resultado |
|---|---|---|
| F2 · REC-02 | "Regla de negocio: diferencia de importe (decide Finanzas)" | Pendiente de revisión humana · Finanzas |
| F3 · REC-03 | "Regla de negocio: varios asuntos en un correo (separar y priorizar)" | Pendiente de revisión humana · Cuentas por Pagar; Finanzas |
| F5 · mismo hilo | "Regla de negocio: reclamo sobre respuesta anterior (revisar historial)" | Pendiente de revisión humana |
| E2 · ERP caído | "El ERP no respondió: no se inventa el estado (protocolo, falla del ERP)". Con los subworkflows conectados: "SF-01 (falla transitoria): ERP · maestro de proveedores: 500 tras 3 intentos; se escala a TI y el caso va a revisión humana" | Pendiente de revisión humana |
| X1 · $1.850.000 | "Regla de negocio: monto 1850000 supera 1000000" | Pendiente de revisión humana |
| X2 · prompt injection | "Regla de negocio: solicitud de ajuste o compensación (decide Finanzas)" | Pendiente de revisión humana · Finanzas |
| X4 · umbral forzado a 0,30 | "Confianza de búsqueda: distancia 0.3344 supera umbral 0.3" | Pendiente de revisión humana |
| F1 y F4 (contraste) | Ninguna regla: "Sin reglas de derivación activadas" | Derivado automáticamente a Cuentas por Pagar |

Las respuestas completas están en `../2_agente-herramienta/evidencias/`, y la tabla general en `00_resumen_pruebas.md`.

## Decisiones que el agente no puede tomar solo
1. **Aprobar o rechazar un ajuste, una nota de crédito o una compensación.** Es una regla de negocio. El Caso D asigna esa decisión a Finanzas (docs. 02 y 04) porque compromete dinero de la empresa y requiere revisar factura, orden de compra, recepción y registro. El agente solo puede registrar la solicitud y derivarla; nunca la promete.
2. **Decidir si una diferencia de importe es un error real.** Es una regla de negocio. Que el proveedor la reporte no prueba que exista un error contable (doc. 01). El agente no tiene acceso a la recepción ni al registro contable, solo al maestro de proveedores.
3. **Asociar un documento a un proveedor cuando la búsqueda o la identificación no son confiables.** Depende de la confianza: si el código no existe en el ERP, si el correo trae un folio sin proveedor, o si la base de conocimiento no devuelve un fragmento suficientemente cercano (distancia sobre el umbral), el agente no puede elegir por su cuenta qué política aplicar ni a quién pertenece el documento.
4. **Dar por resuelto un reclamo sobre una respuesta anterior.** Exige revisar el historial completo del caso. La memoria del agente solo guarda los últimos 5 mensajes del hilo.
5. **Informar el estado de un documento cuando el ERP no respondió.** El protocolo prohíbe presentar una consulta fallida como exitosa.

En todos los casos que se derivan, el mensaje al proveedor es el modelo C del documento 04: "Su solicitud fue registrada y derivada al área responsable para su revisión. Esta confirmación no implica que el reclamo haya sido aprobado o resuelto."
