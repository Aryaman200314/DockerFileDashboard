# Stage 1: Build dependencies and wheels
FROM ubuntu:24.04 AS build

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

# Install system dependencies and Python
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-venv python3-dev build-essential pkg-config \
    libxml2-dev libxmlsec1-dev libxmlsec1-openssl libxslt1-dev unzip curl ca-certificates \
  && pip3 install --upgrade pip \
  && rm -rf /var/lib/apt/lists/*

# Copy and build Python dependencies as wheels
COPY requirements.txt .
RUN pip3 wheel --no-cache-dir --no-deps -r requirements.txt -w /wheels

# --------------------------------------------------------------------

# Stage 2: Final runtime image (Ubuntu 24.04 LTS)
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_HOME=/app \
    PORT=8000

WORKDIR $APP_HOME

# Install Python runtime, AWS CLI, and system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip ca-certificates tzdata curl unzip tini libxml2 libxmlsec1 libxmlsec1-openssl libxslt1.1 \
  && pip3 install --upgrade pip \
  && rm -rf /var/lib/apt/lists/*

# Install AWS CLI v2
RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" \
  && unzip awscliv2.zip \
  && ./aws/install \
  && rm -rf awscliv2.zip aws

# (Optional) AWS IAM Authenticator (for EKS cluster token auth)
RUN curl -L -o /usr/local/bin/aws-iam-authenticator \
    https://github.com/kubernetes-sigs/aws-iam-authenticator/releases/download/v0.6.22/aws-iam-authenticator_0.6.22_linux_amd64 \
 && chmod +x /usr/local/bin/aws-iam-authenticator

# Copy prebuilt wheels from build stage
COPY --from=build /wheels /wheels
RUN pip3 install --no-cache-dir /wheels/* && rm -rf /wheels

# Copy app source code
COPY . $APP_HOME

# Copy and prepare entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Create and switch to non-root user
RUN useradd -m appuser && chown -R appuser:appuser $APP_HOME
USER appuser

EXPOSE 8000

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/entrypoint.sh"]
