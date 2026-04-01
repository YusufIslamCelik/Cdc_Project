CREATE DATABASE cdc_demo;
USE cdc_demo;

DROP TABLE IF EXISTS Customers;
CREATE TABLE Customers (
	customer_id INT AUTO_INCREMENT PRIMARY KEY,
	name VARCHAR(100) NOT NULL, 
    email VARCHAR(150) NOT NULL UNIQUE
);
CREATE TABLE IF NOT EXISTS Orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    product VARCHAR(200) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(50) NOT NULL,
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
		ON DELETE CASCADE
        ON UPDATE CASCADE
);
DROP TABLE IF EXISTS Orders_log;

CREATE TABLE IF NOT EXISTS Orders_log (
    log_id      BIGINT AUTO_INCREMENT PRIMARY KEY,
    operation   ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    table_name  VARCHAR(50) NOT NULL,
    order_id    INT,
    customer_id INT,
    product     VARCHAR(200),
    amount      DECIMAL(10,2),
    status      VARCHAR(50),
    changed_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed   TINYINT(1) NOT NULL DEFAULT 0 
);

USE cdc_demo;

DELIMITER $$

-- INSERT trigger
CREATE TRIGGER trg_orders_insert
AFTER INSERT ON Orders
FOR EACH ROW
BEGIN
    INSERT INTO Orders_log (
        operation, table_name, order_id, customer_id, product, amount, status, changed_at, processed
    )
    VALUES (
        'INSERT',
        'Orders',
        NEW.order_id,
        NEW.customer_id,
        NEW.product,
        NEW.amount,
        NEW.status,
        NOW(),
        0
    );
END$$

-- UPDATE trigger
CREATE TRIGGER trg_orders_update
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    INSERT INTO Orders_log (
        operation, table_name, order_id, customer_id, product, amount, status, changed_at, processed
    )
    VALUES (
        'UPDATE',
        'Orders',
        NEW.order_id,
        NEW.customer_id,
        NEW.product,
        NEW.amount,
        NEW.status,
        NOW(),
        0
    );
END$$

-- DELETE trigger
CREATE TRIGGER trg_orders_delete
AFTER DELETE ON Orders
FOR EACH ROW
BEGIN
    INSERT INTO Orders_log (
        operation, table_name, order_id, customer_id, product, amount, status, changed_at, processed
    )
    VALUES (
        'DELETE',
        'Orders',
        OLD.order_id,
        OLD.customer_id,
        OLD.product,
        OLD.amount,
        OLD.status,
        NOW(),
        0
    );
END$$

DELIMITER ;

INSERT INTO Customers (name, email) VALUES
('Ali Yılmaz', 'ali@example.com'),
('Ayşe Demir', 'ayse@example.com');

INSERT INTO Orders (customer_id, product, amount, status)
VALUES (1, 'Laptop', 1200.50, 'Pending');

SELECT * FROM Orders_log;

UPDATE Orders
SET status = 'Shipped'
WHERE order_id = 1;

DELETE FROM Orders
WHERE order_id = 1;

SELECT * FROM Orders_log;

INSERT INTO Orders (customer_id, product, amount, status)
VALUES (1, 'Mouse', 150, 'Pending');

INSERT INTO Orders (customer_id, product, amount, status)
VALUES (2, 'Telefon', 25000.00, 'Pending');

INSERT INTO Orders (customer_id, product, amount, status)
VALUES (2, 'Tablet', 8000.00, 'Pending');

UPDATE Orders 
SET status = 'Shipped' 
WHERE customer_id = 2 AND product = 'Telefon';

SELECT * FROM Orders_log;
