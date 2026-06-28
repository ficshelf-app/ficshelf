FROM dart:3.12 AS build
WORKDIR /app

# Flutter SDK needed to resolve curl_impersonate_dart dependency
RUN git clone --depth 1 --branch stable https://github.com/flutter/flutter.git /flutter
ENV PATH="/flutter/bin:$PATH"

COPY pubspec.yaml ./
RUN dart pub get
COPY lib/ lib/
COPY bin/ bin/
RUN dart compile exe bin/server.dart -o /app/server

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/server /server
EXPOSE 8080
ENTRYPOINT ["/server"]
