#!/bin/bash

# Set up environment
echo "Setting up environment..."
cd "$(dirname "$0")"
ENV_FILE="../.env"
if [ -f "$ENV_FILE" ]; then
    echo "Loading environment from $ENV_FILE"
    source "$ENV_FILE"
else
    echo "Error: $ENV_FILE not found!"
    exit 1
fi

# Check if Dapr placement service is running (self-hosted)
if ! docker ps --format "table {{.Names}}" | grep -q "dapr_placement"; then
    echo "Initializing Dapr..."
    dapr init -s
    echo "Waiting for Dapr to initialize..."
    sleep 10
fi

# Check if Dapr scheduler is running (self-hosted)
if ! docker ps --format "table {{.Names}}" | grep -q "dapr_scheduler"; then
    echo "Starting Dapr scheduler..."
    ~/.dapr/bin/scheduler > /dev/null 2>&1 &
    SCHEDULER_PID=$!
    echo "Scheduler started with PID: $SCHEDULER_PID"
    sleep 2
fi

# Create a virtual environment if it doesn't exist
if [ ! -d "venv_frontend" ]; then
    echo "Creating virtual environment for frontend..."
    python3 -m venv venv_frontend
fi

# Activate the virtual environment
echo "Activating virtual environment..."
source venv_frontend/bin/activate

# Install dependencies
echo "Installing dependencies..."
pip install -r frontend/requirements.txt

# Start the frontend with Dapr
echo "Starting Chainlit frontend with Dapr..."
cd frontend
dapr run --app-id chainlit-frontend \
         --app-port 8000 \
         --dapr-http-port 3502 \
         --resources-path ../dapr/components/ \
         -- chainlit run chainlit_frontend.py

# Deactivate virtual environment when done
deactivate
