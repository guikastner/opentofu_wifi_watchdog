# opentofu_wifi_watchdog

Watchdog do Wi-Fi do Orange Pi, com deploy feito pelo OpenTofu.

Motivo: em 17/12/2026 o `wlan0` perdeu a rede às 03:12 (Brasília) e só voltou
com um reboot ~6 h depois. Nesse tempo todos os túneis Cloudflare ficaram fora
(`network is unreachable`).

## O que faz

![Linha do tempo de uma queda: falha 1 registra, falha 2 reconecta, falha 3 reinicia o rádio](https://kroki.io/excalidraw/svg/eNrtm0ty2zYYx_c6BUbdJFObJQnwIe-StJlm0-mMO5NF1QVEghLGFMDw4Ucy7rIH6A0yXfQAPYJv0pMUoCi-bFFwQpuWS2ssicBHEPzwxw8gPujTBEzTq4hMT8CUXHo4pH6ML6ZHIvmcxAnlTOSY8jDhWezldouMhr4WXeVWJCRrwtJEZPw6AeCT-AdT6ku7mHgpZsuQHJuOtAXVpcqsIv1SXkXffL8S343twQX105XMNIqEFaHLVSpNtimbck5AcZikMT8jb3jIY3mlbwwiX8V1Ftg7W8Y8Y35lgC3fDYLCIKBheJpe5QVOV9hbZfH23E3B77cVqieWZyRcOLCwF5dZrhhJpGuMTRKPsEfT_Ab1orqyNtE7P_ffb0UdYrwm76QLWRaGZWHMLwrLfVz6Esqj66I2hMjTTGdzWLWg0Uj4ibO8Jbd2NPleNGOanxvgMCGFs-Q1f6jat6pNFvl4Y14UHFJ21rAIuXdWlTcpalhXR0ou02PTbQlDpu7SBIKaYVr7dGFDzbF6UUYaY5ZEOBa3f0DqqFK3anAV1eA-khqKFpctLZyCgYd9DCywpmzOIsqWYCmKu8BXR3NmaPnrCLha_iqcx2O6pAyHv3xFGQFn6Sn9KO_ccKqkt3hNw6vqXmQ1X4V0Kf029cS9k3haui-lgphl7pr6fljpKSHCD3nxhRw9UTwWSXGr9aTZjyXWNNO6q7vUYDpTgCk0umhqzB6MpkEQwMXzoulMsf_MhqYp1Ltp2hTFXTi9LYwRpy2cQl1NDlu7R8apSFphYMzZC13S8OWcJTf_gJgsqfAe3sFPpZMOFpjQUACm5Q40_QwC38XucwImNBR7iDE4MM1uYDZFMc4_vwyYpqIczAGBaQr2_W5s6ScAwZmEBMCCgj7pxKbSqYcLT6gAT9cZDJ7ezJs9K3hCxd4CB4cn6oZnUxTQ1Pai07U0fSRnTQtIUQtoQHLCHH9WgT-fJAJQ-Dv5NmccxDeffcrBe3r8lnZS9N7FHC5RLQWiGoY9IrUvpFqK3cgaHKl2N1JbqhgnpF-GVVtRD_aQC6Lf2pKIsJpXRqIKYIvC7oVQpXMPDKA4jvnFMWxHkvLkesQA1nuI0-odbrtz_J_nG01wmneAUzGOBJ1H7SgRp1XAERTvRdOJz_xj44JtntvKnJQWwvE4Tl9JEa0IbvqKML-e0ZBaiJP0DV-vaSrq_7OsUJM0stTXlPmULdtlNpN3jwX7QmMQaW59ijDTWpMER9dQS-5IV5xho5mlW87zHwoUY2NwmNhYQtaS3knEhaB2IP8umzra7YdFO-oP7bM9aLf0Ee29oV0xqAVnI9r7RPtG6kjfI3VnNkq9L6kjxYAd0kepP4DUjT1SN3R31HpvWlcMvSFj1HqfWq9W95B532AzRK15eznPqRbGe1rbW5iBuVg8p7U9pBhcRObQa3sI3iPWDC1Xa5PwtixQGVMZF_ZyMSjGzhAcZmEvXGZrsBLPaSB_XmM-ycC_f_wJPpIYAw7yZyifx3NGyr034EOGWcpBStYRBwH1eAYCvnMjzwNc4iCXCRHaM-tAulX1tnLNsNoGZz1QeKX3nubjZEWewMRDMVSJ0BOfeGybHsgmP5zVQmR1jy7IsTWjpnjr1mqhZWquXv9rrx2a49phU_KKYUVkDTLanPMw5dmOcaKReZCrhcje91xp2l2IPzbcW4xHI-M7Ga8YN0X2E2d82fZAtvkBQd7Ztz0ANSnvoJHyX0t5xRgockbK90n5jeD3xECt-naY9h4pW3c0c1R3t7oV459omPjnh4z4WO5aiaj4fEEuNdFg8MQwgE9vPseUvwRS4xiIB1iSAGFTbMkWFyBsla1Fzs3fN3_t2i7Td_lPvI9N8hFuiqPoNBWtUoz503NKLl7f_VO-oPhhtBAb9Ys72wxRssNKzZN86nA9uf4Pga8U5Q==)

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

![Deploy: tfvars e script → tofu apply → runner, crontab e NetworkManager](https://kroki.io/excalidraw/svg/eNrtm91u2zYUx-_9FIJ30xWzK1Iflgrsou02rBctBmTALpahoCXa5iKTBkXb8Yo81R5hLzZSkq2PRRKVJdWUyUZimzykqMM_fzrgkT5PjKk47fD0tTHFtwGKSMjRcfqNLD5gHhNGZQ1UP2O250Fit9yTKJzvTokVjvAWUxHLil8nhvFZ_hlTEio7jgOB6DrCM6hMjfxIl5qs_FYdxEy_n-R3O_t-JKHYqLpz5QaT9UbIEj8rSHt5bWQ_Y8HZDX7HIsbVcb4CWL2zoyxRcLPmbE_D3GC1woHvZwYrEkVX4pR0ON2gYLPn57Zpx7-cx1MsvLSImfReZi8Ps95QHCu_gLSI7VBAhDo9YGbDVaPZvQ8T5_2WjYGjLX6v_Ef3UXTpjIZZZ4mDL5601K-7bDQYh_nY8tkDpYKPjCazmJmR-Ds5gyJpuUJRjDNXqSN-n09tPpb9LkSpedZvROhNySJiwU3e3yQbX1EYAt-KmVXRhCqskYML506bIGxn_jiSEBzReIe4PPMBySIvzWRg6cnA-kIyyOZazXEy15yjFePbuVgdEI-v6QvKttgIkcFxiL_OvMU4WROKop-7NVsxKq7IH-r0gJcX_YC2JDrlI1aDeRORtXLONJBniPn04iNBJAsvtVsShlGumRjLs026d9OiQHaPZBGvzJAy-_GsUDCHzn2rIcek3RGTwB85-WBO2noLxO6bk44-JyEYQdkZlI6eDpxeQBkHnOxE_OqaHsmKfDoiEWxCtp7HmxpEtjYYLBxdDThadpGOoEJH4FXXwkVI_xaPyAm91eo54dHVWxZu33hcNOOxrAjblTJrEwVcnCE6AlKZLfSUsOgnkmSrvYF2u-hUFzNWDQoAhPBpAeg_KgA9DQC6xXCgGhy6TxUcLuEKLpfPiX6enua9vunnN9OvJAf4z-DQHYPDZvb5ejrwe2Ffsg9XjfQ-8T2VqKmPEPVaDTZMBGZXTALgjKB8KCjPMXbbCjnb9YdKADqwEliLEZZdYQmAphZAL7gMuCLM8pq-fOUYL9N3DSMbTIcLRtgVjNAaI8iHg1EzDwN6T8QAq0sQ6YxRZHcwaiZjQD_ZmI9YHBm_-YAoWmN-TdFeMAkdKvkw41hwguNvzRpSdmk7XHTqJGZ8rzGmtJ8KndjHAX5WW49AMzUDes_NgJbkTFkT98SU9ojOFnRqpmdAP_mZS34lYutr-iL-609ltUFxXQq7tcHAIIk4Z8cZqCZnkuJilrK4De9Vt-DN6ipw_s8b8GU-wnv4qJmbAe4XXRM7RvL7wIzsfzZ18jP5SF1wrjt7yZATnlZPLjbS9YiLN0pHG4zK3sI0LFaU1BahWLxj2y0R8gx-UkMqY0X1-pbQkNB1tc9ycYPaF13UDq1Wuc9GvTfqXTMDBRaD0ftsWIL3WgTvlPbOqndv3iN4fxR8k-A100_AG47g_WEIPg3rW9JqjgPnduH2VLca11vOHFbvKjA1A3vbd0xn8fwDe83UGugnt7bGHNWE8IWqYrDuPm2wbj9asA7NTjR3W2lujiyvZznUTJBBczAsN4dDctiS9HMs_0zqdIvGnlfk7oK5axZeYOR6I9ehZhIQ9pMEJFSqKqpDe7l2mHSHnejutdJ9DNUb8a77uBUcDN6HFKnDltylY1tzt7AXY4JqqC5Dea_Id9MeAd8MeM1kJuwnmYl-30td1fC9VDlMvNstePe8MXh_PLprZiKhPQbvTwD3luyq54_B-yOzXTPbCvvJtuI44PiAa-Berh0Y3VPBuy0PM1kFtlvVbXbblmouvtxR7c1q18yjQrcXtYdYeen02uB4yw7YQIZsvkFGyAx1f6qBjQOLhHr0Pb3NagZqFsaDO_qPr6FJcgWbot3uSkg_Zxf06YHg49t7H2FXr-TYUj4kzM4svQSpBalUjJO44G5y9zfVJuEA)

    cp terraform.tfvars.example terraform.tfvars   # colocar o nome da rede
    tofu init
    tofu apply
    crontab -l | grep opentofu_wifi_watchdog

`tofu destroy` remove a linha do crontab e volta `autoconnect-retries` ao padrão.

## Testar sem derrubar a rede

    DRY_RUN=1 CONN=x STATE_DIR=/tmp/wdtest CHECK_HOSTS=192.0.2.1 scripts/wifi_watchdog.sh

Rodando várias vezes seguidas, mostra as ações que seriam executadas em cada passo.

## Diagramas

Renderizados pelo [Kroki](https://kroki.io) a partir de arquivos **Excalidraw** em
`docs/diagrams/` (também abrem em [excalidraw.com](https://excalidraw.com)).
Para alterar, edite o `build.py`, rode o comando abaixo e cole as URLs novas aqui:

    python3 docs/diagrams/build.py
