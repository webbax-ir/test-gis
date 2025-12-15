FROM postgis/postgis:16-3.4

RUN apt-get update && apt-get install -y postgis && rm -rf /var/lib/apt/lists/*

COPY init.sh /docker-entrypoint-initdb.d/init.sh
RUN chmod +x /docker-entrypoint-initdb.d/init.sh