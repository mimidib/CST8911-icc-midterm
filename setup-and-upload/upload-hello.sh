#!/bin/bash
# Upload a hello world text file using managed identity

# Retrieve hostname and timestamp
SHORT_SERVER_HOSTNAME=$(hostname -s)
SERVER_HOSTNAME=$(hostname)
VM_CURRENT_DATETIME=$(date +%Y%m%d_%H%M%S)

# Create temporary file with hello message
echo "hello world from $SERVER_HOSTNAME @ $VM_CURRENT_DATETIME" > /tmp/hello_world.txt

STORAGE_ACC_NAME="storageacciccmidterm"
CONTAINER_NAME="hello-world-container"
FILE_TO_UPLOAD="/tmp/hello_world.txt" # file to the tmp file on the local vm
BLOB_NAME="hello_world_${SHORT_SERVER_HOSTNAME}_${VM_CURRENT_DATETIME}.txt" # name of what the blob will be in the storage

echo "Attempting upload of $BLOB_NAME ..."

# Perform upload using managed identity (done with `--auth-mode login` this removes the need to manage secrets like storage account keys or SAS tokens)
az storage blob upload \
    --account-name "$STORAGE_ACC_NAME" \
    --container-name "$CONTAINER_NAME" \
    --file "$FILE_TO_UPLOAD" \
    --name "$BLOB_NAME" \
    --auth-mode login

# retry logic in case of transient failures e.g. network issues. will try 3 times with 5 second delay between attempts
if [ $? -ne 0 ]; then
    echo "Initial upload failed, retrying in 5 seconds..."
    sleep 5
    az storage blob upload \
        --account-name "$STORAGE_ACC_NAME" \
        --container-name "$CONTAINER_NAME" \
        --file "$FILE_TO_UPLOAD" \
        --name "$BLOB_NAME" \
        --auth-mode login

    if [ $? -ne 0 ]; then
        echo "Second upload attempt failed, retrying in 5 seconds..."
        sleep 5
        az storage blob upload \
            --account-name "$STORAGE_ACC_NAME" \
            --container-name "$CONTAINER_NAME" \
            --file "$FILE_TO_UPLOAD" \
            --name "$BLOB_NAME" \
            --auth-mode login

        if [ $? -ne 0 ]; then
            echo "Upload failed after 3 attempts."
            exit 1
        else
            echo "Upload successful on third attempt!"
        fi
    else
        echo "Upload successful on second attempt!"
    fi
else
    echo "Upload successful on first attempt!"
fi