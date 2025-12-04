#!/bin/bash

# Docker Run Script for HRMS Application
# This script starts and manages the Docker containers

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}========================================${NC}"
}

# Check if docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if docker-compose is installed
if ! command -v docker-compose &> /dev/null; then
    print_error "docker-compose is not installed. Please install docker-compose first."
    exit 1
fi

# Get the directory where the script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Check if docker-compose.yml exists
if [ ! -f "docker-compose.yml" ]; then
    print_error "docker-compose.yml not found in current directory"
    exit 1
fi

# Function to check if image exists
check_image_exists() {
    if docker images | grep -q "hrms_new-backend"; then
        return 0
    else
        return 1
    fi
}

# Function to show container status
show_status() {
    echo ""
    print_header "Container Status"
    docker-compose ps
    echo ""
}

# Function to show logs
show_logs() {
    local service=${1:-backend}
    print_info "Showing logs for service: $service"
    echo "Press Ctrl+C to exit logs view"
    echo ""
    docker-compose logs -f $service
}

# Function to stop containers
stop_containers() {
    print_info "Stopping all containers..."
    docker-compose down
    print_success "All containers stopped"
}

# Function to restart containers
restart_containers() {
    print_info "Restarting all containers..."
    docker-compose restart
    print_success "Containers restarted"
    show_status
}

# Function to show help
show_help() {
    echo "Usage: ./run.sh [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  start          Start all containers (default)"
    echo "  stop           Stop all containers"
    echo "  restart        Restart all containers"
    echo "  status         Show container status"
    echo "  logs [SERVICE] Show logs (default: backend)"
    echo "  shell [SERVICE] Open shell in container (default: backend)"
    echo "  build          Build image before starting"
    echo "  rebuild        Rebuild and restart containers"
    echo "  clean          Stop and remove all containers and volumes"
    echo "  help, -h       Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./run.sh                    # Start all containers"
    echo "  ./run.sh start              # Start all containers"
    echo "  ./run.sh logs backend       # Show backend logs"
    echo "  ./run.sh shell backend      # Open shell in backend container"
    echo "  ./run.sh rebuild            # Rebuild and restart"
    echo ""
}

# Parse command line arguments
COMMAND=${1:-start}

case $COMMAND in
    start)
        print_header "Starting HRMS Docker Containers"
        
        # Check if image exists
        if ! check_image_exists; then
            print_warning "Docker image not found!"
            read -p "Do you want to build it now? (y/n) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                print_info "Building Docker image..."
                if [ -f "./build.sh" ]; then
                    ./build.sh
                else
                    docker-compose build
                fi
            else
                print_error "Cannot start without image. Please run './build.sh' first."
                exit 1
            fi
        fi
        
        print_info "Starting containers..."
        docker-compose up -d
        
        print_success "Containers started!"
        echo ""
        print_info "Waiting for services to be ready..."
        sleep 5
        
        show_status
        
        print_info "Application URLs:"
        echo "  - Web Interface: http://localhost"
        echo "  - Backend API: http://localhost:8000"
        echo "  - SocketIO: ws://localhost:9000"
        echo ""
        print_info "To view logs: ./run.sh logs"
        print_info "To stop: ./run.sh stop"
        ;;
        
    stop)
        print_header "Stopping HRMS Docker Containers"
        stop_containers
        ;;
        
    restart)
        print_header "Restarting HRMS Docker Containers"
        restart_containers
        ;;
        
    status)
        print_header "HRMS Docker Container Status"
        show_status
        ;;
        
    logs)
        SERVICE=${2:-backend}
        show_logs $SERVICE
        ;;
        
    shell)
        SERVICE=${2:-backend}
        print_info "Opening shell in $SERVICE container..."
        print_info "Type 'exit' to return to host"
        echo ""
        docker-compose exec $SERVICE /bin/bash || docker-compose exec $SERVICE /bin/sh
        ;;
        
    build)
        print_header "Building Docker Image"
        if [ -f "./build.sh" ]; then
            ./build.sh
        else
            docker-compose build
        fi
        ;;
        
    rebuild)
        print_header "Rebuilding and Restarting Containers"
        print_info "Stopping containers..."
        docker-compose down
        
        print_info "Building image..."
        if [ -f "./build.sh" ]; then
            ./build.sh --no-cache
        else
            docker-compose build --no-cache
        fi
        
        print_info "Starting containers..."
        docker-compose up -d
        
        print_success "Containers rebuilt and restarted!"
        sleep 5
        show_status
        ;;
        
    clean)
        print_header "Cleaning Docker Resources"
        print_warning "This will stop and remove all containers, networks, and volumes!"
        read -p "Are you sure? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            print_info "Stopping and removing containers..."
            docker-compose down -v
            print_success "Cleanup complete!"
        else
            print_info "Cleanup cancelled"
        fi
        ;;
        
    help|-h|--help)
        show_help
        ;;
        
    *)
        print_error "Unknown command: $COMMAND"
        echo ""
        show_help
        exit 1
        ;;
esac

