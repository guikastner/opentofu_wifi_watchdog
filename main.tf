locals {
  script_path = abspath("${path.module}/scripts/wifi_watchdog.sh")
  build_dir   = abspath("${path.module}/build")
  runner_path = "${local.build_dir}/wifi_watchdog_runner.sh"
  data_dir    = abspath(var.data_dir)
  log_file    = "${local.data_dir}/watchdog.log"
  state_dir   = "${local.data_dir}/state"
  cron_line   = "${trimspace(var.schedule)} ${local.runner_path} # ${var.cron_tag}"

  env = {
    IFACE           = var.wifi_interface
    CONN            = var.wifi_connection
    CHECK_HOSTS     = join(" ", var.check_hosts)
    RECONNECT_AFTER = tostring(var.reconnect_after)
    RADIO_AFTER     = tostring(var.radio_after)
    RADIO_EVERY     = tostring(var.radio_every)
    STATE_DIR       = local.state_dir
  }
}

resource "null_resource" "dirs" {
  triggers = {
    dirs = "${local.build_dir} ${local.state_dir}"
  }

  provisioner "local-exec" {
    command = "mkdir -p '${local.build_dir}' '${local.state_dir}'"
  }
}

# Runner chamado pelo cron: PATH completo (cron tem PATH mínimo), configuração,
# rotação do log e chamada do script versionado.
resource "local_file" "runner" {
  filename        = local.runner_path
  file_permission = "0755"
  content         = <<-EOT
    #!/usr/bin/env bash
    export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    %{for k, v in local.env~}
    export ${k}='${replace(v, "'", "'\"'\"'")}'
    %{endfor~}

    LOG_FILE='${local.log_file}'
    if [ -f "$LOG_FILE" ] && [ "$(stat -c %s "$LOG_FILE")" -gt ${var.log_max_bytes} ]; then
      mv -f "$LOG_FILE" "$LOG_FILE.1"
    fi
    exec '${local.script_path}' >>"$LOG_FILE" 2>&1
  EOT

  lifecycle {
    precondition {
      condition     = fileexists(local.script_path)
      error_message = "Script não encontrado: ${local.script_path}"
    }
  }

  depends_on = [null_resource.dirs]
}

# Linha no crontab identificada por "# <cron_tag>"; o destroy remove só ela.
resource "null_resource" "cron" {
  triggers = {
    tag         = var.cron_tag
    line        = local.cron_line
    runner_hash = local_file.runner.content_sha256
  }

  provisioner "local-exec" {
    interpreter = ["/bin/bash", "-c"]
    command     = <<-EOT
      set -euo pipefail
      chmod +x '${local.script_path}'
      { crontab -l 2>/dev/null | grep -v -- ' # ${self.triggers.tag}$' || true; echo '${self.triggers.line}'; } | crontab -
    EOT
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["/bin/bash", "-c"]
    command     = <<-EOT
      set -euo pipefail
      { crontab -l 2>/dev/null | grep -v -- ' # ${self.triggers.tag}$' || true; } | crontab -
    EOT
  }
}

# Sem isso o NetworkManager desiste de reconectar depois de 4 tentativas.
resource "null_resource" "autoconnect_retries" {
  count = var.unlimited_autoconnect_retries ? 1 : 0

  triggers = {
    connection = var.wifi_connection
  }

  provisioner "local-exec" {
    command = "nmcli con modify '${self.triggers.connection}' connection.autoconnect-retries 0"
  }

  provisioner "local-exec" {
    when       = destroy
    command    = "nmcli con modify '${self.triggers.connection}' connection.autoconnect-retries -1"
    on_failure = continue
  }
}
