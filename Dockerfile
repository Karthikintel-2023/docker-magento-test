FROM php:8.3-fpm

ARG WEB_HOST=$WEB_HOST
ARG WEB_NAME=$WEB_NAME
ARG DB_HOST=$DB_HOST
ARG DB_NAME=$DB_NAME
ARG DB_USER=$DB_USER
ARG DB_PASS=$DB_PASS
ARG WEB_ADMIN_FIRSTNAME=$WEB_ADMIN_FIRSTNAME
ARG WEB_ADMIN_LASTNAME=$WEB_ADMIN_LASTNAME
ARG WEB_ADMIN_EMAIL=$WEB_ADMIN_EMAIL
ARG WEB_ADMIN_USERNAME=$WEB_ADMIN_USERNAME
ARG WEB_ADMIN_PASSWORD=$WEB_ADMIN_PASSWORD
ARG WEB_BASE_CURRENCY=$WEB_BASE_CURRENCY
ARG WEB_TIMEZONE=$WEB_TIMEZONE
ARG WEB_SEARCH_ENGINE=$WEB_SEARCH_ENGINE
ARG WEB_OPENSEARCH_HOST=$WEB_OPENSEARCH_HOST
ARG WEB_OPENSEARCH_PORT=$WEB_OPENSEARCH_PORT
ARG WEB_OPENSEARCH_INDEX_PREFIX=$WEB_OPENSEARCH_INDEX_PREFIX
ARG WEB_ADMIN_URI=$WEB_ADMIN_URI
ARG ENV_TYPE=$ENV_TYPE

RUN echo ${WEB_HOST}

RUN apt-get update && apt-get install -y nginx

# PHP extensions and other dependencies
RUN apt-get update && apt-get install -y \
  cron \
  git \
  gzip \
  libxml2 \
  gettext \
  libicu-dev \
  libfreetype6-dev \
  libjpeg62-turbo-dev \
  libpng-dev \
  libzip-dev \
  libmcrypt-dev \
  libxml2-dev \
  libxslt-dev \
  libonig-dev \
  libsodium-dev \
  libssl-dev \
  rsync \
  nano \
  vim \
  libbz2-dev && \
  docker-php-ext-configure gd --with-freetype --with-jpeg && \
  docker-php-ext-install -j$(nproc) \
  bcmath \
  bz2 \
  calendar \
  exif \
  gd \
  gettext \
  intl \
  mbstring \
  mysqli \
  opcache \
  pcntl \
  pdo_mysql \
  soap \
  sockets \
  sodium \
  xsl \
  zip


# Install Composer
RUN curl -sS https://getcomposer.org/installer | php -- \
--install-dir=/usr/local/bin --filename=composer --version=2.7.6

#copy web directory to /var/www/html
COPY --chown=www-data:www-data ./web/ /var/www/html

COPY nginx-site.conf /etc/nginx/sites-enabled/default

RUN sed -i "s/WEB_NAME/${WEB_NAME}/g" /etc/nginx/sites-enabled/default

#copy custom docker-php.ini to /usr/local/etc/php/conf.d/
COPY docker-php.ini /usr/local/etc/php/conf.d/docker-php.ini

# set workdir to /var/www/html
WORKDIR /var/www/html

# ssh
ENV SSH_PASSWD "root:Docker!"

RUN apt-get install -y openssh-server \
  && echo "$SSH_PASSWD" | chpasswd \
  && ssh-keygen -A

COPY sshd_config /etc/ssh/

COPY init.sh /usr/local/bin/

RUN chmod u+x /usr/local/bin/init.sh

#Composer install
RUN composer install

RUN find . -name '.user.ini' -exec sed -i 's/756M/2048M/g' {} + \
    && find . -name '.user.ini' -exec sed -i 's/768M/2048M/g' {} +

RUN find var generated vendor pub/static pub/media app/etc -type f -exec chmod g+w {} + \
    && find var generated vendor pub/static pub/media app/etc -type d -exec chmod g+ws {} + \
    && chown -R :www-data . && chmod u+x bin/magento

# Configure environment
RUN if [ "$ENV_TYPE" = "INITIAL" ]; then \
    php -d memory_limit=8G bin/magento \
    setup:install \
    --base-url=${WEB_HOST} \
    --db-host=${DB_HOST} \
    --db-name=${DB_NAME} \
    --db-user=${DB_USER} \
    --db-password=${DB_PASS} \
    --admin-firstname=${WEB_ADMIN_FIRSTNAME} \
    --admin-lastname=${WEB_ADMIN_LASTNAME} \
    --admin-email=${WEB_ADMIN_EMAIL} \
    --admin-user=${WEB_ADMIN_USERNAME} \
    --admin-password=${WEB_ADMIN_PASSWORD} \
    --language=en_US \
    --currency=${WEB_BASE_CURRENCY} \
    --timezone=${WEB_TIMEZONE} \
    --search-engine=${WEB_SEARCH_ENGINE} \
    --opensearch-host=${WEB_OPENSEARCH_HOST} \
    --opensearch-port=${WEB_OPENSEARCH_PORT} \
    --opensearch-index-prefix=${WEB_OPENSEARCH_INDEX_PREFIX} \
    --backend-frontname=${WEB_ADMIN_URI} \
    --use-rewrites=1; \
  else \
    sed -i "s/WEB_ADMIN_URI/${WEB_ADMIN_URI}/g" app/etc/env-deploy.php \ 
    && sed -i "s/DB_HOST/${DB_HOST}/g" app/etc/env-deploy.php \ 
    && sed -i "s/DB_NAME/${DB_NAME}/g" app/etc/env-deploy.php \ 
    && sed -i "s/DB_USER/${DB_USER}/g" app/etc/env-deploy.php \ 
    && sed -i "s/DB_PASS/${DB_PASS}/g" app/etc/env-deploy.php \ 
    && mv app/etc/env-deploy.php app/etc/env.php; \
  fi

RUN rm -rf var/di/* var/generation/* var/cache/* var/page_cache/* var/view_preprocessed/* var/composer_home/cache/*

# Configure OpenSearch
RUN php -d memory_limit=8G bin/magento config:set catalog/search/engine ${WEB_SEARCH_ENGINE} \
    && php -d memory_limit=8G bin/magento config:set catalog/search/opensearch_server_hostname ${WEB_OPENSEARCH_HOST} \
    && php -d memory_limit=8G bin/magento config:set catalog/search/opensearch_server_port ${WEB_OPENSEARCH_PORT} \
    && php -d memory_limit=8G bin/magento config:set catalog/search/opensearch_index_prefix ${WEB_OPENSEARCH_INDEX_PREFIX}

# Final setup
RUN php -d memory_limit=8G bin/magento maintenance:enable \ 
    && php -d memory_limit=8G bin/magento cache:clean \
    && php -d memory_limit=8G bin/magento setup:upgrade \
    && php -d memory_limit=8G bin/magento setup:di:compile \
    && php -d memory_limit=8G bin/magento setup:static-content:deploy -f \
    && php -d memory_limit=8G bin/magento indexer:reindex \
    && php -d memory_limit=8G bin/magento cache:flush \
    && php -d memory_limit=8G bin/magento cron:install --force \
    && php -d memory_limit=8G bin/magento maintenance:disable

RUN chmod 777 -R var/ generated/ pub/

EXPOSE 80 443 2222 8000

ENTRYPOINT ["sh", "/usr/local/bin/init.sh"]