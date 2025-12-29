"""
Canadian Economic Sentiment Tracker - Streamlit Dashboard
Simple frontend to visualize sentiment data from S3
"""

import streamlit as st
import boto3
import pandas as pd
from datetime import datetime, timedelta
import json
import os
from io import StringIO

# Page config
st.set_page_config(
    page_title="Canadian Economic Sentiment Tracker",
    page_icon="🇨🇦",
    layout="wide"
)

# S3 Configuration - supports environment variables and Streamlit secrets
try:
    S3_BUCKET = os.environ.get('BUCKET_NAME') or st.secrets.get('S3', {}).get('BUCKET_NAME', "canadian-sentiment-tracker-data-89c84067")
except:
    S3_BUCKET = os.environ.get('BUCKET_NAME', "canadian-sentiment-tracker-data-89c84067")

PROCESSED_PREFIX = "processed/"
RAW_PREFIX = "raw/"

# Initialize S3 client
@st.cache_resource
def get_s3_client():
    # Support both Streamlit secrets and environment variables
    try:
        aws_access_key = os.environ.get('AWS_ACCESS_KEY_ID') or st.secrets.get('AWS', {}).get('AWS_ACCESS_KEY_ID')
        aws_secret_key = os.environ.get('AWS_SECRET_ACCESS_KEY') or st.secrets.get('AWS', {}).get('AWS_SECRET_ACCESS_KEY')
        aws_region = os.environ.get('AWS_DEFAULT_REGION') or st.secrets.get('AWS', {}).get('AWS_DEFAULT_REGION', 'us-east-1')
    except:
        aws_access_key = os.environ.get('AWS_ACCESS_KEY_ID')
        aws_secret_key = os.environ.get('AWS_SECRET_ACCESS_KEY')
        aws_region = os.environ.get('AWS_DEFAULT_REGION', 'us-east-1')
    
    if aws_access_key and aws_secret_key:
        return boto3.client(
            's3',
            aws_access_key_id=aws_access_key,
            aws_secret_access_key=aws_secret_key,
            region_name=aws_region
        )
    else:
        # Fallback to default credentials (for local development with AWS CLI configured)
        return boto3.client('s3')
PROCESSED_PREFIX = "processed/"
RAW_PREFIX = "raw/"

def list_s3_files(bucket, prefix):
    """List all files in S3 with given prefix"""
    s3 = get_s3_client()
    try:
        response = s3.list_objects_v2(Bucket=bucket, Prefix=prefix)
        if 'Contents' in response:
            return sorted([obj['Key'] for obj in response['Contents']], reverse=True)
        return []
    except Exception as e:
        st.error(f"Error listing S3 files: {e}")
        return []

def load_latest_csv():
    """Load the most recent CSV file from S3"""
    s3 = get_s3_client()
    files = list_s3_files(S3_BUCKET, PROCESSED_PREFIX)
    
    if not files:
        return None
    
    latest_file = files[0]
    try:
        obj = s3.get_object(Bucket=S3_BUCKET, Key=latest_file)
        df = pd.read_csv(StringIO(obj['Body'].read().decode('utf-8')))
        return df, latest_file
    except Exception as e:
        st.error(f"Error loading CSV: {e}")
        return None

def load_all_csvs():
    """Load all CSV files and combine them"""
    s3 = get_s3_client()
    files = list_s3_files(S3_BUCKET, PROCESSED_PREFIX)
    
    if not files:
        return None
    
    all_data = []
    for file_key in files[:10]:  # Load last 10 files
        try:
            obj = s3.get_object(Bucket=S3_BUCKET, Key=file_key)
            df = pd.read_csv(StringIO(obj['Body'].read().decode('utf-8')))
            all_data.append(df)
        except Exception as e:
            continue
    
    if all_data:
        return pd.concat(all_data, ignore_index=True)
    return None

# Main App
st.title("🇨🇦 Canadian Economic Sentiment Tracker")
st.markdown("---")

# Load data
with st.spinner("Loading sentiment data from S3..."):
    df_latest = load_latest_csv()
    df_all = load_all_csvs()

if df_latest is None:
    st.error("No data found in S3. Please wait for the Lambda function to run.")
    st.stop()

df, latest_file = df_latest

# Header metrics
col1, col2, col3, col4 = st.columns(4)

with col1:
    avg_sentiment = df['compound_score'].mean()
    st.metric(
        "Average Sentiment",
        f"{avg_sentiment:.3f}",
        help="Range: -1 (very negative) to +1 (very positive)"
    )

with col2:
    positive_count = len(df[df['compound_score'] > 0.05])
    st.metric("Positive Articles", positive_count)

with col3:
    negative_count = len(df[df['compound_score'] < -0.05])
    st.metric("Negative Articles", negative_count)

with col4:
    total_articles = len(df)
    st.metric("Total Articles", total_articles)

st.markdown("---")

# Sentiment Distribution
col1, col2 = st.columns(2)

with col1:
    st.subheader("📊 Sentiment Distribution")
    
    # Categorize sentiment
    df['sentiment_category'] = df['compound_score'].apply(
        lambda x: 'Positive' if x > 0.05 else ('Negative' if x < -0.05 else 'Neutral')
    )
    
    sentiment_counts = df['sentiment_category'].value_counts()
    st.bar_chart(sentiment_counts)

with col2:
    st.subheader("📈 Sentiment Over Time")
    
    if df_all is not None and 'date' in df_all.columns:
        df_all['date'] = pd.to_datetime(df_all['date'], errors='coerce')
        daily_avg = df_all.groupby('date')['compound_score'].mean().reset_index()
        daily_avg = daily_avg.sort_values('date')
        
        st.line_chart(daily_avg.set_index('date')['compound_score'])
    else:
        st.info("Multiple data files needed for time series")

st.markdown("---")

# Recent Headlines
st.subheader("📰 Recent Headlines with Sentiment")

# Sort by date (most recent first)
if 'date' in df.columns:
    df['date'] = pd.to_datetime(df['date'], errors='coerce')
    df = df.sort_values('date', ascending=False)

# Display headlines
for idx, row in df.head(20).iterrows():
    sentiment = row['compound_score']
    
    # Color coding
    if sentiment > 0.05:
        color = "🟢"
        sentiment_label = "Positive"
    elif sentiment < -0.05:
        color = "🔴"
        sentiment_label = "Negative"
    else:
        color = "🟡"
        sentiment_label = "Neutral"
    
    with st.expander(f"{color} {row['headline'][:80]}..."):
        col1, col2, col3 = st.columns(3)
        with col1:
            st.write(f"**Source:** {row['source']}")
        with col2:
            st.write(f"**Date:** {row['date'].strftime('%Y-%m-%d') if pd.notna(row['date']) else 'N/A'}")
        with col3:
            st.write(f"**Sentiment:** {sentiment_label} ({sentiment:.3f})")
        
        st.write(f"**Full Headline:** {row['headline']}")
        
        # Detailed scores
        st.write("**Detailed Scores:**")
        col1, col2, col3, col4 = st.columns(4)
        with col1:
            st.metric("Compound", f"{row['compound_score']:.3f}")
        with col2:
            st.metric("Positive", f"{row['positive_score']:.3f}")
        with col3:
            st.metric("Neutral", f"{row['neutral_score']:.3f}")
        with col4:
            st.metric("Negative", f"{row['negative_score']:.3f}")

st.markdown("---")

# Data table
st.subheader("📋 Full Data Table")
st.dataframe(df[['date', 'source', 'headline', 'compound_score', 'positive_score', 'neutral_score', 'negative_score']], 
             use_container_width=True)

# Footer
st.markdown("---")
st.markdown(f"**Last Updated:** {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
st.markdown(f"**Data Source:** Latest file: `{latest_file}`")
st.markdown("**Note:** Data is automatically updated daily at 12:00 PM UTC")

