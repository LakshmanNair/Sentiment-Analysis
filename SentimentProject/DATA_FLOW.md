# 📊 Data Flow Diagram

## Complete System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    EVENTBRIDGE (Scheduler)                      │
│              Daily trigger at 12:00 PM UTC                       │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ↓
┌─────────────────────────────────────────────────────────────────┐
│              LAMBDA FUNCTION (Python 3.11)                       │
│              SentimentAnalyzerLambda                             │
│                                                                   │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  EXTRACT Phase                                            │  │
│  │  • HTTP request to NewsAPI                               │  │
│  │  • Query: "Canada economy OR Canadian economy..."         │  │
│  │  • Returns: 50 articles (JSON)                            │  │
│  └────────────────────┬─────────────────────────────────────┘  │
│                       │                                          │
│                       ↓                                          │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  TRANSFORM Phase                                          │  │
│  │  • Loop through articles                                  │  │
│  │  • Analyze sentiment using VADER (vaderSentiment)        │  │
│  │  • Calculate: compound, positive, neutral, negative       │  │
│  │  • Structure data: date, source, headline, scores         │  │
│  └────────────────────┬─────────────────────────────────────┘  │
│                       │                                          │
│                       ↓                                          │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  LOAD Phase                                               │  │
│  │  • Save raw JSON → S3 raw/ folder                        │  │
│  │  • Save processed CSV → S3 processed/ folder             │  │
│  └────────────────────┬─────────────────────────────────────┘  │
└────────────────────────┼───────────────────────────────────────┘
                         │
                         ↓
┌─────────────────────────────────────────────────────────────────┐
│                    S3 BUCKET                                     │
│         canadian-sentiment-tracker-data-XXXXX                    │
│                                                                   │
│  ┌──────────────────────┐  ┌──────────────────────────────┐   │
│  │   raw/               │  │   processed/                 │   │
│  │                      │  │                              │   │
│  │  data_20251113.json  │  │  sentiment_data_20251113.csv│   │
│  │  data_20251114.json  │  │  sentiment_data_20251114.csv│   │
│  │  ...                 │  │  ...                         │   │
│  │                      │  │                              │   │
│  │  (Original API data) │  │  (Cleaned with sentiment)   │   │
│  └──────────────────────┘  └──────────────┬───────────────┘   │
└───────────────────────────────────────────┼───────────────────┘
                                            │
                    ┌───────────────────────┴───────────────────────┐
                    │                                               │
                    ↓                                               ↓
┌───────────────────────────────────┐  ┌──────────────────────────────────┐
│      AWS ATHENA                    │  │     STREAMLIT FRONTEND           │
│   (SQL Queries)                     │  │     (Dashboard)                  │
│                                     │  │                                  │
│  • CREATE EXTERNAL TABLE            │  │  • Reads latest CSV from S3      │
│  • Query sentiment trends           │  │  • Displays metrics              │
│  • Analyze by date/source           │  │  • Shows charts                  │
│  • Export results                   │  │  • Lists headlines              │
│                                     │  │  • Interactive visualizations    │
│  Uses: athena_queries.sql           │  │                                  │
│                                     │  │  Runs: streamlit run app.py      │
│  Access: AWS Console                │  │  Access: http://localhost:8501   │
└─────────────────────────────────────┘  └──────────────────────────────────┘
```

## Detailed Flow Steps

### 1. **Scheduling (EventBridge)**
- **What**: Cloud scheduler (like a cron job)
- **When**: Daily at 12:00 PM UTC
- **Action**: Triggers Lambda function automatically

### 2. **Lambda Function Execution**
- **Extract**: 
  - Calls NewsAPI with query: `"Canada economy OR Canadian economy OR Canada financial"`
  - Receives JSON response with 50 articles
  - Saves raw JSON to S3 `raw/` folder
  
- **Transform**:
  - Loops through each article
  - Extracts headline + description text
  - Runs VADER sentiment analysis
  - Gets 4 scores: compound, positive, neutral, negative
  - Structures data into clean format
  
- **Load**:
  - Writes processed data as CSV to S3 `processed/` folder
  - Each file named: `sentiment_data_YYYYMMDD_HHMMSS.csv`

### 3. **Data Storage (S3)**
- **raw/**: Original API responses (for backup/audit)
- **processed/**: Clean CSV files ready for analysis
- Both folders grow daily with new files

### 4. **Data Analysis Options**

**Option A: AWS Athena (SQL)**
- Creates external table pointing to `processed/` folder
- Run SQL queries directly on CSV files
- No database needed - queries S3 directly
- Example: `SELECT AVG(compound_score) FROM sentiment_data WHERE date > '2025-11-01'`

**Option B: Streamlit Frontend (Visualization)**
- Python app reads latest CSV from S3
- Displays real-time dashboard with:
  - Average sentiment metrics
  - Positive/negative article counts
  - Sentiment distribution charts
  - Recent headlines with scores
  - Full data table
- Runs locally: `./run_dashboard.sh`

## Data Formats

### Raw JSON (raw/ folder)
```json
{
  "timestamp": "2025-11-13T12:00:00",
  "provider": "newsapi",
  "article_count": 50,
  "articles": [
    {
      "title": "Canada's economy shows growth...",
      "description": "...",
      "source": {"name": "Financial Post"},
      "publishedAt": "2025-11-13T10:00:00Z"
    }
  ]
}
```

### Processed CSV (processed/ folder)
```csv
date,source,headline,compound_score,positive_score,neutral_score,negative_score
2025-11-13,Financial Post,Canada's economy shows growth...,0.65,0.15,0.80,0.05
2025-11-13,Globe and Mail,Economic uncertainty affects...,-0.32,0.08,0.75,0.17
```

## Key Technologies

- **EventBridge**: AWS scheduling service
- **Lambda**: Serverless compute (Python)
- **S3**: Object storage (files)
- **Athena**: Serverless SQL queries
- **Streamlit**: Python web dashboard framework
- **VADER**: Sentiment analysis library

## Data Flow Summary

1. **Schedule** → EventBridge triggers daily
2. **Extract** → Lambda fetches news from API
3. **Store Raw** → Save original JSON to S3
4. **Transform** → Analyze sentiment with VADER
5. **Store Processed** → Save CSV with scores to S3
6. **Analyze** → Query with Athena OR visualize with Streamlit

---

**Note**: The frontend reads directly from S3, so it always shows the latest data without needing an API layer.

