#!/bin/sh
# Hass.io Firewall: genera le regole dalle opzioni dell'app e le applica.
# Fermare l'app toglie la tabella (= filtro disattivato).
OPT=/data/options.json
REGOLE=/tmp/hassio_firewall.nft

IF=$(jq -r '.interfaccia' "$OPT")
TCP=$(jq -r '.porte_tcp | map(tostring) | join(", ")' "$OPT")
UDP=$(jq -r '.porte_udp | map(tostring) | join(", ")' "$OPT")
PING=$(jq -r '.ping' "$OPT")
SSDP=$(jq -r '.porte_udp | index(1900) != null' "$OPT")

{
  echo 'table inet hassio_firewall'
  echo 'delete table inet hassio_firewall'
  echo 'table inet hassio_firewall {'
  echo '  chain input {'
  echo '    type filter hook input priority filter - 10; policy accept;'
  echo "    iifname \"$IF\" ct state established,related accept comment \"risposte alle connessioni aperte da HA\""
  echo "    iifname \"$IF\" ct state invalid drop"
  [ -n "$UDP" ] && echo "    iifname \"$IF\" udp dport { $UDP } accept comment \"porte UDP aperte\""
  [ "$SSDP" = "true" ] && echo "    iifname \"$IF\" udp sport 1900 accept comment \"SSDP risposte alle ricerche di HA\""
  [ -n "$TCP" ] && echo "    iifname \"$IF\" tcp dport { $TCP } accept comment \"porte TCP aperte\""
  [ "$PING" = "true" ] && echo "    iifname \"$IF\" icmp type echo-request accept comment \"ping\""
  echo "    iifname \"$IF\" counter drop comment \"tutto il resto da questa interfaccia e chiuso\""
  echo '  }'
  echo '  chain forward {'
  echo '    type filter hook forward priority filter - 10; policy accept;'
  echo "    iifname \"$IF\" ct state established,related accept"
  echo "    iifname \"$IF\" counter drop comment \"niente transito da questa interfaccia verso container o altre reti\""
  echo '  }'
  echo '}'
} > "$REGOLE"

togli() { echo "Arresto: tolgo il filtro (tabella hassio_firewall)"; nft delete table inet hassio_firewall 2>/dev/null; exit 0; }
trap togli TERM INT

if ! nft -c -f "$REGOLE"; then
  echo "ERRORE: regole non valide, filtro NON applicato. Regole generate:"; cat "$REGOLE"; exit 1
fi
nft -f "$REGOLE"
echo "Filtro applicato su $IF - TCP aperte: ${TCP:-nessuna} - UDP aperte: ${UDP:-nessuna} - ping: $PING"

while true; do
  sleep 300 &
  wait $!
  if ! nft list table inet hassio_firewall >/dev/null 2>&1; then
    echo "Tabella hassio_firewall sparita: la riapplico"
    nft -f "$REGOLE"
  fi
done
