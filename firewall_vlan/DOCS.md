# Firewall VLAN

Home Assistant OS non ha un firewall configurabile: se HA ha un'interfaccia in
una VLAN di dispositivi IoT o ospiti, quei dispositivi vedono tutte le porte di
HA (interfaccia 8123, SSH, MQTT, Node-RED, le altre app…).

Questa app applica al sistema una tabella **nftables** (`inet firewall_vlan`)
che, sull'interfaccia scelta:

- lascia passare le **risposte** alle connessioni aperte da Home Assistant
  (è HA che comanda i dispositivi: ESPHome, WiZ, Xiaomi, Chromecast…);
- lascia passare solo le **porte TCP e UDP** elencate nella configurazione;
- scarta tutto il resto;
- blocca il **transito**: un dispositivo della VLAN non può usare HA come ponte
  verso i container delle app o verso altre reti.

Le altre interfacce di HA (la LAN principale) non vengono toccate.

## Configurazione

| Opzione | Significato | Predefinito |
|---|---|---|
| `interfaccia` | Interfaccia di HA nella VLAN da proteggere, come la mostra il sistema (VLAN 20 sulla scheda `end0` → `end0.20`) | `end0.20` |
| `porte_tcp` | Porte TCP di HA raggiungibili dai dispositivi | `1883`, `8883` (MQTT) |
| `porte_udp` | Porte UDP di HA raggiungibili dai dispositivi | `5353` (mDNS), `1900` (SSDP), `38900` (WiZ) |
| `ping` | I dispositivi possono fare ping a HA | `true` |

Dopo una modifica: **Salva** e **Riavvia** l'app.

Porte utili:

| Porta | A cosa serve |
|---|---|
| UDP 5353 | mDNS: annunci di Chromecast, ESPHome, stampanti… |
| UDP 1900 | SSDP/UPnP: annunci di TV, DLNA, bridge. Con la 1900 nella lista passano anche le risposte SSDP alle ricerche di HA |
| UDP 38900 | Lampadine WiZ: aggiornamenti di stato verso HA |
| TCP 1883 / 8883 | MQTT (normale / TLS), se dei dispositivi pubblicano sul broker di HA |
| TCP 8123 | Interfaccia di HA: serve solo se un dispositivo deve scaricare file da HA (es. TTS su un Chromecast) |

## Funzionamento

- All'avvio l'app genera le regole da `options.json`, le controlla con
  `nft -c` e solo se sono valide le applica. Se non sono valide scrive l'errore
  nel **Registro** e si ferma (HA resta senza filtro).
- Ogni 5 minuti controlla che la tabella ci sia ancora e se serve la riapplica.
- **Fermare l'app toglie il filtro.** È il modo per tornare indietro.
- Con **Avvio all'accensione** attivo il filtro si riapplica a ogni riavvio.

L'app usa la rete del sistema (`host_network`) e il permesso `NET_ADMIN`, che
servono per modificare il firewall di Home Assistant OS.
