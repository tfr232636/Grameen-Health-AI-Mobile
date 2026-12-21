<div align="center">

# Grameen Health AI

### AI-assisted community healthcare and referral management

A bilingual Android application that connects patients, Community Health Workers, doctors and administrators through a unified digital screening and referral platform.

![Flutter](https://img.shields.io/badge/Flutter-Mobile-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-Application-0175C2?logo=dart&logoColor=white)
![Django](https://img.shields.io/badge/Django-REST_API-092E20?logo=django&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Database-4169E1?logo=postgresql&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-Machine_Learning-F7931E?logo=scikitlearn&logoColor=white)
![JWT](https://img.shields.io/badge/JWT-Authentication-334155)
![Localization](https://img.shields.io/badge/Language-English_%7C_Bangla-00897B)
![Status](https://img.shields.io/badge/Status-Academic_Prototype-64748B)

[![Download Android APK](https://img.shields.io/badge/Download_APK-v1.0.0-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/tfr232636/Grameen-Health-AI-Mobile/releases/download/v1.0.0/Grameen_Health_AI_Cloud_Final.apk)

**Android APK · Cloud Edition · 53.92 MiB**  
[Release notes & download alternatives](https://github.com/tfr232636/Grameen-Health-AI-Mobile/releases)

**Department of Information and Communication Engineering**  
**Daffodil International University, Bangladesh**

[Overview](#overview) · [Features](#key-features) · [Architecture](#system-architecture) · [AI & ML](#ai-and-machine-learning) · [Installation](#getting-started) · [APK](#android-apk)

</div>

---

## Overview

Grameen Health AI is an academic capstone project designed to explore how mobile technology and intelligent decision support can assist community-level healthcare in Bangladesh.

The system brings together a Flutter mobile application, a Django REST API, a PostgreSQL database, rule-based decision agents and trained machine learning models. It supports preliminary general and maternal health screening, patient history, referrals, alerts and professional review.

The application provides English and Bangla interfaces to make its workflows more accessible to different users.

> [!IMPORTANT]
> Grameen Health AI is a healthcare decision-support prototype, not a clinically validated diagnostic system. Its outputs are intended for screening and referral support, not as a substitute for a qualified healthcare professional.

## Project objectives

- Digitize community healthcare screening and patient information management.
- Support preliminary identification of general and maternal health risks.
- Connect patients and Community Health Workers with appropriate professional review.
- Maintain accessible assessment and referral histories.
- Explore machine learning alongside transparent rule-based decision support.
- Provide a bilingual mobile interface suited to community healthcare workflows.

## Key features

| Module | Functionality |
| :--- | :--- |
| **Authentication** | Role-based login, supported registration, JWT authentication, password recovery and OTP verification |
| **Patient management** | Patient profiles, assessments and health history |
| **General health screening** | Structured symptom and health assessment with preliminary risk classification |
| **Maternal health screening** | Structured maternal assessment and risk classification |
| **Intelligent decision support** | Rule-based assessment, risk levels, emergency overrides and ML shadow prediction |
| **Referral management** | Risk-informed referrals, alerts and case monitoring |
| **Doctor review** | Authorized case review and referral status updates |
| **Administration** | User management and oversight of platform activity |
| **Localization** | English and Bangla interface support |

## User roles

| Patient | Community Health Worker (CHW) | Doctor | Administrator |
| :--- | :--- | :--- | :--- |
| Manage own profile | Manage authorized patient records | Review authorized referrals and cases | Oversee application activity |
| Complete supported assessments | Conduct general and maternal screening | Inspect clinical and assessment history | Manage users and account status |
| View available results and history | Track relevant alerts and referrals | Record review and referral decisions | Manage supported assignments |
| Access own referrals | Support patient follow-up | Support professional evaluation | Monitor system statistics |

Access depends on the user's role and the backend authorization rules.

## System architecture

The Flutter client communicates with the Django backend through REST API requests. The backend handles authentication, authorization, assessment processing, decision support and persistence.

```mermaid
flowchart TB
    P["Patient"] & C["Community Health Worker"] & D["Doctor"] & A["Administrator"] --> UI["Flutter mobile application<br/>English and Bangla"]
    UI <-->|"REST API · JSON · JWT"| API["Django REST Framework"]
    API --> AUTH["Authentication and role authorization"]
    API --> HEALTH["Patient and assessment services"]
    HEALTH --> RULES["Rule-based AI agents<br/>Risk and emergency logic"]
    HEALTH --> ML["ML shadow prediction<br/>General and maternal models"]
    RULES --> REF["Referrals, alerts and doctor review"]
    ML -.->|"Auxiliary prediction"| HEALTH
    AUTH <--> DB[("PostgreSQL")]
    HEALTH <--> DB
    REF <--> DB
```

The database is accessed by the backend rather than directly by the mobile client. Machine learning shadow predictions are auxiliary to the established rule-based decision pathway.

## Healthcare workflow

```mermaid
flowchart LR
    A["Authenticated user"] --> B["Patient assessment"]
    B --> C["General or maternal screening"]
    C --> D["Rule-based risk assessment"]
    C -.-> E["ML shadow evaluation"]
    D --> F["Risk result"]
    F --> G["Referral or follow-up<br/>when indicated"]
    G --> H["Authorized doctor review"]
    H --> I["Updated case history"]
```

### Risk interpretation

| Risk level | General meaning |
| :--- | :--- |
| Low | Lower risk according to the prototype's screening rules |
| Moderate | Additional monitoring or follow-up may be indicated |
| High | Higher-priority review may be indicated |
| Emergency | Emergency override or screening criteria have been triggered |

Emergency override logic can take precedence over a numerical risk score. These categories describe application output, not a validated medical diagnosis or a guarantee of patient safety.

## AI and machine learning

The project investigates a combined decision-support approach.

### Rule-based AI agents

The rule-based layer processes structured assessment inputs and applies predefined screening and referral logic. This provides a traceable decision pathway and supports emergency overrides.

### Machine learning models

| Model | Algorithm | Purpose |
| :--- | :--- | :--- |
| General risk model | Gradient Boosting | General health risk classification |
| Maternal risk model | Random Forest | Maternal health risk classification |

The trained model artifacts are located in [`backend/ml_engine/models/`](backend/ml_engine/models/).

### Shadow prediction

The ML layer is designed to generate auxiliary predictions alongside the established rule-based assessment system. This allows the project to investigate agreement and disagreement between decision pathways without treating ML outputs as autonomous clinical decisions.

- Rule-based logic remains the primary decision pathway.
- ML predictions support experimental comparison and shadow evaluation.
- Model availability and configuration are required for shadow inference.
- Clinical validity, calibration, external generalization and prospective evaluation require further study.

No clinical accuracy or real-world effectiveness claim is made in this README.

## Technology stack

| Layer | Technology |
| :--- | :--- |
| Mobile client | Flutter, Dart |
| Backend framework | Python, Django |
| REST API | Django REST Framework |
| Database | PostgreSQL |
| Authentication | JSON Web Tokens (JWT) |
| ML inference | Python, scikit-learn, serialized model artifacts |
| Decision support | Rule-based AI agents and ML shadow prediction |
| Localization | English and Bangla |
| Development environment | VS Code, Android Studio / Android SDK |
| Version control | Git and GitHub |

## Repository structure

```text
Grameen-Health-AI-Mobile/
├── backend/
│   ├── ai_agents/          # Rule-based decision-support modules
│   ├── apps/               # Django application modules
│   ├── config/             # Django settings and routing
│   ├── ml_engine/          # Machine learning components
│   │   └── models/         # Trained model artifacts
│   ├── utils/              # Shared backend utilities
│   ├── manage.py
│   ├── requirements.txt
│   └── .env.example        # Environment configuration template
├── mobile/
│   ├── android/            # Android platform configuration
│   ├── lib/                # Flutter application source
│   │   ├── core/           # API configuration and shared services
│   │   ├── features/       # Role-specific application features
│   │   └── l10n/           # Localization resources
│   ├── test/               # Mobile tests
│   ├── pubspec.yaml
│   └── pubspec.lock
├── .gitignore
└── README.md
```

## Getting started

The following instructions target Windows with PowerShell in VS Code. Install dependencies according to the project's configuration files.

### Prerequisites

| Tool | Requirement |
| :--- | :--- |
| Git | Clone and manage the repository |
| Python | Compatible with backend dependencies |
| PostgreSQL | Running local database instance |
| Flutter SDK | Compatible with the project SDK constraints |
| Android SDK / Android Studio | Android build tools, emulator and required SDK / NDK |
| VS Code | Recommended editor with Flutter, Dart and Python extensions |

Useful environment checks:

```powershell
git --version
python --version
flutter --version
flutter doctor -v
```

### 1. Clone the repository

```powershell
git clone https://github.com/tfr232636/Grameen-Health-AI-Mobile.git
cd Grameen-Health-AI-Mobile
code .
```

### 2. Set up the Django backend

From the repository root:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Create a PostgreSQL database using pgAdmin or the PostgreSQL command-line client. Configure the local `.env` file with the actual database name, username, password, host and port, a Django secret key and any required email settings.

Email credentials may be required by Django's settings and for OTP/password reset functionality. Use your own authorized development credentials. Never commit the populated `.env` file.

Apply the database migrations and create an administrator account:

```powershell
python manage.py check
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver 0.0.0.0:8000
```

Keep this terminal running while testing the application. The Django development server is for local testing only.

### 3. Set up the Flutter mobile application

Open a second terminal at the repository root:

```powershell
cd mobile
flutter pub get
flutter devices
flutter run
```

Start an Android emulator or connect a supported Android device before running the application.

### 4. Configure the API connection

The API configuration is defined in [`mobile/lib/core/api_config.dart`](mobile/lib/core/api_config.dart).

| Environment | Backend address |
| :--- | :--- |
| Android emulator | `http://10.0.2.2:8000/api` |
| Physical Android device | Reachable development server address |
| Hosted deployment | Authorized HTTPS backend URL |

The emulator address refers to the host machine and is not a public server address.

For a physical device or a hosted backend, supply the appropriate URL at runtime or build time:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-backend.example.com/api
```

Replace the example URL with your actual backend address. Configure allowed hosts and relevant Android networking settings for the intended environment. Use HTTPS for a deployed backend.

## Testing and verification

Run the following commands after configuring the environment and dependencies.

**Backend** (from `backend/`):

```powershell
python manage.py check
python manage.py test
```

**Mobile** (from `mobile/`):

```powershell
flutter analyze
flutter test
```

Recommended integration checks:

- Authentication, role permissions and access to authorized data.
- General and maternal assessment submission and risk results.
- Referral, alert and doctor review workflows.
- Password recovery and OTP verification with configured email services.
- English/Bangla language switching.
- Backend connectivity on the intended Android device.

These commands are provided for reproducibility; passing results are not asserted by this README.

## Android APK

### Download the final application

[![Download Android APK](https://img.shields.io/badge/Download_APK-v1.0.0-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/tfr232636/Grameen-Health-AI-Mobile/releases/download/v1.0.0/Grameen_Health_AI_Cloud_Final.apk)

| Release information | Details |
| :--- | :--- |
| Release tag | `v1.0.0` |
| APK filename | `Grameen_Health_AI_Cloud_Final.apk` |
| File size | 53.92 MiB |
| Platform | Android |
| Edition | Final Capstone Release (Cloud Edition) |
| Languages | English and Bangla |

[Direct APK download](https://github.com/tfr232636/Grameen-Health-AI-Mobile/releases/download/v1.0.0/Grameen_Health_AI_Cloud_Final.apk) · [All GitHub releases](https://github.com/tfr232636/Grameen-Health-AI-Mobile/releases)

The download links become available when the release is published with the specified APK attachment.

**SHA-256 checksum** (for the supplied final APK):

```text
c6527cfcee822afbc7d8355d88d54b8966e6da6c9f3afc55ef67795796421615
```

### Install on an Android device

1. Download the APK from the official repository release.
2. Open the downloaded file on an Android device.
3. If Android requests permission to install from the selected source, review the prompt and allow installation only for this trusted file.
4. Launch Grameen Health AI and select English or Bangla.
5. Connect the device to the internet and sign in using an authorized account.

No Flutter SDK or development environment is necessary to install the compiled APK. The cloud edition is intended to connect to a hosted backend. Login and other server-dependent features require that the backend is reachable and correctly configured. The APK does not contain the Django server or PostgreSQL database.

### Build from source (for developers)

To build an Android APK from the `mobile/` directory:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://your-backend.example.com/api
```

Replace the example address with a verified HTTPS backend URL. The generated APK is normally found at:

```text
mobile/build/app/outputs/flutter-apk/app-release.apk
```

Before distributing a build, verify installation, API connectivity, login, localization and the configured Android signing profile.

## Security and privacy

- JWT-based authentication and role-based backend authorization.
- Environment-based handling of secrets and database credentials.
- Exclusion of sensitive configuration, database files, local backups and signing credentials from version control.
- Use of HTTPS for any deployed backend.
- Use only authorized, synthetic or appropriately de-identified data during development and demonstrations.

Never publish patient records, live account credentials, OTPs or private database backups. Additional security assessment and privacy review are required before real-world deployment.

## Project status and future development

This repository represents an academic healthcare decision-support prototype.

Potential next steps include:

- Independent validation of model performance and reliability.
- Calibration, uncertainty estimation and external evaluation.
- Improved production deployment and Android release signing.
- Expanded accessibility and usability testing with intended users.
- Strengthened security, privacy, monitoring and clinical governance.

## Contributing

Team members can use feature branches and pull requests to review changes before merging into `main`. Include a clear description of the change and relevant test results. Do not include secrets, personal health information or generated build files in commits.

## Academic affiliation

**Project:** Grameen Health AI  
**Type:** Undergraduate capstone project  
**Department:** Information and Communication Engineering (ICE)  
**Institution:** Daffodil International University (DIU), Bangladesh

## Disclaimer

Grameen Health AI is intended for academic research and demonstration. It has not been clinically validated and is not a replacement for professional diagnosis, treatment or emergency healthcare services. Its decision-support outputs must not be relied on for autonomous clinical decisions.

---

<div align="center">

**Grameen Health AI** · Flutter · Django · Machine Learning

[View repository](https://github.com/tfr232636/Grameen-Health-AI-Mobile) · [Report an issue](https://github.com/tfr232636/Grameen-Health-AI-Mobile/issues)

</div>
