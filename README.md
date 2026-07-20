# Smart AI Attendance System

<img src="screenshots/loginscreen.jpeg" width="200" alt="Login Screen">

A full-stack, real-time facial recognition attendance system. It leverages Deep Learning for high-accuracy biometric identification and a Flutter frontend for dynamic, real-time analytics and monitoring.

## System Architecture & Technical Deep Dive

The architecture is divided into three decoupled components that communicate in real-time.

### 1. The Computer Vision Engine (Backend)
The backend is written in Python and uses `facenet_pytorch` to construct a two-stage deep learning pipeline:
*   **Face Detection (MTCNN):** A Multi-task Cascaded Convolutional Network is used to locate and extract faces from chaotic, live webcam feeds.
*   **Feature Extraction (InceptionResnetV1):** Extracted faces are passed through an Inception-ResNet-v1 model (pre-trained on the VGGFace2 dataset). This CNN calculates a 512-dimensional vector (embedding) that mathematically represents the user's facial geometry.
*   **Vector Normalization & Matching:** Embeddings are L2-normalized (`emb / np.linalg.norm(emb)`). During a live scan, the system calculates the Dot Product against all registered embeddings. Because the vectors are normalized, this inherently calculates the **Cosine Similarity**. An average similarity score >= 0.60 across 3 reference samples registers as a successful match.

### 2. Real-Time Database (Firebase)
*   **NoSQL Synchronization:** The system relies on Firebase Realtime Database to act as the bridge between the Python hardware and the Flutter UI.
*   Upon a successful biometric match, the Python engine pushes a JSON payload with the timestamp to `attendance/<YYYY-MM-DD>/<class_name>/<name>`.
*   The Flutter client subscribes to these specific database nodes via continuous Data Streams, bypassing the need for REST API polling.

### 3. The Dashboard (Frontend)
The frontend is a cross-platform application built with Flutter (Dart).
*   **Reactive State Management:** The UI is completely reactive. The Dashboard, Profile, and Analytics screens listen to Firebase Streams and instantly rebuild the widget tree the millisecond new attendance data is pushed from the Python backend.
*   **Data Processing:** The analytics engine pulls all attendance nodes for a specific class, dynamically calculating daily presence percentages, rendering custom interactive graphs, and filtering students based on absence thresholds.
*   **Custom Graphics:** Incorporates custom `CustomPainter` canvases to calculate mathematical bezier curves for elements like the dynamic Infinity Loader animation.

---

## UI Showcase

### Live Dashboard
<img src="screenshots/dashboard.jpeg" width="150" alt="Dashboard">
*The main dashboard displaying real-time synchronization with the hardware scanner.*

### Real-Time Analytics
<img src="screenshots/analytics.jpeg" width="150" alt="Analytics">
*Dynamic graphs rendering attendance thresholds and class averages.*

### Manual Attendance & Profile
<img src="screenshots/manualattendance.jpeg" width="150" alt="Manual Attendance"> &nbsp;&nbsp; <img src="screenshots/teacherprofile.jpeg" width="150" alt="Teacher Profile">

---

## Local Installation & Setup

### Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (For the Frontend)
*   [Python 3.8+](https://www.python.org/downloads/) (For the Backend)
*   A [Firebase](https://firebase.google.com/) Account

### 1. Firebase Configuration
Because this system requires a private database, you must configure your own Firebase project.
1. Create a new project in the Firebase Console.
2. Enable **Realtime Database**.
3. Go to Project Settings > Service Accounts and generate a new private key.
4. Download the `.json` key, place it inside the `backend/` directory, and rename it to `serviceAccountKey.json`.
5. Update `cv_service.py` to point to your new key and Database URL.

### 2. Backend Setup
Navigate to the `backend/` directory and install the Deep Learning dependencies:
```bash
cd backend
pip install -r requirements.txt
```
Run the CLI engine:
```bash
python cv_service.py
```

### 3. Frontend Setup
Navigate to the `app/` directory and install the Flutter dependencies:
```bash
cd app
flutter pub get
```
Run the application:
```bash
flutter run
```

---

## Future Roadmap
- [ ] **Liveness Detection:** Integration of YOLOv8 object detection to prevent spoofing via mobile phone screens.
- [ ] **Data Export:** Automated generation of `.csv` or `.xlsx` attendance reports directly from the Flutter client.
