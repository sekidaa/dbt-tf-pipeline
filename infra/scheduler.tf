resource "google_cloud_scheduler_job" "dbt" {
  name        = "dbt-daily-schedule"
  description = "毎日 ${var.schedule_time_zone} の cron に従って dbt Workflow を起動する"
  region      = var.region
  schedule    = var.schedule_cron
  time_zone   = var.schedule_time_zone

  attempt_deadline = "320s"

  retry_config {
    retry_count          = 3
    min_backoff_duration = "10s"
    max_backoff_duration = "300s"
  }

  http_target {
    http_method = "POST"
    uri = format(
      "https://workflowexecutions.googleapis.com/v1/projects/%s/locations/%s/workflows/%s/executions",
      var.project_id,
      var.region,
      google_workflows_workflow.dbt.name,
    )

    headers = {
      "Content-Type" = "application/json"
    }

    # Workflows の実行引数。region / job_id をハードコードせずに渡す
    body = base64encode(jsonencode({
      argument = jsonencode({
        region = var.region
        job_id = google_cloud_run_v2_job.dbt.name
      })
      callLogLevel = "LOG_ERRORS_ONLY"
    }))

    oauth_token {
      service_account_email = google_service_account.scheduler.email
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
    }
  }

  depends_on = [google_project_iam_member.scheduler_workflows_invoker]
}
