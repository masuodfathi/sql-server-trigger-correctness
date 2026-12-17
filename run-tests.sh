#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")"

CONTAINER="${CONTAINER:-sql-trigger-lab}"
WORK_DIR="/tmp/trigger-lab"

echo "Preparing regression tests..."

docker exec "$CONTAINER" mkdir -p "$WORK_DIR"

for file in [0-9][0-9]_*.sql; do
    docker cp "$file" "$CONTAINER:$WORK_DIR/"
done

echo "Running SQL Server regression tests..."

docker exec \
    -w "$WORK_DIR" \
    "$CONTAINER" \
    bash -c '
        set -euo pipefail

        export SQLCMDPASSWORD="${MSSQL_SA_PASSWORD:?SQL Server password is missing}"

        exec /opt/mssql-tools18/bin/sqlcmd \
            -S localhost,1433 \
            -U sa \
            -C \
            -d master \
            -b \
            -i 20_run_regression_suite.sql
    '

echo "Regression suite completed successfully."