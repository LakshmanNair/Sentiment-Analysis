"""
Canadian Economic Sentiment Tracker - Lambda Function
Extracts Canadian economic news, analyzes sentiment, and stores results in S3
"""

import json
import os
import boto3
import requests
from datetime import datetime
from typing import List, Dict, Any
import csv
import io

# VADER Sentiment Analysis - Pure Python implementation (no C extensions)
try:
    from vaderSentiment.vaderSentiment import SentimentIntensityAnalyzer
    print("VADER Sentiment Analyzer loaded successfully")
except ImportError as e:
    print(f"Warning: VADER Sentiment not available: {e}")
    SentimentIntensityAnalyzer = None

# Initialize AWS clients
s3_client = boto3.client('s3')

# Get environment variables
NEWS_API_KEY = os.environ.get('NEWS_API_KEY')
NEWS_API_PROVIDER = os.environ.get('NEWS_API_PROVIDER', 'newsapi')
S3_BUCKET_NAME = os.environ.get('S3_BUCKET_NAME')
# AWS_REGION is automatically provided by Lambda runtime


def extract_news_newsapi() -> List[Dict[str, Any]]:
    """
    Extract Canadian economic news from NewsAPI.org
    """
    if not NEWS_API_KEY:
        raise ValueError("NEWS_API_KEY environment variable not set")
    
    # NewsAPI endpoint for Canadian economic news
    url = "https://newsapi.org/v2/everything"
    params = {
        'q': 'Canada economy OR Canadian economy OR Canada financial',
        'language': 'en',
        'sortBy': 'publishedAt',
        'pageSize': 50,
        'apiKey': NEWS_API_KEY
    }
    
    try:
        response = requests.get(url, params=params, timeout=30)
        response.raise_for_status()
        data = response.json()
        
        if data.get('status') != 'ok':
            raise ValueError(f"NewsAPI returned error: {data.get('message', 'Unknown error')}")
        
        articles = data.get('articles', [])
        print(f"Extracted {len(articles)} articles from NewsAPI")
        return articles
    
    except requests.exceptions.RequestException as e:
        print(f"Error fetching news from NewsAPI: {str(e)}")
        raise


def extract_news_gnews() -> List[Dict[str, Any]]:
    """
    Extract Canadian economic news from GNews API
    Note: GNews API returns articles in a slightly different format
    """
    if not NEWS_API_KEY:
        raise ValueError("NEWS_API_KEY environment variable not set")
    
    url = "https://gnews.io/api/v4/search"
    params = {
        'q': 'Canada economy OR Canadian economy',
        'lang': 'en',
        'country': 'ca',
        'max': 50,
        'apikey': NEWS_API_KEY
    }
    
    try:
        response = requests.get(url, params=params, timeout=30)
        response.raise_for_status()
        data = response.json()
        
        articles = data.get('articles', [])
        
        # GNews format: articles have 'title', 'description', 'content', 'publishedAt', 'source' (dict with 'name')
        # Convert to standard format similar to NewsAPI
        standardized_articles = []
        for article in articles:
            standardized_articles.append({
                'title': article.get('title', ''),
                'description': article.get('description', ''),
                'content': article.get('content', ''),
                'publishedAt': article.get('publishedAt', ''),
                'source': article.get('source', {})
            })
        
        print(f"Extracted {len(standardized_articles)} articles from GNews")
        return standardized_articles
    
    except requests.exceptions.RequestException as e:
        print(f"Error fetching news from GNews: {str(e)}")
        raise


def extract_news() -> List[Dict[str, Any]]:
    """
    Extract news based on configured provider
    """
    if NEWS_API_PROVIDER.lower() == 'gnews':
        return extract_news_gnews()
    else:
        return extract_news_newsapi()


def save_raw_data(articles: List[Dict[str, Any]]) -> str:
    """
    Save raw article data to S3 in raw/ folder
    """
    timestamp = datetime.utcnow().strftime('%Y%m%d_%H%M%S')
    s3_key = f"raw/data_{timestamp}.json"
    
    raw_data = {
        'timestamp': datetime.utcnow().isoformat(),
        'provider': NEWS_API_PROVIDER,
        'article_count': len(articles),
        'articles': articles
    }
    
    json_data = json.dumps(raw_data, indent=2, ensure_ascii=False)
    
    s3_client.put_object(
        Bucket=S3_BUCKET_NAME,
        Key=s3_key,
        Body=json_data.encode('utf-8'),
        ContentType='application/json'
    )
    
    print(f"Saved raw data to s3://{S3_BUCKET_NAME}/{s3_key}")
    return s3_key


def transform_data(articles: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """
    Transform articles by analyzing sentiment using VADER (pure Python)
    """
    # Get VADER analyzer - use global or import if needed
    if SentimentIntensityAnalyzer is None:
        try:
            from vaderSentiment.vaderSentiment import SentimentIntensityAnalyzer as VaderAnalyzer
        except ImportError as e:
            raise RuntimeError(f"VADER Sentiment Analyzer not available: {e}")
        vader = VaderAnalyzer()
    else:
        vader = SentimentIntensityAnalyzer()
    processed_data = []
    
    for article in articles:
        # Extract text for sentiment analysis
        title = article.get('title', '') or article.get('title', '')
        description = article.get('description', '') or article.get('description', '') or article.get('content', '')
        text = f"{title} {description}".strip()
        
        if not text:
            continue
        
        # Get sentiment scores
        scores = vader.polarity_scores(text)
        
        # Extract date (handle different formats)
        published_at = article.get('publishedAt') or article.get('publishedAt') or article.get('publishedAt', '')
        if published_at:
            try:
                # Parse ISO format date
                date_str = published_at[:10]  # YYYY-MM-DD
            except:
                date_str = datetime.utcnow().strftime('%Y-%m-%d')
        else:
            date_str = datetime.utcnow().strftime('%Y-%m-%d')
        
        # Extract source
        source_name = 'Unknown'
        if 'source' in article:
            if isinstance(article['source'], dict):
                source_name = article['source'].get('name', 'Unknown')
            else:
                source_name = str(article['source'])
        
        # Create processed record
        processed_record = {
            'date': date_str,
            'source': source_name,
            'headline': title[:500],  # Limit length
            'compound_score': round(scores['compound'], 4),
            'positive_score': round(scores['pos'], 4),
            'neutral_score': round(scores['neu'], 4),
            'negative_score': round(scores['neg'], 4)
        }
        
        processed_data.append(processed_record)
    
    print(f"Processed {len(processed_data)} articles with sentiment analysis")
    return processed_data


def load_to_s3(processed_data: List[Dict[str, Any]]) -> str:
    """
    Load processed data to S3 as CSV in processed/ folder
    """
    if not processed_data:
        print("No processed data to save")
        return None
    
    timestamp = datetime.utcnow().strftime('%Y%m%d_%H%M%S')
    s3_key = f"processed/sentiment_data_{timestamp}.csv"
    
    # Convert to CSV
    fieldnames = ['date', 'source', 'headline', 'compound_score', 
                  'positive_score', 'neutral_score', 'negative_score']
    
    csv_buffer = io.StringIO()
    writer = csv.DictWriter(csv_buffer, fieldnames=fieldnames)
    writer.writeheader()
    writer.writerows(processed_data)
    
    csv_content = csv_buffer.getvalue()
    
    # Upload to S3
    s3_client.put_object(
        Bucket=S3_BUCKET_NAME,
        Key=s3_key,
        Body=csv_content.encode('utf-8'),
        ContentType='text/csv'
    )
    
    print(f"Saved processed data to s3://{S3_BUCKET_NAME}/{s3_key}")
    return s3_key


def lambda_handler(event, context):
    """
    Main Lambda handler function
    """
    try:
        print(f"Starting sentiment analysis at {datetime.utcnow().isoformat()}")
        print(f"Using provider: {NEWS_API_PROVIDER}")
        print(f"S3 Bucket: {S3_BUCKET_NAME}")
        
        # Extract phase
        print("Extracting news articles...")
        articles = extract_news()
        
        if not articles:
            return {
                'statusCode': 200,
                'body': json.dumps({
                    'message': 'No articles found',
                    'timestamp': datetime.utcnow().isoformat()
                })
            }
        
        # Save raw data
        raw_s3_key = save_raw_data(articles)
        
        # Transform phase
        print("Analyzing sentiment...")
        processed_data = transform_data(articles)
        
        # Load phase
        print("Saving processed data...")
        processed_s3_key = load_to_s3(processed_data)
        
        # Calculate summary statistics
        if processed_data:
            avg_sentiment = sum(item['compound_score'] for item in processed_data) / len(processed_data)
            positive_count = sum(1 for item in processed_data if item['compound_score'] > 0.05)
            negative_count = sum(1 for item in processed_data if item['compound_score'] < -0.05)
            neutral_count = len(processed_data) - positive_count - negative_count
        else:
            avg_sentiment = 0
            positive_count = 0
            negative_count = 0
            neutral_count = 0
        
        result = {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Sentiment analysis completed successfully',
                'timestamp': datetime.utcnow().isoformat(),
                'summary': {
                    'total_articles': len(articles),
                    'processed_articles': len(processed_data),
                    'average_sentiment': round(avg_sentiment, 4),
                    'positive_articles': positive_count,
                    'negative_articles': negative_count,
                    'neutral_articles': neutral_count
                },
                's3_keys': {
                    'raw_data': raw_s3_key,
                    'processed_data': processed_s3_key
                }
            }, indent=2)
        }
        
        print("Sentiment analysis completed successfully")
        return result
    
    except Exception as e:
        error_message = f"Error in sentiment analysis: {str(e)}"
        print(error_message)
        
        return {
            'statusCode': 500,
            'body': json.dumps({
                'error': error_message,
                'timestamp': datetime.utcnow().isoformat()
            })
        }

