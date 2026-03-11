#!/bin/bash

# Setup system and log output
set -ex

# Update packages
sudo apt update -y
sudo apt install -y curl

# Create src directory where script files will be stored on VMSS
mkdir /src
cd ./src

# Clone repo
git clone https://github.com/mimidib/CST8911-icc-midterm.git
cd CST8911-icc-midterm

# Create python venv and install dependencies
python3 -m venv .venv

source venv/bin/activate
pip install -r requirements.txt

# Run app in the background
nohup python app.py > app.log 2>&1 &
