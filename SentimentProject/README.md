# 🇨🇦 Canadian Economic Sentiment Tracker

A serverless AWS-based data pipeline that automatically fetches Canadian economic news, analyzes sentiment using NLP, and stores results for analysis.

**Deployed at: https://sentiment-analysis-lakshmannair.streamlit.app/**

## 🎯 Project Overview

This project demonstrates:
- **Infrastructure as Code (IaC)** using Terraform
- **Serverless Architecture** with AWS Lambda, S3, and EventBridge
- **ETL Pipeline** for data extraction, transformation, and loading
- **NLP Sentiment Analysis** using NLTK VADER
- **Data Analytics** with AWS Athena

## 📋 Prerequisites

Before deploying, ensure you have:

1. **AWS Account** with administrative access
2. **AWS CLI** installed and configured (`aws configure`)
3. **Terraform** installed (v1.0+)
4. **Python 3.9+** installed locally
5. **News API Key** from one of:
   - [NewsAPI.org](https://newsapi.org/) (free tier available)
   - [GNews API](https://gnews.io/) (free tier available)
   - Or use RSS feeds from Canadian news sources

## 🏗️ Architecture

```
EventBridge (Daily Schedule)
    ↓
Lambda Function (SentimentAnalyzerLambda)
    ↓
    ├─→ Extract: Fetch news from API
    ├─→ Transform: Analyze sentiment with VADER
    └─→ Load: Store to S3
         ├─→ raw/ (original JSON)
         └─→ processed/ (CSV with sentiment scores)
              ↓
         AWS Athena (Query & Analysis)
```

## 📁 Project Structure

```
SentimentProject/
├── infrastructure/
│   ├── main.tf              # Main Terraform configuration
│   ├── variables.tf         # Variable definitions
│   ├── outputs.tf          # Output values
│   └── terraform.tfvars.example  # Example variables file
├── lambda/
│   ├── lambda_function.py  # Main Lambda handler
│   ├── requirements.txt    # Python dependencies
│   └── nltk_data/          # NLTK data (vader_lexicon)
├── scripts/
│   ├── deploy.sh           # Deployment script
│   └── package_lambda.sh  # Lambda packaging script
├── .gitignore
└── README.md
```

## 🚀 Quick Start

### Step 1: Configure Variables

1. Copy the example variables file:
   ```bash
   cp infrastructure/terraform.tfvars.example infrastructure/terraform.tfvars
   ```

2. Edit `infrastructure/terraform.tfvars` and set:
   - `aws_region`: Your AWS region (e.g., `us-east-1`)
   - `news_api_key`: Your News API key
   - `news_api_provider`: `newsapi` or `gnews`
   - `schedule_expression`: Cron expression (default: daily at 12 PM UTC)

### Step 2: Initialize Terraform

```bash
cd infrastructure
terraform init
```

### Step 3: Review and Deploy

```bash
# Review what will be created
terraform plan

# Deploy infrastructure
terraform apply
```

### Step 4: Package and Deploy Lambda

```bash
# From project root
./scripts/package_lambda.sh
./scripts/deploy.sh
```

## 🔧 Configuration

### Environment Variables

The Lambda function uses the following environment variables (set via Terraform):
- `NEWS_API_KEY`: Your News API key
- `NEWS_API_PROVIDER`: `newsapi` or `gnews`
- `S3_BUCKET_NAME`: Name of the S3 bucket (auto-generated)
- `AWS_REGION`: AWS region

### Schedule Configuration

Default schedule: `cron(0 12 * * ? *)` (12:00 PM UTC daily)

To change the schedule, modify `schedule_expression` in `terraform.tfvars`:
- `cron(0 12 * * ? *)` - Daily at 12 PM UTC
- `cron(0 0 * * ? *)` - Daily at midnight UTC
- `rate(1 day)` - Once per day

## 📊 Data Analysis with AWS Athena

### Step 1: Create Athena Table

1. Go to AWS Athena Console
2. Create a new database (if needed):
   ```sql
   CREATE DATABASE sentiment_db;
   ```
3. Create a table pointing to your S3 processed folder:
   ```sql
   CREATE EXTERNAL TABLE sentiment_db.sentiment_data (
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
     'field.delim' = ','
   )
   LOCATION 's3://YOUR-BUCKET-NAME/processed/'
   TBLPROPERTIES ('has_encrypted_data'='false', 'skip.header.line.count'='1');
   ```

### Step 2: Query Examples

**Average sentiment over time:**
```sql
SELECT 
    date,
    AVG(compound_score) as avg_sentiment,
    COUNT(*) as article_count
FROM sentiment_db.sentiment_data
WHERE date >= current_date - INTERVAL '30' DAY
GROUP BY date
ORDER BY date DESC;
```

**Most negative headlines:**
```sql
SELECT 
    date,
    headline,
    compound_score
FROM sentiment_db.sentiment_data
ORDER BY compound_score ASC
LIMIT 10;
```

**Overall sentiment trend:**
```sql
SELECT 
    DATE_FORMAT(date, '%Y-%m') as month,
    AVG(compound_score) as avg_sentiment,
    STDDEV(compound_score) as sentiment_volatility
FROM sentiment_db.sentiment_data
GROUP BY DATE_FORMAT(date, '%Y-%m')
ORDER BY month DESC;
```

## 📈 Visualization

### Option 1: AWS QuickSight
1. Connect QuickSight to your Athena table
2. Create dashboards with line charts and gauges

### Option 2: Streamlit (Local)
Create a simple Streamlit app to query S3 data and visualize:
```python
import streamlit as st
import boto3
import pandas as pd

# Query S3 data and create visualizations
```

### Option 3: Google Looker Studio
1. Export Athena query results to CSV
2. Import into Looker Studio
3. Create visualizations

## 🧪 Testing Locally

Test the Lambda function locally before deploying:

```bash
# Install dependencies
pip install -r lambda/requirements.txt

# Download NLTK data
python -c "import nltk; nltk.download('vader_lexicon')"

# Test the function
python -m pytest tests/  # If you add tests
```

Or run directly:
```python
from lambda_function import lambda_handler

event = {}
context = {}
result = lambda_handler(event, context)
print(result)
```

## 🔍 Monitoring

### CloudWatch Logs
- Lambda logs: `/aws/lambda/SentimentAnalyzerLambda`
- Check for errors, execution time, and API response status

### CloudWatch Metrics
- Lambda invocations
- Lambda errors
- Lambda duration
- S3 object count

## 🛠️ Troubleshooting

**Issue: Lambda timeout**
- Solution: Increase timeout in `infrastructure/main.tf` (default: 60s)

**Issue: NLTK data not found**
- Solution: Ensure `nltk_data/vader_lexicon` is packaged with Lambda

**Issue: API rate limits**
- Solution: Adjust schedule frequency or use multiple API keys

**Issue: S3 access denied**
- Solution: Check IAM role permissions in Terraform

## 💰 Cost Estimation

Approximate monthly costs (AWS Free Tier eligible):
- **Lambda**: Free tier includes 1M requests/month
- **S3**: Free tier includes 5GB storage
- **EventBridge**: Free tier includes 14M custom events/month
- **Athena**: $5 per TB scanned (first 10 queries free)

**Estimated cost**: $0-5/month for typical usage

## 🧹 Cleanup

To remove all resources:

```bash
cd infrastructure
terraform destroy
```

## 📝 License

This project is provided as-is for educational purposes.

## 📚 Resources

- [AWS Lambda Python Documentation](https://docs.aws.amazon.com/lambda/latest/dg/lambda-python.html)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [NLTK VADER Documentation](https://www.nltk.org/howto/sentiment.html)
- [NewsAPI Documentation](https://newsapi.org/docs)
