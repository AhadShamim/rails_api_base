#!/bin/bash

# Configuration
URL="http://localhost:3000/api/v1/status"  
CONCURRENCY=10                
TOTAL_REQUESTS=1000          

echo " Starting Load Test against Rails API"
echo " Target: $URL"
echo " Sending $TOTAL_REQUESTS total requests ($CONCURRENCY concurrent)"

# Check if ab is installed, if not install it (Ubuntu/Debian)
if ! command -v ab &> /dev/null; then
    echo "ApacheBench (ab) not found. Installing..."
    sudo apt-get update && sudo apt-get install -y apache2-utils
fi

# Run the load test
ab -n $TOTAL_REQUESTS -c $CONCURRENCY $URL

echo " Load Test Completed."