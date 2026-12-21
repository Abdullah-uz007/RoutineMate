# Lab 11 Submission Notes — RoutineMate

**Course:** Mobile Application Development Lab (CS-314) | 5th Semester  
**Instructor:** Moeen Ahmad  
**Project Name:** RoutineMate  
**Group Members:**
- Ahmad Aziz (`24PWBCS1380`) — Firebase setup and Flutter connection, project documentation
- Abdullah (`24PWBCS1318`) — Screen design and UI layouts
- Hisham Khan (`24PWBCS1402`) — Navigation between screens, testing

---

## 1. Authentication Decision Note (Required Deliverable)

**Firebase Authentication Status for RoutineMate: REQUIRED**

**Why:**  
RoutineMate stores personal daily routine schedules and daily completion logs for individual university students. As planned in our Lab 10 data model (`users`, `routines` with `userId`, and `completions` with `routineId` and `userId`), each student must sign in so their own routine items and progress history remain private, isolated from other users, and synced across sessions in Firebase. Simple Email/Password authentication with Firebase Auth is sufficient for our scope.

---

## 2. Approved 5-Screen Navigation Flow (Part A)

1. **Welcome / Login** *(Opens first)* -> `Sign In` button navigates to **Today**.
2. **Today (Home)** -> Displays today's routine items in time order with Done checkboxes.
   - `+` button opens **Add / Edit Routine**.
   - Bottom navigation switches between **Today**, **All Routines**, and **Progress**.
3. **Add / Edit Routine** -> Create or update a routine item (`title`, `time`, `repeatDays`, `category`), then `Save` or `Back` returns to the previous screen.
4. **All Routines** -> Lists every saved routine item with `Edit` (opens **Add / Edit Routine**) and `Delete` actions.
5. **Progress** -> Shows completed vs. missed summary for today and this week.

**UI/UX Design File:** `design/routinemate_design.html` (open in any browser to view all 5 mobile screens side-by-side or test the interactive prototype).

---

## 3. Lab 11 Practical Deliverables Checklist

- [x] **HTML UI/UX Design (Required):** `design/routinemate_design.html`
- [x] **Authentication Note (Required):** Section 1 above
- [ ] **GET & POST Practice Evidence:** Run `flutter run -d chrome` (or Android emulator) inside `lab11_auth_api_design/`, click **Send GET Request** and **Send POST Request** on the **API Practice** tab, and take a screenshot.
- [ ] **Firebase Sign-In Practice Evidence (when completed):** Enable **Email/Password** in Firebase Console (`routinemate-dev` -> Authentication -> Sign-in method), create one test user, sign in on the **Firebase Auth** tab, and take a screenshot.

---

## 4. Flutter Architecture Structure (Prepared for Week 12 UI Development)

`lab11_auth_api_design/lib/` is organized into clean `domain`, `data` (schemas, models, datasources, repositories), `core`, and `presentation` (UI screens and widgets) layers — ready to carry into the dedicated `routinemate/` semester project in Week 12:

```text
lib/
  main.dart
  firebase_options.dart
  core/
    theme/
      app_theme.dart
  domain/
    entities/
      auth_user.dart
      created_post.dart
      todo_item.dart
      routine_item.dart
      routine_completion.dart
    repositories/
      api_practice_repository.dart
      auth_repository.dart
  data/
    schemas/
      firestore_schema.dart          # users, routines, completions schema
    models/
      todo_item_model.dart
      created_post_model.dart
      routine_item_model.dart
      routine_completion_model.dart
    datasources/
      jsonplaceholder_datasource.dart
      firebase_auth_datasource.dart
    repositories/
      api_practice_repository_impl.dart
      firebase_auth_repository_impl.dart
  presentation/
    screens/
      lab11_home_screen.dart
      api_practice_screen.dart
      auth_practice_screen.dart
    widgets/
      status_banner.dart
```
