resource "google_cloud_run_v2_job" "dbt" {
  name     = "dbt-execution-job"
  location = var.region

  # イメージは CI が同じタグに push し直す運用のため、
  # タグ文字列自体は Terraform 管理下に置いたまま差分を出さない
  deletion_protection = false

  template {
    template {
      service_account = google_service_account.dbt.email
      timeout         = "${var.job_timeout_seconds}s"
      max_retries     = 1

      containers {
        image = local.dbt_image_url

        # ENTRYPOINT が dbt なので args のみ指定する
        args = ["build", "--target", "prod"]

        env {
          name  = "GCP_PROJECT_ID"
          value = var.project_id
        }
        env {
          name  = "DBT_DATASET"
          value = google_bigquery_dataset.dbt.dataset_id
        }
        env {
          name  = "BQ_LOCATION"
          value = var.bq_location
        }

        resources {
          limits = {
            cpu    = "2"
            memory = "2Gi"
          }
        }
      }
    }
  }

  depends_on = [
    google_project_service.required,
    google_artifact_registry_repository.dbt,
  ]
}
