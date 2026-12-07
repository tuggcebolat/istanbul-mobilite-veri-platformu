-- Oturum 3 | Uygulama 3: Şubat geldi
-- 1. ___ yazan üç yeri doldurun.
-- 2. Dosyayı kaydedin: Ctrl+S
-- 3. DuckDB'de çalıştırın: .read oturumlar/03/u3_3_subat.sql
-- Sonuç 500T hattının Ocak ve Şubat yolculuğunu o ayın güzergahıyla gösterir. İki satırı sohbete yazın.


-- Oturum 3 | Uygulama 3: Şubat geldi

-- Adım 0: Ocak'ın hat boyutu ve fact tablosu
DROP TABLE IF EXISTS lake.gold.dim_hat;
CREATE TABLE lake.gold.dim_hat AS
SELECT line_name AS hat,
       any_value(line) AS guzergah,
       mode(road_type) AS yol_turu,
       DATE '2024-01-01' AS gecerli_baslangic,
       DATE '9999-12-31' AS gecerli_bitis,
       true AS guncel
FROM lake.silver.toplu_ulasim
WHERE transition_date < DATE '2024-02-01'
GROUP BY line_name;

DROP TABLE IF EXISTS lake.gold.fact_hat_gunluk;
CREATE TABLE lake.gold.fact_hat_gunluk AS
SELECT transition_date AS gun, line_name AS hat,
       sum(number_of_passage) AS yolculuk,
       sum(number_of_passenger) AS yolcu
FROM lake.silver.toplu_ulasim
WHERE transition_date < DATE '2024-02-01'
GROUP BY transition_date, line_name;

-- Adım 1: Şubat'ın hat listesi
CREATE OR REPLACE TABLE hat_subat AS
SELECT line_name AS hat,
       any_value(trim(replace(line, '"', ''))) AS guzergah,
       mode(road_type) AS yol_turu
FROM lake.silver.toplu_ulasim
WHERE transition_date >= DATE '2024-02-01'
GROUP BY line_name;

UPDATE hat_subat
SET guzergah = 'TUZLA-TOPKAPI-CEVIZLIBAG'
WHERE hat = '500T';

-- Adım 2: MERGE ile hat boyutu güncellenir
MERGE INTO lake.gold.dim_hat AS d
USING hat_subat AS s
ON d.hat = s.hat
WHEN MATCHED AND trim(replace(d.guzergah, '"', '')) = s.guzergah
    THEN UPDATE SET guzergah = s.guzergah
WHEN MATCHED AND trim(replace(d.guzergah, '"', '')) <> s.guzergah
    THEN UPDATE SET gecerli_bitis = DATE '2024-01-31',
                    guncel = false
WHEN NOT MATCHED
    THEN INSERT VALUES (
        s.hat, s.guzergah, s.yol_turu,
        DATE '2024-02-01', DATE '9999-12-31', true
    );

-- Tip 2'nin yeni sürümü
INSERT INTO lake.gold.dim_hat
SELECT hat, guzergah, yol_turu,
       DATE '2024-02-01', DATE '9999-12-31', true
FROM hat_subat
WHERE hat IN (
    SELECT hat
    FROM lake.gold.dim_hat
    WHERE NOT guncel
);

-- Boyutun son hali
SELECT count(*) AS satir,
       count(DISTINCT hat) AS hat,
       count_if(guncel) AS guncel
FROM lake.gold.dim_hat;

-- Adım 3: Şubat'ın fact satırları eklenir
INSERT INTO lake.gold.fact_hat_gunluk
SELECT transition_date, line_name,
       sum(number_of_passage),
       sum(number_of_passenger)
FROM lake.silver.toplu_ulasim
WHERE transition_date >= DATE '2024-02-01'
GROUP BY transition_date, line_name;

-- Adım 4: Aylık metrik
CREATE OR REPLACE VIEW hat_aylik AS
SELECT month(f.gun) AS ay,
       f.hat,
       d.guzergah,
       sum(f.yolculuk) AS yolculuk
FROM lake.gold.fact_hat_gunluk AS f
JOIN lake.gold.dim_hat AS d
  ON f.hat = d.hat
 AND f.gun BETWEEN d.gecerli_baslangic AND d.gecerli_bitis
GROUP BY ALL;

SELECT *
FROM hat_aylik
WHERE hat = '500T'
ORDER BY ay;

-- Toplam testi
SELECT count(*) AS satir,
       sum(yolculuk) AS yolculuk
FROM hat_aylik;

-- İleri görev
SELECT hat, guzergah
FROM lake.gold.dim_hat
WHERE hat NOT IN (SELECT hat FROM hat_subat)
ORDER BY hat;
