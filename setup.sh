#!/bin/bash

# setup.sh - Magento 2.4.7 Interactive Docker Setup
# Based on MAG-3 requirements: Zero host dependencies, interactive setup.

set -e

# Log file
LOG_FILE="setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "--- Magento 2 Docker Setup ---"

# Check dependencies
if ! command -v docker &> /dev/null; then
    echo "Error: docker is not installed. Please install Docker."
    exit 1
fi

# Configuration file
ENV_FILE=".env"

# Load existing configuration if it exists
if [ -f "$ENV_FILE" ]; then
    echo "Existing configuration found in $ENV_FILE."
    read -p "Do you want to reconfigure or proceed with existing settings? (r=reconfigure, p=proceed) [p]: " opt
    opt=${opt:-p}
    if [ "$opt" == "p" ]; then
        source "$ENV_FILE"
        echo "Proceeding with existing settings."
    fi
fi

# FR-14: Project Type
if [ -z "$PROJECT_TYPE" ]; then
    echo "What would you like to do?"
    echo "1) Set up a NEW Magento project [fresh install]"
    echo "2) Set up an EXISTING Magento project [import codebase + DB]"
    read -p "Enter choice [1]: " PROJECT_TYPE
    PROJECT_TYPE=${PROJECT_TYPE:-1}
fi

# FR-03: Project Name (Namespace for volumes/networks)
if [ -z "$PROJECT_NAME" ]; then
    read -p "Enter project name [pfeifer]: " PROJECT_NAME
    PROJECT_NAME=${PROJECT_NAME:-pfeifer}
fi

# Service selection functions
select_web_server() {
    echo "Select Web Server:"
    echo "  1) Nginx 1.18"
    echo "  2) Nginx 1.24 [default/recommended]"
    read -p "Enter choice [2]: " choice
    choice=${choice:-2}
    case $choice in
        1) WEB_SERVER="nginx:1.18" ;;
        2) WEB_SERVER="nginx:1.24" ;;
        *) WEB_SERVER="nginx:1.24" ;;
    esac
}

select_database() {
    echo "Select Database Engine:"
    echo "  1) MySQL 8.0 [default/recommended]"
    echo "  2) MariaDB 10.6"
    read -p "Enter choice [1]: " choice
    choice=${choice:-1}
    case $choice in
        1) DB_ENGINE="mysql:8.0" ;;
        2) DB_ENGINE="mariadb:10.6" ;;
        *) DB_ENGINE="mysql:8.0" ;;
    esac
}

select_search_engine() {
    echo "Select Search Engine:"
    echo "  1) Elasticsearch 7.17"
    echo "  2) Elasticsearch 8.11"
    echo "  3) OpenSearch 2.12"
    echo "  4) OpenSearch 2.14 [default/recommended]"
    read -p "Enter choice [4]: " choice
    choice=${choice:-4}
    case $choice in
        1) SEARCH_ENGINE="elasticsearch:7.17" ;;
        2) SEARCH_ENGINE="elasticsearch:8.11" ;;
        3) SEARCH_ENGINE="opensearch:2.12" ;;
        4) SEARCH_ENGINE="opensearch:2.14" ;;
        *) SEARCH_ENGINE="opensearch:2.14" ;;
    esac
}

if [ -z "$WEB_SERVER" ]; then select_web_server; fi
if [ -z "$DB_ENGINE" ]; then select_database; fi
if [ -z "$SEARCH_ENGINE" ]; then select_search_engine; fi

# FR-07: Magento installation details
if [ "$PROJECT_TYPE" == "1" ]; then
    read -p "Enter Admin first name [Admin]: " ADMIN_FIRST
    ADMIN_FIRST=${ADMIN_FIRST:-Admin}
    read -p "Enter Admin last name [Admin]: " ADMIN_LAST
    ADMIN_LAST=${ADMIN_LAST:-Admin}
    read -p "Enter Admin email [admin@example.com]: " ADMIN_EMAIL
    ADMIN_EMAIL=${ADMIN_EMAIL:-admin@example.com}
    read -p "Enter Admin username [admin]: " ADMIN_USER
    ADMIN_USER=${ADMIN_USER:-admin}
    read -p "Enter Admin password [password123]: " ADMIN_PASS
    ADMIN_PASS=${ADMIN_PASS:-password123}

    # FR-14a: Sample data
    echo "Do you want to install Magento Sample Data?"
    echo "1) Yes — install sample data"
    echo "2) No — clean install only [default]"
    read -p "Enter choice [2]: " INSTALL_SAMPLE_DATA
    INSTALL_SAMPLE_DATA=${INSTALL_SAMPLE_DATA:-2}
fi

# Generate .env
cat <<EOF > "$ENV_FILE"
PROJECT_NAME=$PROJECT_NAME
PROJECT_TYPE=$PROJECT_TYPE
WEB_SERVER=$WEB_SERVER
DB_ENGINE=$DB_ENGINE
SEARCH_ENGINE=$SEARCH_ENGINE
ADMIN_FIRST=$ADMIN_FIRST
ADMIN_LAST=$ADMIN_LAST
ADMIN_EMAIL=$ADMIN_EMAIL
ADMIN_USER=$ADMIN_USER
ADMIN_PASS=$ADMIN_PASS
INSTALL_SAMPLE_DATA=$INSTALL_SAMPLE_DATA
EOF

# FR-05: Generate docker-compose.yml
cat <<EOF > docker-compose.yml
version: '3.8'

services:
  web:
    image: ${WEB_SERVER}
    container_name: ${PROJECT_NAME}-web
    volumes:
      - .:/var/www/html
    networks:
      - ${PROJECT_NAME}-network

  db:
    image: ${DB_ENGINE}
    container_name: ${PROJECT_NAME}-db
    volumes:
      - ${PROJECT_NAME}_db_data:/var/lib/mysql
    networks:
      - ${PROJECT_NAME}-network

  search:
    image: ${SEARCH_ENGINE}
    container_name: ${PROJECT_NAME}-search
    volumes:
      - ${PROJECT_NAME}_search_data:/usr/share/opensearch/data
    networks:
      - ${PROJECT_NAME}-network

networks:
  ${PROJECT_NAME}-network:
    driver: bridge

volumes:
  ${PROJECT_NAME}_db_data:
  ${PROJECT_NAME}_search_data:
EOF

echo "Setup completed. Configuration saved to $ENV_FILE and docker-compose.yml."
