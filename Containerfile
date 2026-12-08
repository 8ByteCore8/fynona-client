# Client web image: the prebuilt static files of `flutter build web` behind
# nginx, run as the image's non-root user on port 8080. The image does not run
# Flutter: build the web app first, WITHOUT FYNONA_API_URL, so the app calls its
# own origin and the reverse proxy in front routes /v1 to the API.
#
#   flutter build web
#   docker build -f Containerfile --build-arg VERSION=v1.2.3 --build-arg REVISION=$(git rev-parse HEAD) -t fynona-client-web .
#
# .dockerignore keeps everything but build/web and deploy/nginx.conf out of the
# build context.

FROM docker.io/nginxinc/nginx-unprivileged:1.30-alpine
ARG SOURCE=https://github.com/8ByteCore8/fynona-client
ARG REVISION=unknown
ARG VERSION=dev
LABEL org.opencontainers.image.title="fynona-client-web" \
      org.opencontainers.image.source="$SOURCE" \
      org.opencontainers.image.revision="$REVISION" \
      org.opencontainers.image.version="$VERSION" \
      org.opencontainers.image.licenses="Apache-2.0"
COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /srv/fynona-web
# uid 101 is the image's nginx user.
USER 101:101
EXPOSE 8080
