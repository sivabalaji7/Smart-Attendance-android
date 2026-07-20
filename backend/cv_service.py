.3696
import cv2
import os
import numpy as np
import csv
from datetime import datetime
from facenet_pytorch import InceptionResnetV1, MTCNN
import torch
import firebase_admin
from firebase_admin import credentials, db

# ------------------------------------------------------
# FIREBASE INITIALIZATION
# ------------------------------------------------------
cred = credentials.Certificate("smart-attendance-app-5cde7-firebase-adminsdk-fbsvc-38904c42f1.json")

firebase_admin.initialize_app(cred, {
    "databaseURL": "https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/"
})

# ------------------------------------------------------
# CONFIG
# ------------------------------------------------------
DEVICE = "cuda" if torch.cuda.is_available() else "cpu"

resnet = InceptionResnetV1(pretrained="vggface2").eval().to(DEVICE)
mtcnn = MTCNN(image_size=160, margin=20, device=DEVICE)

BASE_DIR = "entries"
IP_URL = "http://192.168.0.100:8080/video"

os.makedirs(BASE_DIR, exist_ok=True)

# ------------------------------------------------------
# CAMERA
# ------------------------------------------------------
def get_camera():
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("[ERROR] Laptop webcam failed to open.")
    return cap

# ------------------------------------------------------
# FACE EMBEDDING
# ------------------------------------------------------
def get_embedding(frame):
    try:
        face = mtcnn(frame)
        if face is None:
            return None
        face = face.unsqueeze(0).to(DEVICE)

        with torch.no_grad():
            emb = resnet(face).cpu().numpy()[0]

        emb = emb / np.linalg.norm(emb)
        return emb
    except:
        return None

# ------------------------------------------------------
# SAVE TO FIREBASE
# ------------------------------------------------------
def save_attendance_to_firebase(class_name, name, roll):
    now = datetime.now()
    date = now.strftime("%Y-%m-%d")
    time = now.strftime("%H:%M:%S")

    ref = db.reference(f"attendance/{date}/{class_name}/{name}")

    ref.set({
        "time": time,
        "roll": roll
    })

    print(f"[FIREBASE] Attendance uploaded for {name} | Roll: {roll} | Class: {class_name} | Time: {time}")

# ------------------------------------------------------
# REGISTER STUDENT (3 samples)
# ------------------------------------------------------
def register_student(class_name):
    name = input("\nEnter student name: ").strip()
    roll = input("Enter roll number: ").strip()

    folder = os.path.join(BASE_DIR, class_name, name)
    os.makedirs(folder, exist_ok=True)

    # save roll number in a text file
    with open(os.path.join(folder, "roll.txt"), "w") as f:
        f.write(roll)

    cap = get_camera()
    count = 1
    embeddings = []

    print(f"\n[ENTRY] Registering '{name}' under '{class_name}'. Press SPACE to capture each sample (need 3).")

    while count <= 3:
        ret, frame = cap.read()
        if not ret:
            print("[ERROR] Camera issue.")
            break

        cv2.putText(frame, f"Sample {count}/3 - Press SPACE", (20, 40),
                    cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 255), 2)

        cv2.imshow("Register", frame)
        key = cv2.waitKey(1)

        if key == ord(' '):
            emb = get_embedding(frame)
            if emb is None:
                print("[WARNING] Face not detected properly. Try again.")
                continue

            embeddings.append(emb.tolist())

            path = os.path.join(folder, f"{count}.jpg")
            cv2.imwrite(path, frame)
            print(f"[OK] Saved sample {count} -> {path}")
            count += 1

        if key == ord('q'):
            break

    cap.release()
    cv2.destroyAllWindows()

    if len(embeddings) == 3:
        ref = db.reference(f"classes/{class_name}/students/{roll}")
        ref.set({
            "name": name.lower(),
            "rollNumber": roll,
            "embeddings": embeddings
        })
        print(f"[FIREBASE] Uploaded student {name} (Roll: {roll}) to class '{class_name}' successfully!")
        print(f"[SUCCESS] {name} registered successfully!\n")
    else:
        print("[ERROR] Registration incomplete. Did not save to Firebase.")

# ------------------------------------------------------
# LOAD DB
# ------------------------------------------------------
def load_database(class_name):
    db_data = {}
    print(f"[FIREBASE] Fetching registered students for class '{class_name}'...")
    try:
        ref = db.reference(f"classes/{class_name}/students")
        students_data = ref.get()
        if not students_data:
            print(f"[WARNING] No registered students found for class '{class_name}' in Firebase.")
            return db_data

        for roll, info in students_data.items():
            name = info.get("name")
            embeddings_list = info.get("embeddings", [])
            
            embeddings = [np.array(emb, dtype=np.float32) for emb in embeddings_list]
            
            if name and embeddings:
                db_data[name] = {
                    "roll": roll,
                    "embeddings": embeddings
                }
        
        print(f"[SUCCESS] Loaded {len(db_data)} students from Firebase.")
    except Exception as e:
        print(f"[ERROR] Failed to load database from Firebase: {e}")
        
    return db_data

# ------------------------------------------------------
# SCAN FACE
# ------------------------------------------------------
def scan_face(class_name):
    db_data = load_database(class_name)
    if not db_data:
        print("[ERROR] No registered faces found for this class!")
        return

    cap = get_camera()
    print(f"\n[SCAN] Scanning for class '{class_name}'. Press SPACE to scan. Press 0 to return to menu.")

    THRESHOLD = 0.60

    while True:
        ret, frame = cap.read()
        if not ret:
            print("[ERROR] Camera issue.")
            break

        cv2.putText(frame, f"{class_name} - SPACE to Scan | 0 to Exit",
                    (20, 40), cv2.FONT_HERSHEY_SIMPLEX,
                    0.8, (0, 255, 255), 2)

        cv2.imshow("Scan", frame)
        key = cv2.waitKey(1)

        if key == ord('0'):
            break

        if key == ord(' '):
            live_emb = get_embedding(frame)
            if live_emb is None:
                print("[WARNING] Face not detected.")
                continue

            matches = []

            for name, info in db_data.items():
                roll = info["roll"]
                samples = info["embeddings"]

                sims = [np.dot(emb, live_emb) for emb in samples]
                avg_sim = np.mean(sims)

                if avg_sim >= THRESHOLD:
                    matches.append((name, roll, avg_sim))

            if not matches:
                print("\n[INFO] No match above 60%. Not marked.\n")
                continue

            matches.sort(key=lambda x: x[2], reverse=True)

            best_name, best_roll, best_sim = matches[0]

            print(f"\nMATCH → {best_name} | Roll: {best_roll}")

            save_attendance_to_firebase(class_name, best_name, best_roll)

            print("[SUCCESS] Attendance marked. Returning to menu...\n")
            break

    cap.release()
    cv2.destroyAllWindows()

# ------------------------------------------------------
# MENU
# ------------------------------------------------------
def main_menu():
    class_name = input("Enter Class Name (e.g., Class 10-A): ").strip()
    if not class_name:
        class_name = "Class 10-A"
        print(f"No class name entered. Defaulting to '{class_name}'.")

    while True:
        print("\n-----------------------------")
        print(f"     FACE RECOGNITION - {class_name}")
        print("-----------------------------")
        print("1. Scan Attendance")
        print("2. Register Student")
        print("3. Change Class")
        print("4. Register Teacher")
        print("0. Exit")
        print("-----------------------------")

        choice = input("Enter choice: ")

        if choice == "1":
            scan_face(class_name)
        elif choice == "2":
            register_student(class_name)
        elif choice == "3":
            new_class = input("Enter new Class Name: ").strip()
            if new_class:
                class_name = new_class
        elif choice == "4":
            register_teacher(class_name)
        elif choice == "0":
            print("Exiting...")
            break
        else:
            print("Invalid choice.\n")

# ------------------------------------------------------
# REGISTER TEACHER
# ------------------------------------------------------
def register_teacher(class_name):
    print(f"\n--- Register New Teacher for {class_name} ---")
    name = input("Enter Teacher Name: ").strip()
    teacher_id = input("Enter Teacher ID (e.g., T101): ").strip()
    password = input("Enter Password: ").strip()

    if not all([name, teacher_id, password]):
        print("[ERROR] All fields are required!")
        return

    try:
        ref = db.reference(f"teachers/{teacher_id}")
        ref.set({
            "name": name,
            "id": teacher_id,
            "password": password,
            "className": class_name,
            "email": f"{teacher_id.lower()}@school.edu",
            "subject": "Class Teacher"
        })
        print(f"[SUCCESS] Teacher {name} ({teacher_id}) registered successfully!")
    except Exception as e:
        print(f"[ERROR] Failed to register teacher: {e}")

# ------------------------------------------------------
# RUN
# ------------------------------------------------------
if __name__ == "__main__":
    main_menu()

