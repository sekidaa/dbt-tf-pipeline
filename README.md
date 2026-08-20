# dbt-tf-pipeline

## 概要
GCP環境上でdbt（data build tool）を実行するためのデータパイプライン基盤。
データ変換処理をCloud Run Jobsのコンテナ上で実行し、Cloud Workflowsによる処理制御とCloud Schedulerによる定期実行を行う。インフラ構成はTerraformを用いてコード化（IaC）されている。

## アーキテクチャ構成
* **コンピューティング**: Cloud Run Jobs (Dockerコンテナによるdbt実行)
* **オーケストレーション**: Cloud Workflows
* **スケジューラ**: Cloud Scheduler (毎日 03:00 JST 実行)
* **コンテナ管理**: Artifact Registry
* **権限管理**: Cloud IAM (Cloud Run用およびWorkflows用の個別サービスアカウント)

## ディレクトリ構成
```text
dbt-tf-pipeline/
├── app/                   # アプリケーション層
│   ├── Dockerfile         # dbt実行環境のコンテナ定義
│   ├── dbt_project.yml    # dbtプロジェクトの基本設定
│   └── profiles.yml       # BigQueryへの接続認証設定
└── infra/                 # インフラストラクチャ層
    ├── main.tf            # GCPリソース定義 (Cloud Run, IAM等)
    ├── provider.tf        # Terraformプロバイダ設定
    ├── variables.tf       # 変数定義
    ├── terraform.tfvars   # 環境変数（プロジェクトID等）の実値
    └── workflow.yaml      # Workflowsのステップ定義
```

## 事前準備（要件）
* Google Cloud CLI (`gcloud`) の設定済み環境
* Terraform (v1.9.5以上)
* 対象のGCPプロジェクトにおける適切なIAM権限（Owner または Editor 等）

## デプロイ手順

### 1. GCP APIの有効化とサービスエージェントの作成
GCPプロジェクトに対して必要なAPIを有効化し、Workflows用サービスエージェントを作成する。
```text
gcloud services enable iam.googleapis.com \
    run.googleapis.com \
    workflows.googleapis.com \
    cloudscheduler.googleapis.com \
    cloudresourcemanager.googleapis.com \
    artifactregistry.googleapis.com \
    cloudbuild.googleapis.com

gcloud beta services identity create --service=workflows.googleapis.com --project=YOUR_PROJECT_ID
```

### 2. コンテナイメージのビルドとプッシュ
`app` ディレクトリにて、Artifact Registry リポジトリを作成し、Cloud Build でコンテナイメージをプッシュする。
```text
cd app
gcloud artifacts repositories create dbt-repo --repository-format=docker --location=asia-northeast1
gcloud builds submit --tag asia-northeast1-docker.pkg.dev/YOUR_PROJECT_ID/dbt-repo/dbt-runner:latest .
```

### 3. インフラストラクチャの適用
`infra` ディレクトリにて Terraform を実行し、GCPリソースを構築する。  
※事前に `terraform.tfvars` 内の `project_id` と `dbt_image_url` が正しい値に設定されていることを確認すること。
```text
cd ../infra
terraform init
terraform apply
```

## クリーンアップ
デプロイしたリソースを削除する場合は以下のコマンドを実行する。
```text
cd infra
terraform destroy
```
