CREATE DATABASE klitih_db;

\c klitih_db

CREATE TABLE raw_tweets (
  tweet_id       TEXT PRIMARY KEY,
  text           TEXT,
  created_at     TIMESTAMPTZ,
  username       TEXT,
  retweet_count  INT,
  like_count     INT,
  reply_count    INT,
  is_retweet     BOOLEAN,
  search_query   TEXT,
  crawled_at     TIMESTAMPTZ DEFAULT now(),
  is_processed   BOOLEAN DEFAULT false
);

CREATE TABLE clean_incidents (
  tweet_id       TEXT PRIMARY KEY REFERENCES raw_tweets(tweet_id),
  clean_text     TEXT,
  created_at_wib TIMESTAMP,
  tahun          INT,
  bulan          INT,
  hari           TEXT,
  jam_kejadian   INT,
  jam_estimasi   BOOLEAN,
  kabupaten      TEXT,
  kecamatan      TEXT,
  lokasi_detail  TEXT,
  jenis_senjata  TEXT,
  category       TEXT,
  confidence     REAL,
  processed_at   TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE ref_kecamatan (
  kabupaten TEXT,
  kecamatan TEXT,
  PRIMARY KEY (kabupaten, kecamatan)
);