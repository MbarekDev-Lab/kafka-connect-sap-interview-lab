#!/usr/bin/env bash
set -euo pipefail

count=${1:-5}
if [[ ! "$count" =~ ^[1-9][0-9]*$ ]]; then
  echo "Usage: $0 [positive-number]" >&2
  exit 2
fi

docker compose exec -T mysql mysql \
  -uroot -plabroot interview <<SQL
DELIMITER //
CREATE PROCEDURE IF NOT EXISTS insert_demo_orders(IN total INT)
BEGIN
  DECLARE i INT DEFAULT 0;
  WHILE i < total DO
    INSERT INTO orders
      (customer_name, customer_city, vehicle_make, vehicle_model, order_amount_usd, status)
    VALUES
      (CONCAT('Customer-', LPAD(i + 1, 3, '0')),
       ELT(MOD(i, 4) + 1, 'Brussels', 'Berlin', 'Rabat', 'London'),
       ELT(MOD(i, 3) + 1, 'Ford', 'Toyota', 'Renault'),
       ELT(MOD(i, 5) + 1, 'Model-A', 'Model-B', 'Model-C', 'Model-D', 'Model-E'),
       ROUND(15000 + (RAND() * 60000), 2),
       'NEW');
    SET i = i + 1;
  END WHILE;
END//
DELIMITER ;
CALL insert_demo_orders($count);
DROP PROCEDURE insert_demo_orders;
SELECT order_id, customer_name, vehicle_make, order_amount_usd, created_at
FROM orders ORDER BY order_id DESC LIMIT $count;
SQL
