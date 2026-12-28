FROM dart:stable AS build
WORKDIR /app
COPY pubspec.yaml ./
RUN dart pub get --no-example
COPY lib lib
COPY bin bin
RUN dart compile exe bin/server.dart -o /app/server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/server /server
USER 1000
EXPOSE 8787
CMD ["/server"]
