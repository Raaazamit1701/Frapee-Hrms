#!/bin/bash

# Docker Build Script for HRMS Application
# This script builds the Docker image for the HRMS backend

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_info "Starting Docker image build process..."
print_info "Build context: $SCRIPT_DIR"
echo ""

# Parse command line arguments
BUILD_ARGS=""
NO_CACHE=""
SERVICE="backend"

while [[ $# -gt 0 ]]; do
    case $1 in
        --no-cache)
            NO_CACHE="--no-cache"
            print_warning "Building without cache (this will take longer)"
            shift
            ;;
        --service)
            SERVICE="$2"
            shift 2
            ;;
        --help|-h)
            echo "Usage: ./build.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --no-cache      Build without using cache"
            echo "  --service NAME  Build specific service (default: backend)"
            echo "  --help, -h      Show this help message"
            echo ""
            echo "Examples:"
            echo "  ./build.sh                    # Build backend service with cache"
            echo "  ./build.sh --no-cache         # Build without cache"
            echo "  ./build.sh --service backend  # Build specific service"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Check if Dockerfile exists
if [ ! -f "Dockerfile" ]; then
    print_error "Dockerfile not found in current directory"
    exit 1
fi

# Check if docker-compose.yml exists
if [ ! -f "docker-compose.yml" ]; then
    print_error "docker-compose.yml not found in current directory"
    exit 1
fi

print_info "Building Docker image for service: $SERVICE"
print_info "This may take 10-15 minutes on first build..."
echo ""

# Build the image
if docker-compose build $NO_CACHE $SERVICE; then
    print_success "Docker image built successfully!"
    echo ""
    print_info "Image details:"
    docker images | grep "hrms_new-backend" || docker images | grep "$SERVICE"
    echo ""
    print_info "Next steps:"
    echo "  1. Run './run.sh' to start the containers"
    echo "  2. Or run 'docker-compose up -d' to start in detached mode"
else
    print_error "Docker build failed!"
    exit 1
fi

