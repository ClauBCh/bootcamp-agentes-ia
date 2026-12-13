-- ============================================================================
-- Consulta de similitud usada por el agente (nodo "4. Buscar en base de conocimiento")
-- $1 = vector del correo recibido, generado con embedContent en el nodo anterior,
--      enviado como texto '[v1, v2, ..., v3072]'.
-- Operador <=> = distancia coseno (0 = idéntico, 1 = sin relación, 2 = opuesto).
-- ============================================================================

SELECT
    codigo,
    titulo,
    texto,
    ROUND((embedding <=> $1::vector)::numeric, 4) AS distancia
FROM kb_reclamos_calbuco
ORDER BY embedding <=> $1::vector
LIMIT 3;

-- Control del mecanismo (lección 11.7): si la "pregunta" es el texto exacto de un
-- fragmento ya guardado, ese fragmento debe volver primero con distancia 0.
-- Ejemplo desde psql, reutilizando el vector guardado de KB-03:
SELECT b.codigo, ROUND((b.embedding <=> a.embedding)::numeric, 4) AS distancia
FROM kb_reclamos_calbuco a, kb_reclamos_calbuco b
WHERE a.codigo = 'KB-03'
ORDER BY b.embedding <=> a.embedding
LIMIT 3;
