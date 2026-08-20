resource "google_bigquery_dataset" "dbt" {
  dataset_id                 = var.dbt_dataset
  location                   = var.bq_location
  description                = "dbt が生成するテーブル・ビューの出力先"
  delete_contents_on_destroy = true

  depends_on = [google_project_service.required]
}

# データセット単位で dbt 用 SA に編集権限を与える（プロジェクト全体には与えない）
resource "google_bigquery_dataset_iam_member" "dbt_editor" {
  dataset_id = google_bigquery_dataset.dbt.dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.dbt.email}"
}
