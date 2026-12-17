# opentofu_wifi_watchdog

Watchdog do Wi-Fi do Orange Pi, com deploy feito pelo OpenTofu.

Motivo: em 17/12/2026 o `wlan0` perdeu a rede às 03:12 (Brasília) e só voltou
com um reboot ~6 h depois. Nesse tempo todos os túneis Cloudflare ficaram fora
(`network is unreachable`).

## O que faz

A cada 5 minutos (`schedule`), `scripts/wifi_watchdog.sh` pinga o gateway, o `1.1.1.1` e o `8.8.8.8`
pela interface Wi-Fi (basta um responder). Se nenhum responder:

| Falhas seguidas | Ação |
|---|---|
| 2 (`reconnect_after`, ~10 min) | `nmcli dev disconnect` + `nmcli con up` |
| 3 (`radio_after`, ~15 min) | desliga e liga o rádio Wi-Fi e reconecta |
| a cada 6 depois (`radio_every`, ~30 min) | repete o ciclo do rádio |

Quando a rede volta, registra quanto tempo ficou fora. O log só recebe linhas em
caso de falha ou recuperação: `/DATA/AppData/wifi-watchdog/watchdog.log`.

O apply também coloca `autoconnect-retries=0` (tentativas sem limite) na conexão;
por padrão o NetworkManager desiste depois de 4.

Não precisa de root: o usuário local já tem a permissão `network-control` do
NetworkManager. Por isso não dá para reiniciar a máquina nem recarregar o driver
(`bcmdhd`); se o driver travar de vez, só um reboot resolve.

## Uso

    cp terraform.tfvars.example terraform.tfvars   # colocar o nome da rede
    tofu init
    tofu apply
    crontab -l | grep opentofu_wifi_watchdog

`tofu destroy` remove a linha do crontab e volta `autoconnect-retries` ao padrão.

## Testar sem derrubar a rede

    DRY_RUN=1 CONN=x STATE_DIR=/tmp/wdtest CHECK_HOSTS=192.0.2.1 scripts/wifi_watchdog.sh

Rodando várias vezes seguidas, mostra as ações que seriam executadas em cada passo.
