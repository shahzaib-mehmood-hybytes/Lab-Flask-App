#!/bin/bash

apt update -y

apt install docker.io docker-compose -y

# INTENTIONALLY BROKEN

systemctl disable docker
systemctl stop docker

mkdir -p /opt/hybytes-lab

# =========================
# DOCKERFILE
# =========================

cat > /opt/hybytes-lab/Dockerfile <<EOF
FROM python:3.11-alpne

WORKDIR /app

COPY requirement.txt .

RUN pip install -r requirements.txt

COPY . .

EXPOSE 5000

CMD ["python","app.py"]
EOF

# =========================
# COMPOSE
# =========================

cat > /opt/hybytes-lab/docker-compose.yml <<EOF
version: '3'

services:
  hybytes-app:

    build: .

    container_name: hybytes-lab-app

    ports:
      - "8000:5000"

    env_file:
      - .env

    environment:
      PORT: 5000
EOF

# =========================
# APP
# =========================

cat > /opt/hybytes-lab/app.py <<EOF
from flask import Flask
import os

app = Flask(__name__)

port = int(os.environ.get("APP_PORT",5000))

@app.route("/")
def home():
    return "HYBYTES_LAB_FLAG=5520"

app.run(host="127.0.0.1", port=port)
#from flask import Flask
#import os
#
#app = Flask(__name__)
#
#SECRET=os.environ["APP_SECRET"]
#
#port = int(os.environ.get("APP_PORT",5000))
#
#@app.route("/")
#def home():
#    return "HYBYTES_LAB_FLAG=5520"
#
#app.run(host="127.0.0.1", port=port)
EOF

# =========================
# REQUIREMENTS
# =========================

cat > /opt/hybytes-lab/requirements.txt <<EOF
flask
EOF

# =========================
# ENV
# =========================

cat > /opt/hybytes-lab/.env <<EOF
APP_PORT=5000
EOF

chown -R ubuntu:ubuntu /opt/hybytes-lab
