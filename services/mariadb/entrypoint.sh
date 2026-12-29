#!/bin/bash

set -e

SSL_DIR="/etc/mysql/certs"

if [ ! -f "$SSL_DIR/server-cert.pem" ]; then
    echo "Generating self-signed TLS certificates for MariaDB..."

    # Generate CA key and certificate
    openssl req -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$SSL_DIR/ca-key.pem" \
    -x509 -out "$SSL_DIR/ca-cert.pem" \
    -subj "/CN=MariaDB-CA"

    # Generate Server key and Certificate Signing Request (CSR)
    openssl req -newkey rsa:2048 -nodes \
    -keyout "$SSL_DIR/server-key.pem" \
    -out "$SSL_DIR/server-req.pem" \
    -subj "/CN=mariadb"

    # Sign the Server certificate with the CA
    openssl x509 -req -days 3650 \
    -set_serial 01 \
    -in "$SSL_DIR/server-req.pem" \
    -out "$SSL_DIR/server-cert.pem" \
    -CA "$SSL_DIR/ca-cert.pem" \
    -CAkey "$SSL_DIR/ca-key.pem"

    # Clean up CSR and lock down private key permissions
    rm -rf "$SSL_DIR/server-req.pem"
    chmod 600 "$SSL_DIR/ca-key.pem" "$SSL_DIR/server-key.pem"
    chmod 644 "$SSL_DIR/ca-cert.pem" "$SSL_DIR/server-cert.pem"
fi

exec "$@"