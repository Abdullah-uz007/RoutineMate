# Lab 13 Submission Notes - RoutineMate

**Course:** Mobile Application Development Lab (CS-314)
**Project:** RoutineMate
**Checkpoint:** Week 13 - Semester Project UI Development Part II

## Completed UI Flow

1. Welcome / Sign-in validates required email and password fields.
2. Today displays routines, daily progress, completion toggles, and an empty state.
3. All Routines supports add, edit, delete confirmation, and an empty state.
4. Add / Edit Routine validates title and scheduled time and requires at least one repeat day.
5. Progress displays completed, remaining, consistency, and weekly summary data.
6. Bottom navigation and app-bar/system back navigation provide clear return paths.
7. Sign Out returns to the Welcome screen and resets the selected tab.

## Working Form Validation

- Sign-in rejects an empty email or password and shows field messages plus SnackBar feedback.
- Routine creation rejects an empty title or time and prevents saving when no repeat day is selected.

## Backend Requirements for Lab 14

### Authentication
- Firebase Email/Password sign-in.
- Firebase sign-out.
- Read the authenticated user ID for user-scoped routine data.

### GET / Read Operations
- Welcome: restore the current authenticated session.
- Today: read routines scheduled for the current user and current day.
- All Routines: read all routines owned by the current user.
- Progress: read routine completion records for today and the selected week.

### POST / Write Operations
- Add Routine: create a routine document containing title, time, repeat days, category, user ID, active state, and timestamps.
- Edit Routine: update an existing routine document.
- Delete Routine: delete or deactivate an existing routine.
- Today: create or update a completion record when a routine checkbox changes.
- Sign Out: clear the local authenticated session.
