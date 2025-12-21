# docker/dev/Dockerfile
ARG RUBY_VERSION=3.3.0
FROM ruby:$RUBY_VERSION-slim

# Argumentos que virão do docker-compose
ARG UID=1000
ARG GID=1000

# Instala dependências essenciais e ferramentas de debug "Sênior" (vim, curl, redis-tools)
RUN apt-get update -qq && \
    apt-get install -y build-essential libpq-dev git curl libvips redis-tools postgresql-client bash-completion && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Cria o grupo e usuário com o MESMO ID do seu usuário Linux
RUN groupadd -g "${GID}" rails && \
    useradd -u "${UID}" -g "${GID}" -m -s /bin/bash rails

# Configura diretórios
WORKDIR /rails
RUN mkdir -p /rails/tmp/pids /rails/log /usr/local/bundle && \
    chown -R rails:rails /rails /usr/local/bundle

# Cache de Gems: Copia Gemfile antes do código para otimizar o build
COPY Gemfile Gemfile.lock ./
ENV BUNDLE_JOBS=4 BUNDLE_RETRY=3

# Se não tiver Gemfile (primeira vez), não falha
RUN bundle check || true

# Script de Entrypoint
COPY docker/rails/docker-entrypoint.sh /usr/bin/
RUN chmod +x /usr/bin/docker-entrypoint.sh

# Define o usuário padrão para execução
USER rails

ENTRYPOINT ["docker-entrypoint.sh"]
EXPOSE 3000
CMD ["bundle", "exec", "rails", "s", "-b", "0.0.0.0"]