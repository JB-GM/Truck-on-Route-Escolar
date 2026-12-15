FROM quay.io/keycloak/keycloak:26.8.2
COPY truck-realm.json /opt/keycloak/data/import/truck-realm.json
CMD ["start-dev", "--import-realm"]
