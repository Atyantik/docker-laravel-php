> **This branch is no longer used.** All images are now built from the [master branch](https://github.com/Atyantik/docker-laravel-php). See its [README](https://github.com/Atyantik/docker-laravel-php#readme) for the current tags. Do not build or push images from here.

### Create AMD and ARM builds with buildx
```
docker buildx build --platform="linux/amd64" -t atyantik/laravel-php:8.2-bullseye-amd64 .
```  

```
docker buildx build --platform="linux/arm64" -t atyantik/laravel-php:8.2-bullseye-arm64 .
```  

### Push both to docker hub
docker push atyantik/laravel-php:8.2-bullseye-arm64
docker push atyantik/laravel-php:8.2-bullseye-amd64


`// docker manifest rm atyantik/laravel-php:8.2 atyantik/laravel-php:8.2-bullseye-amd64 atyantik/laravel-php:8.2-bullseye-arm64`

docker manifest create atyantik/laravel-php:8.2-bullseye atyantik/laravel-php:8.2-bullseye-amd64 atyantik/laravel-php:8.2-bullseye-arm64

docker manifest push atyantik/laravel-php:8.2-bullseye

