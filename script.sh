#!/usr/bin/env bash

# Source the build functions to maintain the same look and feel as the community scripts
source <(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/build.func)

# Metadata
APP="Ubuntu Server (Laravel Stack)"

# Variables
var_php_version=""
var_sudo_user=""
var_sudo_pass=""
var_db_user="laravel_admin"
var_db_pass=""
var_server_ip=""
var_server_hostname=""

# Function to capture user input
function get_user_defaults() {
    msg_info "Configuring Server Stack"
    
    # Prompt for PHP Version
    read -p "Enter PHP version to install (e.g., 8.2, 8.3): " var_php_version
    if [[ -z "$var_php_version" ]]; then
        msg_error "PHP version is required!"
        exit
    fi

    # Prompt for Sudo User
    read -p "Enter name for the new Sudo user: " var_sudo_user
    if [[ -z "$var_sudo_user" ]]; then
        msg_error "Sudo user name is required!"
        exit
    fi

    # Prompt for Password (hidden)
    read -s -p "Enter password for $var_sudo_user: " var_sudo_pass
    echo ""
    
    # Generate a random password for the Database
    msg_info "Generating secure database credentials..."
    var_db_pass=$(openssl rand -base64 12)
}

# Function to install Nginx, PHP, and PostgreSQL
function install_stack() {
    msg_info "Updating system repositories..."
    $STD apt-get update && $STD apt-get upgrade -y

    msg_info "Installing Nginx..."
    $STD apt-get install -y nginx

    msg_info "Installing PostgreSQL..."
    $STD apt-get install -y postgresql postgresql-contrib

    # Setup the Database User and Password
    msg_info "Configuring PostgreSQL user: $var_db_user"
    $STD sudo -u postgres psql -c "CREATE USER $var_db_user WITH PASSWORD '$var_db_pass';"
    $STD sudo -u postgres psql -c "ALTER USER $var_db_user WITH SUPERUSER;"

    msg_info "Adding PHP${var_php_version} and Laravel extensions..."
    $STD apt-get install -y software-properties-common
    $STD add-apt-repository -y ppa:ondrej/php
    $STD apt-get update

    local php_pkgs="php${var_php_version}-fpm php${var_php_version}-pgsql php${var_php_version}-common php${var_php_version}-curl php${var_php_version}-mbstring php${var_php_version}-xml php${var_php_version}-zip php${var_php_version}-gd php${var_php_version}-intl php${var_php_version}-bcmath"
    $STD apt-get install -y $php_pkgs

    msg_ok "Stack installation complete!"
}

# Function to create the Sudoer user
function setup_user() {
    msg_info "Creating Sudo user: $var_sudo_user"
    $STD useradd -m -s /bin/bash "$var_sudo_user"
    echo "$var_sudo_user:$var_sudo_pass" | $STD chpasswd
    $STD usermod -aG sudo "$var_sudo_user"
    echo "$var_sudo_user ALL=(ALL) NOPASSWD:ALL" | $STD tee /etc/sudoers.d/$var_sudo_user
    msg_ok "User $var_sudo_user created!"
}

# Function to gather final system info for the summary
function gather_final_info() {
    msg_info "Gathering final system details..."
    var_server_ip=$(hostname -I | awk '{print $1}')
    var_server_hostname=$(hostname)
}

# Main Execution Flow
start
get_user_defaults
install_stack
setup_user
gather_final_info
description

# --- THE FINAL SUMMARY ---
echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN}             ${APP} SETUP COMPLETE!             ${NC}"
echo -e "${GREEN}====================================================${NC}"

echo -e "\n${CYAN}🌐 SERVER ACCESS:${NC}"
echo -e "  URL:      http://${var_server_ip}"
echo -e "  SSH:      ssh ${var_sudo_user}@${var_server_ip}"

echo -e "\n${CYAN}🗄️  DATABASE (PostgreSQL):${NC}"
echo -e "  User:     ${var_db_user}"
echo -e "  Password: ${var_db_pass}"
echo -e "  Host:     ${var_server_ip}"

echo -e "\n${CYAN}👤 SUDO USER:${NC}"
echo -e "  User:     ${var_sudo_user}"
echo -e "  Password: ${var_sudo_pass}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${GREEN}====================================================${NC}"
