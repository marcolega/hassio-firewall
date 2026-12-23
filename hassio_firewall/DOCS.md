# Hass.io Firewall

Home Assistant OS non ha un firewall configurabile: chi sta su una rete
collegata a HA vede tutte le sue porte (interfaccia 8123, SSH, MQTT, Node-RED,
le altre app…). È un problema quando HA ha un piede in una rete di cui non ci si
fida del tutto: una VLAN di dispositivi IoT, una rete ospiti, un access point.

Questa app applica al sistema una tabella **nftables** (`inet hassio_firewall`)
che, sulle interfacce scelte (una o più, qualsiasi: VLAN, scheda di rete, Wi-Fi):

- lascia passare le **risposte** alle connessioni aperte da Home Assistant
  (è HA che comanda i dispositivi: ESPHome, WiZ, Xiaomi, Chromecast…);
- lascia passare solo le **porte TCP e UDP** elencate nella configurazione;
- scarta tutto il resto;
- blocca il **transito**: un dispositivo su quell'interfaccia non può usare HA
  come ponte verso i container delle app o verso altre reti;
- **eccezione, solo per le interfacce elencate in `internet`:** il transito verso
  indirizzi *pubblici* passa (HA fa da router verso internet, come con l'app
  Access Point), mentre resta bloccato tutto ciò che è rete privata
  (10/8, 172.16/12, 192.168/16…), cioè LAN, VLAN, VPN e container.

Le altre interfacce di HA (per esempio la LAN principale) non vengono toccate.

## Configurazione

| Opzione | Significato | Predefinito |
|---|---|---|
| `interfacce` | Elenco delle interfacce di HA da proteggere, come le mostra il sistema: `end0.20` (VLAN 20 sulla scheda `end0`), `eth1`, `wlan0`… Le stesse regole valgono per tutte | `end0.20`, `wlan0` |
| `internet` | Tra le interfacce sopra, quelle i cui dispositivi possono uscire su internet *attraverso HA* (solo indirizzi pubblici). Serve per `wlan0` dell'app Access Point; non serve per una VLAN che esce dal router | `wlan0` |
| `porte_tcp` | Porte TCP di HA raggiungibili dai dispositivi | `1883`, `8883` (MQTT) |
| `porte_udp` | Porte UDP di HA raggiungibili dai dispositivi | `5353` (mDNS), `1900` (SSDP), `38900` (WiZ) |
| `ping` | I dispositivi possono fare ping a HA | `true` |
| `ipv6_vicini` | I dispositivi possono trovare HA in IPv6 sulla rete locale (neighbor discovery). Non apre porte: rende raggiungibili in IPv6 quelle già aperte. Serve per Matter | `true` |

Dopo una modifica: **Salva** e **Riavvia** l'app.

> **Attenzione:** non scegliere l'interfaccia da cui usi Home Assistant (di solito
> la LAN principale, es. `end0`) senza aprire anche la porta TCP `8123`: ti
> chiuderesti fuori dall'interfaccia web. Per rimediare, ferma l'app dall'app
> mobile o con `ha apps stop` dalla console del sistema.

Porte utili:

| Porta | A cosa serve |
|---|---|
| UDP 5353 | mDNS: annunci di Chromecast, ESPHome, stampanti… |
| UDP 1900 | SSDP/UPnP: annunci di TV, DLNA, bridge. Con la 1900 nella lista passano anche le risposte SSDP alle ricerche di HA |
| UDP 67 | DHCP: serve se l'app Access Point (o altro) assegna gli indirizzi su quell'interfaccia |
| UDP 38900 | Lampadine WiZ: aggiornamenti di stato verso HA |
| UDP 5540 | Matter: serve se HA espone dispositivi a Alexa, Google o Apple (es. Matter Hub) e i controller sono su quell'interfaccia. Richiede anche `ipv6_vicini` e la porta 5353 |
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
