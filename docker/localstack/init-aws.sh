#!/bin/bash
echo "🏗️  Inicializando LocalStack..."

# Cria fila SQS padrão e DLQ
awslocal sqs create-queue --queue-name default
awslocal sqs create-queue --queue-name critical
awslocal sqs create-queue --queue-name dead_letter_queue

# Cria bucket S3 para uploads
awslocal s3 mb s3://crm-uploads

echo "✅ LocalStack pronto!"