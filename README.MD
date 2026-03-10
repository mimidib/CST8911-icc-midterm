# CST8911 Script Setup Instructions for VMSS on Start-Up
This is a short guide on how to get this script used for the VMSS ETL process on the VMSS of the Data Factory Pipeline for CST8911 midterm project.

# Why are we writing this guide
Ideally I would have the VMSS access the blob using its Entra ID assigned role (for read, write, delete access on the storage account level) permitted on the subsequent containers/blob storages of the storage account, but there are some limitations & solutions: 

- The following script cannot be accessed in the `storageaccicccmidterm` storage account blobs from the VMSS at a new instances boot-up time to retrieve this script because the Custom Script Extention we use to tell the VMSS what to do at start-up **doesn't use the managed identity created for the VMSS automatically** to download the script file.
- This requires the use of either:
    1. a publicly accessible URL (like Github Gist), or 
    2. A SAS token on the blob URL
- Our recommended option is to use a SAS token as it is more secure (Github Gist is simpler but less secure)

## Generating the SAS token to retrieve this script from the Blob Storage
Generate a SAS URL for the script blob. This is secure, time‑bound, and works directly with the Custom Script Extension.

How to do it:

- In the Azure portal, go to the storage account (e.g. `storageacciccmidterm`) → Containers → select the script blob (`hello-world.sh`).
- Click Generate SAS (top menu).
- Set Permissions to Read, choose an expiry (e.g., a week or until March 31 12:00am), and click Generate SAS token and URL.
- Copy the full Blob SAS URL.
- Paste that URL into the **Script file(s)** field of the **Custom Script Extension**.

**Why it works:** The extension downloads the file using the SAS token embedded in the URL so no public access is needed, and our VMSS identity is not involved in this step.

