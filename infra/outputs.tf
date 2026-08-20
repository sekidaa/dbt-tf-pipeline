output "dbt_image_url" {
  description = "CI が push すべきイメージ URL"
  value       = local.dbt_image_url
}

output "workload_identity_provider" {
  description = "GitHub Actions の workload_identity_provider に設定する値"
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "ci_service_account_email" {
  description = "GitHub Actions の service_account に設定する値"
  value       = google_service_account.ci.email
}

output "cloud_run_job_name" {
  value = google_cloud_run_v2_job.dbt.name
}

output "bigquery_dataset" {
  value = google_bigquery_dataset.dbt.dataset_id
}
