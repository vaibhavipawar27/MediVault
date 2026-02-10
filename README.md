#  MediVault – Secure Medical Records & AI Assistant

MediVault is a **full-stack healthcare web application** that allows users to securely store medical records, authenticate with Google, and interact with an AI assistant for health-related queries.

This project was built as a **portfolio + learning project** using Django REST and Flutter.

---

##  Features

###  Authentication

* Email & Password Registration/Login
* Google OAuth Login (django-allauth)
* Secure JWT authentication

###  Medical Records Management

* Upload and store medical documents
* Secure backend storage
* Organized user dashboard

### 🤖 AI Health Assistant

* Integrated **Google Gemini API**
* Ask health-related questions
* AI-powered responses inside app

### 📱 Cross-Platform Frontend

* Built using **Flutter**
* Responsive UI
* Works on Web & Mobile

---

## 🛠️ Tech Stack

### Backend

* Django
* Django REST Framework
* Django Allauth (Google OAuth)
* SQLite (development)
* Python

### Frontend

* Flutter
* Dart

### APIs & Services

* Google Gemini API
* Google OAuth
* Google Maps API

---

##  Environment Variables

Create a `.env` file in the backend root:

```
DJANGO_SECRET_KEY=your_secret_key
GEMINI_API_KEY=your_gemini_api_key
GOOGLE_MAPS_API_KEY=your_maps_key
GOOGLE_OAUTH_CLIENT_ID=your_client_id
SOCIAL_AUTH_GOOGLE_SECRET=your_client_secret
```

 Never commit `.env` to GitHub.

---

## ⚙️ Backend Setup (Django)

```bash
# Clone repo
git clone https://github.com/your-username/medivault.git
cd medivault/medivault_backend

# Create virtual environment
python -m venv venv
venv\Scripts\activate   # Windows

# Install dependencies
pip install -r requirements.txt

# Run migrations
python manage.py migrate

# Start server
python manage.py runserver
```

Backend runs at:

```
http://127.0.0.1:8000/
```

---

##  Frontend Setup (Flutter)

```bash
cd medivault_flutter
flutter pub get
flutter run -d chrome
```

---

## Future Improvements

* Cloud deployment (AWS / Render)
* PostgreSQL database
* Role-based access (Doctors & Patients)
* Medical report analysis using AI
* Notifications & reminders

---

## Author

**Vaibhavi Pawar**

BSc Computer Science Student

---

## ⭐ If you like this project

Give it a ⭐ on GitHub!
