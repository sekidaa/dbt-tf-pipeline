# ------------------------------------------------------------------------------
# dbt 実行用サービスアカウント
# ------------------------------------------------------------------------------
resource "google_service_account" "dbt" {
  account_id   = "dbt-runner-sa"
  display_name = "dbt Cloud Run Job 実行用"

  depends_on = [google_project_service.required]
}

# クエリジョブの発行権限。データへの権限はデータセット単位で別途付与する
# （bigquery.jobUser はプロジェクト単位でしか付与できない）
resource "google_project_iam_member" "dbt_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.dbt.email}"
}

# ------------------------------------------------------------------------------
# Workflows 用サービスアカウント
# ------------------------------------------------------------------------------
resource "google_service_account" "workflow" {
  account_id   = "dbt-workflow-sa"
  display_name = "dbt オーケストレーション用"

  depends_on = [google_project_service.required]
}

# Cloud Run Job の起動権限。ジョブ単位に限定する
resource "google_cloud_run_v2_job_iam_member" "workflow_invoker" {
  project  = var.project_id
  location = google_cloud_run_v2_job.dbt.location
  name     = google_cloud_run_v2_job.dbt.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.workflow.email}"
}

# 実行状態の参照権限（executions.get 用）
resource "google_cloud_run_v2_job_iam_member" "workflow_viewer" {
  project  = var.project_id
  location = google_cloud_run_v2_job.dbt.location
  name     = google_cloud_run_v2_job.dbt.name
  role     = "roles/run.viewer"
  member   = "serviceAccount:${google_service_account.workflow.email}"
}

resource "google_project_iam_member" "workflow_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.workflow.email}"
}

# ------------------------------------------------------------------------------
# Cloud Scheduler 用サービスアカウント
# ------------------------------------------------------------------------------
resource "google_service_account" "scheduler" {
  account_id   = "dbt-scheduler-sa"
  display_name = "Workflows 起動用"

  depends_on = [google_project_service.required]
}

# ここが元コードで欠けていた権限。これが無いと Scheduler は 403 で失敗する
resource "google_project_iam_member" "scheduler_workflows_invoker" {
  project = var.project_id
  role    = "roles/workflows.invoker"
  member  = "serviceAccount:${google_service_account.scheduler.email}"
}

# 公開データセット（bigquery-public-data）を読むための権限。
# 公開データセットは allAuthenticatedUsers に閲覧権限を持つが、
# この集合にサービスアカウントは含まれないため、明示的な付与が必要。
resource "google_project_iam_member" "dbt_data_viewer" {
  project = var.project_id
  role    = "roles/bigquery.dataViewer"
  member  = "serviceAccount:${google_service_account.dbt.email}"
}