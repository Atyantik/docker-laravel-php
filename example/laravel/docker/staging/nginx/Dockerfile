FROM nginx:1.27

# nginx starts as root to open port 80. Its workers, which handle requests, run as the nginx user.
COPY ./docker/staging/nginx/conf.d/www.conf /etc/nginx/conf.d/default.conf
