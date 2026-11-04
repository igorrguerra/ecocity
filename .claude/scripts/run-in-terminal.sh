#!/usr/bin/env bash
# Roda um comando em um terminal NOVO e visível do Orca, espera terminar e
# devolve a saída + exit code pra quem chamou.
#
# Uso:
#   run-in-terminal.sh "<titulo>" "<comando>"          # espera terminar
#   run-in-terminal.sh --bg "<titulo>" "<comando>"     # não espera (servidores, watchers)
#
# Variáveis: RIT_TIMEOUT (segundos, padrão 900)
set -euo pipefail

BG=0
if [[ "${1:-}" == "--bg" ]]; then BG=1; shift; fi
TITLE="${1:?titulo obrigatorio}"
CMD="${2:?comando obrigatorio}"
TIMEOUT="${RIT_TIMEOUT:-900}"

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
LOGDIR="$ROOT/.game/terminal-logs"
mkdir -p "$LOGDIR"
ID="$(date +%Y%m%d-%H%M%S)-$$"
LOG="$LOGDIR/$ID.log"
EXITF="$LOGDIR/$ID.exit"
RUNNER="$LOGDIR/$ID.sh"

cat > "$RUNNER" <<EOF
#!/usr/bin/env bash
cd "$PWD"
echo "▶ [$TITLE] \$ $CMD"
( $CMD ) 2>&1 | tee "$LOG"
echo "\${PIPESTATUS[0]}" > "$EXITF"
echo "■ terminou com código \$(cat "$EXITF")"
EOF
chmod +x "$RUNNER"

TERM_JSON="$(orca terminal create --worktree "path:$ROOT" --title "$TITLE" --command "bash '$RUNNER'" --json)"
HANDLE="$(printf '%s' "$TERM_JSON" | grep -oE '"(handle|terminal|id)"[[:space:]]*:[[:space:]]*"term_[^"]+"' | head -1 | grep -oE 'term_[^"]+' || true)"

echo "terminal: ${HANDLE:-?}  titulo: $TITLE  log: $LOG"
if [[ $BG -eq 1 ]]; then
  echo "(rodando em background — leia com: orca terminal read --terminal ${HANDLE:-<handle>} --json  ou  tail $LOG)"
  exit 0
fi

elapsed=0
while [[ ! -f "$EXITF" ]]; do
  sleep 1; elapsed=$((elapsed + 1))
  if (( elapsed >= TIMEOUT )); then
    echo "TIMEOUT após ${TIMEOUT}s — o comando continua no terminal '$TITLE'."
    exit 124
  fi
done

echo "----- saída -----"
tail -n 200 "$LOG"
code="$(cat "$EXITF")"
echo "----- exit: $code -----"
exit "$code"
