#!/bin/bash

# setup - install Azure CLI if not already installed (this is a common base image for Azure VMSS but may not be present in all images)
if ! command -v az %> /dev/null; then
    echo "Azure CLI not found, Installing..."
    curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
fi

# Retrieve hostname and timestamp
SHORT_SERVER_HOSTNAME=$(hostname -s)
SERVER_HOSTNAME=$(hostname) 
VM_CURRENT_DATETIME=$(date +%Y%m%d_%H%M%S)

# Create temporary file with hello message
#   Lets add a timestamp to both the file creation and the file upload for fun to see the duration
echo "hello world from $SERVER_HOSTNAME @ $VM_CURRENT_DATETIME" > /tmp/hello_world.txt

# Upload to blob storage  - set variables for az copy command
STORAGE_ACC_NAME="storageacciccmidterm"
CONTAINER_NAME="hello-world-container" 
FILE_TO_UPLOAD="/tmp/hello_world.txt" # file to the tmp file on the local vm
BLOB_NAME="hello_world_$SHORT_SERVER_HOSTNAME_$(date +%Y%m%d_%H%M%S).txt" # name of what the blob will be in the storage

echo "Attempting Upload of $BLOB_NAME ..."

# Perform upload using managed identity (done with `--auth-mode login` this removes the need to manage secrets like storage account keys or SAS tokens)
az storage blob upload \
    --account-name $STORAGE_ACC_NAME \
    --container-name $CONTAINER_NAME \
    --file $FILE_TO_UPLOAD \
    --name $BLOB_NAME \
    --auth-mode login

# Check if upload succeeded
if [ $? -eq 0 ]; then
    echo "Upload successful!"
else
    echo "Upload failed."
    exit 1
fi