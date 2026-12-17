FROM dart:3.14 AS build
WORKDIR /src
COPY packages packages
COPY server server
WORKDIR /src/server
RUN dart pub get --enforce-lockfile && dart build cli -o /out

FROM debian:trixie-slim
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin grove \
  && mkdir /data && chown grove /data
COPY --from=build /out/bundle /app
ENV DATABASE_PATH=/data/grove.db PORT=8080
USER grove
VOLUME /data
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s CMD ["/app/bin/server", "--health"]
ENTRYPOINT ["/app/bin/server"]
