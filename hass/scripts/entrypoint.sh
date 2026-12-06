#!/bin/sh

set -e

# Configure mTLS for Mosquitto if it does not already exist
if [ ! -f /mosquitto/config/certs/ca.crt ]; then
  mkdir -p /mosquitto/config/certs
  # Generate the certificates if they do not exist
  openssl
fi

exec python -m homeassistant --config /config
