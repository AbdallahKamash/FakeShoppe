#!/bin/sh
# Runs every supabase/tests/*.sql file against the local stack (supabase start).
# Each file rolls itself back; the first failed check stops it with an error.
set -e
cd "$(dirname "$0")/.."
status=0
for file in supabase/tests/*.sql; do
  echo "== $file"
  if ! docker exec -i supabase_db_FakeShoppe psql -U postgres -v ON_ERROR_STOP=1 -qtA < "$file" 2>&1 \
      | sed -n 's/.*NOTICE:  //p; s/.*\(ERROR:.*\)/\1/p'; then
    status=1
  fi
done
exit $status
