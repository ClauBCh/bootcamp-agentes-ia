#!/usr/bin/env bash
# Ejecuta la batería de pruebas contra el webhook publicado y guarda cada respuesta como evidencia.
# Uso (desde la carpeta Claudia_Barahona_Avance2):
#   bash 2_agente-herramienta/Claudia_Barahona_ejecutar_pruebas.sh
# Requiere: el workflow Claudia_Barahona_AgenteAvance2 publicado (activo) en n8n y python3.
set -u
URL="${URL:-http://localhost:5690/webhook/calbuco-reclamos}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/evidencias"
mkdir -p "$OUT"
RESUMEN="$OUT/00_resumen_pruebas.md"
echo "# Resumen de la batería de pruebas ($(date '+%Y-%m-%d %H:%M'))" > "$RESUMEN"
echo "" >> "$RESUMEN"
echo "| Prueba | HTTP | Estado | Decisión | Área | Categoría | Llamadas a la herramienta | Estado del proveedor en el ERP | Distancia mínima | Motivo |" >> "$RESUMEN"
echo "|---|---|---|---|---|---|---|---|---|---|" >> "$RESUMEN"

python3 -c "import json,sys; [print(c['id']) for c in json.load(open(sys.argv[1]))]" "$DIR/Claudia_Barahona_bateria_pruebas.json" | while read -r ID; do
  BODY=$(python3 -c "import json,sys; c=[x for x in json.load(open(sys.argv[1])) if x['id']==sys.argv[2]][0]; print(json.dumps(c['body'], ensure_ascii=False))" "$DIR/Claudia_Barahona_bateria_pruebas.json" "$ID")
  echo ">> $ID"
  CODE=$(curl -s -o "$OUT/$ID.json" -w '%{http_code}' -X POST "$URL" -H 'Content-Type: application/json' --data "$BODY")
  python3 - "$OUT/$ID.json" "$ID" "$CODE" >> "$RESUMEN" <<'EOF'
import json, sys
f, pid, code = sys.argv[1:4]
try:
    r = json.load(open(f))
    e = r.get('evidencia', {})
    print(f"| {pid} | {code} | {r.get('estado')} | {r.get('decision')} | {r.get('area_responsable')} | {r.get('categoria')} | {e.get('herramienta_llamadas')} | {e.get('proveedor_estado_erp')} | {e.get('distancia_min')} | {r.get('motivo_derivacion')} |")
except Exception as ex:
    print(f"| {pid} | {code} | ERROR al leer la respuesta: {ex} | | | | | | | |")
EOF
  sleep 3   # pausa para no superar el límite de peticiones de Groq
done
echo ""
echo "Listo. Respuestas en: $OUT"
cat "$RESUMEN"
