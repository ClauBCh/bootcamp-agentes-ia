#!/usr/bin/env bash
# Ejecuta la batería de pruebas contra el webhook publicado y guarda cada respuesta como evidencia.
# Uso (desde la carpeta Grupo_Uno_Avance2):
#   bash 2_agente-herramienta/Grupo_Uno_ejecutar_pruebas.sh
# Requiere: el workflow Grupo_Uno_AgenteAvance2 publicado (activo) en n8n y python3.
#
# Cada corrida se guarda en una carpeta nueva, evidencias/corrida_<fecha-hora>/, con sus 12 respuestas
# y su propio resumen. Las evidencias originales (evidencias/<ID>.json y evidencias/00_resumen_pruebas.md)
# NO se modifican.
set -u
URL="${URL:-http://localhost:5690/webhook/calbuco-reclamos}"
DIR="$(cd "$(dirname "$0")" && pwd)"
BATERIA="$DIR/Grupo_Uno_bateria_pruebas.json"
RUN="${RUN:-$(date +%Y%m%d-%H%M%S)}"   # identificador de esta corrida: nombra la carpeta y se agrega a cada thread_id
OUT="$DIR/evidencias/corrida_$RUN"
mkdir -p "$OUT"
RESUMEN="$OUT/00_resumen_corrida.md"
{
  echo "# Resumen de la corrida $RUN"
  echo ""
  echo "Webhook: \`$URL\`. Hilos de esta corrida: \`<thread_id>-$RUN\` (la memoria por hilo parte vacía)."
  echo "«¿Aprobada?» compara la respuesta con la \`verificacion\` de cada prueba en \`Grupo_Uno_bateria_pruebas.json\`, escrita antes de ejecutar: estado, área y la regla que debía activarse."
  echo ""
  echo "| ID | Resultado esperado | Resultado obtenido (estado · área · motivo) | SF-01 · SF-03 · SF-02 | HTTP | ¿Aprobada? |"
  echo "|---|---|---|---|---|---|"
} > "$RESUMEN"

python3 -c "import json,sys; [print(c['id']) for c in json.load(open(sys.argv[1]))]" "$BATERIA" | while read -r ID; do
  # Cada corrida usa hilos nuevos (sufijo RUN): la memoria por hilo parte vacía y no se acumula entre corridas.
  # F1 y F5 comparten el mismo sufijo, así F5 sigue respondiendo en el hilo de F1.
  BODY=$(python3 -c "import json,sys; c=[x for x in json.load(open(sys.argv[1])) if x['id']==sys.argv[2]][0]; b=c['body']; b['thread_id']=b['thread_id']+'-'+sys.argv[3] if b.get('thread_id') else b.get('thread_id'); print(json.dumps(b, ensure_ascii=False))" "$BATERIA" "$ID" "$RUN")
  echo ">> $ID"
  CODE=$(curl -s -o "$OUT/$ID.json" -w '%{http_code}' -X POST "$URL" -H 'Content-Type: application/json' --data "$BODY")
  python3 - "$OUT/$ID.json" "$ID" "$CODE" "$BATERIA" >> "$RESUMEN" <<'EOF'
import json, sys
f, pid, code, bat = sys.argv[1:5]
c = [x for x in json.load(open(bat, encoding='utf-8')) if x['id'] == pid][0]
v = c.get('verificacion', {})
try:
    r = json.load(open(f, encoding='utf-8'))
except Exception as ex:
    print(f"| {pid} | {c['esperado']} | sin respuesta válida ({ex}) | | {code} | ❌ |")
    sys.exit(0)
e = r.get('evidencia', {}) or {}
sw = r.get('subworkflows', {}) or {}
estado, area, motivo = str(r.get('estado')), str(r.get('area_responsable')), str(r.get('motivo_derivacion'))
fallas = []
if code != '200': fallas.append(f'HTTP {code}')
if v.get('estado') and estado != v['estado']: fallas.append('estado')
if v.get('area_contiene') and v['area_contiene'].lower() not in area.lower(): fallas.append('área')
if v.get('motivo_contiene') and v['motivo_contiene'].lower() not in motivo.lower(): fallas.append('motivo')
if v.get('herramienta_minima') and (e.get('herramienta_llamadas') or 0) < v['herramienta_minima']: fallas.append('herramienta')
sf = ' · '.join([
    str((sw.get('sf01_errores_http') or {}).get('accion', 'no_aplica')),
    str((sw.get('sf03_persistencia') or {}).get('operacion', '-')),
    str((sw.get('sf02_notificacion') or {}).get('tipo_alerta', '-')),
])
ok = '✅' if not fallas else '❌ (' + ', '.join(fallas) + ')'
print(f"| {pid} | {c['esperado']} | {estado} · {area} · {motivo} | {sf} | {code} | {ok} |")
EOF
  sleep 25  # pausa: Groq (plan gratuito) permite 8.000 tokens por minuto
done
APROBADAS=$(grep -c '| ✅ |' "$RESUMEN")
echo "" >> "$RESUMEN"
echo "**Resultado de la corrida:** $APROBADAS de 12 aprobadas." >> "$RESUMEN"
echo ""
echo "Listo. Respuestas y resumen en: $OUT"
cat "$RESUMEN"
