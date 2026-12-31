#!/bin/bash

set -e
# Limit file access to owner
umask 077

SSL_DIR="/etc/mysql/certs"
TMP_DIR="/etc/mysql/certs/.tmp"
CA_DIR="/ca-private"

GENERATE=false
GENERATE_SERVER=false

CA_CERT_SRL="$CA_DIR/ca-cert.srl"
CA_KEY="$CA_DIR/ca-key.pem"

# Verify CA certs existence
if [ ! -f "$SSL_DIR/ca-cert.pem" ]; then
    if [ -f "$CA_KEY" ]; then
        echo "Error: CA private key exists by CA certificate is missing."
        exit 1
    fi
    GENERATE=true

else
    if [ ! -f "$CA_KEY" ]; then
        echo "ERROR: CA private key is missing."
        exit 1
    fi

    if [ ! -f "$CA_CERT_SRL" ]; then
        echo "ERROR: CA serial file is missing."
        exit 1
    fi

    # Verify CA cert expiration
    if ! openssl x509 -checkend 15552000 -noout \
        -in "$SSL_DIR/ca-cert.pem"; then

        echo "ERROR: CA expires within 180 days. Manual rotation required."
        exit 1
    fi

    # Verify CA is a valid CA certificate
    if ! openssl x509 -in "$SSL_DIR/ca-cert.pem" -noout -text |
        grep -q "CA:TRUE"; then

        echo "ERROR: Certificate is not a valid CA certificate."
        exit 1
    fi

fi

# Verify server certs existence
if [ ! -f "$SSL_DIR/server-cert.pem" ] ||
    [ ! -f "$SSL_DIR/server-key.pem" ]; then

    GENERATE_SERVER=true
    echo "Generating self-signed TLS certificates for MariaDB..."

else
    # Verify server cert expiration
    if ! openssl x509 -checkend 2592000 -noout \
        -in "$SSL_DIR/server-cert.pem"; then

        GENERATE_SERVER=true
        echo "Certificate expires within 30 days. Regenerating..."
    fi

    # Verify server cert signature and hostname (SAN)
    if ! openssl verify \
            -CAfile "$SSL_DIR/ca-cert.pem" \
            -verify_hostname mariadb \
            "$SSL_DIR/server-cert.pem"; then

        echo "ERROR: Server certificate signature or hostname fail. Generating new certificates..."
        GENERATE_SERVER=true
    fi

    # Verify private key matches server cert
    SERVER_CERT_PUB=$(openssl x509 -in "$SSL_DIR/server-cert.pem" -pubkey -noout)
    SERVER_KEY_PUB=$(openssl pkey -in "$SSL_DIR/server-key.pem" -pubout)

    if [ "$SERVER_CERT_PUB" != "$SERVER_KEY_PUB" ]; then
        echo "ERROR: Server certificate and private key do not match. Generating new certificates..."
        GENERATE_SERVER=true
    fi
fi

if [ "$GENERATE" = true ] || [ "$GENERATE_SERVER" = true ]; then
    rm -rf "$TMP_DIR"
    mkdir -p "$TMP_DIR"
    chmod 700 "$TMP_DIR"

    if [ ! -d "$CA_DIR" ]; then
        mkdir -p "$CA_DIR"
        chown root:root "$CA_DIR"
        chmod 700 "$CA_DIR"
    fi

    if [ ! -d "$SSL_DIR" ]; then
        mkdir -p "$SSL_DIR"
        chown 999:999 "$SSL_DIR"
        chmod 700 "$SSL_DIR"
    fi

    if [ "$GENERATE" = true ]; then
        # Generate CA key and cert
        openssl req -newkey rsa:2048 -nodes -days 3650 \
        -keyout "$TMP_DIR/ca-key.pem" \
        -x509 -out "$TMP_DIR/ca-cert.pem" \
        -subj "/CN=MariaDB-CA"

        CA_CERT="$TMP_DIR/ca-cert.pem"
        CA_KEY="$TMP_DIR/ca-key.pem"

        echo "01" > "$CA_CERT_SRL"
        chown root:root "$CA_CERT_SRL"
        chmod 600 "$CA_CERT_SRL"
    else
        CA_CERT="$SSL_DIR/ca-cert.pem"
        # CA_KEY="$CA_KEY"
    fi

    # Generate Server key and Certificate Signing Request (CSR)
    openssl req -newkey rsa:2048 -nodes \
    -keyout "$TMP_DIR/server-key.pem" \
    -out "$TMP_DIR/server-req.pem" \
    -subj "/CN=mariadb" \
    -addext "subjectAltName=DNS:mariadb"

    # Verify private key matches CA cert
    CA_CERT_PUB=$(openssl x509 -in "$CA_CERT" -pubkey -noout)
    CA_KEY_PUB=$(openssl pkey -in "$CA_KEY" -pubout)

    if [ "$CA_CERT_PUB" != "$CA_KEY_PUB" ]; then
        echo "ERROR: CA certificate and private key do not match."
        exit 1
    fi

    # Sign the Server cert with the CA
    openssl x509 -req -days 365 \
    -CAserial "$CA_CERT_SRL" \
    -in "$TMP_DIR/server-req.pem" \
    -out "$TMP_DIR/server-cert.pem" \
    -CA "$CA_CERT" \
    -CAkey "$CA_KEY" \
    -copy_extensions copy

    # Clean up
    rm -f "$TMP_DIR/server-req.pem"

    # Verify server cert signature and hostname (SAN)
    openssl verify \
        -CAfile "$CA_CERT" \
        -verify_hostname mariadb \
        "$TMP_DIR/server-cert.pem"

    # Verify private key matches server cert
    SERVER_CERT_PUB=$(openssl x509 -in "$TMP_DIR/server-cert.pem" -pubkey -noout)
    SERVER_KEY_PUB=$(openssl pkey -in "$TMP_DIR/server-key.pem" -pubout)

    if [ "$SERVER_CERT_PUB" != "$SERVER_KEY_PUB" ]; then
        echo "ERROR: Server certificate and private key do not match."
        exit 1
    fi

    # Set ownership and permissions
    chown 999:999 "$TMP_DIR" "$TMP_DIR/server-cert.pem" "$TMP_DIR/server-key.pem"
    chmod 600 "$TMP_DIR/server-key.pem"
    chmod 644 "$TMP_DIR/server-cert.pem"

    # Publish CA files on first generation
    if [ "$GENERATE" = true ]; then
        install -o 999 -g 999 -m 644 \
        "$TMP_DIR/ca-cert.pem" "$SSL_DIR/ca-cert.pem"

        install -o root -g root -m 600 \
        "$TMP_DIR/ca-key.pem" "$CA_DIR/ca-key.pem"

        rm -f "$TMP_DIR/ca-key.pem"
    fi

    # Publish server certs
    mv "$TMP_DIR/server-cert.pem" "$SSL_DIR/server-cert.pem"
    mv "$TMP_DIR/server-key.pem" "$SSL_DIR/server-key.pem"

    # Clean up temp directory
    rm -rf "$TMP_DIR"

    echo "MariaDB TLS certificates successfully generated."
fi