-- ============================================================================
-- Avance 2 · Claudia Barahona · Caso D Calbuco (atención de reclamos de proveedores)
-- Base de conocimiento vectorial (lecciones 11.7 y 11.9)
-- Servicio: pgvector del laboratorio (compose.pgvector.yaml), base lab_rag, puerto 15432
--   Desde el equipo:  psql -h localhost -p 15432 -U lab -d lab_rag
--   Desde n8n:        host = pgvector, puerto = 5432, base = lab_rag, usuario = lab
-- ============================================================================

-- 1. Extensión vectorial
CREATE EXTENSION IF NOT EXISTS vector;

-- 2. Tabla con los fragmentos de los 4 documentos del Caso D
--    3072 = dimensión por defecto de gemini-embedding-001 (API de Gemini). El simulador del laboratorio también entrega 3072.
--    Si se cambia de modelo o se pide una dimensión menor, esta columna debe cambiar.
CREATE TABLE IF NOT EXISTS kb_reclamos_calbuco (
    id          SERIAL PRIMARY KEY,
    codigo      VARCHAR(10)  UNIQUE NOT NULL,   -- KB-01 ... KB-08
    documento   VARCHAR(80)  NOT NULL,          -- documento de origen del Caso D
    titulo      VARCHAR(120) NOT NULL,
    texto       TEXT         NOT NULL,
    embedding   vector(3072) NOT NULL,          -- vector generado contra embedContent
    modelo      VARCHAR(60)  NOT NULL DEFAULT 'gemini-embedding-001',
    creado_en   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- La carga de los 8 fragmentos con sus vectores la hace el workflow
-- Claudia_Barahona_CargaBaseConocimiento.json (embedContent -> INSERT ... ON CONFLICT).
-- No se insertan vectores a mano para que cada vector provenga de una petición real.

-- 3. Comprobaciones después de la carga
SELECT codigo, titulo, vector_dims(embedding) AS dimensiones, modelo, creado_en
FROM kb_reclamos_calbuco
ORDER BY codigo;

SELECT COUNT(*) AS documentos_con_vector
FROM kb_reclamos_calbuco
WHERE embedding IS NOT NULL;
