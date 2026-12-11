USE interview;

CREATE TABLE IF NOT EXISTS orders (
    order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    customer_name VARCHAR(80) NOT NULL,
    customer_city VARCHAR(80) NOT NULL,
    vehicle_make VARCHAR(40) NOT NULL,
    vehicle_model VARCHAR(60) NOT NULL,
    order_amount_usd DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (order_id)
) ENGINE=InnoDB;

INSERT INTO orders
    (customer_name, customer_city, vehicle_make, vehicle_model, order_amount_usd, status)
VALUES
    ('Ada Li', 'Brussels', 'Ford', 'Mustang', 48250.00, 'NEW'),
    ('Noah Chen', 'Berlin', 'Toyota', 'Corolla', 27800.00, 'NEW'),
    ('Maya Idrissi', 'Rabat', 'Ford', 'Explorer', 39900.00, 'NEW');

CREATE USER IF NOT EXISTS 'debezium'@'%' IDENTIFIED BY 'dbz';
GRANT SELECT, RELOAD, SHOW DATABASES, REPLICATION SLAVE, REPLICATION CLIENT
    ON *.* TO 'debezium'@'%';
FLUSH PRIVILEGES;
