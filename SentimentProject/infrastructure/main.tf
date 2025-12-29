terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Generate a random suffix for unique bucket name
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# S3 Bucket for storing raw and processed data
resource "aws_s3_bucket" "sentiment_data" {
  bucket = "${var.bucket_name_prefix}-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "Canadian Sentiment Tracker Data"
    Environment = var.environment
    Project     = "SentimentTracker"
  }
}

# S3 Bucket Versioning
resource "aws_s3_bucket_versioning" "sentiment_data" {
  bucket = aws_s3_bucket.sentiment_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket Server-Side Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "sentiment_data" {
  bucket = aws_s3_bucket.sentiment_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# IAM Role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "${var.lambda_function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.lambda_function_name}-role"
    Environment = var.environment
  }
}

# IAM Policy for Lambda to access S3 and CloudWatch
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.lambda_function_name}-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.sentiment_data.arn,
          "${aws_s3_bucket.sentiment_data.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# Lambda Layer for NLTK data (if needed)
# Note: We'll package NLTK data directly with Lambda function instead
# This is a placeholder if you want to use Lambda Layers

# Lambda Function
resource "aws_lambda_function" "sentiment_analyzer" {
  filename         = var.lambda_zip_path
  function_name    = var.lambda_function_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  source_code_hash = filebase64sha256(var.lambda_zip_path)
  runtime          = "python3.11"
  timeout          = 300
  memory_size      = 512

  environment {
    variables = {
      NEWS_API_KEY     = var.news_api_key
      NEWS_API_PROVIDER = var.news_api_provider
      S3_BUCKET_NAME   = aws_s3_bucket.sentiment_data.id
    }
  }

  tags = {
    Name        = var.lambda_function_name
    Environment = var.environment
  }
}

# CloudWatch Log Group for Lambda
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.lambda_function_name}"
  retention_in_days = 14

  tags = {
    Name        = "${var.lambda_function_name}-logs"
    Environment = var.environment
  }
}

# EventBridge Rule to trigger Lambda on schedule
resource "aws_cloudwatch_event_rule" "daily_trigger" {
  name                = "${var.lambda_function_name}-daily-trigger"
  description         = "Trigger sentiment analysis daily"
  schedule_expression = var.schedule_expression

  tags = {
    Name        = "${var.lambda_function_name}-trigger"
    Environment = var.environment
  }
}

# EventBridge Target - Lambda
resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.daily_trigger.name
  target_id = "SentimentAnalyzerTarget"
  arn       = aws_lambda_function.sentiment_analyzer.arn
}

# Lambda Permission for EventBridge
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.sentiment_analyzer.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_trigger.arn
}

