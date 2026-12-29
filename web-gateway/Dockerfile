FROM containers.intersystems.com/intersystems/webgateway:2026.3

# Generate a single self-signed cert at build time.
# -nodes: unencrypted key so Apache starts without a passphrase prompt.
# CN + SAN = fhir-hackathon-2027.local (the advertised TLS host) so a hostname-validating
# client accepts it; localhost kept in the SAN as a fallback.
# basicConstraints CA:FALSE — it is a leaf server cert, not a CA.
# CUSTOMIZE: replace fhir-hackathon-2027 and the cert subject fields.
RUN openssl req -x509 -newkey rsa:3072 -sha256 -days 365 -nodes \
      -keyout /opt/webgateway/bin/localhost.key \
      -out    /opt/webgateway/bin/localhost.cer \
      -subj "/C=FI/ST=Finland/L=Demo/O=Demo/OU=Demo/CN=fhir-hackathon-2027.local" \
      -addext "subjectAltName=DNS:fhir-hackathon-2027.local,DNS:localhost" \
      -addext "basicConstraints=CA:FALSE"

# Enable Apache's SSL module (not enabled in the base image).
RUN a2enmod ssl

# Bake in the Web Gateway config, overwriting the image defaults:
#   CSP.ini  — Gateway -> IRIS server link (points at the `iris` compose service)
#   CSP.conf — Apache: serve all as CSP + HTTPS VirtualHost on 58042
COPY web-gateway/CSP.ini  /opt/webgateway/bin/CSP.ini
COPY web-gateway/CSP.conf /etc/apache2/conf-available/CSP.conf
