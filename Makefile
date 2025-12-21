# ==============================================================================
#  RAILS SENIOR ARCHITECTURE - MAKEFILE
# ==============================================================================

# Garante Bash para comandos consistentes (read, etc)
SHELL := /bin/bash

# --- Versão do Rails (Fixada para Estabilidade) ---
RAILS_VERSION := 7.2.2

# --- Variáveis de Sistema ---
SYSTEM_UID := $(shell id -u)
SYSTEM_GID := $(shell id -g)

# --- Configurações do Docker ---
COMPOSE_FILE := docker/dev/docker-compose.yml
DOCKER_CMD := UID=$(SYSTEM_UID) GID=$(SYSTEM_GID) docker compose -f $(COMPOSE_FILE)

# ==============================================================================
#  COMANDOS DE AJUDA
# ==============================================================================

# [CORREÇÃO] Lista todos os comandos aqui para o Make não confundir com pastas
.PHONY: help up down restart logs console bash db-migrate db-reset db setup install clean

help:
	@echo "🛠️  RAILS SENIOR BOILERPLATE (Rails $(RAILS_VERSION))"
	@echo "  make install      - Inicia um projeto do ZERO"
	@echo "  make up           - Sobe o ambiente"
	@echo "  make logs         - Acompanha logs"
	@echo "  make console      - Rails Console"
	@echo "  make db           - Acessa o PostgreSQL (Terminal)"
	@echo "  make clean        - Limpeza total"

# ==============================================================================
#  CONTROLE DO AMBIENTE
# ==============================================================================

up:
	$(DOCKER_CMD) up -d
	@echo "✅ Ambiente rodando! Acesse http://localhost"

down:
	$(DOCKER_CMD) down

restart: down up

logs:
	$(DOCKER_CMD) logs -f app sidekiq

console:
	$(DOCKER_CMD) exec app rails c

bash:
	$(DOCKER_CMD) exec app bash

db-migrate:
	$(DOCKER_CMD) exec app rails db:migrate

db-reset:
	@echo "⚠️  Resetando banco de dados..."
	$(DOCKER_CMD) exec app rails db:drop db:create db:migrate db:seed
	@echo "✅ Banco resetado."

db:
	$(DOCKER_CMD) exec db psql -U postgres -d crm_finance_development

# ==============================================================================
#  INSTALAÇÃO (SETUP & INSTALL)
# ==============================================================================

setup:
	@echo "🔧 Configurando projeto existente..."
	cp -n .env.sample .env || true
	$(DOCKER_CMD) build
	$(DOCKER_CMD) up -d db redis localstack
	@echo "⏳ Aguardando banco..."
	@sleep 5
	$(DOCKER_CMD) run --rm app bundle install
	$(DOCKER_CMD) run --rm app rails db:create db:migrate
	$(DOCKER_CMD) up -d
	@echo "✅ Pronto! Rode 'make logs'."

install:
	@echo "🚀 INICIANDO SETUP DE NOVO PROJETO RAILS $(RAILS_VERSION)..."
	@if [ -f Gemfile ]; then echo "❌ Erro: Gemfile já existe. Rode 'make clean' se quiser recomeçar."; exit 1; fi
	
	@read -p "📝 Digite o nome do projeto (ex: crm_financeiro): " PROJECT_NAME; \
	if [ -z "$$PROJECT_NAME" ]; then echo "❌ Nome obrigatório."; exit 1; fi; \
	\
	echo "🔧 Criando infraestrutura Docker base..."; \
	cp -n .env.sample .env || true; \
	touch Gemfile Gemfile.lock; \
	$(DOCKER_CMD) build; \
	\
	echo "💎 Instalando Rails $(RAILS_VERSION) e Gerando API '$$PROJECT_NAME'..."; \
	$(DOCKER_CMD) run --rm -e RAILS_APP_NAME="$$PROJECT_NAME" app bash -c ' \
		gem install rails -v $(RAILS_VERSION) && \
		rails _$(RAILS_VERSION)_ new . \
		--api \
		--database=postgresql \
		--name="$$RAILS_APP_NAME" \
		--force \
		--skip-bundle \
		--skip-git'; \
	\
	echo "🔄 Ajustando configurações..."; \
	rm .gitignore; \
	curl -s https://raw.githubusercontent.com/github/gitignore/main/Rails.gitignore > .gitignore; \
	echo "" >> .gitignore; \
	echo "# --- Docker Infra ---" >> .gitignore; \
	echo "!/docker/" >> .gitignore; \
	echo "!Makefile" >> .gitignore; \
	echo ".env" >> .gitignore; \
	echo ".DS_Store" >> .gitignore; \
	cp docker/rails/database.yml.tpl config/database.yml; \
	\
	echo "📦 Instalando Gems e Configurando Banco..."; \
	$(DOCKER_CMD) run --rm app bundle install; \
	$(DOCKER_CMD) up -d db redis localstack; \
	echo "⏳ Aguardando Banco de Dados..."; \
	sleep 5; \
	$(DOCKER_CMD) run --rm app rails db:create db:migrate; \
	\
	echo "✅ PROJETO '$$PROJECT_NAME' (RAILS $(RAILS_VERSION)) INSTALADO COM SUCESSO!"; \
	echo "👉 Execute 'make up' para iniciar."

# ==============================================================================
#  LIMPEZA
# ==============================================================================

clean:
	@echo "⚠️  ATENÇÃO: Isso vai apagar containers, volumes e CÓDIGO gerado."
	@read -p "Tem certeza? [y/N] " ans; \
	if [ "$$ans" = "y" ]; then \
		$(DOCKER_CMD) down -v --remove-orphans; \
		sudo rm -rf app bin config db lib log public storage test tmp vendor Gemfile Gemfile.lock config.ru Rakefile .gitignore; \
		echo "✅ Limpeza concluída."; \
	else \
		echo "Abortado."; \
	fi