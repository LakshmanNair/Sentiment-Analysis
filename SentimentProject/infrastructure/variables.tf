variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (e.g., dev, prod)"
  type        = string
  default     = "dev"
}

variable "bucket_name_prefix" {
  description = "Prefix for S3 bucket name"
  type        = string
  default     = "canadian-sentiment-tracker-data"
}

variable "lambda_function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "SentimentAnalyzerLambda"
}

variable "lambda_zip_path" {
  description = "Path to the Lambda deployment package ZIP file"
  type        = string
  default     = "../lambda_function.zip"
}

variable "news_api_key" {
  description = "News API key"
  type        = string
  sensitive   = true
}

variable "news_api_provider" {
  description = "News API provider (newsapi or gnews)"
  type        = string
  default     = "newsapi"
  
  validation {
    condition     = contains(["newsapi", "gnews"], var.news_api_provider)
    error_message = "news_api_provider must be either 'newsapi' or 'gnews'."
  }
}

variable "schedule_expression" {
  description = "EventBridge schedule expression (cron or rate)"
  type        = string
  default     = "cron(0 12 * * ? *)" # Daily at 12:00 PM UTC
}

