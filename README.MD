# CST8911 Midterm Testing
```mermaid
graph TD
    subgraph Azure[Azure Student Subscription / Resource Group ICC-midterm]
        subgraph VNet[Virtual Network icc-vnet-1]
            subgraph Subnet[Subnet 10.0.0.0/24]
                ILB[Internal Load Balancer<br/>icc-internal-lb<br/>Frontend IP: 10.0.0.4:80]
                VMSS[VM Scale Set<br/>Instance 0: 10.0.0.5<br/>Instance 1: 10.0.0.6<br/>Flask app on port 8080]
                Jumpbox["Jump Box VM<br/>rabbitmq-server<br/>(in peered VNet)"]
            end
        end

        Storage[(Blob Storage Account<br/>storageacciccmidterm)]
    end

    subgraph External[External]
        GitHub[GitHub Repo<br/>CST8911-icc-midterm]
    end

    %% Startup script flow
    CustomScript[Custom Script Extension<br/>downloads setup.sh & upload-hello.sh via SAS] --> VMSS
    VMSS -- "git clone" --> GitHub
    VMSS -- "starts Flask app on :8080" --> VMSS

    %% Test traffic
    Jumpbox -- "curl http://10.0.0.4:80" --> ILB
    ILB -- "forward to backend port 8080" --> VMSS
    ILB -.-> |Health Probe: port 8080| VMSS

    %% Upload to blob
    VMSS -- "Upload hello_world.txt<br/>(using managed identity)" --> Storage

    style ILB fill:#f9f,stroke:#333,stroke-width:2px
    style VMSS fill:#bbf,stroke:#333,stroke-width:2px
    style Jumpbox fill:#bfb,stroke:#333,stroke-width:2px
    style Storage fill:#feb,stroke:#333,stroke-width:2px
    style GitHub fill:#e6e6e6,stroke:#666,stroke-dasharray: 5 5
```

## Overview
This project sets up a VM Scale Set (VMSS) behind an internal load balancer. At startup, each VMSS instance:
1. Downloads two scripts from Azure Blob Storage Custom Extensions.
2. Runs `setup.sh` to:
   - Install system dependencies.
   - Clone the application repository from GitHub.
   - Create a Python virtual environment and install dependencies.
   - Launch a Flask app (listening on port **8080**) that displays the instance’s hostname.
3. Runs `upload-hello.sh` to upload a timestamped “hello world” file to Blob Storage using the VMSS managed identity.

The internal load balancer distributes incoming HTTP requests (port 80) to the instances’ port **8080** in round‑robin fashion, and a health probe on port 8080 ensures only healthy instances receive traffic.

# Testing VMSS with Flask App & Blob Storage Upload

## Step‑by‑Step Deployment

### 1. Upload Scripts to Blob Storage and Generate SAS Tokens (I am trying without the sas token first TODO edit this)
- Create a container (e.g., `scripts`) in your storage account.
- Upload `setup.sh` and `upload-hello.sh` to this container.
- For each script, generate a SAS token with:
  - Permissions: `Read`
  - Expiry: at least until your testing period ends (e.g., March 31).
- Copy the full Blob SAS URL for each script (e.g., `https://storageacciccmidterm.blob.core.windows.net/scripts/setup.sh?sp=r&...`).

### 2. Configure Custom Script Extension on the VMSS
- Go to your VMSS in Azure portal → **Extensions + applications** → **+ Add**.
- Select **Custom Script Extension**.
- In **Script file(s)**, paste the two SAS URLs (one per line).
- In **Command**, enter: `bash setup.sh && bash upload-hello.sh`
- Click **Review + create** and then **Create**.

The extension will run on every existing and future VM instance.

### 3. Verify Load Balancer Settings
- Ensure your load balancer rule (`FrontendIpToBackendPoolVMSS_rule`) uses:
- Frontend port: `80`
- Backend port: `8080` (because Flask listens on `8080`)
- Ensure the health probe (`HealthProbeToVMSS`) uses:
- Protocol: TCP (or HTTP)
- Port: `8080`
- Check that the backend pool contains your VMSS and that the instances become **Healthy** after the Flask app starts.

### 4. Test from the Jumphost
- SSH into your jumphost (`rabbitmq-server`).
- Run: `curl http://10.0.0.4`  
Repeat several times – you should see responses alternating between the two instance hostnames.
- Verify that files appear in your `hello-world-container` blob container with names like `hello_world_vmss000001_20250311_143022.txt`.

## Troubleshooting

| Symptom | Likely Cause | Solution |
|---------|--------------|----------|
| `curl http://10.0.0.4` times out | No healthy backend instances | Check health probe status in load balancer; ensure Flask app is running (use VMSS Run Command to verify). |
| Health probe shows “Down” | Flask not running or port `8080` blocked | Run `sudo ss -tulpn | grep 8080` on an instance to see if Flask is listening. |
| Upload fails with authentication error | Managed identity missing RBAC | Assign **Storage Blob Data Contributor** role to the VMSS identity on the storage account. |
| Custom script extension fails | SAS token expired or incorrect URL | Regenerate SAS token with later expiry and update the extension. |

## Notes
- The VMSS managed identity is used **only** for the upload step (`--auth-mode login`). The initial script download relies on SAS tokens.
- The Flask app runs on port `8080`, so ensure your load balancer rule and health probe are configured accordingly.
- If you need to update the scripts later, simply upload new versions to blob storage and restart the VMSS instances (or use the extension’s “Reapply” option).
