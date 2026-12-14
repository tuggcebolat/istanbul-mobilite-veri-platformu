-- Oturum 6 | Ödev: bir hafta önceyle karşılaştırma
-- Çalıştırma:
-- bash oturumlar/06/spark.sh -f spark/kopru_haftalik.sql

-- Adım 1. Haftalık karşılaştırma tablosu
CREATE OR REPLACE TABLE lake.gold.kopru_haftalik
USING iceberg
AS
SELECT
    b.kopru,
    b.tarih,
    b.saat,
    b.ort_arac,
    g.ort_arac AS gecen_hafta,
    ROUND(b.ort_arac - g.ort_arac, 1) AS fark
FROM lake.gold.kopru_saatlik b
INNER JOIN lake.gold.kopru_saatlik g
    ON b.kopru = g.kopru
    AND b.saat = g.saat
    AND g.tarih = DATE_SUB(b.tarih, 7);


-- Adım 2. Gece 03.00'te haftalık trafik oynaklığı
SELECT
    kopru,
    ROUND(AVG(ABS(fark)), 1) AS ort_oynama
FROM lake.gold.kopru_haftalik
WHERE saat = 3
GROUP BY kopru
ORDER BY ort_oynama DESC;


-- Performans notu.
-- 1. Spark Adım 1'deki join için hangi stratejiyi seçti?
-- Planın hangi satırında gördünüz, neden bu stratejiyi seçti?
-- Cevap: BroadcastHashJoin. Physical Plan içerisinde BroadcastHashJoin,
-- BuildRight ve BroadcastExchange ifadelerinde görüldü. Sağ taraftaki
-- veri görece küçük olduğu için Spark bu veriyi broadcast ederek hash
-- join uyguladı. Böylece SortMergeJoin'in sıralama ve shuffle
-- maliyetinden kaçınabildi.

-- 2. lake.gold.kopru_haftalik kaç dosyadan oluşuyor?
-- Bu tabloya partition ekler miydiniz? Neden?
-- Cevap: Tablo 1 dosyadan oluşuyor ve ortalama dosya boyutu 262.6 KB.
-- Partition eklemezdim. Veri hacmi küçük olduğu için partition
-- oluşturmak gereksiz metadata ve küçük dosya maliyeti yaratabilir.

-- 3. Adım 2'nin sonucuna göre bakım ekibi geçen haftanın gece
-- trafiğine hangi köprüde en az güvenebilir?
-- Cevap: Yavuz Sultan Selim Köprüsü. Saat 03.00 için ortalama
-- mutlak haftalık trafik değişimi 13.1 ile en yüksek değerdedir.