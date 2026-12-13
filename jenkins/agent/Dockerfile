# Jenkins Agent image: official inbound agent + Python 3 (to run the tests) + curl (to send the report)
FROM jenkins/inbound-agent:latest-jdk21
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends python3 python3-venv python3-pip curl git \
 && rm -rf /var/lib/apt/lists/*
USER jenkins
