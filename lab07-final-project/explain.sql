-- Планы выполнения ключевых аналитических запросов.
-- EXPLAIN ANALYZE реально исполняет запрос; результаты зависят от среды.
ANALYZE products;
ANALYZE orders;
ANALYZE order_items;

\echo '1. Каталог: фильтр активности и сортировка по цене'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, title, category_id, price
FROM products
WHERE is_active
ORDER BY category_id, price DESC
LIMIT 20;

\echo '2. Диапазон цены внутри категории'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, title, price
FROM products
WHERE category_id = 1 AND is_active AND price BETWEEN 1000 AND 5000
ORDER BY price DESC;

\echo '3. Поиск по JSONB с GIN'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, title
FROM products
WHERE attributes @> '{"color":"limited_black"}'::jsonb;

\echo '4. История заказов покупателя'
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, status, created_at, total_amount
FROM orders
WHERE user_id = 1
ORDER BY created_at DESC
LIMIT 20;
