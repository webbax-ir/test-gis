#!/bin/bash
set -e

# Function to configure GeoServer
configure_geoserver() {
  GEOSERVER_URL="http://localhost:8080/geoserver"
  AUTH="-u ${GEOSERVER_ADMIN_USER}:${GEOSERVER_ADMIN_PASSWORD}"

  echo "Waiting for GeoServer to be ready..."
  for i in {1..60}; do
    if curl -s -f "$GEOSERVER_URL/rest/about/version.json" $AUTH > /dev/null 2>&1; then
      echo "GeoServer is ready!"
      break
    fi
    echo "Attempt $i: GeoServer not ready yet, waiting..."
    sleep 10
  done

  echo "GeoServer is ready, configuring..."

  # Create workspace
  echo "Creating workspace..."
  curl -X POST $AUTH -H "Content-Type: application/json" \
    -d '{"workspace":{"name":"test"}}' \
    "$GEOSERVER_URL/rest/workspaces" 2>/dev/null || echo "Workspace may already exist"

  # Create datastore
  echo "Creating PostGIS datastore..."
  curl -X POST $AUTH -H "Content-Type: application/json" \
    -d "{
      \"dataStore\": {
        \"name\": \"postgis\",
        \"connectionParameters\": {
          \"dbtype\": \"postgis\",
          \"host\": \"$POSTGIS_HOST\",
          \"port\": \"$POSTGIS_PORT\",
          \"database\": \"$POSTGIS_DB\",
          \"user\": \"$POSTGIS_USER\",
          \"passwd\": \"$POSTGIS_PASSWORD\"
        }
      }
    }" \
    "$GEOSERVER_URL/rest/workspaces/test/datastores" 2>/dev/null || echo "Datastore may already exist"

  # Wait for PostGIS to have data
  echo "Waiting for PostGIS data..."
  for i in {1..30}; do
    TABLE_COUNT=$(PGPASSWORD="$POSTGIS_PASSWORD" psql -h "$POSTGIS_HOST" -U "$POSTGIS_USER" -d "$POSTGIS_DB" -t -c \
      "SELECT COUNT(*) FROM pg_tables WHERE schemaname='public' AND tablename != 'spatial_ref_sys';" 2>/dev/null | tr -d ' ' || echo "0")
    
    if [ "$TABLE_COUNT" -gt 0 ]; then
      echo "Found $TABLE_COUNT tables in PostGIS"
      break
    fi
    echo "Attempt $i: No tables found in PostGIS yet, waiting..."
    sleep 5
  done

  # Get tables and create layers
  echo "Getting tables from PostGIS..."
  TABLES=$(PGPASSWORD="$POSTGIS_PASSWORD" psql -h "$POSTGIS_HOST" -U "$POSTGIS_USER" -d "$POSTGIS_DB" -t -c \
    "SELECT tablename FROM pg_tables WHERE schemaname='public' AND tablename != 'spatial_ref_sys';" 2>/dev/null | tr -d ' ')

  LAYER_LIST=""
  LAYER_COUNT=0

  for table in $TABLES; do
    if [ ! -z "$table" ]; then
      echo "Publishing layer: $table"
      curl -X POST $AUTH -H "Content-Type: application/json" \
        -d "{\"featureType\":{\"name\":\"$table\"}}" \
        "$GEOSERVER_URL/rest/workspaces/test/datastores/postgis/featuretypes" 2>/dev/null || echo "Layer $table may already exist"
      
      if [ $LAYER_COUNT -eq 0 ]; then
        LAYER_LIST="{\"layer\":\"test:$table\"}"
      else
        LAYER_LIST="$LAYER_LIST,{\"layer\":\"test:$table\"}"
      fi
      LAYER_COUNT=$((LAYER_COUNT + 1))
    fi
  done

  # Create layer group if we have layers
  if [ $LAYER_COUNT -gt 0 ]; then
    echo "Creating layer group with $LAYER_COUNT layers"
    curl -X POST $AUTH -H "Content-Type: application/json" \
      -d "{\"layerGroup\":{\"name\":\"all\",\"layers\":[$LAYER_LIST]}}" \
      "$GEOSERVER_URL/rest/layergroups" 2>/dev/null || echo "Layer group may already exist"
  else
    echo "No layers found to create layer group"
  fi

  echo "GeoServer configuration complete."
}

# Start configuration in background
configure_geoserver &

# Start GeoServer using the original entrypoint
echo "Starting GeoServer..."
exec /opt/startup.sh