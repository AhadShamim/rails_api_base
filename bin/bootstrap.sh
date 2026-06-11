#!/usr/bin/env bash

die () {
  echo >&2 "$@"
  exit 1
}

usage() {
cat << EOF
Usage: $0 --name=<project-name> -[vhd]

-h, --help                  Display help

-n, --name                  Project name

-d, --for-docker            Run bootstrap to run project with Docker

-v, --verbose               Run script in verbose mode. Will print out each step of execution.

EOF
}

docker=0
project_name=""

while getopts n:vhd-: OPT; do
  if [ "$OPT" = "-" ]; then   # long option: reformulate OPT and OPTARG
    OPT="${OPTARG%%=*}"       # extract long option name
    OPTARG="${OPTARG#$OPT}"   # extract long option argument (may be empty)
    OPTARG="${OPTARG#=}"      # if long option argument, remove assigning `=`
  fi
  case "$OPT" in
    n|name)
      project_name="$OPTARG"
      ;;
    d|for-docker)
      # Updated 'which' check to handle modern systems cleanly
      command -v docker-compose >/dev/null 2>&1 || command -v docker >/dev/null 2>&1 || die "$OPTARG was specified but docker-compose is not installed."
      docker=1
      ;;
    h|help)
      usage
      exit 0
      ;;
    v|verbose)
      set -exu
      ;;
    *)
      die "Invalid option: run $0 --help for more information"
      ;;
  esac
done
shift $((OPTIND-1))

if [[ -z $project_name ]]; then
  die "Please specify the project name. Run $0 --help for more information"
fi

# generate a .env from the sample file
cp .env.sample .env

# sed command implementation is different for GNU and macOS
sed_i() {
  if [[ $OSTYPE == 'darwin'* ]]; then
    sed -i '' "$@"
  else
    sed -i "$@"
  fi
}

# Export the function to make it available to the find command
export -f sed_i

# Define the file types to search for
file_types=("yml" "yaml" "erb" "rb" "json" "tf")

for file_type in "${file_types[@]}"
do
  # FIX: Added -prune to completely bypass node_modules, .git, and tmp folders
  find . \( -name "node_modules" -o -name ".git" -o -name "tmp" \) -prune -o \
         -name "*.$file_type" -type f -exec bash -c 'sed_i "s|rails_api_base|'"$project_name"'|g" "$0"' {} \;
done

echo "Replacement completed successfully."

# spin up docker services if flag is specified for the setup to take place inside the containers
if [[ $docker -eq 1 ]]; then
  # Update DOCKER_ENABLED variable in .env
  sed_i "s/DOCKER_ENABLED=false/DOCKER_ENABLED=true/g" .env

  echo "Building and spinning up Docker containers..."
  docker compose up --build --detach

  # FIX: Since we are using Docker, run setup INSIDE the container to avoid local environment mismatch
  echo "Running setup inside the Docker container..."
  docker compose exec web bin/setup
else
  # If NOT using docker, run it locally
  echo "Running setup locally..."
  bin/setup
fi