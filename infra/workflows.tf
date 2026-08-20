resource "google_workflows_workflow" "dbt" {
  name            = "dbt-orchestration-workflow"
  region          = var.region
  description     = "dbt Cloud Run Job の起動と完了待ちを行う"
  service_account = google_service_account.workflow.id

  source_contents = file("${path.module}/workflow.yaml")

  depends_on = [
    google_project_service.required,
    google_cloud_run_v2_job.dbt,
  ]
}
