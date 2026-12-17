output "cron_line" {
  description = "Linha instalada no crontab."
  value       = local.cron_line
}

output "log_file" {
  description = "Log do watchdog (só recebe linhas quando há falha ou recuperação)."
  value       = local.log_file
}

output "runner" {
  description = "Runner gerado; rode à mão para testar."
  value       = local.runner_path
}
