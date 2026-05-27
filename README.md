/**
 * Setup Magento 2.4.7 Shop using docker
 *
 * @category    INTG
 * @package     INTG_M247_Docker
 * @author      raju.mishra@intelegencia.com
 * @date        2025-12-24
 */

# Introduction : Install and configure Magento shop using docker
Magento 2.4.7 Shop

# Software Dependencies: 
1. Ngninx 1.8 / 1.24
2. MARIADB 10.6 / Mysql 8.0
3. PHP 8.3
4. Composer 2.7.x
5. Magento/Code 2.4.7
6. Elasticsearch 8.11 / Opensearch 2.12
7. RabbitMQ 3.13
8. Redis 7.2
9. Varnish cache 7.4 or version 6.0 LTS.

# Admin Login details:
Url: http://local.m247.com/admin/
User: admin
Password: adminm247

------------------- * Installation * -------------------
## Install and confiure docker on ubuntu
sudo apt-get update
sudo apt install curl
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo curl -L https://github.com/docker/compose/releases/download/1.29.2/docker-compose-`uname -s`-`uname -m` -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
docker-compose --version
sudo snap install docker
docker -v

## Docker help link:
https://hub.docker.com/_/mariadb/
https://hub.docker.com/_/mysql
https://hub.docker.com/_/nginx
https://hub.docker.com/_/elasticsearch
https://hub.docker.com/_/php

## Magento 2.4.7 platform required
1. Ngninx 1.8 / 1.24
2. MARIADB 10.6 / Mysql 8.0
3. PHP 8.3
4. Composer 2.7.x
5. Magento/Code 2.4.7
6. Elasticsearch 8.11 / Opensearch 2.12
7. RabbitMQ 3.13
8. Redis 7.2
9. Varnish cache 7.4 or version 6.0 LTS.

## Create magento project using repo.magento.com:
composer create-project --repository-url=https://repo.magento.com/ magento/project-community-edition=2.4.7 .

## ---- Docker setup ---- #

## Create network : pfeifer
docker network create pfeifer

## Create MySQL docker Image.
docker run --name pfeifer-database -e MYSQL_ROOT_PASSWORD=intel@01 -e MYSQL_DATABASE=pfeifer001 -e MYSQL_USER=pfeiferUser -e MYSQL_PASSWORD=intel@01 -p 3306:3306 --net=pfeifer -v pfeifer_database_valume:/var/lib/mysql -d mysql:8.0.37

## Create Elasticsearch docker Image : docker run -d --name pfeifer-elasticsearch --net pfeifer -p 9200:9200 -p 9300:9300 -e "discovery.type=single-node" elasticsearch:7.17.20

## Create Opensearch docker Image
 
docker run -d --name opensearch \
  --net pfeifer \
  -p 9200:9200 \
  -p 9600:9600 \
  -e "discovery.type=single-node" \
  -e "plugins.security.disabled=true" \
  -e "bootstrap.memory_lock=true" \
  -e "OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m" \
  -e "OPENSEARCH_INITIAL_ADMIN_PASSWORD=Pfeifer1234X#$!1" \
  --ulimit memlock=-1:-1 \
  opensearchproject/opensearch:2.14.0

## Create MySQL docker Image
docker run --name pfeifer-database -e MYSQL_ROOT_PASSWORD=intel@01 -e MYSQL_DATABASE=pfeifer001 -e MYSQL_USER=pfeiferUser -e MYSQL_PASSWORD=intel@01 -p 3306:3306 --net=pfeifer -v pfeifer_database_valume:/var/lib/mysql -d mysql:8.0.37

## Create adminer docker Image : 
docker run --name pfeifer-adminer -p 8080:8080 --net=pfeifer -d adminer

## Create Redis docker Image : docker run --name pfeifer-redis -p 6379:6379 --net=pfeifer -d redis:6.2.6-alpine

## Create RabbitMQ docker Image : docker run --name pfeifer-rabbitmq -p 5672:5672 -p 15672:15672 --net=pfeifer -d rabbitmq:3.13.1-management

## Create Varnish docker Image : docker run --name pfeifer-varnish -p 80:80 --net=pfeifer -d varnish:7.4

## First Krypt key Magento 
base64Tpg3jkzLnkt7XIiSyVQTzBItdn0alOWVM11cZsip568=

## Build Magento docker Image : http://local.m247.com

DOCKER_BUILDKIT=0 docker build \
--network=pfeifer \
--build-arg WEB_HOST=http://local.m247.com \
--build-arg WEB_NAME=local.m247.com \
--build-arg DB_HOST=pfeifer-db \
--build-arg DB_NAME=m247 \
--build-arg DB_USER=root \
--build-arg DB_PASS=intel@01 \
--build-arg WEB_ADMIN_FIRSTNAME=admin \
--build-arg WEB_ADMIN_LASTNAME=admin \
--build-arg WEB_ADMIN_EMAIL=raju.mishra@intelegencia.com \
--build-arg WEB_ADMIN_USERNAME=admin \
--build-arg WEB_ADMIN_PASSWORD=adminm247 \
--build-arg WEB_BASE_CURRENCY=USD \
--build-arg WEB_TIMEZONE=America/Chicago \
--build-arg WEB_ADMIN_URI=admin \
--build-arg WEB_SEARCH_ENGINE=opensearch \
--build-arg WEB_OPENSEARCH_HOST=opensearch \
--build-arg WEB_OPENSEARCH_PORT=9200 \
--build-arg WEB_OPENSEARCH_INDEX_PREFIX=m247local \
--build-arg ENV_TYPE=INITIAL \
-t pfeifer-web-m247:1.0 .

## Do host entry on localhost
sudo -- sh -c "echo '127.0.0.1 local.m247.com ' >> /etc/hosts"

## Up image without volume
docker run --name pfeifer-web-m247 -p 80:80 --net=pfeifer -d pfeifer-web-m247:1.0

# To disable Two Magento_TwoFactorAuth
php -d memory_limit=8G bin/magento module:disable Magento_TwoFactorAuth Magento_AdminAdobeImsTwoFactorAuth --clear-static-content

The following modules have been disabled:
- Magento_TwoFactorAuth
- Magento_AdminAdobeImsTwoFactorAuth

## Copy env.php and config.php from container to local
docker cp pfeifer-web-m247:/var/www/html/app/etc/env.php env.php
docker cp pfeifer-web-m247:/var/www/html/app/etc/config.php config.php

Remove old up image docker rm -f pfeifer-web-m247 as it is up without volume and up with volume.

## Up image with volume
docker run --name pfeifer-web-m247 -p 80:80 --net=pfeifer -v /home/raju.mishra@intelegencia.com/Code/magento/m247/web/:/var/www/html -d pfeifer-web-m247:1.0

# Up image with volume and port
docker run --name pfeifer-web-m247 \
  -p 8081:80 \
  --net=pfeifer \
  -v /home/raju.mishra@intelegencia.com/Code/magento/m247/web/:/var/www/html \
  -d pfeifer-web-m247:1.0

## Go to container
docker exec -it pfeifer-web-m247 /bin/bash
docker exec -it pfeifer-db bin/bash

## Update vendor
COMPOSER_MEMORY_LIMIT=-1 composer update

## Update vendor with install
COMPOSER_MEMORY_LIMIT=-1 composer install

## Magento commands

php -d memory_limit=8G bin/magento maintenance:enable
rm -rf generated/code/* pub/static/* var/view_preprocessed/* var/page_cache/* var/cache/*
php -d memory_limit=8G bin/magento c:f
php -d memory_limit=8G bin/magento s:up
php -d memory_limit=8G bin/magento s:di:c
php -d memory_limit=8G bin/magento s:s:d -f
php -d memory_limit=8G bin/magento i:rei
php -d memory_limit=8G bin/magento c:f
chmod -R 777 generated/ pub/ var/
php -d memory_limit=8G bin/magento maintenance:disable


php -d memory_limit=8G bin/magento s:up
php -d memory_limit=8G bin/magento s:di:c
php -d memory_limit=8G bin/magento s:s:d -f
php -d memory_limit=8G bin/magento c:f
chmod -R 777 generated/ pub/ var/

# Magento deploy mode
php -d memory_limit=8G bin/magento deploy:mode:show
php -d memory_limit=8G bin/magento deploy:mode:set developer

## To enable all module:
php -d memory_limit=8G bin/magento module:enable --all

## Copy local file to docker Image location:
docker cp lsbfukonlinedb.sql pfeifer-db:/lsbfukonlinedb.sql

## Copy file from docker container to local location:
docker cp pfeifer-web-m247:/var/www/html/app/etc/env.php env.php 


## Import DB
mysql -h db -u root -p intel@01 m247 < DB.sql

## Magento core_config_data base url update for MySQL DB
select * from core_config_data where path like '%base_url%';
select * from core_config_data where value like '%m247%';

update core_config_data set value = 'http://local.m247.com:8081/' where core_config_data.config_id = 4;


## Magento upgrade help
https://experienceleague.adobe.com/docs/commerce-operations/upgrade-guide/implementation/perform-upgrade.html


## Stop/Start local Services if installed manually on local
sudo systemctl disable apache2 && sudo systemctl stop apache2
sudo systemctl disable mysql && sudo systemctl stop mysql

sudo systemctl enable apache2 && sudo systemctl start apache2
sudo systemctl enable mysql && sudo systemctl start mysql

# To update db:
docker cp pfeifer-db:/db.sql db.sql 

# Remove DEFINER from dump DB
sed 's/\sDEFINER=`[^`]*`@`[^`]*`//g' -i db.sql

# TEST include
# TEST include
# TEST include
# TEST include
# TEST include