# dbt-tf-pipeline

GCP 上で dbt を定期実行するデータ変換基盤。インフラは Terraform で管理し、
コンテナイメージのビルドと配信は GitHub Actions で自動化している。

## アーキテクチャ

```text
Cloud Scheduler ──POST──> Cloud Workflows ──run──> Cloud Run Job ──query──> BigQuery
   (毎日 03:00 JST)          (実行監視・失敗検知)      (dbt build)          (dbt_dataset)

GitHub (main push) ──OIDC──> Artifact Registry (dbt-runner:latest)
```

| 役割 | サービス |
| --- | --- |
| スケジュール | Cloud Scheduler |
| オーケストレーション | Cloud Workflows |
| 実行環境 | Cloud Run Jobs |
| イメージ管理 | Artifact Registry |
| データウェアハウス | BigQuery |
| IaC | Terraform (GCS backend) |
| CI/CD | GitHub Actions + Workload Identity Federation |

## ディレクトリ構成

```text
dbt-tf-pipeline/
├── .github/workflows/
│   ├── ci.yml                 # PR 時: terraform validate / dbt parse / docker build
│   └── deploy.yml             # main push 時: イメージのビルドと Artifact Registry への push
├── app/                       # dbt プロジェクト
│   ├── Dockerfile
│   ├── requirements.txt       # dbt-bigquery をバージョン固定
│   ├── dbt_project.yml
│   ├── packages.yml
│   ├── profiles.yml           # 接続情報は環境変数から注入
│   └── models/
│       ├── _sources.yml
│       ├── staging/
│       │   ├── stg_usa_names.sql
│       │   └── _stg__models.yml
│       └── marts/
│           ├── mart_name_trends.sql
│           └── _marts__models.yml
└── infra/                     # Terraform
    ├── provider.tf
    ├── backend.tf
    ├── variables.tf
    ├── terraform.tfvars.example
    ├── apis.tf
    ├── artifact_registry.tf
    ├── bigquery.tf
    ├── iam.tf
    ├── cloud_run.tf
    ├── workflows.tf
    ├── workflow.yaml
    ├── scheduler.tf
    ├── github_oidc.tf
    └── outputs.tf
```

## データモデル

現在のソースは BigQuery 公開データセット `bigquery-public-data.usa_names` を使用している。
`app/models/_sources.yml` の source ブロックを差し替えれば、下流のモデルはそのまま動作する。

| モデル | 種別 | 内容 |
| --- | --- | --- |
| `stg_usa_names` | view | 型変換と表記統一 |
| `mart_name_trends` | table | 年 × 州 × 性別ごとの上位10件。`birth_year` でレンジパーティション、`state_code` / `gender` でクラスタリング |

テストは `not_null` / `accepted_values` / `dbt_utils.unique_combination_of_columns` を定義しており、
`dbt build` が変換とテストを一括で実行する。

## セットアップ

### 1. state 用バケットの作成

Terraform 自身の state を置く場所は Terraform では作れないため、先に手で作る。

```bash
export PROJECT_ID=your-gcp-project-id
gsutil mb -l asia-northeast1 -p "$PROJECT_ID" "gs://${PROJECT_ID}-tfstate"
gsutil versioning set on "gs://${PROJECT_ID}-tfstate"
```

### 2. Terraform の適用

API の有効化、Artifact Registry、BigQuery データセット、サービスアカウント、
Cloud Run Job、Workflows、Scheduler、Workload Identity Federation をすべて構築する。

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars   # 実値を記入する
terraform init -backend-config="bucket=${PROJECT_ID}-tfstate"
terraform apply
```

初回はイメージが未 push のため Cloud Run Job の実行は失敗する。手順 3 の後に実行すること。

### 3. GitHub Secrets の登録

```bash
terraform output workload_identity_provider   # -> WIF_PROVIDER
terraform output ci_service_account_email     # -> WIF_SERVICE_ACCOUNT
```

上記 2 件と `GCP_PROJECT_ID` をリポジトリの Secrets に登録する。
サービスアカウントキー JSON は発行しない。

### 4. 初回デプロイ

`main` への push で `deploy.yml` が起動し、イメージが Artifact Registry に push される。
Cloud Run Job は実行のたびにタグを解決するため、Terraform の再適用は不要。

### 5. 動作確認

```bash
gcloud workflows run dbt-orchestration-workflow \
  --location=asia-northeast1 \
  --data='{"region":"asia-northeast1","job_id":"dbt-execution-job"}'
```

## ローカル実行

```bash
gcloud auth application-default login
cd app
pip install -r requirements.txt
dbt deps
GCP_PROJECT_ID=$PROJECT_ID DBT_DATASET=dbt_dataset dbt build --target prod
```

## 権限設計

最小権限を原則とし、プロジェクト全体への広い権限は付与していない。

| サービスアカウント | 権限 | スコープ |
| --- | --- | --- |
| `dbt-runner-sa` | `bigquery.jobUser` | プロジェクト（ジョブ発行に必須） |
| `dbt-runner-sa` | `bigquery.dataEditor` | データセット単位 |
| `dbt-workflow-sa` | `run.invoker` / `run.viewer` | Cloud Run Job 単位 |
| `dbt-scheduler-sa` | `workflows.invoker` | プロジェクト |
| `github-actions-sa` | `artifactregistry.writer` | リポジトリ単位 |

## クリーンアップ

```bash
cd infra
terraform destroy
```

## ライセンス

MIT
