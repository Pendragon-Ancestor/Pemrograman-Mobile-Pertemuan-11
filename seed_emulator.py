"""Isi Firebase Emulator Suite dengan akun dan produk contoh.

Jalankan setelah `firebase emulators:start`:
    python seed_emulator.py

Menulis lewat REST emulator dengan token "owner" sehingga security rules
dilewati (hanya untuk penyiapan data, bukan dari aplikasi).
"""

import json
import urllib.error
import urllib.request

PROJECT = "demo-rak"
AUTH = "http://localhost:9099/identitytoolkit.googleapis.com/v1"
FIRESTORE = f"http://localhost:8080/v1/projects/{PROJECT}/databases/(default)/documents"
OWNER = {"Authorization": "Bearer owner", "Content-Type": "application/json"}

# DEMO ONLY: akun contoh untuk emulator lokal, bukan kredensial nyata.
ACCOUNTS = [
    ("admin@rak.id", "admin123", "Admin Rak", "admin"),
    ("rani@contoh.id", "rani123", "Rani Puspita", "pelanggan"),
]

PRODUCTS = [
    ("Keyboard Mekanikal 75%", "Keyboard", 685000),
    ("Headphone Studio", "Audio", 429000),
    ("Lampu Meja LED", "Meja kerja", 215000),
    ("Buku Catatan Grid A5", "Alat tulis", 48000),
    ("Alas Meja Felt", "Meja kerja", 132000),
]


def post(url, payload, headers):
    request = urllib.request.Request(
        url, data=json.dumps(payload).encode(), headers=headers, method="POST"
    )
    with urllib.request.urlopen(request) as response:
        return json.loads(response.read() or b"{}")


def create_account(email, password):
    payload = {"email": email, "password": password, "returnSecureToken": True}
    try:
        return post(f"{AUTH}/accounts:signUp?key=demo-api-key", payload, {"Content-Type": "application/json"})
    except urllib.error.HTTPError as error:
        if error.code == 400 and "EMAIL_EXISTS" in error.read().decode():
            return post(
                f"{AUTH}/accounts:signInWithPassword?key=demo-api-key",
                {"email": email, "password": password, "returnSecureToken": True},
                {"Content-Type": "application/json"},
            )
        raise


def write_doc(collection, doc_id, fields):
    url = f"{FIRESTORE}/{collection}?documentId={doc_id}"
    post(url, {"fields": fields}, OWNER)


def text(value):
    return {"stringValue": value}


def number(value):
    return {"integerValue": str(value)}


def main():
    for email, password, name, role in ACCOUNTS:
        account = create_account(email, password)
        uid = account["localId"]
        write_doc("users", uid, {"name": text(name), "email": text(email), "role": text(role)})
        print(f"akun {email:18s} role={role:9s} uid={uid}")

    for index, (name, category, price) in enumerate(PRODUCTS, start=1):
        write_doc(
            "products",
            f"produk-{index:02d}",
            {"name": text(name), "category": text(category), "price": number(price), "image": text("")},
        )
    print(f"{len(PRODUCTS)} produk contoh ditulis ke Firestore emulator")


if __name__ == "__main__":
    main()
