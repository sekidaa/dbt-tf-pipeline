FROM python:3.11-slim

# profiles.yml をカレントに置くため、dbt の探索先を固定する
ENV DBT_PROFILES_DIR=/usr/app/dbt \
    PYTHONUNBUFFERED=1

WORKDIR /usr/app/dbt

# 依存だけ先に入れてレイヤキャッシュを効かせる
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . /usr/app/dbt

# dbt パッケージをイメージに焼き込む（実行時のネットワーク依存を消す）
RUN dbt deps

# 実行ユーザーを非 root に落とす
RUN useradd --create-home --uid 1001 dbtuser \
    && chown -R dbtuser:dbtuser /usr/app/dbt
USER dbtuser

ENTRYPOINT ["dbt"]
CMD ["build", "--target", "prod"]
