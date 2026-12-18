-- Итоговый проект МОБД. Выполнять после lab01, lab02, lab05, lab06.
BEGIN;

-- Дополнительный индекс для типового операционного сценария:
-- выбор заказов заданного статуса в хронологическом порядке.
CREATE INDEX IF NOT EXISTS idx_lab7_orders_status_created
    ON orders(status, created_at DESC);

-- Индексы каталога, JSONB и позиций уже созданы в лабораторных №1 и №6:
-- idx_products_category, idx_products_seller,
-- idx_lab6_products_category_price, idx_lab6_products_attributes_gin,
-- а также первичный ключ order_items(order_id, product_id).
-- Не дублируем их: повторные одинаковые индексы лишь увеличивают стоимость записи.

-- Каталог с данными о категории и магазине.
CREATE OR REPLACE VIEW v_product_catalog AS
SELECT p.id AS product_id, p.title, p.description, p.price,
       p.stock_quantity, p.is_active, p.attributes,
       c.id AS category_id, c.name AS category_name,
       s.id AS seller_id, s.store_name
FROM products p
JOIN categories c ON c.id = p.category_id
JOIN sellers s ON s.id = p.seller_id;

-- Категорийная аналитика: ассортимент, остаток и средняя цена.
CREATE OR REPLACE VIEW v_category_performance AS
SELECT c.id AS category_id, c.name AS category_name,
       COUNT(p.id) AS products_count,
       COUNT(p.id) FILTER (WHERE p.is_active) AS active_products_count,
       COALESCE(SUM(p.stock_quantity), 0) AS stock_units,
       ROUND(AVG(p.price), 2) AS average_price,
       ROUND(MIN(p.price), 2) AS min_price,
       ROUND(MAX(p.price), 2) AS max_price
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id, c.name;

-- Выручка по продавцам по фактическим позициям заказов.
CREATE OR REPLACE VIEW v_seller_revenue AS
SELECT s.id AS seller_id, s.store_name,
       COUNT(DISTINCT o.id) AS orders_count,
       COALESCE(SUM(oi.quantity), 0) AS units_sold,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14,2) AS revenue
FROM sellers s
LEFT JOIN products p ON p.seller_id = s.id
LEFT JOIN order_items oi ON oi.product_id = p.id
LEFT JOIN orders o ON o.id = oi.order_id
GROUP BY s.id, s.store_name;

-- Помесячная сводка заказов и денежных сумм.
CREATE OR REPLACE VIEW v_monthly_sales AS
SELECT date_trunc('month', o.created_at)::date AS sales_month,
       COUNT(DISTINCT o.id) AS orders_count,
       COUNT(oi.product_id) AS order_lines,
       COALESCE(SUM(oi.quantity), 0) AS units_sold,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14,2) AS gross_sales
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY date_trunc('month', o.created_at)::date;

-- Активность покупателей и их суммарные расходы по позициям.
CREATE OR REPLACE VIEW v_customer_activity AS
SELECT u.id AS user_id, u.full_name, u.email,
       COUNT(DISTINCT o.id) AS orders_count,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14,2) AS purchased_amount,
       MAX(o.created_at) AS last_order_at
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.full_name, u.email;

ANALYZE products;
ANALYZE orders;
ANALYZE order_items;
COMMIT;
