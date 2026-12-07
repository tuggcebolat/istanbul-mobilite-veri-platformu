
-- Oturum 3 | Uygulama 1: her hat için tek satır

-- Ocak'ın hat toplamları
CREATE OR REPLACE TABLE hat_toplam AS
SELECT line_name, sum(number_of_passage) AS yolculuk
FROM lake.silver.toplu_ulasim
WHERE transition_date < DATE '2024-02-01'
GROUP BY line_name;

-- Adım 1: Hat tablosu
CREATE OR REPLACE TABLE hat AS
SELECT line_name,
       any_value(line) AS guzergah,
       mode(road_type) AS yol_turu
FROM lake.silver.toplu_ulasim
WHERE transition_date < DATE '2024-02-01'
GROUP BY line_name;

-- Adım 2: Anahtar tekil mi?
SELECT count(*) AS satir,
       count(DISTINCT line_name) AS hat
FROM hat;

-- Adım 3: Yol türüne göre Ocak yolculuğu
CREATE OR REPLACE TABLE yol_turu_ocak AS
SELECT h.yol_turu,
       count(*) AS hat_sayisi,
       sum(t.yolculuk) AS yolculuk
FROM hat_toplam AS t
JOIN hat AS h
  ON t.line_name = h.line_name
GROUP BY h.yol_turu;

SELECT *
FROM yol_turu_ocak
ORDER BY yolculuk DESC;

-- Adım 4: Toplam testi
SELECT sum(hat_sayisi) AS hat,
       sum(yolculuk) AS yolculuk
FROM yol_turu_ocak;

-- İleri görev: Şubat'ta çalışıp Ocak'ın hat tablosunda olmayan hatlar
SELECT DISTINCT line_name
FROM lake.silver.toplu_ulasim
WHERE transition_date >= DATE '2024-02-01'
  AND line_name NOT IN (SELECT line_name FROM hat)
ORDER BY line_name;
