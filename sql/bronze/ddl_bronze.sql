CREATE TABLE bronze.country_code(
	country_id INT,
	country VARCHAR(50)
);

CREATE TABLE bronze.customer(
	customer_id INT,
	country VARCHAR(50)
);

CREATE TABLE bronze.product(
	product_id VARCHAR,
	description TEXT,
	unit_price FLOAT
);

CREATE TABLE bronze.sales(
	sales_id INT,
	invoice_no VARCHAR(50),
	product_id VARCHAR(50),
	description TEXT,
	quantity INT,
	invoice_date TEXT,
	unit_price FLOAT,
	customer_id INT,
	country VARCHAR(50),
	country_id INT
)
