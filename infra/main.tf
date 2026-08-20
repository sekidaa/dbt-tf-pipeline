# ------------------------------------------------------------------------------
# 1. Service Account & IAM (権限設定)
# ------------------------------------------------------------------------------

# dbt実行用サービスアカウント
resource "google_service_account" "dbt_sa" {
  account_id   = "dbt-runner-sa"
  display_name = "Service Account for dbt Cloud Run Job"
}

# dbt用SAにBigQuery管理者権限を付与（本番環境に応じて適切な最小権限に絞り込み可能）
resource "google_project_iam_member" "dbt_bq_admin" {
  project = var.project_id
  role    = "roles/bigquery.admin"
  member  = "serviceAccount:${google_service_account.dbt_sa.email}"
}

# Workflows用サービスアカウント
resource "google_service_account" "workflow_sa" {
  account_id   = "dbt-workflow-sa"
  display_name = "Service Account for dbt Workflow"
}

# Workflows用SAにCloud Runジョブの呼び出し権限を付与
resource "google_project_iam_member" "workflow_run_developer" {
  project = var.project_id
  role    = "roles/run.developer"
  member  = "serviceAccount:${google_service_account.workflow_sa.email}"
}


# ------------------------------------------------------------------------------
# 2. Cloud Run Jobs (dbt実行環境)
# ------------------------------------------------------------------------------
resource "google_cloud_run_v2_job" "dbt_job" {
  name     = "dbt-execution-job"
  location = var.region

  template {
    template {
      # 1のSAを指定してBigQuery操作を可能にする
      service_account = google_service_account.dbt_sa.email

      containers {
        image = var.dbt_image_url

        # コンテナ起動時に実行するdbtコマンド指定（必要に応じて上書き）
        command = ["dbt"]
        args    = ["run", "--profiles-dir", "."]

        resources {
          limits = {
            cpu    = "2"
            memory = "2048Mi"
          }
        }
      }
      # タイムアウト設定（例: 30分）
      timeout = "1800s"
    }
  }
}


# ------------------------------------------------------------------------------
# 3. GCP Workflows (オーケストレーション)
# ------------------------------------------------------------------------------
resource "google_workflows_workflow" "dbt_workflow" {
  name            = "dbt-orchestration-workflow"
  region          = var.region
  description     = "Orchestrates dbt Cloud Run Job execution"
  service_account = google_service_account.workflow_sa.id

  # 外部のworkflow.yamlファイルを読み込んで適用
  source_contents = file("${path.module}/workflow.yaml")

  depends_on = [google_cloud_run_v2_job.dbt_job]
}


# ------------------------------------------------------------------------------
# 4. Cloud Scheduler (定期実行トリガー)
# ------------------------------------------------------------------------------
resource "google_cloud_scheduler_job" "dbt_schedule" {
  name        = "dbt-daily-schedule"
  description = "Triggers dbt workflow every day at 3:00 AM JST"
  schedule    = "0 3 * * *" # Cron形式 (UTC) ※必要に応じてタイムゾーン指定
  time_zone   = "Asia/Tokyo"
  region      = var.region

  http_target {
    http_method = "POST"
    # Workflowsの起動APIエンドポイントURLを指定
    uri = "https://workflowexecutions.googleapis.com/v1/projects/${var.project_id}/locations/${var.region}/workflows/${google_workflows_workflow.dbt_workflow.name}/executions"

    # Cloud SchedulerがWorkflowsを叩くためのOAuthトークン設定
    oauth_token {
      service_account_email = google_service_account.workflow_sa.email
    }
  }
}