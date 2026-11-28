#!/usr/bin/env bash
# Abre o tuicr (-w: alterações não commitadas) num painel à direita, espera ele fechar
# e imprime em JSON os comentários da revisão.
#   - dentro do tmux: split-window à direita
#   - no Konsole: split nativo via D-Bus (precisa de EnableSecuritySensitiveDBusAPI=true
#     em [KonsoleWindow] do konsolerc, para o runCommand)
#   - fora dos dois: janela nova do Konsole
# Uso: tuicr-review.sh [diretório]
# Chamado pelo comando /tuicr-review da extensão claude-mods/tuicr-review.
set -euo pipefail

dir="${1:-$PWD}"
dir="${dir/#\~/$HOME}"
if ! repo="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)"; then
  echo "tuicr-review: $dir não é um repositório git (passe o caminho: /tuicr-review ~/projeto)" >&2
  exit 1
fi
if [ -z "$(git -C "$repo" status --porcelain)" ]; then
  echo "tuicr-review: $repo não tem alterações para revisar" >&2
  exit 1
fi
started="$(date -u +%Y-%m-%dT%H:%M:%S)"
# se o tuicr falhar, o painel fica aberto mostrando o erro
TUICR="tuicr -w || { echo; echo 'tuicr falhou; Enter para fechar'; read -r _; }"

konsole_split() {
  local svc="$KONSOLE_DBUS_SERVICE" win="$KONSOLE_DBUS_WINDOW" my="${KONSOLE_DBUS_SESSION##*/}"
  local q=(qdbus6 "$svc" "$win")

  # sessão -> view: cada sessão nova cria uma view nova, então a k-ésima sessão
  # (em ordem de id) é a k-ésima view (em ordem de id)
  local sessions views i myview=""
  mapfile -t sessions < <("${q[@]}" sessionList | sort -n)
  mapfile -t views < <("${q[@]}" viewHierarchy | grep -oE '(^|[^(0-9])[0-9]+' | grep -oE '[0-9]+' | sort -n)
  [ "${#sessions[@]}" -eq "${#views[@]}" ] || return 1
  for i in "${!sessions[@]}"; do
    [ "${sessions[$i]}" = "$my" ] && myview="${views[$i]}"
  done
  [ -n "$myview" ] || return 1

  local before new
  before="$(printf '%s\n' "${sessions[@]}")"
  "${q[@]}" createSplit "$myview" true >/dev/null || return 1
  sleep 0.5
  new="$(comm -13 <(echo "$before") <("${q[@]}" sessionList | sort -n) | head -1)"
  [ -n "$new" ] || return 1

  if ! qdbus6 "$svc" "/Sessions/$new" runCommand " cd $(printf '%q' "$repo") && $TUICR; exit" 2>/dev/null; then
    kill -HUP "$(qdbus6 "$svc" "/Sessions/$new" processId)" 2>/dev/null || true
    echo "tuicr-review: ative EnableSecuritySensitiveDBusAPI no konsolerc e reinicie o Konsole" >&2
    return 2
  fi
  while "${q[@]}" sessionList | grep -qx "$new"; do sleep 1; done
}

if [ -n "${TMUX:-}" ]; then
  pane="$(tmux split-window -h -P -F '#{pane_id}' -c "$repo" "$TUICR")"
  while tmux list-panes -a -F '#{pane_id}' | grep -qx "$pane"; do sleep 1; done
elif [ -n "${KONSOLE_DBUS_SERVICE:-}" ] && [ -n "${KONSOLE_DBUS_SESSION:-}" ] && konsole_split; then
  :
else
  konsole --separate --workdir "$repo" -e bash -c "$TUICR"
fi

# sessão do tuicr deste repositório atualizada durante a revisão
slug="$(tuicr review list --repo "$repo" | python3 -I -c '
import json, sys
started = sys.argv[1]
rows = [r for r in json.load(sys.stdin) if r.get("kind") == "local" and r.get("updated_at", "") >= started]
rows.sort(key=lambda r: r["updated_at"], reverse=True)
print(rows[0]["slug"] if rows else "")
' "$started")"

if [ -z "$slug" ]; then
  echo '{"repo": "'"$repo"'", "session": null, "comments": []}'
  exit 0
fi
printf '{"repo": %s, "session": %s, "comments": %s}\n' \
  "$(printf '%s' "$repo" | python3 -I -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" \
  "$(printf '%s' "$slug" | python3 -I -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" \
  "$(tuicr review comments --repo "$repo" --session "$slug")"
