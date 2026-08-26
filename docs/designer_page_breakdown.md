# FicShelf Redesign Handoff: Page-by-Page Visual and Behavior Breakdown

This document captures the current UX behavior so design changes can preserve product functionality.

## 1) Global App Patterns

### 1.1 Visual language and interaction style
- Material 3 app with light/dark themes and Inter typography.
- Rounded cards, chips, filled tonal surfaces, subtle shadows, and animated entrances.
- Core spacing/radius/type driven by `AppSpacing`, `AppRadius`, and `AppTypeScale` tokens.
- Many views animate in (`fade + slide`) and use skeleton shimmer while loading.

### 1.2 App-level wrappers and guards
- Auth gate: unauthenticated users are redirected to Login unless route is Login/Register.
- Biometric lock overlay: if enabled, app content is blocked behind fingerprint/face auth.
- Biometric lock re-engages after inactivity (5 minutes) when app resumes.
- Share intent integration (mobile): shared URL opens existing fic in Edit if source matches, else opens Add/Edit prefilled from URL.

### 1.3 Common interaction components
- `CustomDialog`: used for confirmations and destructive actions.
- `CustomFilterSheet`: used for filter/sort/date/shelf bottom sheets.
- `AnimatedStickyActionBar`: floating action dock at page bottom for primary actions.
- Haptic feedback used for save/delete/progress interactions.

## 2) Navigation Shell

## 2.1 `LayoutScreen` (main scaffold)
### Visual structure
- `AutoTabsScaffold` with persistent custom bottom navigation.
- Primary tabs shown in bottom bar: Dashboard, Library, More.
- Separate floating circular Add button in bottom-right dock.

### Inputs
- Bottom-nav taps.
- Add button tap.
- More button tap opens modal sheet.

### Actions and outcomes
- Dashboard/Library tab switches inline.
- Add button opens `FicAddDialog`.
- More sheet actions:
  - Shelves tab.
  - Milestones tab.
  - Trash tab.
  - Settings tab.
  - Feeling Lucky: opens random unread fic details or snackbar if none exist.

## 3) Authentication and Entry Pages

## 3.1 `LoginScreen`
### Visual structure
- Centered branded header + form card-like layout.
- Inputs for email/password with validation.
- Optional biometrics toggle (if device supports it).

### Inputs
- Email text field.
- Password field (hidden/reveal behavior handled by shared component).
- Biometrics switch.
- Buttons: Login, Use Offline Account, Sign up link.

### Actions and outcomes
- Login:
  - Validates email format.
  - Calls Supabase sign-in.
  - Loads user profile and waits for sync completion.
  - Routes to Dashboard.
- Use Offline Account:
  - Creates offline user session.
  - Creates default `Favorites` shelf.
  - Routes to Dashboard.
- Sign up link routes to Register.

### Error/feedback states
- Inline auth error message.
- Loading spinner in login button.
- Success/error snackbars.

## 3.2 `RegisterScreen`
### Visual structure
- Same branded auth layout as login.
- Email + password + confirm password inputs.

### Inputs
- Email field.
- Password field.
- Confirm password field with show/hide.
- Buttons: Sign Up, Use Offline Account, Login link.

### Actions and outcomes
- Sign Up:
  - Validates required fields and password match.
  - Supabase sign-up.
  - Logs in user and creates default `Favorites` shelf.
  - Routes to Dashboard.
- Use Offline Account behaves same as login screen.
- Login link routes to Login.

## 3.3 `LogoutScreen`
### Visual structure
- Loading spinner while logout flow runs.

### Inputs
- Offline users get blocking confirmation dialog.

### Actions and outcomes
- Online users: logs out and routes to Login.
- Offline users: confirmation required because data is deleted on logout.

## 3.4 `BiometricGate` overlay (cross-page)
### Visual structure
- Full-screen lock overlay with branding and Authenticate button.

### Inputs
- Authenticate button tap.

### Actions and outcomes
- Triggers platform biometric auth (`biometricOnly: true`).
- On success, underlying app becomes interactive.

## 4) Core Product Pages

## 4.1 `DashboardScreen`
### Visual structure
- AppBar: `Dashboard`.
- Sections in scroll view:
  - Milestone banner (dismissible; may show “Dismiss all”).
  - Quick Update carousel (currently reading items only).
  - Statistics cards (Fics Read, Authors Read, Words Read).
  - Discovery list with category toggle (Just Added / Recently Finished).

### Inputs
- Pull-to-refresh.
- Milestone dismiss actions.
- Quick Update cards tap.
- Embedded reading progress controls inside quick update cards.
- Date filter chip (opens date preset sheet).
- Discovery category toggle chips.
- Discovery item taps and “View All”.

### Actions and outcomes
- Pull refresh calls DAO refresh trigger.
- Quick Update “View All” routes to Library filtered by `reading`.
- Date filter updates route query params (`preset`, `start`, `end`).
- Discovery toggle updates route category query param.
- Discovery “View All” routes to Library with unread/finished filter.
- Discovery item tap routes to fic Details.

### Key states
- Quick Update section hidden when nothing is currently reading.
- Stat cards support loading/error/value states and period delta subtitle.
- Discovery supports loading placeholders and empty state.

## 4.2 `LibraryScreen`
### Visual structure
- Sliver app bar with title and two-row filter bar.
- Search field + chips for Shelves, Filters, Sort, Clear.
- Infinite/paginated fic list using card rows.
- Floating “scroll to top” button appears after upward scroll beyond threshold.

### Inputs
- Search text input (debounced).
- Search clear icon.
- Shelves chip (opens shelf picker).
- Filters chip (opens advanced filter sheet).
- Sort chip (opens sort sheet).
- Clear-filters chip.
- Pull-to-refresh.
- Fic card tap.
- Scroll-to-top FAB tap.

### Actions and outcomes
- Search/filter/sort/shelf selections are persisted in route query params.
- Filter sheet supports read status, fic status, rating, word ranges, date presets/custom range.
- Sort sheet supports field + order.
- Fic row tap routes to Details.

### Key states
- First-load shimmer rows.
- Error indicator with “Reset Filters”.
- No-results state with “Clear Filters”.
- Empty-library state when no fics exist.

## 4.3 `DetailsScreen`
### Visual structure
- AppBar + vertical sections:
  - Header: cover, title/author, shelves chips.
  - Reading Progress card.
  - Summary section (with “View All” modal).
  - Review section (star rating + text).
  - Tags chips section.
  - Metadata cards (words, chapters, status, dates, source link).
- Bottom sticky action bar.

### Inputs
- Shelf chips / “Add to Shelf” chip.
- Reading status segmented control.
- Read chapter stepper/input.
- Finished date picker (when finished).
- Star rating control.
- Tag chips.
- Summary “View All”.
- Source card tap.
- Sticky actions: Download eBook (if source URL exists), Edit.

### Actions and outcomes
- Shelf selection opens sheet and updates many-to-many shelf assignments.
- Reading progress updates DB immediately.
- Marking as finished triggers celebration overlay + heavy haptic.
- Rating updates DB immediately.
- Tag chip routes to Library search by tag text.
- Author name tap routes to Library search by author.
- Source tap opens browser URL (if valid http URL).
- Download eBook fetches bytes and shows actions to Save or Share.
- Edit routes to edit page for current fic.

### Key states
- Full-page skeleton loading states for each section.
- Sticky action bar hidden until required data streams are ready.

## 4.4 `EditScreen` / `AddScreen`
### Visual structure
- Shared form screen; Add is Edit with `ficId = null`.
- AppBar title changes (`Add Fic` / `Edit Fic`) with close icon.
- Sectioned form:
  - Source URL.
  - Details (title, author, description, words, chapters).
  - Reading Progress.
  - Organization (shelf selection).
  - Review (stars + text).
  - Content Metadata (fic status, created/updated dates, tags).
- Loading overlay for metadata fetch/import.
- Bottom sticky action bar.

### Inputs
- Source URL field with URL validation.
- Text fields: title (required), author (required), description, words (required numeric), chapters (numeric), review.
- Reading status segmented control.
- Read chapter input/stepper when reading/abandoned.
- Finished date picker when finished.
- Shelf selection field (opens shelf sheet).
- Fic status segmented control.
- Created/updated date pickers.
- Tag input with add button and removable chips.
- Sticky actions: Refresh from Source, Save, Delete (edit-only).

### Actions and outcomes
- If URL provided: metadata fetch pre-fills fields.
- Refresh from Source re-fetches metadata from entered source.
- Save:
  - Validates form.
  - Creates or updates fic record.
  - Updates shelf assignments.
  - Returns to previous screen.
- Delete (edit-only): confirmation dialog then soft-delete to trash; pops back past Edit/Details route stack.

### Key states
- Initial data load from existing fic or URL metadata.
- Blocking loading overlay during metadata fetch or save.

## 4.5 `TrashScreen`
### Visual structure
- AppBar: `Trash`.
- If content exists:
  - Batch actions card at top.
  - List of deleted fic rows with restore/delete icons.
- Empty state card if no deleted fics.

### Inputs
- Restore icon (per fic).
- Permanently delete icon (per fic).
- Batch buttons: Restore All, Clear All.

### Actions and outcomes
- Restore returns fic from tombstoned state.
- Permanent delete removes record permanently (local or cloud path depending on online/offline user).
- Restore All and Clear All execute after confirmation dialogs.

## 4.6 `ShelvesScreen`
### Visual structure
- AppBar with Add Shelf icon action.
- Grid/list of shelf browse cards containing:
  - Shelf icon/color/name/description.
  - Edit icon button.
  - Preview covers of up to 3 fics.
  - Stats (fic count, words, reading count).
- Empty state when no shelves.

### Inputs
- Add shelf app bar button.
- Shelf card tap.
- Shelf edit icon tap.

### Actions and outcomes
- Add/Edit opens `ShelfEditDialog`.
- Saving creates or updates shelf metadata.
- Delete in dialog removes shelf (does not delete fics).
- Card tap routes to Library filtered by selected shelf.

## 4.7 `MilestonesScreen`
### Visual structure
- AppBar: `Milestones`.
- Summary card with counts (Unlocked/New/Locked) and words-read metric.
- Achievement grid of milestone tiles (2 columns): unlocked, locked, hidden mystery, “NEW” badges.

### Inputs
- Pull-to-refresh only.

### Actions and outcomes
- Refresh re-runs stats/milestone calculations.
- Grid is informational (no tap actions currently).

## 4.8 `SettingsScreen`
### Visual structure
- AppBar: `Settings`.
- Three major sections: General, Account, Danger Zone.
- Tile-based settings surface.

### Inputs and actions
- General:
  - About FicShelf tile -> About page.
  - Fingerprint Lock switch/tap -> toggles biometric gate setting.
  - Import Data -> file picker (`.json`) and DB import.
  - Export Data -> saves JSON export file.
- Account:
  - Email (read-only, online users).
  - Registered On (read-only).
  - Total Fics tile has hidden easter egg trigger (5 taps).
  - Sync tile -> manual cloud sync (disabled offline/no connection).
  - Change Password -> modal form with new + confirm password.
  - Log Out -> logout route.
- Danger Zone:
  - Delete All Data -> confirmation + delete all fics.
  - Delete Account -> confirmation + server RPC delete user.

### Hidden behavior
- Tapping Total Fics 5 times opens `SettingsWordCloud` page.

## 4.9 `SettingsWordCloud` (easter egg page)
### Visual structure
- AppBar + interactive pan/zoom cloud of tag words.

### Inputs
- Pan/zoom gesture in `InteractiveViewer`.

### Actions
- Read-only visualization; no write actions.

## 4.10 `AboutScreen`
### Visual structure
- Branding header.
- Version/source card.
- Product description text.

### Inputs
- Source Code list tile tap.

### Actions
- Opens GitHub URL in browser.

## 5) Global Modals and Sheets

## 5.1 `FicAddDialog` (from global Add button)
### Inputs
- URL field with validation.
- Paste icon button (clipboard).
- Primary button: Add to Library.
- Secondary button: Enter Manually.

### Actions
- Add to Library -> closes dialog, routes to Add screen with `url` query param.
- Enter Manually -> closes dialog, routes to Add screen with empty form.

## 5.2 `MoreNavSheet`
### Inputs
- Cards: Shelves, Milestones, Trash, Feeling Lucky.
- Settings row tile.

### Actions
- Navigates to selected page tab.
- Feeling Lucky opens random unread fic or shows snackbar if none.

## 5.3 `DateFilterSheet` (Dashboard stats)
### Inputs
- Radio options: All, This Month, This Year, Last Month, Last Year, Custom.
- Custom uses date-range picker.

### Actions
- Non-custom options immediately return preset.
- Custom returns start/end + `preset=custom` after date range pick.

## 5.4 `FilterSheet` (Library)
### Inputs
- Read status chips.
- Fic status chips.
- Star rating selector.
- Word count range chips.
- Date added preset chips + custom date-range picker.
- Clear All button.
- Apply Filters button.

### Actions
- Returns full `FilterState` object; Library route updated with query params.

## 5.5 `SortSheet` (Library)
### Inputs
- Sort-by option chips.
- Order chips (Ascending/Descending).
- Apply Sort button.

### Actions
- Returns selected sort field/order.

## 5.6 `ShelfSelectionSheet`
### Inputs
- Search field.
- Shelf cards with multi-select or single-select mode.
- Add shelf icon action (opens `ShelfEditDialog`).
- Confirm button.

### Actions
- Returns selected shelf IDs to calling page (Library filter, Details shelf assignment, Edit form shelf field).

## 5.7 `ShelfEditDialog`
### Inputs
- Name (required), description.
- Icon grid selection.
- Color swatch selection.
- Primary save/create action.
- Optional destructive secondary icon action for delete (when editing existing shelf).

### Actions
- Save/create returns payload consumed by Shelves/ShelfSelection flow.
- Delete requires nested confirmation dialog.

## 6) Cross-Page Data and State Notes for Redesign

- Local-first model: immediate UI updates on local DB writes; cloud sync is asynchronous.
- Many controls write directly to DB without an explicit “Save” (Details progress/rating).
- Edit/Add form is the only full transactional form with explicit Save action.
- Soft-delete model in normal flows (`delete` routes fics to Trash).
- Route query params encode many Library/Dashboard states; deep-linkable behavior exists and should remain possible.

## 7) Design Opportunities to Preserve While Redesigning

- Keep quick actions accessible: add fic, filter/sort, read-status update, shelf assignment.
- Preserve destructive-action safeguards (dialogs and explicit labels).
- Preserve loading/empty/error states; these are prominent in current UX.
- Preserve single-hand flows: bottom nav/add button/floating action bars are core interaction anchors.
