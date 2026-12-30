FROM containers.intersystems.com/intersystems/webgateway:2026.3

# The TLS cert is resolved at *container start* by entrypoint.sh, not baked here —
# so a production deployment can mount its own CA-issued cert without a rebuild, and
# no private key ever lands in a committed image layer. See web-gateway/entrypoint.sh.

# Enable Apache's SSL module (not enabled in the base image).
RUN a2enmod ssl

# Bake in the Web Gateway config, overwriting the image defaults:
#   CSP.ini  — Gateway -> IRIS server link (points at the `iris` compose service)
#   CSP.conf — Apache: serve all as CSP + HTTPS VirtualHost on 58042
COPY web-gateway/CSP.ini  /opt/webgateway/bin/CSP.ini
COPY web-gateway/CSP.conf /etc/apache2/conf-available/CSP.conf

# Wrapper entrypoint: resolve the cert (BYO mount / self-signed / keep), then exec
# the base image's real entrypoint (/startWebGateway).
COPY web-gateway/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
