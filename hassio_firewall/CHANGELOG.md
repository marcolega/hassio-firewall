# Changelog

## 2.2.0
- Nuova opzione `ipv6_vicini` (attiva di default): lascia passare i messaggi
  ICMPv6 con cui i dispositivi della stessa rete si trovano tra loro (neighbor
  solicitation/advertisement e query MLD). Senza, nessun dispositivo raggiunge HA
  in IPv6, nemmeno sulle porte aperte: serve per Matter. I router advertisement
  restano bloccati.
- Documentata la porta UDP 5540 (Matter).

## 2.1.0
- Più interfacce: l'opzione `interfaccia` diventa l'elenco `interfacce`
  (la vecchia opzione singola, se presente, viene ancora letta).
- Nuova opzione `internet`: per le interfacce elencate passa il transito verso
  internet (solo indirizzi pubblici) e resta bloccata ogni rete privata. Pensata
  per i client dell'app Access Point su `wlan0`.
- Porta UDP 67 (DHCP) tra quelle aperte di default.

## 2.0.0
- Nuovo nome: **Hass.io Firewall**. Funziona su qualsiasi interfaccia di rete,
  non solo sulle VLAN.
- Nuovo repository `marcolega/hassio-firewall`, slug `hassio_firewall`,
  tabella `inet hassio_firewall`. Chi aveva *Firewall VLAN* deve installare
  questa app e disinstallare la vecchia (le opzioni vanno ricopiate).
- Icona e logo.

## 1.2.0
- Nome e tabella generici (`Firewall VLAN`, tabella `inet firewall_vlan`).
- Pubblicata come repository di app installabile dallo store.
- Architetture aarch64, amd64, armv7.

## 1.1.0
- Interfaccia, porte TCP, porte UDP e ping configurabili dalla scheda Configurazione.
- Controllo delle regole con `nft -c` prima di applicarle.

## 1.0.1
- Tolta la porta UDP 8899.

## 1.0.0
- Prima versione: regole fisse per `end0.20`.
