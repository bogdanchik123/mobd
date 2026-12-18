-- Итоговый проект. Полное развертывание в пустой отдельной БД.
-- Запускать из корня репозитория через psql.
-- schema.sql пересоздаёт public: не запускайте в рабочей БД.
\set ON_ERROR_STOP on
\echo '1/5: Схема (лабораторная №1)'
\ir ../lab01-design/schema.sql
\echo '2/5: Тестовые данные (лабораторная №2)'
\ir ../lab02-select/seed_data.sql
\echo '3/5: Функции и триггеры (лабораторная №5)'
\ir ../lab05-transactions/server_logic.sql
\echo '4/5: JSONB-характеристики (лабораторная №6)'
\ir ../lab06-jsonb-indexes/prepare.sql
\echo '5/5: Итоговые представления и индексы'
\ir final_project.sql
\echo 'Развертывание итогового проекта завершено.'
