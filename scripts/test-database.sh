#!/bin/sh
# Runs every supabase/tests/*.sql file against the local stack (supabase start).
# Each file rolls itself back. Exits 1 if any check in any file failed.
cd "$(dirname "$0")/.." || exit 1
status=0
for file in supabase/tests/*.sql; do
  echo "== $file"
  # Not piped straight into sed: a pipe would hide psql's exit code.
  output=$(docker exec -i supabase_db_FakeShoppe psql -U postgres -v ON_ERROR_STOP=1 -qtA < "$file" 2>&1) || status=1
  printf '%s\n' "$output" | sed -n 's/.*NOTICE:  //p; s/.*\(ERROR:.*\)/\1/p'
done
exit $status
