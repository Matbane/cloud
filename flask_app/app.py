import os
import platform
import datetime
from flask import Flask, jsonify, request
from azure.storage.blob import BlobServiceClient, generate_blob_sas, BlobSasPermissions

app = Flask(__name__)

# ── Configuration Azure Blob Storage ────────────────────────────────────────
CONNECTION_STRING = os.environ.get("AZURE_STORAGE_CONNECTION_STRING", "")
CONTAINER_NAME    = os.environ.get("AZURE_STORAGE_CONTAINER", "logs-and-images")

def get_blob_client():
    return BlobServiceClient.from_connection_string(CONNECTION_STRING)


# ── Routes générales ─────────────────────────────────────────────────────────
@app.route("/")
def index():
    return jsonify({
        "status": "ok",
        "message": "Flask backend is running!",
        "timestamp": datetime.datetime.utcnow().isoformat() + "Z"
    })

@app.route("/health")
def health():
    return jsonify({
        "status": "healthy",
        "python_version": platform.python_version(),
        "os": platform.system()
    })


# ── Blob Storage : lister les fichiers ───────────────────────────────────────
@app.route("/files", methods=["GET"])
def list_files():
    try:
        client = get_blob_client()
        container = client.get_container_client(CONTAINER_NAME)
        blobs = [b.name for b in container.list_blobs()]
        return jsonify({"container": CONTAINER_NAME, "files": blobs})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ── Blob Storage : lire un fichier ───────────────────────────────────────────
@app.route("/files/<path:filename>", methods=["GET"])
def read_file(filename):
    try:
        client  = get_blob_client()
        blob    = client.get_blob_client(container=CONTAINER_NAME, blob=filename)
        content = blob.download_blob().readall().decode("utf-8", errors="replace")
        return jsonify({"file": filename, "content": content})
    except Exception as e:
        return jsonify({"error": str(e)}), 404


# ── Blob Storage : écrire / uploader un fichier ──────────────────────────────
@app.route("/files/<path:filename>", methods=["POST"])
def write_file(filename):
    try:
        content = request.get_data(as_text=True)
        client  = get_blob_client()
        blob    = client.get_blob_client(container=CONTAINER_NAME, blob=filename)
        blob.upload_blob(content, overwrite=True)
        return jsonify({"status": "uploaded", "file": filename}), 201
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ── Blob Storage : supprimer un fichier ──────────────────────────────────────
@app.route("/files/<path:filename>", methods=["DELETE"])
def delete_file(filename):
    try:
        client = get_blob_client()
        blob   = client.get_blob_client(container=CONTAINER_NAME, blob=filename)
        blob.delete_blob()
        return jsonify({"status": "deleted", "file": filename})
    except Exception as e:
        return jsonify({"error": str(e)}), 404


# ── Blob Storage : générer une URL SAS temporaire (lecture 1h) ───────────────
@app.route("/files/<path:filename>/sas", methods=["GET"])
def get_sas_url(filename):
    try:
        client       = get_blob_client()
        account_name = client.account_name
        account_key  = client.credential.account_key
        expiry       = datetime.datetime.utcnow() + datetime.timedelta(hours=1)
        sas_token    = generate_blob_sas(
            account_name=account_name,
            container_name=CONTAINER_NAME,
            blob_name=filename,
            account_key=account_key,
            permission=BlobSasPermissions(read=True),
            expiry=expiry,
        )
        url = f"https://{account_name}.blob.core.windows.net/{CONTAINER_NAME}/{filename}?{sas_token}"
        return jsonify({"file": filename, "sas_url": url, "expires": expiry.isoformat() + "Z"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
