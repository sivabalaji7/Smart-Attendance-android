import firebase_admin
from firebase_admin import credentials, db
from datetime import datetime, timedelta
import random

# Initialize Firebase
cred = credentials.Certificate("smart-attendance-app-5cde7-firebase-adminsdk-fbsvc-38904c42f1.json")
firebase_admin.initialize_app(cred, {
    "databaseURL": "https://smart-attendance-app-5cde7-default-rtdb.asia-southeast1.firebasedatabase.app/"
})

CLASS_NAME = "Class 10-A"

def inject_history():
    print(f"Injecting historical data for {CLASS_NAME}...")
    
    # 1. Fetch students from the class
    ref = db.reference(f"classes/{CLASS_NAME}/students")
    students = ref.get()
    if not students:
        print("No students found in DB. Creating dummy students...")
        # Create some dummy students if none exist
        dummy_students = {
            "john doe": "101",
            "jane smith": "102",
            "mark twain": "103",
            "lucy liu": "104",
            "slacker steve": "105"
        }
        students = {}
        for name, roll in dummy_students.items():
            ref.child(roll).set({
                "name": name,
                "rollNumber": roll,
                "embeddings": []
            })
            students[roll] = {"name": name, "rollNumber": roll}
    
    student_list = []
    for roll, info in students.items():
        name = info.get("name", f"Student {roll}")
        student_list.append((name.lower(), roll))

    # 2. Loop over the past 7 days
    today = datetime.now()
    
    # We want to create a scenario where someone is "most absent". Let's say the last student in the list.
    slacker = student_list[-1][0] if student_list else None
    
    for i in range(7):
        target_date = today - timedelta(days=i)
        date_str = target_date.strftime("%Y-%m-%d")
        
        # Don't inject for Sunday (weekend) just to keep it realistic
        if target_date.weekday() == 6:
            continue
            
        print(f"Injecting for {date_str}...")
        
        date_ref = db.reference(f"attendance/{date_str}/{CLASS_NAME}")
        
        for name, roll in student_list:
            # Decide if present
            is_present = True
            if name == slacker:
                # Slacker is only present 20% of the time
                is_present = random.random() < 0.2
            else:
                # Normal students are present 90% of the time
                is_present = random.random() < 0.9
                
            if is_present:
                time_str = (target_date.replace(hour=8, minute=random.randint(0, 59), second=random.randint(0,59))).strftime("%H:%M:%S")
                date_ref.child(name).set({
                    "rollNumber": roll,
                    "time": time_str
                })
            else:
                # Make sure to remove if previously existed (just in case)
                # Not strictly needed since we are rewriting, but good practice
                pass

    print("Injection complete!")

if __name__ == "__main__":
    inject_history()
