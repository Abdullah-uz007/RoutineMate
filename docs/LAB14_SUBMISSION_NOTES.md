# Lab 14 Submission Notes - RoutineMate

**Course:** Mobile Application Development Lab (CS-314)
**Project:** RoutineMate
**Checkpoint:** Week 14 - Semester Project Backend Integration

## Completed Backend Flow

RoutineMate now uses the REST API for its core routine read operation:

- `JsonPlaceholderDataSource.getTodos()` sends a real GET request.
- `ApiPracticeRepositoryImpl.fetchTodos()` exposes the operation to the UI.
- `RoutineMateApp._loadRoutines()` maps API results to the Today and All Routines views.
- Loading, retry, and network-error feedback are shown in the Today screen.
- Firebase Email/Password sign-in is used when Firebase is initialized and a repository is available.
- Sign-out returns the app to the Welcome screen and clears local routine data.

## Files

- [jsonplaceholder_datasource.dart](lib/data/datasources/jsonplaceholder_datasource.dart)
- [api_practice_repository_impl.dart](lib/data/repositories/api_practice_repository_impl.dart)
- [routine_mate_app.dart](lib/presentation/screens/routine_mate_app.dart)
- [main.dart](lib/main.dart)

## Test Cases

1. Successful data flow: enter valid sign-in data or restore a signed-in Firebase session, then load Today routines from JSONPlaceholder.
2. Loading state: observe the progress row and disabled sign-in button while operations are pending.
3. Handled failure: disconnect the network and verify the Today screen shows an error with Retry.
4. Authentication failure: enter an invalid Firebase account and verify the short readable error message.

## Incomplete Backend Tasks for Week 15

- Replace the JSONPlaceholder demonstration data with user-owned Firestore routines.
- Add Firestore create, update, and delete operations for routine documents.
- Store completion records and calculate real daily/weekly progress.
- Use the authenticated Firebase user ID for all routine queries.
- Add Firestore security rules for private user data.
- Create the test account and add device/emulator screenshots or a recording to the submission.
