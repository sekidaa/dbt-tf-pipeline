FROM python:3.11-slim
RUN pip install --no-cache-dir dbt-bigquery
WORKDIR /usr/app/dbt
COPY . /usr/app/dbt
ENTRYPOINT ["dbt"]
