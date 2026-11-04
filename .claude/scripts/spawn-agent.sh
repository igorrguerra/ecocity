#!/usr/bin/env bash
# Sobe um agente ajudante (Claude Code com --agent) em um terminal separado do Orca.
# O ajudante escreve o resultado em .game/handoffs/<agente>.md e cria
# .game/handoffs/<agente>.done quando termina.
#
# Uso:
#   spawn-agent.sh <agente> "<tarefa>"            # sobe e retorna na hora
#   spawn-agent.sh --wait <agente> "<tarefa>"     # sobe e espera o .done
#
# Variáveis: SPAWN_TIMEOUT (segundos, padrão 1800)
set -euo pipefail

WAIT=0
if [[ "${1:-}" == "--wait" ]]; then WAIT=1; shift; fi
AGENT="${1:?nome do agente obrigatorio}"
TASK="${2:?tarefa obrigatoria}"
TIMEOUT="${SPAWN_TIMEOUT:-1800}"

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
[[ -f "$ROOT/.claude/agents/$AGENT.md" ]] || { echo "agente '$AGENT' não existe em .claude/agents/"; exit 1; }

HDIR="$ROOT/.game/handoffs"
mkdir -p "$HDIR"
rm -f "$HDIR/$AGENT.done"
PROMPT_FILE="$HDIR/$AGENT.task.md"

cat > "$PROMPT_FILE" <<EOF
# Tarefa do game-master para $AGENT

$TASK

---
Ao terminar:
1. Escreva seu relatório em .game/handoffs/$AGENT.md (o que fez, arquivos tocados, pendências).
2. Crie o arquivo .game/handoffs/$AGENT.done (vazio).
EOF

orca terminal create --worktree "path:$ROOT" --title "🤖 $AGENT" \
  --command "cd '$ROOT' && claude --agent $AGENT \"\$(cat '$PROMPT_FILE')\"" --json >/dev/null
echo "agente '$AGENT' rodando em terminal separado. tarefa: $PROMPT_FILE"

[[ $WAIT -eq 1 ]] || exit 0
elapsed=0
until [[ -f "$HDIR/$AGENT.done" ]]; do
  sleep 5; elapsed=$((elapsed + 5))
  (( elapsed < TIMEOUT )) || { echo "TIMEOUT esperando $AGENT"; exit 124; }
done
echo "----- relatório de $AGENT -----"
cat "$HDIR/$AGENT.md" 2>/dev/null || echo "(sem relatório)"
