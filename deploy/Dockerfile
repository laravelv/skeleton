# Laravel V production image (single static binary, no runtime deps).
FROM ghcr.io/vlang/v:latest AS build
WORKDIR /src
COPY . .
RUN v -prod -o laravel main.v

FROM alpine:3.20
RUN apk add --no-cache ca-certificates wget
WORKDIR /srv
COPY --from=build /src/laravel /srv/laravel
COPY --from=build /src/public /srv/public
ENV PORT=8080 APP_ENV=production
EXPOSE 8080
CMD ["./laravel"]
