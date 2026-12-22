<!-- GitHub portfolio README -->
<div align="center">
  <img src="assets/logo.png" width="112" alt="Roeya logo">
  <h1>ROEYA – The AI Interior Design Studio</h1>
  <p><strong>See what a space could become, then plan what goes into it.</strong></p>
  <p>
    <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&amp;logo=flutter&amp;logoColor=white">
    <img alt="Flask" src="https://img.shields.io/badge/Flask-24292F?style=flat-square&amp;logo=flask&amp;logoColor=white">
    <img alt="Firebase" src="https://img.shields.io/badge/Firebase-DD2C00?style=flat-square&amp;logo=firebase&amp;logoColor=white">
    <img alt="Gemini" src="https://img.shields.io/badge/Gemini-4169E1?style=flat-square&amp;logo=googlegemini&amp;logoColor=white">
    <img alt="Cloudflare Workers AI" src="https://img.shields.io/badge/Workers%20AI-F38020?style=flat-square&amp;logo=cloudflare&amp;logoColor=white">
  </p>
</div>

## App demo

https://github.com/user-attachments/assets/e609e213-4ef2-4d36-a4fe-75d0bb1a8c31

Roeya brings interior design and furnishing into one Android workspace. Start with a room photo or a brief, choose the materials and atmosphere you want, and generate a design concept with a rendered visual. Explore furniture that fits the plan, estimate costs in Egyptian pounds, and save designs to revisit later. The studio supports English and Arabic, including right-to-left layouts and light and dark themes.

## Inside the studio

<table align="center">
  <tr>
    <td align="center"><img src="assets/screenshots/splash.jpg" width="230" alt="Roeya splash screen"><br><sub><strong>Studio launch</strong></sub></td>
    <td align="center"><img src="assets/screenshots/home.jpg" width="230" alt="Roeya home with design and furniture tools"><br><sub><strong>Home workspace</strong></sub></td>
    <td align="center"><img src="assets/screenshots/design_result.jpg" width="230" alt="Generated interior design result"><br><sub><strong>Design result</strong></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/screenshots/furniture_estimator.jpg" width="230" alt="Furniture specification and estimation screen"><br><sub><strong>Furniture estimator</strong></sub></td>
    <td align="center"><img src="assets/screenshots/visual_search.jpg" width="230" alt="Furniture visual search screen"><br><sub><strong>Photo-based search</strong></sub></td>
    <td align="center"><img src="assets/screenshots/style_classification.jpg" width="230" alt="Interior style classification result"><br><sub><strong>Style classification</strong></sub></td>
  </tr>
  <tr>
    <td align="center" colspan="3"><img src="assets/screenshots/dark_mode_arabic.jpg" width="230" alt="Arabic right-to-left interface in dark mode"><br><sub><strong>Arabic RTL · Dark mode</strong></sub></td>
  </tr>
</table>

## Features

| Workflow | What it does |
| --- | --- |
| **Design studio** | Capture a brief for a residential, commercial, administrative, or hospitality project. Add reference images and a palette. Gemini develops the concept and Cloudflare Workers AI renders it with FLUX.2. |
| **Style classification** | Analyze an interior photo with Gemini and get a structured result from eight supported styles, with an explicit outcome for uncertain or unsupported images. |
| **Furniture estimator** | Estimate prices in EGP with a fitted CatBoost pipeline and explore specification-based catalog recommendations. Estimates are based on historical catalog data. |
| **Visual furniture search** | Use a photo to find related products when the TensorFlow Lite model, embedding index, and catalog are installed. |
| **Project workspace** | Reopen saved designs, mark favorites, and keep a furniture plan. Firebase Auth identifies users, Firestore stores account data, and Firebase Storage handles private project media. |

## Architecture

```mermaid
flowchart LR
    subgraph Android["Flutter app for Android"]
        Views["Views and widgets"] --> Cubits["Cubits and view state"]
        Cubits --> Repos["Repository interfaces and data sources"]
    end
    Repos -->|"Firebase ID token and JSON or image payload"| API["Flask API"]
    Repos --> Auth["Firebase Authentication"]
    Repos --> Data["Firestore and Firebase Storage"]
    API --> Guard["Firebase Admin verification and quotas"]
    API --> Design["Design and style services"]
    Design --> Gemini["Gemini"]
    Design --> CF["Cloudflare Workers AI"]
    API --> Furniture["Furniture services"]
    Furniture --> Local["CatBoost, LiteRT and catalog index"]
```

The Flutter app uses a **Feature-First** layout with presentation, domain, and data directories. Its **Clean Architecture** boundaries keep views and Cubits separate from transport and Firebase adapters. In the **MVVM** presentation layer, Cubits manage view state and call repository contracts. GetIt and Injectable wire dependencies, GoRouter handles navigation, and ARB files supply the English and Arabic strings.

| Layer | Stack |
| --- | --- |
| Android app | Flutter · Dart · Cubit / flutter_bloc · GoRouter · Dio |
| Services | Python · Flask · Firebase Admin SDK |
| Generative AI | Google Gemini · Cloudflare Workers AI / FLUX.2 |
| Estimation and retrieval | CatBoost · scikit-learn · TensorFlow Lite / LiteRT · Parquet |
| Account and persistence | Firebase Authentication · Cloud Firestore · Firebase Storage |

```text
lib/
  app/                  Startup, navigation and dependency injection
  core/                 Networking, themes and localization
  features/             Feature presentation, domain and data layers
android/                Android host and build configuration
roeya_ai/
  backend/              Flask routes, providers, services and API tests
  frontend/             Original browser interface served by Flask
  pipeline/             Training and evaluation code
  notebooks/            Model research notebooks
firebase/               Firestore and Storage rules and emulator tests
test/                   Flutter unit and widget tests
assets/                 App artwork, fonts and README screenshots
```

## Run locally

Use a Flutter SDK compatible with Dart 3.14, the Android SDK and Java 17, and a Python 3.13 environment with compatible ML wheels. Register Android package `com.example.roeya` in your Firebase project. Enable the authentication methods you plan to use and configure Firestore and Storage. Generate your own `lib/firebase_options.dart` and supply `android/app/google-services.json` for that registration. Use the emulator configuration for isolated rules tests.

**Start the API** from the repository root in PowerShell.

```powershell
Set-Location roeya_ai
py -3.13 -m venv .venv
& .\.venv\Scripts\python.exe -m pip install -r backend/requirements.txt
Copy-Item backend/.env.example backend/.env
# Edit backend/.env and configure Firebase Admin Application Default Credentials.
& .\.venv\Scripts\python.exe -m backend.app
```

Provide Gemini and Cloudflare credentials to the backend environment. Point `GOOGLE_APPLICATION_CREDENTIALS` at an authorized credential file outside the repository if using a service account locally. Restore licensed catalog and trained artifacts from an authorized source to `roeya_ai/data/`, `dataset/`, `models/`, and `output_dl/` as required by the feature. The visual search dependencies are listed in `backend/requirements-visual.txt`. The API reports resource availability when these files are missing.

**Run the app** from the repository root.

```powershell
flutter pub get
flutter gen-l10n
flutter run --dart-define=ROEYA_API_BASE_URL=http://10.0.2.2:5000
```

`10.0.2.2` addresses the host from the standard Android emulator. Release builds require a configured HTTPS API origin and authorized Android signing material.

## Security and verification

- The design, style, and visual-search API routes verify Firebase ID tokens and enforce per-account request limits. Gemini and Cloudflare credentials are read by the backend.
- Firestore and Storage rules scope project and media access to verified owners. Release transport requires HTTPS, and Android backup is disabled.
- The latest focused offline backend run passed **19 checks**, including input size limits, readiness access, and photo-analysis log redaction. It used mocked provider boundaries.
- Full backend validation, current Flutter analysis and tests, Firebase emulator execution, and fresh Profile and Release builds remain unverified in the latest validation environment.

For local verification, use `flutter analyze`, `flutter test`, and `tool/test_firebase.ps1` with the Firebase CLI and Java 21. The Firebase runner targets the local emulators.


---

## Authors

### Hossam Elshafay

**Software Engineer | Flutter Developer**

**Contribution:** Mobile Application Development, Software Architecture, UI/UX Implementation & API Integration.

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/hossam-elshafay-067595368/)
[![GitHub](https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/hossamelshafay)
[![Email](https://img.shields.io/badge/Email-0078D4?style=for-the-badge&logo=microsoftoutlook&logoColor=white)](mailto:hossamelshafay@hotmail.com)

---

### Samah Elmenady

**Generative AI Engineer**

**Contribution:** AI Module Development.

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/samah-elmenady-9937182a2/)
[![GitHub](https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/samahelmenady)
[![Portfolio](https://img.shields.io/badge/Portfolio-000000?style=for-the-badge&logo=vercel&logoColor=white)](https://samahelmenady.vercel.app/)
[![Email](https://img.shields.io/badge/Email-EA4335?style=for-the-badge&logo=gmail&logoColor=white)](mailto:samahelmenady@gmail.com)
