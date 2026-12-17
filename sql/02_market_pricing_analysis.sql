-- ============================================================
-- PROJECT 2: USED-CAR MARKET & PRICING ANALYTICS (GERMANY)
-- Database: used_cars_db | Table: used_cars_clean
-- ============================================================

-- Q1. Chân dung thị trường (Quy mô, Giá TB/Trung vị, ODO TB, Thanh khoản)
SELECT
    COUNT(*) AS total_listings,
    ROUND(AVG(price)::NUMERIC, 0) AS avg_price_eur,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price_eur,
    ROUND(AVG(kilometer)::NUMERIC, 0) AS avg_odo_km,
    ROUND(AVG(days_on_market)::NUMERIC, 1) AS avg_days_on_market
FROM used_cars_clean;

-- Q2. Đường cong khấu hao theo tuổi xe & % mất giá mỗi năm (Window LAG)
WITH yearly_price AS (
    SELECT
        car_age,
        COUNT(*) AS listings,
        ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price
    FROM used_cars_clean
    WHERE car_age BETWEEN 0 AND 20
    GROUP BY car_age
)
SELECT
    car_age,
    listings,
    median_price,
    ROUND((median_price - LAG(median_price) OVER (ORDER BY car_age))
          / NULLIF(LAG(median_price) OVER (ORDER BY car_age), 0) * 100, 1) AS yoy_depreciation_pct
FROM yearly_price
ORDER BY car_age;

-- Q3. Sức mạnh thương hiệu (Top 10 hãng theo số lượng & giá trung vị)
SELECT
    brand,
    COUNT(*) AS total_cars,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS market_share_pct,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price,
    ROUND(AVG(car_age)::NUMERIC, 1) AS avg_car_age
FROM used_cars_clean
GROUP BY brand
ORDER BY total_cars DESC
LIMIT 10;

-- Q4. Chênh lệch giá xe số tự động (automatik) vs số sàn (manuell) CÙNG ĐỜI
WITH gb AS (
    SELECT
        year_of_registration,
        gearbox,
        COUNT(*) AS n,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price) AS med_price
    FROM used_cars_clean
    WHERE gearbox IN ('automatik', 'manuell')
      AND year_of_registration BETWEEN 2000 AND 2015
    GROUP BY year_of_registration, gearbox
    HAVING COUNT(*) >= 100
)
SELECT
    a.year_of_registration,
    ROUND(a.med_price::NUMERIC, 0) AS automatik_median,
    ROUND(m.med_price::NUMERIC, 0) AS manuell_median,
    ROUND(((a.med_price - m.med_price) / m.med_price * 100)::NUMERIC, 1) AS auto_premium_pct
FROM gb a
JOIN gb m ON a.year_of_registration = m.year_of_registration
WHERE a.gearbox = 'automatik' AND m.gearbox = 'manuell'
ORDER BY a.year_of_registration DESC;

-- Q5. Mức sụt giá do hỏng hóc chưa sửa (notRepairedDamage = 'ja' vs 'nein')
SELECT
    not_repaired_damage,
    COUNT(*) AS total_cars,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price,
    ROUND(AVG(price)::NUMERIC, 0) AS avg_price,
    ROUND(AVG(car_age)::NUMERIC, 1) AS avg_age
FROM used_cars_clean
WHERE not_repaired_damage IN ('nein', 'ja')
GROUP BY not_repaired_damage;

-- Q6. Tốc độ thanh khoản theo dòng xe (Top 10 mẫu "bốc hơi" nhanh nhất, n >= 1000)
SELECT
    brand,
    model,
    COUNT(*) AS total_cars,
    ROUND(AVG(days_on_market)::NUMERIC, 2) AS avg_days_on_market,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_on_market)::NUMERIC, 1) AS median_days
FROM used_cars_clean
WHERE model NOT IN ('unknown', 'andere')
GROUP BY brand, model
HAVING COUNT(*) >= 1000
ORDER BY avg_days_on_market ASC
LIMIT 10;

-- Q7. Ngưỡng tâm lý ODO (so sánh giá trung vị quanh mốc 150.000 km)
SELECT
    odo_group,
    COUNT(*) AS total_cars,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price,
    ROUND(AVG(car_age)::NUMERIC, 1) AS avg_age
FROM used_cars_clean
GROUP BY odo_group
ORDER BY median_price DESC;

-- Q8. Tương quan giữa Mã lực (powerPS) & Giá bán + Phân bố nguồn cung
SELECT
    ROUND(CORR(power_ps, price)::NUMERIC, 3) AS pearson_corr_power_price
FROM used_cars_clean;

SELECT
    power_group,
    COUNT(*) AS total_cars,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price
FROM used_cars_clean
GROUP BY power_group
ORDER BY total_cars DESC;

-- Q9. Mật độ thị trường theo khu vực (2 số đầu mã bưu chính Đức - PLZ2)
SELECT
    plz2,
    COUNT(*) AS listings,
    ROUND(AVG(latitude)::NUMERIC, 3) AS avg_lat,
    ROUND(AVG(longitude)::NUMERIC, 3) AS avg_lon,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price)::NUMERIC, 0) AS median_price
FROM used_cars_clean
WHERE latitude IS NOT NULL AND longitude IS NOT NULL
GROUP BY plz2
HAVING COUNT(*) >= 100
ORDER BY listings DESC
LIMIT 15;

-- Q10. HỆ THỐNG SĂN "XE CỌP - GIÁ HỜI" THỰC TẾ (PERCENTILE_CONT 0.25)
-- Điều kiện: Đời >= 2003, chưa đâm đụng ('nein'), ODO < 150k, giá < P25 dòng xe (n >= 30)
-- Đã loại 'unknown'/'andere' và chặn tin giá < 35% trung vị (tránh tin trả góp/đặt cọc)
WITH model_benchmarks AS (
    SELECT
        brand,
        model,
        COUNT(*) AS model_cnt,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY price) AS p25_price,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY price) AS median_price
    FROM used_cars_clean
    WHERE model NOT IN ('unknown', 'andere')
    GROUP BY brand, model
    HAVING COUNT(*) >= 30
)
SELECT
    u.brand,
    u.model,
    u.year_of_registration,
    u.kilometer,
    u.gearbox,
    u.power_ps,
    u.price,
    ROUND(b.p25_price::NUMERIC, 0) AS p25_threshold,
    ROUND(b.median_price::NUMERIC, 0) AS model_median,
    ROUND(((b.median_price - u.price) / b.median_price * 100)::NUMERIC, 1) AS discount_vs_median_pct,
    u.plz2
FROM used_cars_clean u
JOIN model_benchmarks b
  ON u.brand = b.brand AND u.model = b.model
WHERE u.year_of_registration >= 2003
  AND u.not_repaired_damage = 'nein'
  AND u.kilometer < 150000
  AND u.price < b.p25_price
  AND u.price >= 0.35 * b.median_price
ORDER BY discount_vs_median_pct DESC
LIMIT 50;
