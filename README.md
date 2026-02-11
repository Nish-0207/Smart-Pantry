# Smart Pantry 🍏

A modern, real-time inventory management solution built with **Flutter** and **Firebase**. Smart Pantry allows families to collaborate on grocery management, track item expiration, and reduce food waste through intelligent scanning and shared access.

## 🚀 Features

### 👨‍👩‍👧‍👦 Family Synchronization
* **Shared Inventory:** Connect accounts using a unique family code.
* **Admin Controls:** Admin approval system for new members and the ability to manage family participants.
* **Real-time Updates:** Instant synchronization across all family members' devices using Firestore.

### 📸 Intelligent Data Entry
* **OCR Scanning:** Use the camera to scan Manufacturing Dates, Expiry Dates, and Prices automatically.
* **Manual Fallback:** Quick-entry forms for manual item adjustment.
* **Currency Support:** Default currency set to **₹ (INR)** with multi-currency dropdown support.

### 📊 Tracking & History
* **Inventory Management:** Edit, delete, or mark items as "Used."
* **Action History:** A dedicated log showing who added, used, or deleted items and when.
* **Expiry Alerts:** Visual indicators for items nearing their expiration date.

### 🔐 Security & Auth
* **Social Sign-In:** Integrated Google Sign-In and Email/Password authentication.
* **Secure Rules:** Robust Firestore Security Rules ensuring data is only accessible to authorized family members.

## 🛠️ Tech Stack

* **Frontend:** Flutter (Dart)
* **Backend:** Firebase (Firestore, Authentication)
* **ML/Vision:** Google ML Kit (for OCR scanning)
* **State Management:** Provider / StreamBuilder

## ⚙️ Installation & Setup

1.  **Clone the repository:**
    ```bash
    git clone [https://github.com/yourusername/smart-pantry.git](https://github.com/yourusername/smart-pantry.git)
    ```
2.  **Install dependencies:**
    ```bash
    flutter pub get
    ```
3.  **Firebase Configuration:**
    * Create a project in the [Firebase Console](https://console.firebase.google.com/).
    * Add Android/iOS apps and download the `google-services.json` or `GoogleService-Info.plist`.
    * Enable **Authentication** (Google & Email) and **Cloud Firestore**.
4.  **Security Rules:**
    * Deploy the rules provided in the `firestore.rules` file to allow authenticated access.
5.  **Run the app:**
    ```bash
    flutter run
    ```

## 📜 Security Rules Snippet
To prevent `permission-denied` errors, ensure your Firestore rules are configured:
```javascript
match /families/{familyId} {
  allow read, write: if request.auth != null;
  match /{allSubcollections=**} {
    allow read, write: if request.auth != null;
  }
}