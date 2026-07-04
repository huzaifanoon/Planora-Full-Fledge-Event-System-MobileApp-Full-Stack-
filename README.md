# Planora - Full-Fledge Event System MobileApp Full-Stack

Planora is a premium, high-fidelity event planning and management platform built from the ground up using **Flutter** and **Firebase**. It supports four user roles (Attendee, Organizer, Vendor, Admin) and delivers a stunning dark-themed glassmorphism interface, real-time Firestore database synchronization, QR ticket generation, simulated payment gateway integration, and a smart chatbot powered by the **Groq API**.

---

## 📸 Screenshots & Preview

Here is a curated view of the main screens demonstrating Planora's premium dark glassmorphism interface:

| **Vendor Dashboard** | **JazzCash Payment Simulation** | **QR Ticket View** |
|:---:|:---:|:---:|
| ![Vendor Dashboard](ss/Vendor%20Dashboard.jpg) | ![JazzCash Payment Screen](ss/JazzCash%20Payment%20Screen.jpg) | ![My Tickets](ss/My%20Tickets.jpg) |
| **Organizer Analytics** | **PlanoraAI Groq Chat** | **Admin Control Panel** |
| ![Organizer Dashboard](ss/Organizer%20Dashboard.jpg) | ![PlanoraAI Chat Screen](ss/PlanoraAI%20Chat%20Screen.jpg) | ![Admin Dashboard](ss/Admin%20Dashboard.jpg) |


<details>
<summary><b>🔍 View Full Gallery (All 18 Screens)</b></summary>

### 🏁 App Initialization & Auth Flow
| **Onboarding Screen** | **Login Screen** | **Registration Screen** |
|:---:|:---:|:---:|
| ![Onboarding Screen](ss/onboarding%20screen.jpg) | ![Login Screen](ss/login%20screen.jpg) | ![Registration Screen](ss/registration%20screen.jpg) |
| Interactive intro walk-through for new users. | Secure sign-in form with glassmorphism style. | User registration with built-in role selection. |

### 🎟️ Attendee Experience & Ticketing
| **Attendee Home Screen** | **Event Details** | **My Tickets (QR Codes)** |
|:---:|:---:|:---:|
| ![Attendee Home Screen](ss/Attendee%20Home%20Screen.jpg) | ![Event Details](ss/Event%20Details.jpg) | ![My Tickets](ss/My%20Tickets.jpg) |
| Dashboard featuring categories, search, and events. | Dynamic page with dates, location, and booking action. | Generated tickets complete with scanable QR codes. |

### 💳 Simulated Payment Flow
| **JazzCash Payment Screen** | **Payment Successful** |
|:---:|:---:|
| ![JazzCash Payment Screen](ss/JazzCash%20Payment%20Screen.jpg) | ![Payment Successful](ss/Payment%20Successful.jpg) |
| Integration simulating JazzCash mobile account wallet. | Confirmation page with booking validation details. |

### 📊 Organizer Control Center
| **Organizer Dashboard** | **Create Event Form** | **Sponsors Management** |
|:---:|:---:|:---:|
| ![Organizer Dashboard](ss/Organizer%20Dashboard.jpg) | ![Create Event](ss/Create%20Event.jpg) | ![Sponsors Tab](ss/Sponsors%20Tab.jpg) |
| Overview analytics with fl_charts showing performance. | Create rich event forms with date/time pickers. | Add, manage, and display event sponsors/partners. |

### 🏪 Vendor Dashboard & Listings
| **Vendor Dashboard** | **Create Vendor Listing** | **Vendor Service Added** |
|:---:|:---:|:---:|
| ![Vendor Dashboard](ss/Vendor%20Dashboard.jpg) | ![Create Vendor Listing](ss/Create%20Vendor%20Listing.jpg) | ![Vendor Service Added](ss/Vendor%20Service%20Added.jpg) |
| Performance monitoring and earnings dashboard. | Post services (e.g. Catering, Sound, Decor). | Success confirmation screen for added service. |

### 🤖 Smart Assistant & Profiles
| **PlanoraAI Chat Screen** | **Edit Profile** |
|:---:|:---:|
| ![PlanoraAI Chat Screen](ss/PlanoraAI%20Chat%20Screen.jpg) | ![Edit Profile](ss/Edit%20Profile.jpg) |
| Groq API powered chat helper recommending ideas. | Custom avatar uploading and detail modifications. |

### 👑 Admin Control Panel
| **Admin Dashboard** | **Admin Users Tab** |
|:---:|:---:|
| ![Admin Dashboard](ss/Admin%20Dashboard.jpg) | ![Admin Users Tab](ss/Admin%20Users%20Tab.jpg) |
| Global statistics, total bookings, and system health. | View and search users database to assign/revoke roles. |

</details>


---

## ⚙️ System Flowchart (Architecture)

Below is the end-to-end user navigation flow and backend data linkage layout of the application:

```mermaid
graph TD
    A[Start: Onboarding] --> B{Logged In?}
    B -- No --> C[Sign In / Sign Up Screen]
    B -- Yes / Authenticated --> D{Resolve User Role}
    
    C --> D
    
    D -->|Attendee| E[Attendee Dashboard]
    D -->|Organizer| F[Organizer Dashboard]
    D -->|Vendor| G[Vendor Dashboard]
    D -->|Admin| H[Admin Dashboard]
    
    %% Attendee Subflow
    E --> E1[Browse Events & Services]
    E --> E2[Book Ticket & Simulate Pay with JazzCash]
    E --> E3[Generate QR Code Ticket]
    E --> E4[Chat with PlanoraAI - Groq API]
    
    %% Organizer Subflow
    F --> F1[Create / Edit Events]
    F --> F2[Manage Sponsors]
    F --> F3[View Event Analytics & Charts]
    
    %% Vendor Subflow
    G --> G1[Create Vendor Services]
    G --> G2[Track Sales & Bookings]
    
    %% Admin Subflow
    H --> H1[Manage User Roles]
    H --> H2[Approve / Moderate Listings]
    
    %% Firebase backend integration
    E2 -.-> DB[(Firebase Firestore & Storage)]
    F1 -.-> DB
    G1 -.-> DB
    H1 -.-> DB
```

---

## 🛠️ App Features & Tech Stack

### Technology Stack
* **Framework:** Flutter (Dart SDK)
* **State Management:** Riverpod (`flutter_riverpod`, `riverpod_annotation`)
* **Navigation:** GoRouter (`go_router`)
* **Backend Platform:** Firebase Core, Authentication, Firestore database, and Cloud Storage
* **AI Integration:** Groq API SDK (via `http` environment payload mapping)
* **Data Visualization:** `fl_chart` (for Organizer/Vendor dashboards)
* **Animations:** `flutter_animate` & `lottie` files for rich glassmorphism micro-animations
* **Network Caching:** `cached_network_image`
* **Local Caches:** `shared_preferences`

### Core Features
- **Multi-Role Integration:** A single application base supporting Attendees, Organizers, Vendors, and Admins.
- **Glassmorphic UI Design:** High-end customizable dark mode with blur overlays, shimmering placeholders, and customized fonts (Google Fonts - Outfit / Inter).
- **Simulated Payment Gateway:** Implemented JazzCash simulation showing verification, validation, and real-time Firebase receipt records.
- **QR Ticket Generation:** Generates scanable ticket vouchers locally utilizing `qr_flutter`.
- **Groq AI Assistant:** Real-time chatbot for recommendations on theme events, vendors, budgeting, and planning.

---

## 🚀 Getting Started

Follow these instructions to get the project up and running on your local machine for development and testing purposes.

### 1. Prerequisites

- Flutter SDK (latest stable version)
- Dart SDK
- Android Studio / VS Code
- A Firebase Project (for Auth, Firestore, Storage, Crashlytics, and Analytics)
- A Groq API key for the AI Chat feature

### 2. Setting Up Firebase

This project relies heavily on Firebase. You must configure your own Firebase project to run the app.

1. Create a new project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable the following Firebase services:
   - **Authentication**: Enable Email/Password sign-in method.
   - **Firestore Database**: Create a database (test mode or configured security rules).
   - **Storage**: Create a default storage bucket.
   - **Crashlytics**: Enable Crashlytics.
   - **Analytics**: Enable Google Analytics for the project.
3. Register your Android app in the Firebase console using the application ID (`com.example.planora` or your custom ID).
4. Download the `google-services.json` file.
5. Place the `google-services.json` file inside the `android/app/` directory of this project.

### 3. Setting Up the Groq API Key (.env file)

The app uses the Groq API to power the "PlanoraAI" assistant. You need to provide your API key via a `.env` file.

1. Go to the [Groq Console](https://console.groq.com/) and obtain an API key.
2. In the root directory of the project, create a file named `.env`.
3. Add your Groq API key to the `.env` file like this:
   ```env
   GROQ_API_KEY=your_actual_groq_api_key_here
   ```
*(Note: Do not commit the `.env` file to version control. It is already added to `.gitignore`.)*

### 4. Running the App

Once you have configured Firebase and the `.env` file, you can run the app.

1. Fetch the dependencies:
   ```bash
   flutter pub get
   ```
2. (Optional) Generate the app icon using `flutter_launcher_icons`:
   ```bash
   flutter pub run flutter_launcher_icons
   ```
3. Run the app on your connected device or emulator:
   ```bash
   flutter run
   ```

---

## 🧑‍💻 Testing the Admin Panel

The Admin panel is a special route in the app. Since admins are not created through the standard registration flow, you need to manually assign the admin role to a user.

1. Register a new user via the app normally (e.g., as an Attendee).
2. Go to your Firebase Console -> Firestore Database.
3. Locate the `users` collection and find the document corresponding to the newly registered user.
4. Change the `role` field from `'attendee'` to `'admin'`.
5. Restart the app or log out and log back in. The app will automatically redirect you to the Admin Dashboard.

---

## 🎯 Demo Mode (Seed Data)

For presentation or testing purposes, you can instantly populate the database with sample events, vendors, and an organizer account.

1. On the **Login Screen**, click the **"Demo Mode (Seed Data)"** button at the bottom.
2. Wait a few seconds for the `seedDatabase()` function to run. A snackbar will notify you when seeding is complete.
3. Once seeded, you can sign up as an **Attendee** to view the generated events and vendors, or log in to the newly generated Demo Organizer account.
   * *Note: The generated organizer is stored as `demo_organizer_...`. For full testing, you may prefer registering a fresh Organizer or Vendor account to see the empty states and create your own records.*
