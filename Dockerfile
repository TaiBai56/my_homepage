FROM nginx:1.27-alpine
COPY index.html /usr/share/nginx/html/index.html
COPY myphoto.jpg /usr/share/nginx/html/myphoto.jpg
EXPOSE 80