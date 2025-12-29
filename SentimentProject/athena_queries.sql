-- AWS Athena Queries for Canadian Sentiment Tracker
-- Replace YOUR-BUCKET-NAME with your actual S3 bucket name from Terraform output

-- Step 1: Create Database (if it doesn't exist)
CREATE DATABASE IF NOT EXISTS sentiment_db;

-- Step 2: Create External Table
-- Note: Update the LOCATION with your actual S3 bucket name
CREATE EXTERNAL TABLE IF NOT EXISTS sentiment_db.sentiment_data (
    date STRING,
    source STRING,
    headline STRING,
    compound_score DOUBLE,
    positive_score DOUBLE,
    neutral_score DOUBLE,
    negative_score DOUBLE
)
ROW FORMAT SERDE 'org.apache.hadoop.hive.serde2.lazy.LazySimpleSerDe'
WITH SERDEPROPERTIES (
    'serialization.format' = ',',
    'field.delim' = ',',
    'skip.header.line.count' = '1'
)
STORED AS TEXTFILE
LOCATION 's3://YOUR-BUCKET-NAME/processed/'
TBLPROPERTIES ('has_encrypted_data'='false');

-- Step 3: Verify table creation
SELECT COUNT(*) as total_records FROM sentiment_db.sentiment_data;

-- ============================================
-- ANALYSIS QUERIES
-- ============================================

-- Query 1: Average sentiment over the last 30 days
SELECT 
    date,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as article_count,
    SUM(CASE WHEN compound_score > 0.05 THEN 1 ELSE 0 END) as positive_count,
    SUM(CASE WHEN compound_score < -0.05 THEN 1 ELSE 0 END) as negative_count,
    SUM(CASE WHEN compound_score BETWEEN -0.05 AND 0.05 THEN 1 ELSE 0 END) as neutral_count
FROM sentiment_db.sentiment_data
WHERE date >= current_date - INTERVAL '30' DAY
GROUP BY date
ORDER BY date DESC;

-- Query 2: Overall average sentiment
SELECT 
    AVG(compound_score) as overall_avg_sentiment,
    COUNT(*) as total_articles,
    MIN(compound_score) as most_negative,
    MAX(compound_score) as most_positive,
    STDDEV(compound_score) as sentiment_volatility
FROM sentiment_db.sentiment_data;

-- Query 3: Most negative headlines (top 10)
SELECT 
    date,
    source,
    headline,
    compound_score
FROM sentiment_db.sentiment_data
ORDER BY compound_score ASC
LIMIT 10;

-- Query 4: Most positive headlines (top 10)
SELECT 
    date,
    source,
    headline,
    compound_score
FROM sentiment_db.sentiment_data
ORDER BY compound_score DESC
LIMIT 10;

-- Query 5: Sentiment trend by month
SELECT 
    SUBSTRING(date, 1, 7) as month,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as article_count,
    STDDEV(compound_score) as sentiment_volatility
FROM sentiment_db.sentiment_data
GROUP BY SUBSTRING(date, 1, 7)
ORDER BY month DESC;

-- Query 6: Sentiment by news source
SELECT 
    source,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as article_count,
    MIN(compound_score) as min_sentiment,
    MAX(compound_score) as max_sentiment
FROM sentiment_db.sentiment_data
GROUP BY source
HAVING COUNT(*) >= 5  -- Only sources with at least 5 articles
ORDER BY avg_sentiment DESC;

-- Query 7: Daily sentiment distribution
SELECT 
    date,
    CASE 
        WHEN compound_score > 0.05 THEN 'Positive'
        WHEN compound_score < -0.05 THEN 'Negative'
        ELSE 'Neutral'
    END as sentiment_category,
    COUNT(*) as count
FROM sentiment_db.sentiment_data
WHERE date >= current_date - INTERVAL '7' DAY
GROUP BY date, 
    CASE 
        WHEN compound_score > 0.05 THEN 'Positive'
        WHEN compound_score < -0.05 THEN 'Negative'
        ELSE 'Neutral'
    END
ORDER BY date DESC, sentiment_category;

-- Query 8: Weekly sentiment summary
SELECT 
    DATE_FORMAT(CAST(date AS DATE), '%Y-%u') as year_week,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as article_count,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY compound_score) as median_sentiment
FROM sentiment_db.sentiment_data
GROUP BY DATE_FORMAT(CAST(date AS DATE), '%Y-%u')
ORDER BY year_week DESC;

-- Query 9: Recent sentiment trend (last 7 days)
SELECT 
    date,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as articles,
    ROUND(AVG(positive_score), 4) as avg_positive,
    ROUND(AVG(neutral_score), 4) as avg_neutral,
    ROUND(AVG(negative_score), 4) as avg_negative
FROM sentiment_db.sentiment_data
WHERE date >= current_date - INTERVAL '7' DAY
GROUP BY date
ORDER BY date DESC;

-- Query 10: Sentiment volatility analysis
SELECT 
    date,
    AVG(compound_score) as avg_sentiment,
    STDDEV(compound_score) as volatility,
    COUNT(*) as article_count
FROM sentiment_db.sentiment_data
WHERE date >= current_date - INTERVAL '30' DAY
GROUP BY date
HAVING COUNT(*) >= 3  -- Only days with at least 3 articles
ORDER BY volatility DESC
LIMIT 10;

