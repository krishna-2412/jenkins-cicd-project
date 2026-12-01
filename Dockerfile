FROM nginx:alpine

# Jenkins passes the build number in, so every deploy shows a visible version
ARG VERSION=dev

COPY app/ /usr/share/nginx/html/
RUN sed -i "s/__VERSION__/${VERSION}/" /usr/share/nginx/html/index.html

EXPOSE 80
