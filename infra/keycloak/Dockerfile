FROM quay.io/keycloak/keycloak:26.8.2
COPY truck-realm.json /opt/keycloak/data/import/truck-realm.json
RUN /opt/keycloak/bin/kc.sh build --db=postgres
CMD ["start", "--import-realm", "--proxy-headers=xforwarded", "--http-enabled=true", "--hostname-strict=false"]
