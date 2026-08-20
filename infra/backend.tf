# state を GCS に置く。
# バケットは Terraform 管理外で先に作る（chicken-and-egg を避けるため）:
#   gsutil mb -l asia-northeast1 gs://<PROJECT_ID>-tfstate
#   gsutil versioning set on gs://<PROJECT_ID>-tfstate
#
# 初期化時に bucket を渡す:
#   terraform init -backend-config="bucket=<PROJECT_ID>-tfstate"
terraform {
  backend "gcs" {
    prefix = "dbt-tf-pipeline"
  }
}
