-- ============================================================================
-- Avance 2 · Grupo Uno · Tabla de persistencia que usa el subworkflow SF-03
-- Servicio: pgvector del laboratorio (compose.pgvector.yaml), base lab_rag
-- Se puede ejecutar más de una vez (CREATE ... IF NOT EXISTS).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2. Persistencia: reclamos
--    Una fila por correo procesado, con la decisión final del workflow.
--    caso_id = message_id del correo (hoy llega por el webhook; con Gmail es el
--    id del mensaje). La clave primaria hace que reprocesar el mismo correo no
--    cree una segunda fila (idempotencia): el workflow consulta antes de insertar
--    y, si ya existe, registra "validación de duplicado" y se detiene.
--    Un hilo (thread_id) puede tener varios casos: cada respuesta del proveedor
--    es un correo nuevo con su propio caso_id.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reclamos (
    caso_id                  TEXT          PRIMARY KEY,
    thread_id                TEXT          NOT NULL,
    remitente                TEXT          NOT NULL,
    asunto                   TEXT,
    fecha_recepcion          TIMESTAMPTZ   NOT NULL,

    -- resultado del agente (validado en el nodo "7. Validar salida del agente")
    categoria                TEXT          CHECK (categoria IN (
                                 'consulta_estado', 'diferencia_importe', 'respuesta_anterior',
                                 'ajuste_compensacion', 'multiples_asuntos',
                                 'informacion_incompleta', 'otro')),
    proveedor                TEXT,
    folios                   TEXT[]        NOT NULL DEFAULT '{}',
    -- NULL = el correo no informa monto. Nunca se guarda 0 en su lugar.
    monto_reclamado          NUMERIC(14,0) CHECK (monto_reclamado IS NULL OR monto_reclamado > 0),
    proveedor_estado_erp     TEXT,          -- vigente | suspendido | no_encontrado | error | no_consultado
    distancia_min            NUMERIC(6,4),  -- confianza de la búsqueda RAG (umbral 0,38)

    -- decisión del workflow
    estado                   TEXT          NOT NULL CHECK (estado IN (
                                 'Derivado', 'Pendiente de revisión humana',
                                 'Pendiente de antecedentes', 'Fuera de alcance', 'Cerrado')),
    decision                 TEXT          NOT NULL CHECK (decision IN (
                                 'ASIGNACION_AUTOMATICA', 'DERIVAR_A_PERSONA',
                                 'SOLICITAR_ANTECEDENTES', 'SOLICITAR_COPIA_LEGIBLE', 'DESCARTAR')),
    area_responsable         TEXT,          -- puede ser más de una, p. ej. 'Cuentas por Pagar; Finanzas'
    requiere_revision_humana BOOLEAN       NOT NULL,
    motivo_derivacion        TEXT,          -- regla que se activó, en texto legible
    resumen                  TEXT,
    creado_en                TIMESTAMPTZ   NOT NULL DEFAULT now(),

    -- cierre: lo registra siempre una persona autorizada, nunca el workflow
    resolucion               TEXT,
    cerrado_por              TEXT,
    cerrado_en               TIMESTAMPTZ,
    CONSTRAINT cierre_completo CHECK (
        (estado = 'Cerrado') = (cerrado_en IS NOT NULL AND cerrado_por IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS idx_reclamos_thread ON reclamos (thread_id);
CREATE INDEX IF NOT EXISTS idx_reclamos_estado ON reclamos (estado);
