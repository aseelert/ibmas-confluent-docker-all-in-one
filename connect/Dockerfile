# Kafka Connect with the two connector plugins baked in at build time (Debezium PostgreSQL, Datagen).
# Installing at build time keeps the container start fast; the plugins are fetched from Confluent Hub once.
ARG CP_VERSION=8.4.1
FROM confluentinc/cp-server-connect:${CP_VERSION}
ARG DEBEZIUM_VERSION=3.2.6-4
ARG DATAGEN_VERSION=0.7.4
RUN confluent-hub install --no-prompt --component-dir /usr/share/confluent-hub-components \
      debezium/debezium-connector-postgresql:${DEBEZIUM_VERSION} \
 && confluent-hub install --no-prompt --component-dir /usr/share/confluent-hub-components \
      confluentinc/kafka-connect-datagen:${DATAGEN_VERSION}
