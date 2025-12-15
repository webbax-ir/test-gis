FROM docker.osgeo.org/geoserver:2.28.0

USER root
RUN apt-get update --allow-releaseinfo-change --allow-unauthenticated --allow-insecure-repositories && \
    apt-get install -y --allow-unauthenticated curl postgresql-client && \
    rm -rf /var/lib/apt/lists/* || true

RUN sed -i '/<\/web-app>/i \
  <!-- CORS Filter -->\
  <filter>\
    <filter-name>CorsFilter</filter-name>\
    <filter-class>org.apache.catalina.filters.CorsFilter</filter-class>\
    <init-param>\
      <param-name>cors.allowed.origins</param-name>\
      <param-value>*</param-value>\
    </init-param>\
    <init-param>\
      <param-name>cors.allowed.methods</param-name>\
      <param-value>GET,POST,HEAD,OPTIONS,PUT</param-value>\
    </init-param>\
    <init-param>\
      <param-name>cors.allowed.headers</param-name>\
      <param-value>Content-Type,X-Requested-With,accept,Origin,Access-Control-Request-Method,Access-Control-Request-Headers</param-value>\
    </init-param>\
  </filter>\
  <filter-mapping>\
    <filter-name>CorsFilter</filter-name>\
    <url-pattern>/*</url-pattern>\
  </filter-mapping>' /usr/local/tomcat/webapps/geoserver/WEB-INF/web.xml

COPY init.sh /init.sh
RUN chmod +x /init.sh

ENTRYPOINT ["/init.sh"]