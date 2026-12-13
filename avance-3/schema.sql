-- ============================================================================
-- schema.sql · Proyecto final · Grupo Uno
-- Gestión de reclamos de proveedores · Distribuidora Calbuco (Caso D)
--
-- Reconstruye desde cero la base de datos del proyecto:
--   1. kb_reclamos_calbuco  base de conocimiento vectorial (RAG)
--   2. reclamos             persistencia: un registro por correo procesado
--   3. registro_logs        trazabilidad: una fila por paso del workflow y por falla
--
-- Servicio: pgvector del laboratorio (compose.pgvector.yaml), base lab_rag
--   Desde n8n:      host pgvector · puerto 5432 · base lab_rag · usuario lab
--   Desde el equipo: docker compose -f compose.yaml -f "<ruta>/compose.pgvector.yaml" \
--                      exec -T pgvector psql -U lab -d lab_rag -v ON_ERROR_STOP=1 < schema.sql
-- Se puede ejecutar más de una vez: no borra datos (CREATE ... IF NOT EXISTS).
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS vector;

-- ----------------------------------------------------------------------------
-- 1. Base de conocimiento (Avance 2)
--    8 fragmentos de los 4 documentos del Caso D con su vector real de
--    gemini-embedding-001 (3072 dimensiones). La carga la hace el workflow
--    Grupo_Uno_CargaBaseConocimiento.json; no se insertan vectores a mano.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS kb_reclamos_calbuco (
    id          SERIAL       PRIMARY KEY,
    codigo      VARCHAR(10)  UNIQUE NOT NULL,   -- KB-01 ... KB-08
    documento   VARCHAR(80)  NOT NULL,          -- documento de origen del Caso D
    titulo      VARCHAR(120) NOT NULL,
    texto       TEXT         NOT NULL,
    embedding   vector(3072) NOT NULL,
    modelo      VARCHAR(60)  NOT NULL DEFAULT 'gemini-embedding-001',
    creado_en   TIMESTAMPTZ  NOT NULL DEFAULT now()
);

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

-- ----------------------------------------------------------------------------
-- 3. Trazabilidad: registro_logs
--    Una fila por paso trazado (lo escribe el subworkflow de registro) y una por
--    cada falla (la escribe el Error Workflow), con el mismo caso_id que reclamos.
--    No tiene llave foránea hacia reclamos a propósito: un correo rechazado en la
--    validación, un duplicado o una falla dejan su rastro aquí aunque nunca
--    lleguen a tener fila en reclamos.
--    paso: 'validación de entrada', 'validación de duplicado', 'búsqueda RAG',
--          'decisión del agente', 'derivación', 'persistencia',
--          'falla transitoria', 'falla de datos', 'falla de decisión del negocio'
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS registro_logs (
    id         SERIAL      PRIMARY KEY,
    caso_id    TEXT        NOT NULL,
    paso       TEXT        NOT NULL,
    dato_clave TEXT,       -- p. ej. 'categoria: diferencia_importe' o 'ejec 1234'
    creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_registro_logs_caso ON registro_logs (caso_id, id);

-- ----------------------------------------------------------------------------
-- Consulta de trazabilidad: historia completa de un caso
--   SELECT r.caso_id, r.estado, r.area_responsable, l.paso, l.dato_clave, l.creado_en
--   FROM registro_logs l LEFT JOIN reclamos r USING (caso_id)
--   WHERE l.caso_id = 'MSG-F2'
--   ORDER BY l.id;
-- ----------------------------------------------------------------------------
