# Grameen Health AI - Mobile Application

An AI-assisted rural healthcare application designed to support
primary health screening, maternal risk assessment, and patient
referral management.

## Project Overview

Grameen Health AI combines a Flutter mobile application with a
Django REST API, PostgreSQL, rule-based AI agents, and machine
learning models.

The application supports English and Bangla languages.

## Key Features

- Patient registration and authentication
- Role-based access control
- Patient, CHW, Doctor, and Admin interfaces
- General health risk assessment
- Maternal health risk assessment
- AI-assisted health screening
- Referral and alert management
- Doctor review and verification
- Password recovery and OTP verification
- Bangla and English localization

## Technology Stack

| Component | Technology |
|---|---|
| Mobile Application | Flutter and Dart |
| Backend | Django and Django REST Framework |
| Database | PostgreSQL |
| Authentication | JWT |
| Machine Learning | Python and Scikit-learn |
| AI Decision Support | Rule-based Agents |
| Version Control | Git and GitHub |

## System Architecture

```text
Flutter Mobile Application
            |
            v
      Django REST API
            |
            v
   Rule-Based AI Agents
            |
            +---- ML Shadow Prediction
            |
            v
      PostgreSQL Database
```

## Repository Structure

```text
Grameen-Health-AI-Mobile/
|
|-- backend/
|   |-- ai_agents/
|   |-- apps/
|   |-- config/
|   |-- ml_engine/
|   |   |-- models/
|   |-- utils/
|   |-- manage.py
|   |-- requirements.txt
|   |-- .env.example
|
|-- mobile/
|   |-- android/
|   |-- lib/
|   |-- test/
|   |-- pubspec.yaml
|   |-- pubspec.lock
|
|-- .gitignore
|-- README.md
```

## Machine Learning Models

| Model | Algorithm | Purpose |
|---|---|---|
| General Risk | Gradient Boosting | General health risk classification |
| Maternal Risk | Random Forest | Maternal health risk classification |

The trained models are included in:

`backend/ml_engine/models/`

Machine learning predictions are designed to support shadow
evaluation alongside the rule-based decision system.

## Prerequisites

- Python
- PostgreSQL
- Flutter SDK
- Android SDK
- Android Studio or VS Code
- Git

## Backend Installation

Open a PowerShell terminal from the repository root.

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Create a PostgreSQL database and update the `.env` file with
your own database credentials and Django secret key.

Configure email credentials if email verification and password
recovery features are required.

Run database migrations and start the backend:

```powershell
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver 0.0.0.0:8000
```

## Mobile Application Installation

Open another terminal from the repository root.

```powershell
cd mobile
flutter pub get
flutter devices
flutter run
```

## API Configuration

Default Android emulator API URL:

```text
http://10.0.2.2:8000/api
```

API configuration file:

`mobile/lib/core/api_config.dart`

For physical Android devices, configure a reachable backend
address. A local emulator address will not work directly on
a physical device.

## Security

- JWT-based authentication
- Role-based authorization
- Environment-based secret configuration
- Sensitive credentials excluded from version control
- Database files and local backups excluded
- Android signing credentials excluded

## APK Release

Android APK releases will be available through the GitHub
Releases section after build and connectivity verification.

## Academic Project

Department of Information and Communication Engineering

Daffodil International University

Bangladesh

## Project Status

Academic capstone project and healthcare decision-support
prototype.

## Disclaimer

This application is an academic healthcare prototype.
It is not clinically validated and must not replace professional
medical diagnosis, treatment, or emergency healthcare services.
