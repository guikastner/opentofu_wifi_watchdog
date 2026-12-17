#!/usr/bin/env bash
# Watchdog do Wi-Fi: se o roteador/internet param de responder pela interface,
# reconecta a rede e, se não bastar, desliga e liga o rádio Wi-Fi.
# Feito para rodar a cada minuto pelo cron do usuário (precisa da permissão
# network-control do NetworkManager, que o usuário local já tem).
#
# Configuração por variáveis de ambiente (o runner gerado pelo OpenTofu exporta todas):
#   IFACE              interface Wi-Fi                          (wlan0)
#   CONN               nome da conexão no NetworkManager         (obrigatória)
#   CHECK_HOSTS        hosts para pingar, separados por espaço; vazio = gateway + 1.1.1.1 + 8.8.8.8
#   RECONNECT_AFTER    falhas seguidas até reconectar a rede     (2)
#   RADIO_AFTER        falhas seguidas até reiniciar o rádio     (4)
#   RADIO_EVERY        depois disso, repete o rádio a cada N falhas (10)
#   STATE_DIR          onde guardar contador e trava
#   DRY_RUN=1          só registra as ações, não executa

IFACE="${IFACE:-wlan0}"
CONN="${CONN:?defina CONN com o nome da conexão Wi-Fi}"
CHECK_HOSTS="${CHECK_HOSTS:-}"
RECONNECT_AFTER="${RECONNECT_AFTER:-2}"
RADIO_AFTER="${RADIO_AFTER:-4}"
RADIO_EVERY="${RADIO_EVERY:-10}"
STATE_DIR="${STATE_DIR:-$HOME/.wifi-watchdog}"
DRY_RUN="${DRY_RUN:-0}"

mkdir -p "$STATE_DIR"
exec 9>"$STATE_DIR/lock"
flock -n 9 || exit 0

FAIL_FILE="$STATE_DIR/fails"
SINCE_FILE="$STATE_DIR/down_since"

log() { echo "$(date '+%F %T %Z') $*"; }

run() {
  log "ação: $*"
  [ "$DRY_RUN" = 1 ] && return 0
  "$@" 2>&1 | sed 's/^/    /'
}

if [ -z "$CHECK_HOSTS" ]; then
  gw=$(ip -4 route show default dev "$IFACE" 2>/dev/null | awk '{print $3; exit}')
  CHECK_HOSTS="${gw:-192.168.0.1} 1.1.1.1 8.8.8.8"
fi

ok=0
for h in $CHECK_HOSTS; do
  if ping -I "$IFACE" -c 2 -W 3 -q "$h" >/dev/null 2>&1; then ok=1; break; fi
done

fails=$(cat "$FAIL_FILE" 2>/dev/null || echo 0)

if [ "$ok" = 1 ]; then
  if [ "$fails" -gt 0 ]; then
    since=$(cat "$SINCE_FILE" 2>/dev/null || date +%s)
    log "rede voltou após $fails falha(s), ~$(( ($(date +%s) - since) / 60 )) min fora"
  fi
  echo 0 > "$FAIL_FILE"; rm -f "$SINCE_FILE"
  exit 0
fi

fails=$((fails + 1))
echo "$fails" > "$FAIL_FILE"
[ "$fails" = 1 ] && date +%s > "$SINCE_FILE"
log "sem resposta de [$CHECK_HOSTS] em $IFACE (falha $fails); estado: $(nmcli -t -f DEVICE,STATE dev | grep "^$IFACE:" | cut -d: -f2)"

if [ "$fails" = "$RECONNECT_AFTER" ]; then
  run nmcli dev disconnect "$IFACE"
  sleep 3
  run nmcli con up "$CONN" ifname "$IFACE"
elif [ "$fails" -ge "$RADIO_AFTER" ] && [ $(( (fails - RADIO_AFTER) % RADIO_EVERY )) = 0 ]; then
  run nmcli radio wifi off
  sleep 5
  run nmcli radio wifi on
  sleep 15
  run nmcli con up "$CONN" ifname "$IFACE"
fi
