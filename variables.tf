variable "wifi_interface" {
  description = "Interface Wi-Fi vigiada."
  type        = string
  default     = "wlan0"
}

variable "wifi_connection" {
  description = "Nome da conexão Wi-Fi no NetworkManager (nmcli con show)."
  type        = string
}

variable "check_hosts" {
  description = "Hosts para pingar. Lista vazia = gateway padrão da interface + 1.1.1.1 + 8.8.8.8. Basta um responder."
  type        = list(string)
  default     = []
}

variable "schedule" {
  description = "Frequência da verificação (expressão cron de 5 campos)."
  type        = string
  default     = "*/5 * * * *"

  validation {
    condition     = length(split(" ", trimspace(var.schedule))) == 5
    error_message = "schedule deve ter 5 campos (min hora dia mês dia-semana)."
  }
}

variable "reconnect_after" {
  description = "Falhas seguidas até desconectar e reconectar a rede."
  type        = number
  default     = 2
}

variable "radio_after" {
  description = "Falhas seguidas até desligar e ligar o rádio Wi-Fi."
  type        = number
  default     = 3

  validation {
    condition     = var.radio_after > var.reconnect_after
    error_message = "radio_after deve ser maior que reconnect_after."
  }
}

variable "radio_every" {
  description = "Depois de radio_after, repete o ciclo do rádio a cada N falhas."
  type        = number
  default     = 6
}

variable "unlimited_autoconnect_retries" {
  description = "Coloca autoconnect-retries=0 (sem limite) na conexão; o padrão do NetworkManager desiste após 4 tentativas. No destroy volta ao padrão (-1)."
  type        = bool
  default     = true
}

variable "data_dir" {
  description = "Diretório do log e do estado do watchdog."
  type        = string
  default     = "/DATA/AppData/wifi-watchdog"
}

variable "log_max_bytes" {
  description = "Tamanho máximo do log antes de rotacionar para .log.1."
  type        = number
  default     = 5242880
}

variable "cron_tag" {
  description = "Tag que identifica a linha deste projeto no crontab."
  type        = string
  default     = "opentofu_wifi_watchdog"
}
