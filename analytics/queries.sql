-- =====================================================================
-- Proyek Big Data: Analisis Persebaran Daerah dan Jam Rawan Klitih DIY
-- Rentang data: 2016-2022 (Twitter/X via Apify)
-- Isi file: semua query SQL yang dipakai di dashboard Metabase
--
-- Catatan:
-- - {{kabupaten}} dan {{periode}} adalah variabel filter Metabase
--   (tipe: Filter bidang -> V Incidents -> Kabupaten / Created At Wib).
-- - Tanda [[ ... ]] = filter opsional (diabaikan kalau filter kosong).
-- - v_incidents = kejadian nyata (is_incident = true, confidence >= 0.6).
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1 - Total Kejadian                              Visualisasi: Angka
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS total_kejadian
FROM public.v_incidents
WHERE 1=1 [[AND {{kabupaten}}]] [[AND {{periode}}]];


-- ---------------------------------------------------------------------
-- Q2 - Jam Paling Rawan                            Visualisasi: Angka
-- ---------------------------------------------------------------------
SELECT LPAD(jam_kejadian::text, 2, '0') || ':00' AS jam_paling_rawan
FROM public.v_incidents
WHERE jam_kejadian IS NOT NULL [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY jam_kejadian
ORDER BY COUNT(*) DESC
LIMIT 1;


-- ---------------------------------------------------------------------
-- Q3 - Kelengkapan Data                            Visualisasi: Tabel
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS total_kejadian,
       ROUND(100.0 * COUNT(jam_kejadian) / NULLIF(COUNT(*), 0), 1) AS persen_ada_jam,
       ROUND(100.0 * COUNT(kabupaten) / NULLIF(COUNT(*), 0), 1)    AS persen_ada_kabupaten,
       ROUND(100.0 * COUNT(kecamatan) / NULLIF(COUNT(*), 0), 1)    AS persen_ada_kecamatan
FROM public.v_incidents
WHERE 1=1 [[AND {{kabupaten}}]] [[AND {{periode}}]];


-- ---------------------------------------------------------------------
-- Q4 - Kejadian per Jam                            Visualisasi: Batang
-- (sumbu X: jam, ordinal; sumbu Y: jumlah)
-- ---------------------------------------------------------------------
SELECT j.jam, COUNT(public.v_incidents.tweet_id) AS jumlah
FROM generate_series(0, 23) AS j(jam)
LEFT JOIN public.v_incidents
  ON public.v_incidents.jam_kejadian = j.jam
  [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY j.jam
ORDER BY j.jam;


-- ---------------------------------------------------------------------
-- Q5 - Pola Hari x Jam                             Visualisasi: Tabel
-- (pemformatan bersyarat: rentang warna)
-- ---------------------------------------------------------------------
SELECT hari,
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 0 AND 2)   AS "00-02",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 3 AND 5)   AS "03-05",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 6 AND 8)   AS "06-08",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 9 AND 11)  AS "09-11",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 12 AND 14) AS "12-14",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 15 AND 17) AS "15-17",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 18 AND 20) AS "18-20",
  COUNT(*) FILTER (WHERE jam_kejadian BETWEEN 21 AND 23) AS "21-23"
FROM public.v_incidents
WHERE jam_kejadian IS NOT NULL [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY hari
ORDER BY CASE hari WHEN 'Senin' THEN 1 WHEN 'Selasa' THEN 2 WHEN 'Rabu' THEN 3
  WHEN 'Kamis' THEN 4 WHEN 'Jumat' THEN 5 WHEN 'Sabtu' THEN 6 ELSE 7 END;


-- ---------------------------------------------------------------------
-- Q6 - Kejadian per Kabupaten                      Visualisasi: Baris
-- (hanya filter periode)
-- ---------------------------------------------------------------------
SELECT COALESCE(kabupaten, 'Tidak diketahui') AS kabupaten, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE 1=1 [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC;


-- ---------------------------------------------------------------------
-- Q7 - Top 15 Kecamatan                            Visualisasi: Baris
-- ---------------------------------------------------------------------
SELECT kecamatan || ' (' || kabupaten || ')' AS kecamatan, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE kecamatan IS NOT NULL [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC
LIMIT 15;


-- ---------------------------------------------------------------------
-- Q8 - Tren Bulanan 2016-2022                      Visualisasi: Garis
-- ---------------------------------------------------------------------
SELECT DATE_TRUNC('month', created_at_wib) AS bulan, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE 1=1 [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 1;


-- ---------------------------------------------------------------------
-- Q9 - Jenis Senjata                               Visualisasi: Pai
-- ---------------------------------------------------------------------
SELECT COALESCE(jenis_senjata, 'tidak disebut') AS senjata, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE 1=1 [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC;


-- ---------------------------------------------------------------------
-- Q10 - Top 10 Lokasi                              Visualisasi: Tabel
-- ---------------------------------------------------------------------
SELECT lokasi_detail AS lokasi, kabupaten, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE lokasi_detail IS NOT NULL [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Q11 - Peta Sebaran Kecamatan                     Visualisasi: Peta pin
-- (lintang: latitude, bujur: longitude)
-- ---------------------------------------------------------------------
SELECT r.kecamatan || ' (' || r.kabupaten || ')' AS kecamatan,
       r.lat AS latitude,
       r.lon AS longitude,
       COUNT(*) AS jumlah
FROM public.v_incidents
JOIN public.ref_kecamatan r
  ON r.kecamatan = public.v_incidents.kecamatan
 AND r.kabupaten = public.v_incidents.kabupaten
WHERE r.lat IS NOT NULL [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1, 2, 3
ORDER BY 4 DESC;


-- ---------------------------------------------------------------------
-- Q12 - Proporsi Sentimen                          Visualisasi: Pai
-- ---------------------------------------------------------------------
SELECT sentimen, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE sentimen IN ('positif', 'negatif', 'netral') [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC;


-- ---------------------------------------------------------------------
-- Q13 - Emosi Dominan                              Visualisasi: Baris
-- ---------------------------------------------------------------------
SELECT emosi, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE emosi IS NOT NULL AND emosi <> 'gagal' [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC;


-- ---------------------------------------------------------------------
-- Q14 - Sasaran Kritik (hanya tweet negatif)       Visualisasi: Baris
-- ---------------------------------------------------------------------
SELECT sasaran, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE sentimen = 'negatif' AND sasaran <> 'gagal' [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1
ORDER BY 2 DESC;


-- ---------------------------------------------------------------------
-- Q15 - Tren Sentimen Bulanan                      Visualisasi: Batang bertumpuk
-- (sumbu X: bulan, pemisahan seri: sentimen)
-- ---------------------------------------------------------------------
SELECT DATE_TRUNC('month', created_at_wib) AS bulan, sentimen, COUNT(*) AS jumlah
FROM public.v_incidents
WHERE sentimen IN ('positif', 'negatif', 'netral') [[AND {{kabupaten}}]] [[AND {{periode}}]]
GROUP BY 1, 2
ORDER BY 1;


-- ---------------------------------------------------------------------
-- Q16 - Contoh Tweet per Emosi                     Visualisasi: Tabel
-- ---------------------------------------------------------------------
SELECT emosi, sentimen, sasaran, kabupaten, clean_text AS tweet
FROM public.v_incidents
WHERE emosi IN ('takut', 'marah', 'sedih', 'sinis') [[AND {{kabupaten}}]] [[AND {{periode}}]]
ORDER BY random()
LIMIT 20;
