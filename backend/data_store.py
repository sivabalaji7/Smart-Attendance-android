# data_store.py - Local Database and Logging Module

import pickle
import os
from datetime import datetime

# --- CONFIGURATION ---
DATA_FILE = "student_data.pkl"       # Stores names and embeddings
ATTENDANCE_LOG_FILE = "attendance_log.txt" # Stores text records of attendance

# -------------------------------------------------------------------
# --- ENROLLMENT DATA HANDLING (Pickle) ---
# -------------------------------------------------------------------

def load_data():
    """
    Loads all student embeddings and names from the local pickle file.
    Returns a dictionary structure containing two lists.
    """
    if os.path.exists(DATA_FILE):
        try:
            with open(DATA_FILE, 'rb') as f:
                # Structure: {'known_encodings': [np_array1, np_array2, ...], 'known_names': ['name1', 'name2', ...]}
                return pickle.load(f)
        except Exception as e:
            print(f"[ERROR] Could not load data from {DATA_FILE}: {e}")
            # If loading fails, return an empty structure to avoid crashing the app
            return {"known_encodings": [], "known_names": []}
    
    # If the file doesn't exist yet, return an empty structure
    return {"known_encodings": [], "known_names": []}

def save_new_enrollment(name, encoding):
    """
    Adds a new student's name and face embedding (NumPy array) to the storage file.
    """
    data = load_data()
    
    # 1. Prevent duplicate enrollments in the prototype
    if name in data["known_names"]:
        print(f"[WARNING] Student {name} already enrolled. Skipping save.")
        return False
        
    # 2. Append the new data
    data["known_encodings"].append(encoding)
    data["known_names"].append(name)
    
    # 3. Write the updated data structure back to the file
    with open(DATA_FILE, 'wb') as f:
        pickle.dump(data, f)
    
    print(f"\n[SUCCESS] {name} successfully enrolled and data saved to {DATA_FILE}.")
    return True

# -------------------------------------------------------------------
# --- ATTENDANCE LOGGING (Plain Text) ---
# -------------------------------------------------------------------

def log_attendance_event(name):
    """
    Logs the attendance of a recognized student to a simple text file.
    """
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    log_entry = f"{timestamp} - {name} PRESENT\n"
    
    # 'a' mode appends to the file, creating it if it doesn't exist
    with open(ATTENDANCE_LOG_FILE, 'a') as f:
        f.write(log_entry)
        
    print(f"[LOGGED] Attendance for {name} recorded.")

def get_attendance_report():
    """
    Reads the entire log file to generate a report for the API.
    """
    if not os.path.exists(ATTENDANCE_LOG_FILE):
        return ["No attendance records yet."]
        
    with open(ATTENDANCE_LOG_FILE, 'r') as f:
        return f.readlines()

# -------------------------------------------------------------------