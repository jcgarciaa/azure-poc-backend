#!/bin/sh

#---------------------------------------
# internal functions
#---------------------------------------

function validate_environment() {
  if [[ "$1" != "dev" && "$1" != "test" && "$1" != "prod" ]]; then
    echo -e "\e[1;33mError: Invalid environment name. Allowed values: [dev, test, prod]\e[0m"
    exit 1
  fi
}

function check_required() {
  if [ "$ENVIRONMENT" == "" ]; then
    echo -e "\e[1;33mError: Required argument missing. Argument: [-e | --environment].\e[0m"
    exit 1
  fi
  if [[ "$INCLUDE_SETUP" == "" && "$INCLUDE_DATABASE" == "" && "$INCLUDE_APPLICATION" == "" ]]; then
    echo -e "\e[1;33mError: Required argument missing. Specify at least one of the following arguments: [-i | --initial-setup], [-d | --database], [-a | --application].\e[0m"
    exit 1
  fi
}

function wait_for_service {
  echo -n -e "\e[1;33mWaiting for pod '$3' on namespace '$1' to be available."
  until kubectl get pods --namespace $1 -l $2=$3 | grep --quiet Running; do
    echo -n "."
    sleep 1
  done
  echo -e " Done!\e[0m"
}

function print_stats() {
  local duration=$1
  local shiff=$duration
  local secs=$((shiff % 60)); shiff=$((shiff / 60));
  local mins=$((shiff % 60)); shiff=$((shiff / 60));
  local hours=$shiff
  local splur; if [ $secs  -eq 1 ]; then splur=''; else splur='s'; fi
  local mplur; if [ $mins  -eq 1 ]; then mplur=''; else mplur='s'; fi
  local hplur; if [ $hours -eq 1 ]; then hplur=''; else hplur='s'; fi

  if [[ $hours -gt 0 ]]; then
    txt="$hours hour$hplur, $mins minute$mplur, $secs second$splur"
  elif [[ $mins -gt 0 ]]; then
    txt="$mins minute$mplur, $secs second$splur"
  else
    txt="$secs second$splur"
  fi
  echo "Elapsed time: $txt"
}
#---------------------------------------
# command line interface options
#---------------------------------------

for arg in "$@"; do
  case $arg in
    -e|--environment)
      validate_environment $2
      ENVIRONMENT=$2
      shift; shift
      ;;
    -i|--initial-setup)
      INCLUDE_SETUP=1
      shift
      ;;
    -d|--database)
      INCLUDE_DATABASE=1
      shift
      ;;
    -a|--application)
      INCLUDE_APPLICATION=1
      shift
      ;;
    *)
      shift # discard not valid arguments
      ;;
  esac
done

check_required

#---------------------------------------
# environment variables
#---------------------------------------

PROJECT_ROOT_DIR=$(dirname `pwd`)
AZURE_ENV_DIR="$PROJECT_ROOT_DIR/azure/$ENVIRONMENT"

if [ -f "$AZURE_ENV_DIR/env-variables.sh" ]; then
  source $AZURE_ENV_DIR/env-variables.sh
fi

cd "$PROJECT_ROOT_DIR"

echo -e "\e[1;33m--------------------------------------------------"
echo "Building project files and artifacts..."
echo -e "--------------------------------------------------\e[0m"

./mvnw clean package
if [ $? -eq "0" ]; then
  mkdir target/dependency && \
  unzip -o target/*.jar -d target/dependency
else
  echo -e "\e[1;33mError: Failed to build project. Check logs above for details.\e[0m"
  exit 1
fi

echo
echo -e "\e[1;33mProject source code built successfully.\e[0m"
echo

echo -e "\e[1;33m--------------------------------------------------"
echo "Building docker image..."
echo -e "--------------------------------------------------\e[0m"

docker build --rm -t $ACR_SERVER/$DOCKER_IMAGE_NAME:$DOCKER_IMAGE_TAG $DOCKER_BUILD_ARGS .
if [ $? -ne "0" ]; then
  echo -e "\e[1;33mError: Failed to build docker image. Check logs above for details.\e[0m"
  exit 1
fi

# use credentials stored in ~/.docker/config.json
#echo -n "$ACR_PASSWORD" | docker login --username=$ACR_USER --password-stdin $ACR_SERVER
docker login $ACR_SERVER
if [ $? -ne "0" ]; then
  echo -e "\e[1;33mError: Failed to login into Azure Container Registry. Check logs above for details.\e[0m"
  exit 1
fi

docker push $ACR_SERVER/$DOCKER_IMAGE_NAME:$DOCKER_IMAGE_TAG
if [ $? -ne "0" ]; then
  echo -e "\e[1;33mError: Failed to push image into Azure Container Registry. Check logs above for details.\e[0m"
  exit 1
fi

echo
echo -e "\e[1;33mDocker image built and published successfully.\e[0m"
echo

echo -e "\e[1;33m--------------------------------------------------"
echo "Deploying application on '${ENVIRONMENT}' environment..."
echo -e "--------------------------------------------------\e[0m"

kubectl config use-context $AKS_CLUSTER
if [ $? -ne "0" ]; then
  echo -e "\e[1;33mError: Failed to set context for Azure Kubernetes Service cluster. Check logs above for details.\e[0m"
  exit 1
fi

if [ "$INCLUDE_SETUP" != "1" ]; then
  echo -e "\e[1;33mWarning: Initial setup deployment ignored. Add argument [-i | --initial-setup] to the command line options to include the initial setup.\e[0m"
else
  kubectl apply -f $AZURE_ENV_DIR/env-setup.yaml
  if [ $? -ne "0" ]; then
    echo -e "\e[1;33mError: Failed to deploy the initial setup into Azure Kubernetes Service. Check logs above for details.\e[0m"
    exit 1
  fi
fi

if [ "$INCLUDE_DATABASE" != "1" ]; then
  echo -e "\e[1;33mWarning: Database deployment ignored. Add argument [-d | --database] to the command line options to include the database.\e[0m"
else
  kubectl apply -f $AZURE_ENV_DIR/env-database.yaml
  if [ $? -ne "0" ]; then
    echo -e "\e[1;33mError: Failed to deploy the database into Azure Kubernetes Service. Check logs above for details.\e[0m"
    exit 1
  else
    wait_for_service $AKS_NAMESPACE "name" $AKS_SVC_DB
  fi
fi

if [ "$INCLUDE_APPLICATION" != "1" ]; then
  echo -e "\e[1;33mWarning: Application deployment ignored. Add argument [-a | --application] to the command line options to include the application.\e[0m"
else
  kubectl apply -f $AZURE_ENV_DIR/env-backend.yaml
  if [ $? -ne "0" ]; then
    echo -e "\e[1;33mError: Failed to deploy the application into Azure Kubernetes Service. Check logs above for details.\e[0m"
    exit 1
  else
    wait_for_service $AKS_NAMESPACE "name" $AKS_SVC_APP
  fi
fi

echo
echo -e "\e[1;33mApplication deployment finished successfully.\e[0m"
echo

echo -e "\e[1;32m--------------------------------------------------"
echo "Script executed successfully."
print_stats $SECONDS
echo -e "--------------------------------------------------\e[0m"
echo

exit 0

