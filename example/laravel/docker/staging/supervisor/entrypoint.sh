#!/bin/sh
set -e

/usr/bin/wait-for.sh app:9000 -t 180 -- echo "App Running..."
/usr/bin/wait-for.sh db:5432 -t 60 -- echo "DB Running..."
/usr/bin/wait-for.sh redis:6379 -t 60 -- echo "Redis Running..."
/usr/bin/wait-for.sh memcached:11211 -t 60 -- echo "Memcached Running..."
/usr/bin/wait-for.sh s3:9000 -t 60 -- echo "S3 Running..."

php artisan optimize:clear
php artisan optimize
exec supervisord --nodaemon --configuration /etc/supervisord.conf
