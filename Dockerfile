# Use an official Python runtime as a parent image
FROM python:3.11-slim
# security: pull in patched OS packages (base image lags CVE fixes)
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

# Set the working directory in the container
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    dos2unix \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first to leverage Docker cache
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
# security: setuptools vendors old jaraco.context/wheel (CVE-2026-23949/24049)
RUN pip install --no-cache-dir --upgrade setuptools wheel

# Copy application code
COPY . .

# Ensure scripts have Unix line endings and are executable
RUN dos2unix start_all.sh && \
    chmod +x start_all.sh && \
    apt-get remove -y dos2unix && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/*

# security: re-run OS upgrade after the code COPY so it is never served from a stale build cache (apt CVE-2026-109518, libzstd1 CVE-2026-124851, openssl CVE-2026-107494/124709)
RUN apt-get update && apt-get upgrade -y && apt-get install -y --only-upgrade libzstd1 libssl3t64 openssl openssl-provider-legacy && rm -rf /var/lib/apt/lists/*

# Create directory for logs
RUN mkdir -p /app/logs

# Make port 3000 available
EXPOSE 3000

# Run the application with all feeds
CMD ["./start_all.sh"]