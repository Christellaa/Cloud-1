################################################################################
#                          Makefile configuration                              #
################################################################################

################################################################################
#                                 	Alias                                      #
################################################################################

DOCKER_COMPOSE_FILE = docker-compose.yaml

################################################################################
#                                   Colors                                     #
################################################################################

BLACK 	= \033[0;30m
RED 	= \033[0;31m
GREEN 	= \033[0;32m
YELLOW 	= \033[0;33m
BLUE 	= \033[0;34m
PURPLE 	= \033[0;35m
CYAN 	= \033[0;36m
RESET 	= \033[0m

################################################################################
#                                    Rules                                     #
################################################################################

all: build up

# certs:
# 	@if [ ! -f /srv/certs/fullchain.pem ]; then \
# 		chmod 755 ./services/nginx/setup-https.sh && ./services/nginx/setup-https.sh; \
# 	else \
# 		echo "Certificates already present, skipping"; \
# 	fi

build:
		docker compose -f $(DOCKER_COMPOSE_FILE) build

up:
		docker compose -f $(DOCKER_COMPOSE_FILE) up -d

down:
		docker compose -f $(DOCKER_COMPOSE_FILE) down

stop:
		docker compose -f $(DOCKER_COMPOSE_FILE) stop

clean:	down
		docker volume rm $$(docker volume ls -q)
		docker container prune --force


vclean:	clean
		docker system prune -af

re:		vclean all

help:
	@echo "$(YELLOW)Commands to use:$(RESET)"
	@echo " make build - create images"
	@echo " make up - start containers"
	@echo " make down - stop and remove containers and networks"
	@echo " make stop - stop containers"
	@echo " make clean - make down + remove volumes and stopped containers"
	@echo " make vclean - make clean + remove unused data (containers, images, build cache...)"

.PHONY: all build up down stop clean vclean re help