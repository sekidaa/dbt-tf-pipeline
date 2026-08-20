resource "google_artifact_registry_repository" "dbt" {
  location      = var.region
  repository_id = var.artifact_repo_id
  description   = "dbt 実行用コンテナイメージ"
  format        = "DOCKER"

  depends_on = [google_project_service.required]
}

locals {
  dbt_image_url = format(
    "%s-docker.pkg.dev/%s/%s/%s:%s",
    var.region,
    var.project_id,
    google_artifact_registry_repository.dbt.repository_id,
    var.image_name,
    var.image_tag,
  )
}
