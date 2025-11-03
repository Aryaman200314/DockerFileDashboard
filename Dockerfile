FROM python:3.12.3-slim AS build
WORKDIR /app
COPY requirements.txt .
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential pkg-config libxml2-dev libxmlsec1-dev libxmlsec1-openssl libxslt1-dev python3-dev unzip curl \
  && pip install --upgrade pip \
  && pip wheel --no-cache-dir --no-deps -r requirements.txt -w /wheels \
  && apt-get purge -y build-essential python3-dev pkg-config unzip curl \
  && apt-get autoremove -y \
  && rm -rf /var/lib/apt/lists/*

FROM python:3.11-slim
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_HOME=/app \
    PORT=8000
WORKDIR $APP_HOME

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates tzdata curl unzip tini \
      libxml2 libxmlsec1 libxmlsec1-openssl libxslt1.1 \
  && rm -rf /var/lib/apt/lists/*

RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" \
  && unzip awscliv2.zip \
  && ./aws/install \
  && rm -rf awscliv2.zip aws

# (Optional) keep authenticator if you ever want to fallback to it
RUN curl -L -o /usr/local/bin/aws-iam-authenticator \
    https://github.com/kubernetes-sigs/aws-iam-authenticator/releases/download/v0.6.22/aws-iam-authenticator_0.6.22_linux_amd64 \
 && chmod +x /usr/local/bin/aws-iam-authenticator

# Python deps from wheels
COPY --from=build /wheels /wheels
RUN pip install --no-cache-dir /wheels/* && rm -rf /wheels

# App source
COPY . $APP_HOME

# Entrypoint script that (re)generates .env from runtime env vars
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Non-root user
RUN useradd -m appuser && chown -R appuser:appuser $APP_HOME
USER appuser

EXPOSE 8000
ENTRYPOINT ["/usr/bin/tini","--"]
CMD ["/entrypoint.sh"]