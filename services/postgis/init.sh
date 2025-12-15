#!/bin/bash
set -e

psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" <<EOF
CREATE EXTENSION IF NOT EXISTS postgis;
DO \$\$
DECLARE
  r RECORD;
BEGIN
  FOR r IN (SELECT tablename FROM pg_tables WHERE schemaname = 'public') LOOP
    EXECUTE 'DROP TABLE IF EXISTS ' || quote_ident(r.tablename) || ' CASCADE';
  END LOOP;
END
\$\$;
EOF

for shp in $(find /data -name "*.shp"); do
  table=$(basename "$shp" .shp)
  echo "Importing $shp → $table"
  shp2pgsql -I -s detect "$shp" "$table" | psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"
done
