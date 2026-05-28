# Minimal, fast build
FROM python:3.12-alpine

ENV PORT=8080 \
    APP_MESSAGE="hello-from-container"

WORKDIR /app
COPY server.py .

EXPOSE 8080
CMD ["python", "server.py"]


