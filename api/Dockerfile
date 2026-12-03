FROM dart:3.13.2-sdk AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get --enforce-lockfile
COPY . .
RUN dart compile exe bin/server.dart -o bin/server

RUN mkdir -p /data/images && chown -R 65534:65534 /data

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/bin/server /app/bin/server
COPY --from=build /app/openapi.json /app/openapi.json
WORKDIR /app
COPY --from=build --chown=65534:65534 /data /data
USER 65534:65534
EXPOSE 8080
ENTRYPOINT ["/app/bin/server"]
