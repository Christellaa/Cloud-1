# #!/bin/bash

# set -e

# SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# ENV_FILE="$SCRIPT_DIR/../../.env"

# if [[ ! -f "$ENV_FILE" ]]; then
#     echo -e "Error: .env file not found!"
#     exit 1
# fi

# source "$ENV_FILE"

# # Variables
# : "${EMAIL:?EMAIL missing in .env}"
# : "${FOLDER_NAME:?FOLDER_NAME missing in .env}"
# : "${DOMAIN_PMA:?DOMAIN_PMA missing in .env}"
# : "${DOMAIN_WP:?DOMAIN_WP missing in .env}"

# DOMAINS="-d $DOMAIN_PMA -d $DOMAIN_WP"

# sudo apt-get install -y certbot
# sudo mkdir -p /srv/certs /etc/letsencrypt/renewal-hooks/deploy

# # Copy certs where nginx can read them
# sudo tee /etc/letsencrypt/renewal-hooks/deploy/copy-certs.sh >/dev/null <<EOF
# #!/bin/sh
# cp -L /etc/letsencrypt/live/$FOLDER_NAME/fullchain.pem /srv/certs/
# cp -L /etc/letsencrypt/live/$FOLDER_NAME/privkey.pem /srv/certs/
# chown 101:101 /srv/certs/*.pem
# chmod 640 /srv/certs/privkey.pem
# EOF
# sudo chmod +x /etc/letsencrypt/renewal-hooks/deploy/copy-certs.sh

# # Stop nginx, renew, copy files and start again to issue the certificate
# sudo certbot certonly --standalone --cert-name "$FOLDER_NAME" $DOMAINS \
#     -m "$EMAIL" --agree-tos --no-eff-email --non-interactive \
#     --pre-hook "docker stop nginx || true" \
#     --post-hook "docker start nginx || true" \
#     --deploy-hook "/etc/letsencrypt/renewal-hooks/deploy/copy-certs.sh" \
#     --staging