FROM caddy:2
COPY Caddyfile /etc/caddy/Caddyfile
COPY --chmod=755 run-caddy.sh /usr/local/bin/google-authorization
ENV GOOGLE_AUTHORIZATION_STACKHUB_HOST=stackhub-oauth.onrender.com
EXPOSE 8787
CMD ["/usr/local/bin/google-authorization"]
