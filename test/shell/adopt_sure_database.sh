#!/bin/sh
# Runs bin/adopt-sure-database against throwaway PostgreSQL servers set up the way
# Sure's compose file did. Needs Docker. Run: sh test/shell/adopt_sure_database.sh
set -eu
SCRIPT=$(cd "$(dirname "$0")/../.." && pwd)/bin/adopt-sure-database
IMAGE=${POSTGRES_IMAGE:-postgres:18}
ID="adopt-sure-$$"
failures=0

cleanup() {
  for n in defaults custom fresh; do docker rm -f "$ID-$n" >/dev/null 2>&1 || true; done
  docker network rm "$ID" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT TERM

start() { # NAME USER PASSWORD DATABASE
  docker run -d --name "$ID-$1" --network "$ID" -e POSTGRES_USER="$2" -e POSTGRES_PASSWORD="$3" -e POSTGRES_DB="$4" "$IMAGE" >/dev/null
}
wait_for() { # NAME USER; over TCP, which the image's temporary setup server does not offer
  tries=0
  until docker exec "$ID-$1" pg_isready -q -h 127.0.0.1 -U "$2"; do
    tries=$((tries + 1)); [ "$tries" -lt 60 ] || { echo "PostgreSQL did not start"; exit 1; }
    sleep 1
  done
}
sql() { # NAME USER PASSWORD DATABASE SQL
  docker exec -e PGPASSWORD="$3" "$ID-$1" psql -X -q -t -A -h 127.0.0.1 -U "$2" -d "$4" -c "$5"
}
adopt() { # NAME USER PASSWORD
  docker run --rm -i --network "$ID" -e DB_HOST="$ID-$1" -e POSTGRES_USER="$2" -e POSTGRES_PASSWORD="$3" \
    -e POSTGRES_DB=triton_finance_production --entrypoint sh "$IMAGE" -s < "$SCRIPT"
}
check() { # LABEL EXPECTED ACTUAL
  if [ "$2" = "$3" ]; then echo "ok - $1"; else echo "FAIL - $1: expected '$2', got '$3'"; failures=$((failures + 1)); fi
}

docker network create "$ID" >/dev/null
start defaults sure_user sure_password sure_production
start custom sure_user "it's \"odd\" \$HOME" sure_production
start fresh triton_finance_user triton_finance_password triton_finance_production
wait_for defaults sure_user
wait_for custom sure_user
wait_for fresh triton_finance_user

seed="CREATE TABLE schema_migrations (version text); INSERT INTO schema_migrations VALUES ('1')"
databases="SELECT string_agg(datname, ',' ORDER BY datname) FROM pg_database WHERE datname LIKE '%production'"

# An app still connected to the old database: stop, and change nothing.
sql defaults sure_user sure_password sure_production "$seed"
sql defaults sure_user sure_password sure_production "SELECT pg_sleep(8)" >/dev/null &
sleep 2
status=0; adopt defaults triton_finance_user triton_finance_password >/dev/null 2>&1 || status=$?
check "refuses while the old database is in use" 1 "$status"
check "leaves the roles alone when it refuses" 0 "$(sql defaults sure_user sure_password postgres "SELECT count(*) FROM pg_roles WHERE rolname = 'triton_finance_user'")"
wait

adopt defaults triton_finance_user triton_finance_password
check "takes over a database with the default settings" 1 \
  "$(sql defaults triton_finance_user triton_finance_password triton_finance_production "SELECT version FROM schema_migrations")"
check "leaves one database" triton_finance_production "$(sql defaults triton_finance_user triton_finance_password postgres "$databases")"
check "does nothing on the next start" "" "$(adopt defaults triton_finance_user triton_finance_password 2>&1)"

password="it's \"odd\" \$HOME"
sql custom sure_user "$password" sure_production "$seed"
adopt custom triton_finance_user "$password"
check "keeps a password set in .env" 1 "$(sql custom triton_finance_user "$password" triton_finance_production "SELECT version FROM schema_migrations")"

check "does nothing on a new install" "" "$(adopt fresh triton_finance_user triton_finance_password 2>&1)"

[ "$failures" -eq 0 ] || { echo "$failures check(s) failed"; exit 1; }
