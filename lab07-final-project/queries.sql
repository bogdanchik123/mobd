-- Итоговые аналитические запросы. Запускать после setup.sql.

-- 1. Каталог: INNER JOIN трёх сущностей (товар, категория, продавец).
SELECT product_id, title, category_name, store_name, price, stock_units
FROM (
    SELECT product_id, title, category_name, store_name, price,
           stock_quantity AS stock_units
    FROM v_product_catalog
) catalog
WHERE is_active
ORDER BY price DESC
LIMIT 20;

-- 2. LEFT JOIN: товары, которые ещё не встречались в позициях заказов.
SELECT p.id, p.title, p.price
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.id
WHERE oi.product_id IS NULL
ORDER BY p.id
LIMIT 30;

-- 3. Агрегация по категориям.
SELECT category_name, products_count, active_products_count,
       average_price, stock_units
FROM v_category_performance
ORDER BY products_count DESC, category_name;

-- 4. HAVING: продавцы с выручкой выше порогового значения.
SELECT store_name, orders_count, units_sold, revenue
FROM v_seller_revenue
GROUP BY seller_id, store_name, orders_count, units_sold, revenue
HAVING revenue > 10000
ORDER BY revenue DESC;

-- 5. Скалярный подзапрос: товары дороже средней цены каталога.
SELECT id, title, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC
LIMIT 20;

-- 6. IN: покупатели, у которых есть завершённые заказы.
SELECT id, full_name
FROM users
WHERE id IN (SELECT user_id FROM orders WHERE status = 'delivered')
ORDER BY id;

-- 7. EXISTS: продавцы, имеющие активные товары.
SELECT s.id, s.store_name
FROM sellers s
WHERE EXISTS (
    SELECT 1 FROM products p
    WHERE p.seller_id = s.id AND p.is_active
)
ORDER BY s.id;

-- 8. CTE: расчёт выручки и доли каждого продавца.
WITH seller_totals AS (
    SELECT p.seller_id, SUM(oi.quantity * oi.unit_price) AS revenue
    FROM products p
    JOIN order_items oi ON oi.product_id = p.id
    GROUP BY p.seller_id
)
SELECT s.store_name, st.revenue,
       ROUND(100 * st.revenue / NULLIF(SUM(st.revenue) OVER (), 0), 2) AS revenue_share_pct
FROM seller_totals st
JOIN sellers s ON s.id = st.seller_id
ORDER BY st.revenue DESC;

-- 9. Рекурсивный CTE: дерево категорий с путём и уровнем вложенности.
WITH RECURSIVE category_tree AS (
    SELECT id, parent_id, name, 0 AS depth, name::text AS path
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT c.id, c.parent_id, c.name, ct.depth + 1,
           ct.path || ' / ' || c.name
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.id
)
SELECT id, parent_id, name, depth, path
FROM category_tree
ORDER BY path;

-- 10. Оконные функции: ранг товаров внутри категории.
SELECT category_name, title, price,
       ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY price DESC, product_id) AS price_position,
       RANK() OVER (PARTITION BY category_id ORDER BY price DESC) AS price_rank
FROM v_product_catalog
WHERE is_active
ORDER BY category_name, price_position
LIMIT 100;

-- 11. Оконные функции: динамика месячных продаж и накопительный итог.
SELECT sales_month, orders_count, gross_sales,
       LAG(gross_sales) OVER (ORDER BY sales_month) AS previous_month_sales,
       SUM(gross_sales) OVER (ORDER BY sales_month ROWS UNBOUNDED PRECEDING) AS cumulative_sales
FROM v_monthly_sales
ORDER BY sales_month;

-- 12. JSONB: поиск по характеристикам и извлечение значений.
SELECT id, title, attributes ->> 'color' AS color,
       attributes ->> 'warranty_months' AS warranty_months
FROM products
WHERE attributes @> '{"color":"limited_black"}'::jsonb
ORDER BY id
LIMIT 50;

-- 13. Обращение к аналитическим представлениям.
SELECT * FROM v_seller_revenue ORDER BY revenue DESC;
SELECT * FROM v_customer_activity ORDER BY purchased_amount DESC LIMIT 20;
