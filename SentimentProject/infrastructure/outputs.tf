output "s3_bucket_name" {
  description = "Name of the S3 bucket for sentiment data"
  value       = aws_s3_bucket.sentiment_data.id
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.sentiment_data.arn
}

output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.sentiment_analyzer.function_name
}

output "lambda_function_arn" {
  description = "ARN of the Lambda function"
  value       = aws_lambda_function.sentiment_analyzer.arn
}

output "eventbridge_rule_name" {
  description = "Name of the EventBridge rule"
  value       = aws_cloudwatch_event_rule.daily_trigger.name
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for Lambda"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "athena_table_query" {
  description = "SQL query to create Athena table"
  value = <<-EOT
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
    LOCATION 's3://${aws_s3_bucket.sentiment_data.id}/processed/'
    TBLPROPERTIES ('has_encrypted_data'='false', 'skip.header.line.count'='1');
  EOT
}

