import cv2

cap = cv2.VideoCapture("http://192.168.137.218:8080/video")

while True:
    ret, frame = cap.read()
    if not ret:
        print("Failed")
        break
    cv2.imshow("Phone Camera", frame)
    if cv2.waitKey(1) == ord('q'):
        break

cap.release()
cv2.destroyAllWindows()

