#!/bin/bash

# Quick script to run the sentiment tracker dashboard

cd "$(dirname "$0")/frontend"

echo "🚀 Starting Canadian Sentiment Tracker Dashboard..."
echo ""
echo "📊 Dashboard will open at: http://localhost:8501"
echo "⏹️  Press Ctrl+C to stop"
echo ""

streamlit run app.py

