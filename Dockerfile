FROM node:24-bookworm-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM rust:1-bookworm AS app
WORKDIR /app
ENV CARGO_BUILD_BUILD_DIR=/app/target
COPY . .
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    cargo build --release && cp target/release/rand-things /rand-things

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --home /app app
WORKDIR /app
COPY --from=app /rand-things /usr/local/bin/rand-things
COPY --from=assets /app/public public
COPY resources/views resources/views
COPY --chown=app storage storage
USER app
ENV APP_ENV=production APP_DEBUG=false SERVER_HOST=0.0.0.0 SERVER_PORT=8000 LOG_CHANNEL=stderr
EXPOSE 8000
CMD ["rand-things"]
