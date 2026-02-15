-- クリーンアップ
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- 商品カテゴリテーブル
CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name TEXT NOT NULL,
    description TEXT
);

-- 商品テーブル
CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INT NOT NULL REFERENCES categories(category_id),
    price NUMERIC(10, 2) NOT NULL,
    cost NUMERIC(10, 2) NOT NULL
);

-- 顧客テーブル
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name TEXT NOT NULL,
    region TEXT NOT NULL,
    membership_level TEXT NOT NULL,
    registration_date DATE NOT NULL
);

-- 注文テーブル
CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    order_date DATE NOT NULL,
    total_amount NUMERIC(10, 2) NOT NULL
);

-- 注文明細テーブル
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id),
    product_id INT NOT NULL REFERENCES products(product_id),
    quantity INT NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    subtotal NUMERIC(10, 2) NOT NULL
);

-- カテゴリデータ投入
INSERT INTO categories (category_id, category_name, description) VALUES
(1, 'Electronics', '電子機器・家電製品'),
(2, 'Books', '書籍・雑誌'),
(3, 'Clothing', '衣類・ファッション'),
(4, 'Food', '食品・飲料'),
(5, 'Sports', 'スポーツ用品'),
(6, 'Home', '生活雑貨'),
(7, 'Beauty', '美容・コスメ'),
(8, 'Toys', 'おもちゃ・ゲーム');

-- 商品データ投入（100商品）
INSERT INTO products (product_id, product_name, category_id, price, cost)
SELECT 
    i, 
    (ARRAY['ノートPC', 'タブレット', 'スマートフォン', 'イヤホン', 'カメラ', 
           'ビジネス書', '小説', '技術書', '雑誌', 'コミック',
           'Tシャツ', 'ジャケット', 'パンツ', 'スニーカー', 'バッグ',
           'コーヒー', 'お菓子', '調味料', '飲料水', '冷凍食品',
           'ランニングシューズ', 'テニスラケット', 'ヨガマット', 'ダンベル', 'ウェア'])[
               (i % 25) + 1] || '_' || i,
    ((i - 1) % 8) + 1,
    (50 + (random() * 950))::NUMERIC(10,2),
    (30 + (random() * 500))::NUMERIC(10,2)
FROM generate_series(1, 100) i;

-- 顧客データ投入（500人）
INSERT INTO customers (customer_id, customer_name, region, membership_level, registration_date)
SELECT 
    i,
    'Customer_' || i,
    (ARRAY['Tokyo', 'Osaka', 'Nagoya', 'Fukuoka', 'Sapporo', 'Sendai', 'Hiroshima'])[
        floor(random() * 7 + 1)::INT],
    (ARRAY['Bronze', 'Silver', 'Gold', 'Platinum'])[
        CASE 
            WHEN random() < 0.5 THEN 1
            WHEN random() < 0.8 THEN 2
            WHEN random() < 0.95 THEN 3
            ELSE 4
        END],
    '2023-01-01'::DATE + (random() * 365)::INT
FROM generate_series(1, 500) i;

-- 注文データ投入（5,000件）
-- 2024年1年分の注文をランダムに生成
INSERT INTO orders (order_id, customer_id, order_date, total_amount)
SELECT 
    i,
    floor(random() * 500 + 1)::INT,
    '2024-01-01'::DATE + (random() * 365)::INT,
    0  -- この時点では0、後で更新
FROM generate_series(1, 5000) i;

-- 注文明細データ投入（各注文に1〜5個の商品）
INSERT INTO order_items (order_id, product_id, quantity, unit_price, subtotal)
SELECT 
    o.order_id,
    p.product_id,
    floor(random() * 3 + 1)::INT as quantity,
    p.price as unit_price,
    (floor(random() * 3 + 1) * p.price)::NUMERIC(10,2) as subtotal
FROM orders o
CROSS JOIN LATERAL (
    SELECT product_id, price
    FROM products
    ORDER BY random()
    LIMIT floor(random() * 4 + 1)::INT
) p;

-- 注文テーブルのtotal_amountを更新
UPDATE orders o
SET total_amount = (
    SELECT COALESCE(SUM(subtotal), 0)
    FROM order_items oi
    WHERE oi.order_id = o.order_id
);

-- 統計情報を更新（重要！）
ANALYZE categories;
ANALYZE products;
ANALYZE customers;
ANALYZE orders;
ANALYZE order_items;

-- データ確認
SELECT * FROM (
    SELECT 
        'カテゴリ' as テーブル, COUNT(*) as レコード数, 1 as sort_order FROM categories
    UNION ALL
    SELECT 
        '商品', COUNT(*), 2 FROM products
    UNION ALL
    SELECT 
        '顧客', COUNT(*), 3 FROM customers
    UNION ALL
    SELECT 
        '注文', COUNT(*), 4 FROM orders
    UNION ALL
    SELECT 
        '注文明細', COUNT(*), 5 FROM order_items
) t
ORDER BY sort_order;

-- 売上サマリー
SELECT 
    TO_CHAR(order_date, 'YYYY-MM') as 年月,
    COUNT(*) as 注文数,
    TO_CHAR(SUM(total_amount), 'FM999,999,999') || '円' as 売上合計,
    TO_CHAR(AVG(total_amount), 'FM999,999') || '円' as 平均注文額
FROM orders
GROUP BY TO_CHAR(order_date, 'YYYY-MM')
ORDER BY 年月
LIMIT 12;
