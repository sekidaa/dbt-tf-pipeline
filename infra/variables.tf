variable "project_id" {
  description = "GCPのプロジェクトID"
  type        = string
}

variable "region" {
  description = "リソースをデプロイするリージョン"
  type        = string
  default     = "asia-northeast1"
}

variable "dbt_image_url" {
  description = "Artifact Registry等に格納されたdbtのDockerイメージURL"
  type        = string
}