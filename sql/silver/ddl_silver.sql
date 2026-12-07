
CREATE TABLE silver.country_code(
	country_id INT,
	country VARCHAR(50),
	dwh_create_time TIMESTAMP DEFAULT clock_timestamp()
);

CREATE TABLE silver.customer(
	customer_id INT,
	country VARCHAR(50),
	dwh_create_time TIMESTAMP DEFAULT clock_timestamp()
);

CREATE TABLE silver.product(
	product_id VARCHAR(50),
	description TEXT,
	unit_price FLOAT,
	dwh_create_time TIMESTAMP DEFAULT clock_timestamp()
);

CREATE TABLE silver.sales(
	sales_id INT,
	invoice_no VARCHAR(50),
	product_id VARCHAR(50),
	description TEXT,
	quantity INT,
	invoice_date TIMESTAMP,
	unit_price FLOAT,
	customer_id INT,
	country VARCHAR(50),
	country_id INT,
	dwh_create_time TIMESTAMP DEFAULT clock_timestamp()
)
