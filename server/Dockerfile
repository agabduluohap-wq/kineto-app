FROM dart:stable AS build
WORKDIR /app
COPY kineto_server.dart .
RUN dart compile exe kineto_server.dart -o /app/kineto_server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/kineto_server /app/kineto_server
# Запуск строго от непривилегированного пользователя (nobody:nogroup, UID 65534) — защита от контейнерного root-эксплойта
USER 65534:65534
EXPOSE 8787
ENTRYPOINT ["/app/kineto_server"]
