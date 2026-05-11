# Boarding Mate - Project Overview

Boarding Mate is a Flutter-based mobile application designed for university students (specifically targeting NSBM) to find and manage boarding accommodations, food services, and other essentials.

## 🏗️ Architecture & Technology Stack

- **Frontend**: Flutter (Dart)
- **Backend Communication**: REST API (integrated via `http` package)
- **Local Persistence**: `shared_preferences` (for auth tokens and user roles)
- **Backend Base URL**: `http://10.0.2.2:8000/api` (typically refers to a local server running on a host machine accessible from an Android emulator)

## 👥 User Roles

The system is built with two distinct user types, each with its own workspace:

1. **Buyer (Student)**: Looking for boarding, food, and transport.
2. **Seller (Provider)**: Offering boarding rooms, food items, and market products.

---

## 🔑 Key Features

### 1. Authentication & Profile
- **Role-Based Login**: Directs users to either the Buyer or Seller home screen based on their registered role.
- **Registration**: Allows new users to sign up as either a buyer or seller.
- **Profile Management**: Users can view and edit their personal information (Name, Phone, Address).

### 2. Buyer Experience (`lib/buyer/`)
- **Boarding Search**: Browse and view detailed listings of available boarding places.
- **Food & Market**: View available food options and market items.
- **Reminders**: A dedicated section to set and manage personal reminders (likely for rent or schedules).
- **Ride**: A screen dedicated to transport/ride services.
- **Chatbot**: An integrated chatbot for automated assistance.

### 3. Seller Experience (`lib/seller/`)
- **Ad Management**: Sellers can create, update, and delete listings for:
    - Boarding houses
    - Food items
    - Market products
- **My Posts**: Track and manage all active advertisements/listings.
- **Stats & Notifications**: Manage business performance and stay updated with user interests.

---

## 📁 Project Structure

```text
lib/
├── auth/         # Login, Register, Profile logic
├── buyer/        # Buyer-specific screens and features
├── seller/       # Seller-specific screens and listing management
├── services/     # API integration (ApiService)
└── main.dart     # Application entry point
```

## 🛠️ Service Layer (`ApiService`)
The `api_service.dart` handles all network requests, including:
- Token-based authentication using Bearer tokens.
- CRUD operations for boardings and reminders.
- Centralized error handling and logging for API requests.
