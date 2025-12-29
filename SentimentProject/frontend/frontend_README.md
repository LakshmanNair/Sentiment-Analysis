# 🎨 Frontend Dashboard

Simple Streamlit dashboard to visualize Canadian Economic Sentiment data.

## Quick Start

### Option 1: Run Locally

1. **Install dependencies:**
   ```bash
   cd frontend
   pip install -r requirements.txt
   ```

2. **Configure AWS credentials** (if not already done):
   ```bash
   aws configure
   ```

3. **Run the app:**
   ```bash
   streamlit run app.py
   ```

4. **Open browser:**
   - The app will open at `http://localhost:8501`

### Option 2: Deploy to Streamlit Cloud (Free)

1. **Push to GitHub:**
   ```bash
   git init
   git add .
   git commit -m "Add sentiment tracker frontend"
   git remote add origin <your-github-repo>
   git push -u origin main
   ```

2. **Deploy on Streamlit Cloud:**
   - Go to https://streamlit.io/cloud
   - Sign up (free)
   - Connect your GitHub repo
   - Deploy!

3. **Add AWS credentials:**
   - In Streamlit Cloud settings, add secrets:
     ```
     AWS_ACCESS_KEY_ID=your_key
     AWS_SECRET_ACCESS_KEY=your_secret
     AWS_DEFAULT_REGION=us-east-1
     ```

## Features

- 📊 **Real-time sentiment metrics**
- 📈 **Time series visualization**
- 📰 **Recent headlines with sentiment scores**
- 📋 **Full data table**
- 🎨 **Color-coded sentiment indicators**

## Customization

Edit `app.py` to:
- Change the S3 bucket name
- Add more visualizations
- Customize the layout
- Add filters and search

## Alternative: HTML/JS Frontend

See `../frontend-html/` for a static HTML/JavaScript frontend option.

