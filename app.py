# simple app to listen on port 80, return a simple welcome on home page with hostname serving

import socket

from flask import Flask

app = Flask(__name__)
hostname = socket.gethostname()


@app.route("/")
def home():
    return f"Welcome to the ICC8911 Midterm App! Served by {hostname}"


if __name__ == "__main__":
    app.run(debug=False, host="0.0.0.0", port=8080)
