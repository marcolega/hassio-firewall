#!/bin/sh
# Hass.io Firewall: genera le regole dalle opzioni dell'app e le applica.
# Fermare l'app toglie la tabella (= filtro disattivato).
OPT=/data/options.json
REGOLE=/tmp/hassio_firewall.nft

# elenco interfacce (compatibile con la vecchia opzione singola "interfaccia")
IFS_LIST=$(jq -r '((.interfacce // []) + (if .interfaccia then [.interfaccia] else [] end)) | unique | map("\"" + . + "\"") | join(", ")' "$OPT")
NET_LIST=$(jq -r '(.internet // []) | map("\"" + . + "\"") | join(", ")' "$OPT")
[ -z "$IFS_LIST" ] && { echo "ERRORE: nessuna interfaccia configurata, filtro NON applicato"; exit 1; }
# indirizzi non pubblici: mai raggiungibili in transito
PRIV="10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16, 100.64.0.0/10, 127.0.0.0/8, 224.0.0.0/3"
TCP=$(jq -r '.porte_tcp | map(tostring) | join(", ")' "$OPT")
UDP=$(jq -r '.porte_udp | map(tostring) | join(", ")' "$OPT")
PING=$(jq -r '.ping' "$OPT")
VICINI6=$(jq -r '.ipv6_vicini' "$OPT")
SSDP=$(jq -r '.porte_udp | index(1900) != null' "$OPT")

{
  echo 'table inet hassio_firewall'
  echo 'delete table inet hassio_firewall'
  echo 'table inet hassio_firewall {'
  echo '  chain input {'
  echo '    type filter hook input priority filter - 10; policy accept;'
  echo "    iifname { $IFS_LIST } ct state established,related accept comment \"risposte alle connessioni aperte da HA\""
  # prima di "invalid drop"; niente router advertisement: un dispositivo non deve poter cambiare le rotte di HA
  [ "$VICINI6" = "true" ] && echo "    iifname { $IFS_LIST } icmpv6 type { nd-neighbor-solicit, nd-neighbor-advert, mld-listener-query } accept comment \"IPv6: ricerca dei vicini\""
  echo "    iifname { $IFS_LIST } ct state invalid drop"
  [ -n "$UDP" ] && echo "    iifname { $IFS_LIST } udp dport { $UDP } accept comment \"porte UDP aperte\""
  [ "$SSDP" = "true" ] && echo "    iifname { $IFS_LIST } udp sport 1900 accept comment \"SSDP risposte alle ricerche di HA\""
  [ -n "$TCP" ] && echo "    iifname { $IFS_LIST } tcp dport { $TCP } accept comment \"porte TCP aperte\""
  [ "$PING" = "true" ] && echo "    iifname { $IFS_LIST } icmp type echo-request accept comment \"ping\""
  echo "    iifname { $IFS_LIST } counter drop comment \"tutto il resto da questa interfaccia e chiuso\""
  echo '  }'
  echo '  chain forward {'
  echo '    type filter hook forward priority filter - 10; policy accept;'
  echo "    iifname { $IFS_LIST } ct state established,related accept"
  if [ -n "$NET_LIST" ]; then
    echo "    iifname { $NET_LIST } ip daddr { $PRIV } counter drop comment \"rete interna: mai raggiungibile in transito\""
    echo "    iifname { $NET_LIST } meta nfproto ipv4 counter accept comment \"internet: indirizzi pubblici\""
  fi
  echo "    iifname { $IFS_LIST } counter drop comment \"niente transito da questa interfaccia verso container o altre reti\""
  echo '  }'
  echo '}'
} > "$REGOLE"

togli() { echo "Arresto: tolgo il filtro (tabella hassio_firewall)"; nft delete table inet hassio_firewall 2>/dev/null; exit 0; }
trap togli TERM INT

if ! nft -c -f "$REGOLE"; then
  echo "ERRORE: regole non valide, filtro NON applicato. Regole generate:"; cat "$REGOLE"; exit 1
fi
nft -f "$REGOLE"
echo "Filtro applicato su $IFS_LIST (internet in transito: ${NET_LIST:-nessuna}) - TCP aperte: ${TCP:-nessuna} - UDP aperte: ${UDP:-nessuna} - ping: $PING - vicini IPv6: $VICINI6"

while true; do
  sleep 300 &
  wait $!
  if ! nft list table inet hassio_firewall >/dev/null 2>&1; then
    echo "Tabella hassio_firewall sparita: la riapplico"
    nft -f "$REGOLE"
  fi
done
