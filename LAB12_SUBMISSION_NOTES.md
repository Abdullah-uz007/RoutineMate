# Lab 12 Submission Notes - RoutineMate

**Course:** Mobile Application Development Lab (CS-314)  
**Project:** RoutineMate  
**Checkpoint:** Week 12 - Semester Project UI Development Part I

## Implemented Screens

1. Welcome / Login
2. Today (Home)
3. All Routines
4. Add Routine
5. Edit Routine
6. Progress

The approved five-screen RoutineMate flow is implemented. Add and Edit are separate navigable routes to support Lab 12 checkpoint evidence and UI testing.

## Reusable Components and Shared Styling

- Centralized colors, typography surfaces, cards, borders, and inputs in `lib/core/theme/app_theme.dart`.
- Reusable `CategoryChip` in `lib/presentation/widgets/routine_widgets.dart`.
- Consistent cards, navigation, spacing, buttons, and rounded corners across screens.
- Local sample data is used; backend integration is not required for this checkpoint.

## Navigation

- `Navigator.push()` and `MaterialPageRoute` open Add / Edit Routine.
- Back navigation uses `Navigator.pop()`.
- Today, All Routines, and Progress use a persistent `NavigationBar`.
- Login returns to the welcome screen through Sign Out.

## Group Progress

Replace or confirm these entries with the actual group members before submission:

- Ahmad Aziz - Project structure, theme, welcome screen, source integration.
- Abdullah - Today and All Routines screen layouts, reusable routine widgets.
- Hisham Khan - Add/Edit form, Progress screen, navigation and testing.

## Remaining Work for Week 13

- Connect Firebase Authentication to the welcome screen.
- Persist routines and completion records in Firestore.
- Replace local sample state with repository-backed data.
- Add form validation and selected time/date pickers.
- Complete edit/delete confirmation behavior and empty states.
- Add account settings and notification preferences.
- Add responsive layouts and device screenshots.
- Expand widget tests for navigation and routine interactions.

## Verification

Run:

```powershell
cd lab11_auth_api_design
flutter analyze
flutter test
flutter run -d chrome
```
