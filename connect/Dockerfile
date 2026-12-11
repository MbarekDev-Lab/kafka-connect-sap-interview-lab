FROM confluentinc/cp-kafka-connect:7.7.1

RUN confluent-hub install --no-prompt debezium/debezium-connector-mysql:3.2.6-4 \
    && confluent-hub install --no-prompt confluentinc/kafka-connect-elasticsearch:14.1.0 \
    && confluent-hub install --no-prompt neo4j/kafka-connect-neo4j:5.0.2
