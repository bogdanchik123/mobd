-- Автоматические проверки итогового проекта.
-- Проверки не изменяют постоянные данные.
\set ON_ERROR_STOP on
DO $$
DECLARE
    v_products bigint;
    v_orders bigint;
    v_views integer;
BEGIN
    SELECT COUNT(*) INTO v_products FROM products;
    SELECT COUNT(*) INTO v_orders FROM orders;
    IF v_products < 1000 THEN
        RAISE EXCEPTION 'Ожидалось не менее 1000 товаров, найдено %', v_products;
    END IF;
    IF v_orders < 1000 THEN
        RAISE EXCEPTION 'Ожидалось не менее 1000 заказов, найдено %', v_orders;
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'products'
          AND column_name = 'attributes' AND data_type = 'jsonb'
    ) THEN
        RAISE EXCEPTION 'Отсутствует products.attributes типа JSONB';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'place_order') THEN
        RAISE EXCEPTION 'Не найдена функция place_order';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'seller_revenue') THEN
        RAISE EXCEPTION 'Не найдена функция seller_revenue';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'trg_order_items_total' AND NOT tgisinternal) THEN
        RAISE EXCEPTION 'Не найден триггер пересчёта суммы заказа';
    END IF;
    SELECT COUNT(*) INTO v_views
    FROM information_schema.views
    WHERE table_schema = 'public'
      AND table_name IN ('v_product_catalog','v_category_performance',
                         'v_seller_revenue','v_monthly_sales','v_customer_activity');
    IF v_views <> 5 THEN
        RAISE EXCEPTION 'Ожидалось 5 аналитических представлений, найдено %', v_views;
    END IF;
    IF EXISTS (SELECT 1 FROM products WHERE attributes IS NULL) THEN
        RAISE EXCEPTION 'Обнаружены NULL характеристики JSONB';
    END IF;
    IF EXISTS (SELECT 1 FROM orders WHERE total_amount < 0) THEN
        RAISE EXCEPTION 'Обнаружена отрицательная сумма заказа';
    END IF;
    RAISE NOTICE 'OK: товаров %, заказов %, аналитических представлений %',
                 v_products, v_orders, v_views;
END $$;

-- Контроль согласованности суммы заказов с позициями.
SELECT o.id, o.total_amount,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14,2) AS calculated_total
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.total_amount
HAVING o.total_amount <> COALESCE(SUM(oi.quantity * oi.unit_price), 0)
ORDER BY o.id
LIMIT 20;
