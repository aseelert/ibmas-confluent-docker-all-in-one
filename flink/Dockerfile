# Open source Apache Flink with the Kafka, upsert-kafka and Avro (Confluent Schema Registry) jars.
# One image serves jobmanager, taskmanager and the SQL client.
ARG FLINK_VERSION=2.3.1
FROM flink:${FLINK_VERSION}-scala_2.12-java17
ARG FLINK_VERSION=2.3.1
ARG KAFKA_CONNECTOR_VERSION=5.1.0-2.3
USER root
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates && rm -rf /var/lib/apt/lists/* \
 && cd /opt/flink/lib \
 && curl -fsSLO https://repo1.maven.org/maven2/org/apache/flink/flink-sql-connector-kafka/${KAFKA_CONNECTOR_VERSION}/flink-sql-connector-kafka-${KAFKA_CONNECTOR_VERSION}.jar \
 && curl -fsSLO https://repo1.maven.org/maven2/org/apache/flink/flink-sql-avro-confluent-registry/${FLINK_VERSION}/flink-sql-avro-confluent-registry-${FLINK_VERSION}.jar \
 && chown flink:flink /opt/flink/lib/*.jar \
 # one checkpoint directory, shared by the JobManager and the TaskManager through the volume flink-checkpoints
 && mkdir -p /opt/flink/checkpoints && chown flink:flink /opt/flink/checkpoints
USER flink
