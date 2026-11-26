###################################################################
# Dockerfile de construcao do container APP com os pacotes basicos 
####################################################################

FROM alpine:3.24

LABEL \
    org.opencontainers.image.title="Imagem docker para SEI 6 Alpine em php85"

# Erro do iconv com musl ASCII//TRANSLIT
# https://github.com/docker-library/php/issues/1495
RUN apk add --no-cache \
    --repository http://dl-cdn.alpinelinux.org/alpine/v3.12/community/ \
    gnu-libiconv=1.15-r2;

ENV LD_PRELOAD=/usr/lib/preloadable_libiconv.so

# CVE-2006-5201 - nss
# CVE-2026-2100 - p11-kit
# CVE-2026-92392 - curl
RUN apk add --no-cache \
    --repository http://dl-cdn.alpinelinux.org/alpine/edge/main/ \
     curl \
     nss \
     p11-kit p11-kit-trust;

RUN apk add --no-cache \
      apache2 \
      apache2-brotli \
      apache2-http2 \
      apache2-proxy \
      php85-bcmath \
      php85-bz2 \
      php85-calendar \
      php85-ctype \
      php85-curl \
      php85-dom \
      php85-exif \
      php85-fileinfo \
      php85-fpm \
      php85-gd \
      php85-gettext \
      php85-gmp \
      php85-iconv \
      php85-imap \
      php85-intl \
      php85-ldap \
      php85-mbstring \
      php85-mysqli \
      php85-odbc \
      php85-openssl \
      php85-pcntl \
      php85-pdo \
      php85-pdo_mysql \
      php85-pdo_pgsql \
      php85-pear \
      php85-pecl-apcu \
      php85-pecl-igbinary \
      php85-pecl-memcache \
      php85-pecl-xdebug \
      php85-pgsql \
      php85-phar \
      php85-simplexml \
      php85-sodium \
      php85-shmop \
      php85-soap \
      php85-xml \
      php85-zip \
      php85-zlib \
      php85-pecl-uploadprogress;

# instala suporte para gearman
RUN apk add --no-cache \
    gcc \
    g++ \
    make \
    autoconf \
    libc-dev \
    php85-dev \
    php85-tokenizer \
    && apk add --no-cache \
    --repository http://dl-cdn.alpinelinux.org/alpine/edge/testing/ \
    gearman-libs \
    gearman-dev \
    && pecl85 install gearman \
    && echo "extension=gearman.so" > /etc/php85/conf.d/50_gearman.ini \
    && apk del \
        gearman-dev \
        gcc \
        g++ \
        make \
        autoconf \
        libc-dev \
        php85-dev

# Pacotes para o wkhtmltopdf
RUN apk add --no-cache \
    libstdc++ \
    libx11 \
    libxrender \
    libxext \
    libssl3 \
    ca-certificates \
    font-carlito \
    freetype \
    ttf-dejavu \
    ttf-droid \
    ttf-freefont \
    ttf-liberation \
    # more fonts
  && apk add --no-cache --virtual .build-deps \
    msttcorefonts-installer \
  # Install microsoft fonts
  && update-ms-fonts \
  && fc-cache -f \
  # Clean up when done
  && rm -rf /tmp/* \
  && apk del .build-deps

# wkhtmltopdf #
COPY --from=surnet/alpine-wkhtmltopdf:3.24.3-0.12.6-small \
    /bin/wkhtmltopdf /bin/wkhtmltopdf

# CVE-2026-22016
RUN apk add --no-cache \
      --repository http://dl-cdn.alpinelinux.org/alpine/edge/main/  \
      --repository http://dl-cdn.alpinelinux.org/alpine/edge/community/  \
      openjdk8;

COPY assets/sei.ini /etc/php85/conf.d/99_sei.ini
COPY assets/xdebug.ini /etc/php85/php-fpm.d/99_xdebug.ini
COPY assets/opcache.ini /etc/php85/conf.d/10_opcache.ini
COPY assets/xdebug.ini /etc/php85/conf.d/99_xdebug.ini
COPY assets/sei.conf /etc/apache2/conf.d/
COPY assets/cache.conf /etc/apache2/conf.d/
COPY assets/sei_compress.conf /etc/apache2/conf.d/
COPY assets/cron.conf /etc/crontabs/root

# Pasta para arquivos externos
RUN mkdir -p /var/sei/arquivos && chown -R apache:apache /var/sei/arquivos && chmod 777 /tmp  && chmod 777 /var/sei/arquivos

RUN mkdir -p /var/log/sei && mkdir -p /var/log/sip
# Suporte para atualização do SEI. O script de atualização do SEI está fixo no bash
RUN apk add --no-cache \
    bash;

# Suporte para módulo de assinatura avançada
RUN apk add --no-cache \
    php85-tokenizer php85-xmlwriter;

# Geração de audio do captcha
# RUN apk add --no-cache ffmpeg;

COPY assets/entrypoint.sh /entrypoint.sh
RUN set -eux; \
    \
    # Permissões e links
    chmod +x /entrypoint.sh; \
    chown apache:apache /entrypoint.sh; \
    ln -sf /usr/bin/php85 /usr/bin/php; \
    \
    # Diretórios
    mkdir -p \
        /var/www/html \
        /opt/sei/temp \
        /opt/sip/temp; \
    \
    chown apache:apache \
        /var/www/logs \
        /var/log/php85; \
    \
    # Configuração básica do Apache
    # HSTS não configurado por ser HTTP
    # CSP deve bloquear scripts inline
    { \
        echo 'ServerName localhost:80'; \
        echo 'PidFile /tmp/httpd.pid'; \
        echo 'Protocols h2c http/1.1'; \
        echo 'ServerTokens Prod'; \
        echo 'ServerSignature Off'; \
        echo 'Header always set X-Content-Type-Options "nosniff"'; \
        echo 'Header always set Referrer-Policy "strict-origin-when-cross-origin"'; \
    } >> /etc/apache2/httpd.conf; \
    \
    # Habilita módulos necessários
    sed -i \
        -e 's/^#\(LoadModule .*mod_mpm_event.so\)/\1/' \
        -e 's/^#\(LoadModule .*mod_deflate.so\)/\1/' \
        -e 's/^#\(LoadModule .*mod_rewrite.so\)/\1/' \
        -e 's/^#\(LoadModule expires_module modules\/mod_expires.so\)/\1/' \
        -e 's/^#\(LoadModule headers_module modules\/mod_headers.so\)/\1/' \
        -e 's/^LoadModule .*mod_mpm_prefork.so/#\0/' \
        /etc/apache2/httpd.conf; \
    \
    # PHP-FPM
    { \
        echo '<FilesMatch "\.php$">'; \
        echo '    SetHandler "proxy:fcgi://127.0.0.1:9000"'; \
        echo '</FilesMatch>'; \
    } >> /etc/apache2/httpd.conf; \
    \
    # PHP
    { \
        echo 'expose_php = Off'; \
    } >> /etc/php85/php.ini; \
    \
    # PHP-FPM (apenas para desenvolvimento)
    echo 'clear_env = no' >> /etc/php85/php-fpm.conf

# Em DEV vários módulos esperam que esteja no root
# USER apache

# Para testes funcionais do mod-sei-pen
#RUN apk add --no-cache --repository http://dl-cdn.alpinelinux.org/alpine/edge/main/ docker

# Alguns testes funcionais de alguns módulos esperam o curl e docker
# RUN apk add ca-certificates gnupg ; \
#     curl -fsSL https://download.docker.com/linux/alpine/gpg | apk add - ; \
#     echo "https://download.docker.com/linux/alpine" >> /etc/apk/repositories \
#     apk update; apk add docker;

EXPOSE 8000
ENTRYPOINT ["/entrypoint.sh"]
CMD ["/bin/sh", "-c", "crond && php-fpm85 -D && httpd -DFOREGROUND"]
