variable "project_id" {
  description = "GCP のプロジェクト ID"
  type        = string
}

variable "region" {
  description = "リソースをデプロイするリージョン"
  type        = string
  default     = "asia-northeast1"
}

variable "bq_location" {
  description = "BigQuery データセットのロケーション"
  type        = string
  default     = "asia-northeast1"
}

variable "dbt_dataset" {
  description = "dbt が書き込み先とする BigQuery データセット名"
  type        = string
  default     = "dbt_dataset"
}

variable "artifact_repo_id" {
  description = "Artifact Registry のリポジトリ ID"
  type        = string
  default     = "dbt-repo"
}

variable "image_name" {
  description = "dbt 実行イメージ名"
  type        = string
  default     = "dbt-runner"
}

variable "image_tag" {
  description = "参照するイメージタグ。CI は同じタグに push する"
  type        = string
  default     = "latest"
}

variable "schedule_cron" {
  description = "Cloud Scheduler の cron 式"
  type        = string
  default     = "0 3 * * *"
}

variable "schedule_time_zone" {
  description = "cron のタイムゾーン"
  type        = string
  default     = "Asia/Tokyo"
}

variable "github_repository" {
  description = "GitHub Actions を許可するリポジトリ（owner/repo 形式）"
  type        = string
}

variable "job_timeout_seconds" {
  description = "Cloud Run Job のタイムアウト秒数"
  type        = number
  default     = 1800
}
