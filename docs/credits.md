# Credits

* The compose file is based on [confluentinc/cp-all-in-one](https://github.com/confluentinc/cp-all-in-one) (folder `cp-all-in-one`, KRaft, one broker). That repository has no licence file; no text of it is copied here, and the Prometheus and Alertmanager configuration files in `config/c3/` come from its example. Confluent, Kafka and Control Center are trademarks of their owners. This project is not affiliated with Confluent.
* Debezium and the Datagen connector come from Confluent Hub. Apache Flink, Apache Kafka and PostgreSQL are used as published.
* The test data generator is [ibmas-datagen-insurance](https://github.com/aseelert/ibmas-datagen-insurance), published as [aseelert/insurance-data-generator](https://hub.docker.com/r/aseelert/insurance-data-generator).
* The OpenShift twin of this repository is [ibmas-confluent-openshift](https://github.com/aseelert/ibmas-confluent-openshift). Parts of the data model and naming documentation were taken from it.
* Documentation built with [MkDocs Material](https://squidfunnel.github.io/mkdocs-material/).
